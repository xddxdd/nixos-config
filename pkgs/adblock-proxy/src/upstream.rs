use std::sync::Arc;
use std::time::Duration;

use rustls::pki_types::ServerName;
use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::net::TcpStream;
use tokio_rustls::client::TlsStream;
use tokio_rustls::TlsConnector;

use crate::client::{self, ClientRequest};
use crate::BoxError;

pub(crate) struct Upstream {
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
    pub(crate) fn new(host: String, port: u16) -> Self {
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

pub(crate) async fn fetch_text(url: &str) -> Result<String, BoxError> {
    let rest = url
        .strip_prefix("https://")
        .ok_or("remote filter URL must use https")?;
    let (authority, path) = match rest.split_once('/') {
        Some((authority, path)) => (authority, format!("/{path}")),
        None => (rest, "/".to_string()),
    };
    let (host, port) = client::split_host_port(authority, 443)?;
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
    let (head_end, delimiter_len) =
        client::find_head_end(&response).ok_or("invalid HTTP response")?;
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

pub(crate) async fn forward(
    client: &mut TcpStream,
    request: &ClientRequest,
    upstream: &Upstream,
) -> Result<(), BoxError> {
    if request.is_connect() {
        let mut upstream_stream = match upstream.connect().await {
            Ok(stream) => stream,
            Err(error) => {
                eprintln!("upstream connect failed: {}", error);
                client::write_empty_response(client, "502 Bad Gateway").await?;
                return Ok(());
            }
        };

        let proxy_auth = client::header_value(&request.headers, "proxy-authorization");
        let mut request_bytes = format!(
            "CONNECT {} HTTP/1.1\r\nHost: {}\r\n",
            request.target, request.target
        );
        if let Some(auth) = proxy_auth {
            request_bytes.push_str(&format!("Proxy-Authorization: {auth}\r\n"));
        }
        request_bytes.push_str("\r\n");
        upstream_stream.write_all(request_bytes.as_bytes()).await?;
        upstream_stream.flush().await?;

        let upstream_head = match client::read_head(&mut upstream_stream, 64 * 1024).await? {
            Some(head) => head,
            None => {
                client::write_empty_response(client, "502 Bad Gateway").await?;
                return Ok(());
            }
        };
        let status = client::parse_status_code(&upstream_head.raw).unwrap_or(502);
        if status != 200 {
            client.write_all(&upstream_head.raw).await?;
            if !upstream_head.leftover.is_empty() {
                client.write_all(&upstream_head.leftover).await?;
            }
            let _ = tokio::io::copy(&mut upstream_stream, &mut *client).await;
            return Ok(());
        }
        client
            .write_all(b"HTTP/1.1 200 Connection established\r\n\r\n")
            .await?;
        if !upstream_head.leftover.is_empty() {
            client.write_all(&upstream_head.leftover).await?;
        }
        if !request.leftover.is_empty() {
            upstream_stream.write_all(&request.leftover).await?;
        }
        tokio::io::copy_bidirectional(&mut *client, &mut upstream_stream).await?;
        return Ok(());
    }

    let mut upstream_stream = match upstream.connect().await {
        Ok(stream) => stream,
        Err(error) => {
            eprintln!("upstream connect failed: {}", error);
            client::write_empty_response(client, "502 Bad Gateway").await?;
            return Ok(());
        }
    };

    let absolute_target = if request.target.contains("://") {
        request.target.clone()
    } else {
        let host_header =
            client::header_value(&request.headers, "host").ok_or("missing Host header")?;
        format!("http://{host_header}{}", request.target)
    };
    let mut request_bytes = format!(
        "{} {} {}\r\n",
        request.method, absolute_target, request.version
    );
    for (name, value) in &request.headers {
        if name.eq_ignore_ascii_case("connection")
            || name.eq_ignore_ascii_case("proxy-connection")
        {
            continue;
        }
        request_bytes.push_str(&format!("{name}: {value}\r\n"));
    }
    request_bytes.push_str("Connection: close\r\n\r\n");
    upstream_stream.write_all(request_bytes.as_bytes()).await?;
    if !request.leftover.is_empty() {
        upstream_stream.write_all(&request.leftover).await?;
    }
    upstream_stream.flush().await?;
    tokio::io::copy_bidirectional(client, &mut upstream_stream).await?;
    Ok(())
}
