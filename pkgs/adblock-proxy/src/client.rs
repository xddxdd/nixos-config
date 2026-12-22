
use base64::Engine as _;
use tokio::io::{AsyncRead, AsyncReadExt, AsyncWrite, AsyncWriteExt};

use crate::BoxError;

pub(crate) struct HttpHead {
    pub(crate) raw: Vec<u8>,
    pub(crate) leftover: Vec<u8>,
}

pub(crate) struct ClientRequest {
    pub(crate) method: String,
    pub(crate) target: String,
    pub(crate) version: String,
    pub(crate) headers: Vec<(String, String)>,
    pub(crate) leftover: Vec<u8>,
}

impl ClientRequest {
    pub(crate) fn is_connect(&self) -> bool {
        self.method.eq_ignore_ascii_case("CONNECT")
    }

    pub(crate) fn host(&self) -> Result<String, BoxError> {
        if self.is_connect() {
            return Ok(split_host_port(&self.target, 443)?.0);
        }
        if self.target.contains("://") {
            return host_from_absolute_url(&self.target).ok_or_else(|| "invalid absolute URL".into());
        }
        let host_header = header_value(&self.headers, "host").ok_or("missing Host header")?;
        Ok(split_host_port(host_header, 80)?.0)
    }
}

pub(crate) fn find_head_end(bytes: &[u8]) -> Option<(usize, usize)> {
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

pub(crate) async fn read_head<S>(stream: &mut S, max_bytes: usize) -> Result<Option<HttpHead>, BoxError>
where
    S: AsyncRead + Unpin,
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

pub(crate) async fn read_request<S>(
    stream: &mut S,
    max_bytes: usize,
) -> Result<Option<ClientRequest>, BoxError>
where
    S: AsyncRead + Unpin,
{
    let head = match read_head(stream, max_bytes).await? {
        Some(head) => head,
        None => return Ok(None),
    };
    let (request_line, headers) = parse_head(&head.raw)?;
    let mut parts = request_line.split_whitespace();
    let method = parts.next().ok_or("missing method")?.to_string();
    let target = parts.next().ok_or("missing target")?.to_string();
    let version = parts.next().unwrap_or("HTTP/1.1").to_string();
    Ok(Some(ClientRequest {
        method,
        target,
        version,
        headers,
        leftover: head.leftover,
    }))
}

pub(crate) fn header_value<'a>(headers: &'a [(String, String)], name: &str) -> Option<&'a str> {
    headers
        .iter()
        .find(|(key, _)| key.eq_ignore_ascii_case(name))
        .map(|(_, value)| value.as_str())
}

pub(crate) fn proxy_username(headers: &[(String, String)]) -> Option<String> {
    let auth = header_value(headers, "proxy-authorization")?;
    let mut parts = auth.splitn(2, ' ');
    let scheme = parts.next()?;
    if !scheme.eq_ignore_ascii_case("basic") {
        return None;
    }
    let decoded = base64::engine::general_purpose::STANDARD
        .decode(parts.next()?.trim())
        .ok()?;
    let text = String::from_utf8(decoded).ok()?;
    let (username, _) = text.split_once(':')?;
    if username.is_empty() {
        None
    } else {
        Some(username.to_string())
    }
}

pub(crate) fn split_host_port(target: &str, default_port: u16) -> Result<(String, u16), BoxError> {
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

pub(crate) fn host_from_absolute_url(url: &str) -> Option<String> {
    let after_scheme = url.split_once("://")?.1;
    let authority = after_scheme
        .split(['/', '?', '#'])
        .next()
        .unwrap_or(after_scheme);
    let authority = authority
        .rsplit_once('@')
        .map(|(_, host)| host)
        .unwrap_or(authority);
    split_host_port(authority, 80).ok().map(|(host, _)| host)
}

pub(crate) fn absolute_url_parts(url: &str) -> Option<(String, u16, String)> {
    let (scheme, rest) = url.split_once("://")?;
    let (authority, path) = match rest.find('/') {
        Some(index) => (&rest[..index], &rest[index..]),
        None => (rest, "/"),
    };
    let authority = authority
        .rsplit_once('@')
        .map(|(_, host)| host)
        .unwrap_or(authority);
    let default_port = if scheme.eq_ignore_ascii_case("https") { 443 } else { 80 };
    let (host, port) = split_host_port(authority, default_port).ok()?;
    Some((host, port, path.to_string()))
}

pub(crate) fn parse_status_code(raw: &[u8]) -> Option<u16> {
    let text = String::from_utf8_lossy(raw);
    let line = text.lines().next()?;
    line.split_whitespace().nth(1)?.parse().ok()
}

pub(crate) async fn write_empty_response<S>(stream: &mut S, status: &str) -> Result<(), BoxError>
where
    S: AsyncWrite + Unpin,
{
    let response = format!(
        "HTTP/1.1 {status}\r\nConnection: close\r\nContent-Length: 0\r\n\r\n"
    );
    stream.write_all(response.as_bytes()).await?;
    Ok(())
}

pub(crate) async fn write_auth_required<S>(stream: &mut S) -> Result<(), BoxError>
where
    S: AsyncWrite + Unpin,
{
    stream
        .write_all(
            b"HTTP/1.1 407 Proxy Authentication Required\r\nProxy-Authenticate: Basic realm=\"adblock-proxy\"\r\nConnection: close\r\nContent-Length: 0\r\n\r\n",
        )
        .await?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn decodes_basic_username() {
        let headers = vec![(
            "Proxy-Authorization".to_string(),
            "Basic dXNlcjpwYXNz".to_string(),
        )];
        assert_eq!(proxy_username(&headers).as_deref(), Some("user"));
    }
}
