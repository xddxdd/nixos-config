mod client;
mod ipv6;
mod upstream;

use std::collections::HashSet;
use std::error::Error;
use std::net::SocketAddr;
use std::path::PathBuf;
use std::sync::Arc;
use std::time::Duration;

use ipnet::Ipv6Net;
use tokio::net::{TcpListener, TcpStream};

pub(crate) type BoxError = Box<dyn Error + Send + Sync>;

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

async fn handle_client(
    mut client: TcpStream,
    filter: Arc<Filter>,
    upstream: Option<Arc<upstream::Upstream>>,
    ipv6: Option<Arc<ipv6::Ipv6State>>,
) -> Result<(), BoxError> {
    let Some(request) = client::read_request(&mut client, 64 * 1024).await? else {
        return Ok(());
    };
    let host = request.host()?;
    if filter.is_blocked(&host) {
        let method = if request.is_connect() { "CONNECT" } else { "HTTP" };
        eprintln!("blocked {} {}", method, host);
        client::write_empty_response(&mut client, "403 Forbidden").await?;
        return Ok(());
    }
    if let Some(ipv6) = &ipv6 {
        return ipv6::forward(&mut client, &request, ipv6).await;
    }
    let upstream = upstream.ok_or("upstream is not configured")?;
    upstream::forward(&mut client, &request, &upstream).await
}

struct Config {
    listen: SocketAddr,
    filters: Vec<PathBuf>,
    remote_filters: Vec<String>,
    upstream: Option<(String, u16)>,
    ipv6: Option<(Vec<Ipv6Net>, String)>,
}

fn parse_args() -> Result<Config, BoxError> {
    let mut listen = None;
    let mut filters = Vec::new();
    let mut remote_filters = Vec::new();
    let mut upstream = None;
    let mut ipv6_ranges: Vec<Ipv6Net> = Vec::new();
    let mut ipv6_interface = None;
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
            "--ipv6-range" => {
                let value = args.next().ok_or("missing value for --ipv6-range")?;
                ipv6_ranges.push(value.parse()?);
            }
            "--ipv6-interface" => {
                ipv6_interface = Some(args.next().ok_or("missing value for --ipv6-interface")?)
            }
            "--help" | "-h" => {
                println!("Usage: adblock-proxy --listen <addr> (--upstream <host:port> | --ipv6-range <cidr>... --ipv6-interface <iface>) [--filter <file>]... [--remote-filter <https-url>]...");
                std::process::exit(0);
            }
            other => return Err(format!("unknown argument: {other}").into()),
        }
    }
    if filters.is_empty() && remote_filters.is_empty() {
        return Err("at least one --filter or --remote-filter is required".into());
    }
    let listen = listen.ok_or("--listen is required")?.parse()?;
    let ipv6 = match (ipv6_ranges.is_empty(), ipv6_interface) {
        (false, Some(interface)) => Some((ipv6_ranges, interface)),
        (false, None) => return Err("--ipv6-interface is required with --ipv6-range".into()),
        (true, Some(_)) => return Err("--ipv6-range is required with --ipv6-interface".into()),
        (true, None) => None,
    };
    let upstream = if ipv6.is_some() {
        None
    } else {
        let upstream = upstream.ok_or("--upstream is required unless --ipv6-range is set")?;
        let upstream = upstream
            .strip_prefix("https://")
            .or_else(|| upstream.strip_prefix("http://"))
            .unwrap_or(&upstream)
            .to_string();
        if !upstream.contains(':') {
            return Err("--upstream must include host:port".into());
        }
        let (host, port) = client::split_host_port(&upstream, 443)?;
        Some((host, port))
    };
    Ok(Config {
        listen,
        filters,
        remote_filters,
        upstream,
        ipv6,
    })
}

#[tokio::main]
async fn main() -> Result<(), BoxError> {
    let config = parse_args()?;
    let mut loaded_filter = Filter::load(&config.filters)?;
    for remote_filter in &config.remote_filters {
        let mut loaded = None;
        for attempt in 0..3 {
            match upstream::fetch_text(remote_filter).await {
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
    let upstream = config.upstream.map(|(host, port)| {
        eprintln!("upstream https://{}:{}", host, port);
        Arc::new(upstream::Upstream::new(host, port))
    });
    let ipv6 = if let Some((ranges, interface)) = config.ipv6 {
        Some(Arc::new(ipv6::Ipv6State::new(ranges, interface).await?))
    } else {
        None
    };
    let listener = TcpListener::bind(config.listen).await?;
    eprintln!("listening on {}", config.listen);
    loop {
        let (client, _) = listener.accept().await?;
        let filter = Arc::clone(&filter);
        let upstream = upstream.clone();
        let ipv6 = ipv6.clone();
        tokio::spawn(async move {
            if let Err(error) = handle_client(client, filter, upstream, ipv6).await {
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
