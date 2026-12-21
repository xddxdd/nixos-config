use std::collections::HashSet;
use std::error::Error;
use std::net::SocketAddr;
use std::path::PathBuf;
use std::sync::Arc;
use std::time::Duration;

use rustls::pki_types::ServerName;
use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::net::{TcpListener, TcpStream};
use tokio_rustls::client::TlsStream;
use tokio_rustls::TlsConnector;

type BoxError = Box<dyn Error + Send + Sync>;

struct Filter {
    blocked: HashSet<String>,
    allowed: HashSet<String>,
}

impl Filter {
    fn load(paths: &[PathBuf]) -> Result<Self, BoxError> {
        let mut filter = Filter {
            blocked: HashSet::new(),
            allowed: HashSet::new(),
        };
        for path in paths {
            let text = std::fs::read_to_string(path)?;
            filter.add_text(&text);
        }
        Ok(filter)
    }

    fn add_text(&mut self, text: &str) {
        for line in text.lines() {
            self.add_line(line);
        }
    }

    fn add_line(&mut self, line: &str) {
        let line = line.trim();
        if line.is_empty() || line.starts_with('!') || line.starts_with('#') {
            return;
        }
        let (exception, pattern) = match line.strip_prefix("@@") {
            Some(rest) => (true, rest),
            None => (false, line),
        };
        if pattern.contains("$badfilter") {
            return;
        }
        let candidate = pattern.strip_prefix("||").unwrap_or(pattern);
        if candidate.starts_with('/') || candidate.starts_with('|') || candidate.contains('*') {
            return;
        }
        let end = candidate
            .find(|c| c == '^' || c == '/' || c == '$')
            .unwrap_or(candidate.len());
        let domain = candidate[..end]
            .trim_start_matches('.')
            .trim_end_matches('.');
        if !is_valid_domain(domain) {
            return;
        }
        let target = if exception {
            &mut self.allowed
        } else {
            &mut self.blocked
        };
        target.insert(domain.to_ascii_lowercase());
    }

    fn is_blocked(&self, host: &str) -> bool {
        let host = host.trim_end_matches('.').to_ascii_lowercase();
        if host.is_empty() {
            return false;
        }
        let mut blocked = false;
        let mut current = host.as_str();
        loop {
            if self.allowed.contains(current) {
                return false;
            }
            if self.blocked.contains(current) {
                blocked = true;
            }
            match current.split_once('.') {
                Some((_, parent)) if !parent.is_empty() => current = parent,
                _ => break,
            }
        }
        blocked
    }
}

fn is_valid_domain(domain: &str) -> bool {
    if domain.is_empty() || domain.len() > 253 || !domain.contains('.') {
        return false;
    }
    if domain.starts_with('.') || domain.ends_with('.') || domain.contains("..") {
        return false;
    }
    domain
        .bytes()
        .all(|b| b.is_ascii_alphanumeric() || b == b'-' || b == b'.' || b == b'_')
}

struct Upstream {
    host: String,
    port: u16,
    connector: TlsConnector,
}

fn tls_connector() -> TlsConnector {
    let mut roots = rustls::RootCertStore::empty();
    roots.extend(webpki_roots::TLS_SERVER_ROOTS.iter().cloned());
    let config = rustls::ClientConfig::builder()
        .with_root_certificates(roots)
        .with_no_client_auth();
    TlsConnector::from(Arc::new(config))
}

impl Upstream {
    fn new(host: String, port: u16) -> Self {
        Upstream {
            host,
            port,
            connector: tls_connector(),
        }
    }

    async fn connect(&self) -> Result<TlsStream<TcpStream>, BoxError> {
        let tcp = tokio::time::timeout(
            Duration::from_secs(30),
            TcpStream::connect((self.host.as_str(), self.port)),
        )
        .await??;
        tcp.set_nodelay(true).ok();
        let server_name = ServerName::try_from(self.host.clone())?;
        let tls = tokio::time::timeout(
            Duration::from_secs(30),
            self.connector.connect(server_name, tcp),
        )
        .await??;
        Ok(tls)
    }
}

struct HttpHead {
    raw: Vec<u8>,
    leftover: Vec<u8>,
}

fn decode_chunked(mut data: &[u8]) -> Result<Vec<u8>, BoxError> {
    let mut out = Vec::new();
    loop {
        let pos = data
            .windows(2)
            .position(|window| window == b"\r\n")
            .ok_or("invalid chunked response")?;
        let size_text = std::str::from_utf8(&data[..pos])?;
        let size_text = size_text.split(';').next().unwrap_or("").trim();
        let size = usize::from_str_radix(size_text, 16)?;
        data = &data[pos + 2..];
        if size == 0 {
            break;
        }
        if data.len() < size + 2 {
            return Err("truncated chunked response".into());
        }
        out.extend_from_slice(&data[..size]);
        data = &data[size + 2..];
    }
    Ok(out)
}

async fn fetch_text(url: &str) -> Result<String, BoxError> {
    let rest = url
        .strip_prefix("https://")
        .ok_or("remote filter URL must use https")?;
    let (authority, path) = match rest.split_once('/') {
        Some((authority, path)) => (authority, format!("/{path}")),
        None => (rest, "/".to_string()),
    };
    let (host, port) = split_host_port(authority, 443)?;
    let tcp = tokio::time::timeout(
        Duration::from_secs(30),
        TcpStream::connect((host.as_str(), port)),
    )
    .await??;
    tcp.set_nodelay(true).ok();
    let server_name = ServerName::try_from(host)?;
    let connector = tls_connector();
    let mut tls = tokio::time::timeout(
        Duration::from_secs(30),
        connector.connect(server_name, tcp),
    )
    .await??;
    let request = format!(
        "GET {path} HTTP/1.1\r\nHost: {authority}\r\nUser-Agent: adblock-proxy\r\nAccept-Encoding: identity\r\nConnection: close\r\n\r\n"
    );
    tls.write_all(request.as_bytes()).await?;
    tls.flush().await?;
    let mut response = Vec::new();
    tokio::time::timeout(Duration::from_secs(120), tls.read_to_end(&mut response)).await??;
    let (head_end, delimiter_len) = find_head_end(&response).ok_or("invalid HTTP response")?;
    let head = String::from_utf8_lossy(&response[..head_end]);
    let status: u16 = head
        .lines()
        .next()
        .and_then(|line| line.split_whitespace().nth(1))
        .ok_or("missing HTTP status")?
        .parse()?;
    if status != 200 {
        return Err(format!("remote filter HTTP {status}: {url}").into());
    }
    let chunked = head.lines().any(|line| {
        let lower = line.to_ascii_lowercase();
        lower.starts_with("transfer-encoding:") && lower.contains("chunked")
    });
    let body = &response[head_end + delimiter_len..];
    let bytes = if chunked {
        decode_chunked(body)?
    } else {
        body.to_vec()
    };
    Ok(String::from_utf8_lossy(&bytes).into_owned())
}

fn find_head_end(bytes: &[u8]) -> Option<(usize, usize)> {
    for i in 0..bytes.len() {
        if bytes[i..].starts_with(b"\r\n\r\n") {
            return Some((i, 4));
        }
        if bytes[i..].starts_with(b"\n\n") {
            return Some((i, 2));
        }
    }
    None
}

async fn read_head<S>(stream: &mut S, max_bytes: usize) -> Result<Option<HttpHead>, BoxError>
where
    S: tokio::io::AsyncRead + Unpin,
{
    let mut buf = Vec::with_capacity(4096);
    let mut tmp = [0u8; 4096];
    loop {
        if let Some((pos, delimiter_len)) = find_head_end(&buf) {
            let head_end = pos + delimiter_len;
            return Ok(Some(HttpHead {
                raw: buf[..head_end].to_vec(),
                leftover: buf[head_end..].to_vec(),
            }));
        }
        if buf.len() >= max_bytes {
            return Err("HTTP header too large".into());
        }
        let n = stream.read(&mut tmp).await?;
        if n == 0 {
            if buf.is_empty() {
                return Ok(None);
            }
            return Err("unexpected EOF while reading HTTP headers".into());
        }
        buf.extend_from_slice(&tmp[..n]);
    }
}

fn parse_head(raw: &[u8]) -> Result<(String, Vec<(String, String)>), BoxError> {
    let text = String::from_utf8_lossy(raw);
    let mut lines = text.lines();
    let request_line = lines.next().ok_or("missing request line")?.trim().to_string();
    let mut headers = Vec::new();
    for line in lines {
        let line = line.trim_end_matches('\r');
        if line.is_empty() {
            continue;
        }
        if let Some((name, value)) = line.split_once(':') {
            headers.push((name.trim().to_string(), value.trim().to_string()));
        }
    }
    Ok((request_line, headers))
}

fn header_value<'a>(headers: &'a [(String, String)], name: &str) -> Option<&'a str> {
    headers
        .iter()
        .find(|(key, _)| key.eq_ignore_ascii_case(name))
        .map(|(_, value)| value.as_str())
}

fn split_host_port(target: &str, default_port: u16) -> Result<(String, u16), BoxError> {
    if let Some(rest) = target.strip_prefix('[') {
        let end = rest.find(']').ok_or("invalid IPv6 host")?;
        let host = rest[..end].to_string();
        let after = &rest[end + 1..];
        let port = if let Some(port) = after.strip_prefix(':') {
            port.parse()?
        } else {
            default_port
        };
        return Ok((host, port));
    }
    if let Some((host, port)) = target.rsplit_once(':') {
        if let Ok(port) = port.parse::<u16>() {
            return Ok((host.to_string(), port));
        }
    }
    Ok((target.to_string(), default_port))
}

fn host_from_absolute_url(url: &str) -> Option<String> {
    let after_scheme = url.split_once("://")?.1;
    let authority = after_scheme
        .split(['/', '?', '#'])
        .next()
        .unwrap_or(after_scheme);
    let authority = authority
        .rsplit_once('@')
        .map(|(_, host)| host)
        .unwrap_or(authority);
    split_host_port(authority, 80)
        .ok()
        .map(|(host, _)| host)
}

fn parse_status_code(raw: &[u8]) -> Option<u16> {
    let text = String::from_utf8_lossy(raw);
    let line = text.lines().next()?;
    line.split_whitespace().nth(1)?.parse().ok()
}

async fn handle_client(
    mut client: TcpStream,
    filter: Arc<Filter>,
    upstream: Arc<Upstream>,
) -> Result<(), BoxError> {
    let client_head = match read_head(&mut client, 64 * 1024).await? {
        Some(head) => head,
        None => return Ok(()),
    };
    let (request_line, headers) = parse_head(&client_head.raw)?;
    let mut parts = request_line.split_whitespace();
    let method = parts.next().ok_or("missing method")?;
    let target = parts.next().ok_or("missing target")?;
    let version = parts.next().unwrap_or("HTTP/1.1");

    if method.eq_ignore_ascii_case("CONNECT") {
        let (host, _port) = split_host_port(target, 443)?;
        if filter.is_blocked(&host) {
            eprintln!("blocked CONNECT {}", host);
            client
                .write_all(b"HTTP/1.1 403 Forbidden\r\nConnection: close\r\nContent-Length: 0\r\n\r\n")
                .await?;
            return Ok(());
        }

        let mut upstream_stream = match upstream.connect().await {
            Ok(stream) => stream,
            Err(error) => {
                eprintln!("upstream connect failed: {}", error);
                client
                    .write_all(b"HTTP/1.1 502 Bad Gateway\r\nConnection: close\r\nContent-Length: 0\r\n\r\n")
                    .await?;
                return Ok(());
            }
        };

        let proxy_auth = header_value(&headers, "proxy-authorization");
        let mut request = format!("CONNECT {target} HTTP/1.1\r\nHost: {target}\r\n");
        if let Some(auth) = proxy_auth {
            request.push_str(&format!("Proxy-Authorization: {auth}\r\n"));
        }
        request.push_str("\r\n");
        upstream_stream.write_all(request.as_bytes()).await?;
        upstream_stream.flush().await?;

        let upstream_head = match read_head(&mut upstream_stream, 64 * 1024).await? {
            Some(head) => head,
            None => {
                client
                    .write_all(b"HTTP/1.1 502 Bad Gateway\r\nConnection: close\r\n\r\n")
                    .await?;
                return Ok(());
            }
        };
        let status = parse_status_code(&upstream_head.raw).unwrap_or(502);
        if status != 200 {
            client.write_all(&upstream_head.raw).await?;
            if !upstream_head.leftover.is_empty() {
                client.write_all(&upstream_head.leftover).await?;
            }
            let _ = tokio::io::copy(&mut upstream_stream, &mut client).await;
            return Ok(());
        }
        client
            .write_all(b"HTTP/1.1 200 Connection established\r\n\r\n")
            .await?;
        if !upstream_head.leftover.is_empty() {
            client.write_all(&upstream_head.leftover).await?;
        }
        if !client_head.leftover.is_empty() {
            upstream_stream.write_all(&client_head.leftover).await?;
        }
        tokio::io::copy_bidirectional(&mut client, &mut upstream_stream).await?;
        return Ok(());
    }

    let host = if target.contains("://") {
        host_from_absolute_url(target).ok_or("invalid absolute URL")?
    } else {
        let host_header = header_value(&headers, "host").ok_or("missing Host header")?;
        split_host_port(host_header, 80)?.0
    };
    if filter.is_blocked(&host) {
        eprintln!("blocked HTTP {}", host);
        client
            .write_all(b"HTTP/1.1 403 Forbidden\r\nConnection: close\r\nContent-Length: 0\r\n\r\n")
            .await?;
        return Ok(());
    }

    let mut upstream_stream = match upstream.connect().await {
        Ok(stream) => stream,
        Err(error) => {
            eprintln!("upstream connect failed: {}", error);
            client
                .write_all(b"HTTP/1.1 502 Bad Gateway\r\nConnection: close\r\nContent-Length: 0\r\n\r\n")
                .await?;
            return Ok(());
        }
    };

    let absolute_target = if target.contains("://") {
        target.to_string()
    } else {
        let host_header = header_value(&headers, "host").ok_or("missing Host header")?;
        format!("http://{host_header}{target}")
    };
    let mut request = format!("{method} {absolute_target} {version}\r\n");
    for (name, value) in &headers {
        if name.eq_ignore_ascii_case("connection")
            || name.eq_ignore_ascii_case("proxy-connection")
        {
            continue;
        }
        request.push_str(&format!("{name}: {value}\r\n"));
    }
    request.push_str("Connection: close\r\n\r\n");
    upstream_stream.write_all(request.as_bytes()).await?;
    if !client_head.leftover.is_empty() {
        upstream_stream.write_all(&client_head.leftover).await?;
    }
    upstream_stream.flush().await?;
    tokio::io::copy_bidirectional(&mut client, &mut upstream_stream).await?;
    Ok(())
}

struct Config {
    listen: SocketAddr,
    filters: Vec<PathBuf>,
    remote_filters: Vec<String>,
    upstream_host: String,
    upstream_port: u16,
}

fn parse_args() -> Result<Config, BoxError> {
    let mut listen = None;
    let mut filters = Vec::new();
    let mut remote_filters = Vec::new();
    let mut upstream = None;
    let mut args = std::env::args().skip(1);
    while let Some(arg) = args.next() {
        match arg.as_str() {
            "--listen" => listen = Some(args.next().ok_or("missing value for --listen")?),
            "--filter" => {
                filters.push(PathBuf::from(
                    args.next().ok_or("missing value for --filter")?,
                ));
            }
            "--remote-filter" => {
                remote_filters.push(args.next().ok_or("missing value for --remote-filter")?);
            }
            "--upstream" => upstream = Some(args.next().ok_or("missing value for --upstream")?),
            "--help" | "-h" => {
                println!("Usage: adblock-proxy --listen <addr> --upstream <host:port> [--filter <file>]... [--remote-filter <https-url>]...");
                std::process::exit(0);
            }
            other => return Err(format!("unknown argument: {other}").into()),
        }
    }
    if filters.is_empty() && remote_filters.is_empty() {
        return Err("at least one --filter or --remote-filter is required".into());
    }
    let listen = listen.ok_or("--listen is required")?.parse()?;
    let upstream = upstream.ok_or("--upstream is required")?;
    let upstream = upstream
        .strip_prefix("https://")
        .or_else(|| upstream.strip_prefix("http://"))
        .unwrap_or(&upstream)
        .to_string();
    let (upstream_host, upstream_port) = split_host_port(&upstream, 443)?;
    if !upstream.contains(':') {
        return Err("--upstream must include host:port".into());
    }
    Ok(Config {
        listen,
        filters,
        remote_filters,
        upstream_host,
        upstream_port,
    })
}

#[tokio::main]
async fn main() -> Result<(), BoxError> {
    let config = parse_args()?;
    let mut loaded_filter = Filter::load(&config.filters)?;
    for remote_filter in &config.remote_filters {
        let mut loaded = None;
        for attempt in 0..3 {
            match fetch_text(remote_filter).await {
                Ok(text) => {
                    loaded = Some(text);
                    break;
                }
                Err(error) => {
                    eprintln!(
                        "failed to fetch remote filter {} (attempt {}): {}",
                        remote_filter,
                        attempt + 1,
                        error
                    );
                    if attempt < 2 {
                        tokio::time::sleep(Duration::from_secs(3)).await;
                    } else {
                        return Err(error);
                    }
                }
            }
        }
        if let Some(text) = loaded {
            loaded_filter.add_text(&text);
        }
    }
    let filter = Arc::new(loaded_filter);
    eprintln!(
        "loaded {} blocked domains, {} exceptions from {} local file(s) and {} remote URL(s)",
        filter.blocked.len(),
        filter.allowed.len(),
        config.filters.len(),
        config.remote_filters.len()
    );
    let upstream = Arc::new(Upstream::new(
        config.upstream_host.clone(),
        config.upstream_port,
    ));
    let listener = TcpListener::bind(config.listen).await?;
    eprintln!(
        "listening on {}, upstream https://{}:{}",
        config.listen, config.upstream_host, config.upstream_port
    );
    loop {
        let (client, _) = listener.accept().await?;
        let filter = Arc::clone(&filter);
        let upstream = Arc::clone(&upstream);
        tokio::spawn(async move {
            if let Err(error) = handle_client(client, filter, upstream).await {
                eprintln!("connection error: {error}");
            }
        });
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn filter_from_lines(lines: &[&str]) -> Filter {
        let mut filter = Filter {
            blocked: HashSet::new(),
            allowed: HashSet::new(),
        };
        for line in lines {
            filter.add_line(line);
        }
        filter
    }

    #[test]
    fn matches_subdomains_and_exceptions() {
        let filter = filter_from_lines(&[
            "! comment",
            "||magsrv.com^",
            "||silkcams.com^$important",
            "||static.cloudflareinsights.com^",
            "@@||allowed.magsrv.com^",
            "||ignore.example^$badfilter",
            "||wildcard.*.example^",
        ]);
        assert!(filter.is_blocked("a.magsrv.com"));
        assert!(filter.is_blocked("s.magsrv.com"));
        assert!(filter.is_blocked("magsrv.com"));
        assert!(filter.is_blocked("live.silkcams.com"));
        assert!(filter.is_blocked("static.cloudflareinsights.com"));
        assert!(!filter.is_blocked("allowed.magsrv.com"));
        assert!(!filter.is_blocked("example.com"));
        assert!(!filter.is_blocked("ignore.example"));
        assert!(!filter.is_blocked("wildcard.foo.example"));
    }
}
