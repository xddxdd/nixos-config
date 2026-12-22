use std::collections::hash_map::DefaultHasher;
use std::hash::{Hash, Hasher};
use std::net::{Ipv6Addr, SocketAddr, SocketAddrV6};
use std::time::Duration;

use futures_util::TryStreamExt;
use ipnet::Ipv6Net;
use netlink_packet_route::route::{
    RouteAttribute, RouteMessage, RouteScope, RouteType,
};
use rtnetlink::{Handle, RouteMessageBuilder};
use tokio::io::AsyncWriteExt;
use tokio::net::{TcpSocket, TcpStream};

use std::os::fd::AsRawFd;

use crate::client::{self, ClientRequest};
use crate::BoxError;

const RT_TABLE_LOCAL: u8 = 255;

pub(crate) struct Ipv6State {
    ranges: Vec<Ipv6Net>,
    interface: String,
    ifindex: u32,
    lo_ifindex: u32,
    handle: Handle,
}

impl Ipv6State {
    pub(crate) async fn new(ranges: Vec<Ipv6Net>, interface: String) -> Result<Self, BoxError> {
        let ifindex = interface_index(&interface)?;
        let lo_ifindex = interface_index("lo")?;
        let (connection, handle, _) = rtnetlink::new_connection()?;
        tokio::spawn(connection);
        let state = Ipv6State {
            ranges,
            interface,
            ifindex,
            lo_ifindex,
            handle,
        };
        for range in &state.ranges {
            state.add_local_route(*range).await?;
        }
        let list = state
            .ranges
            .iter()
            .map(|range| range.to_string())
            .collect::<Vec<_>>()
            .join(", ");
        eprintln!("ipv6 local ranges {} via {}", list, state.interface);
        Ok(state)
    }

    async fn lookup_route(&self, addr: Ipv6Addr) -> Result<Option<RouteMessage>, BoxError> {
        let request = RouteMessageBuilder::<Ipv6Addr>::new()
            .destination_prefix(addr, 128)
            .build();
        let mut routes = self.handle.route().get(request).execute();
        Ok(routes.try_next().await?)
    }

    async fn add_local_route(&self, range: Ipv6Net) -> Result<(), BoxError> {
        let Some(route) = self.lookup_route(range.network()).await? else {
            return Err(format!("IPv6 range {} is not routed", range).into());
        };
        let mut oif = None;
        let mut gateway = false;
        for attr in &route.attributes {
            match attr {
                RouteAttribute::Oif(index) => oif = Some(*index),
                RouteAttribute::Gateway(_)
                | RouteAttribute::Via(_)
                | RouteAttribute::MultiPath(_) => gateway = true,
                _ => {}
            }
        }
        let usable = if route.header.kind == RouteType::Local && !gateway {
            oif.is_none() || oif == Some(self.lo_ifindex)
        } else {
            route.header.kind == RouteType::Unicast
                && !gateway
                && oif == Some(self.ifindex)
        };
        if !usable {
            return Err(format!("IPv6 range {} is routed elsewhere", range).into());
        }

        let mut route = RouteMessageBuilder::<Ipv6Addr>::new()
            .destination_prefix(range.network(), range.prefix_len())
            .output_interface(self.lo_ifindex)
            .build();
        route.header.table = RT_TABLE_LOCAL;
        route.header.kind = RouteType::Local;
        route.header.scope = RouteScope::Host;
        self.handle.route().add(route).replace().execute().await?;
        eprintln!("ipv6 local route {}", range);
        Ok(())
    }

    fn select_address(&self, username: &str) -> Ipv6Addr {
        select_ipv6_address(&self.ranges, username, 0)
    }
}

fn interface_index(name: &str) -> Result<u32, BoxError> {
    let name = std::ffi::CString::new(name)?;
    let index = unsafe { libc::if_nametoindex(name.as_ptr()) };
    if index == 0 {
        return Err(std::io::Error::last_os_error().into());
    }
    Ok(index)
}

async fn resolve_ipv6(host: &str, port: u16) -> Result<SocketAddrV6, BoxError> {
    if let Ok(address) = host.parse::<Ipv6Addr>() {
        return Ok(SocketAddrV6::new(address, port, 0, 0));
    }
    let mut addresses = tokio::net::lookup_host((host, port)).await?;
    while let Some(address) = addresses.next() {
        if let SocketAddr::V6(address) = address {
            return Ok(address);
        }
    }
    Err(format!("no IPv6 address for {host}").into())
}

async fn connect_ipv6(source: Ipv6Addr, destination: SocketAddrV6) -> Result<TcpStream, BoxError> {
    let socket = TcpSocket::new_v6()?;
    let enable: libc::c_int = 1;
    let result = unsafe {
        libc::setsockopt(
            socket.as_raw_fd(),
            libc::IPPROTO_IPV6,
            libc::IPV6_FREEBIND,
            &enable as *const _ as *const libc::c_void,
            std::mem::size_of_val(&enable) as libc::socklen_t,
        )
    };
    if result != 0 {
        return Err(std::io::Error::last_os_error().into());
    }
    socket.bind(SocketAddr::V6(SocketAddrV6::new(source, 0, 0, 0)))?;
    let stream = tokio::time::timeout(
        Duration::from_secs(30),
        socket.connect(SocketAddr::V6(destination)),
    )
    .await??;
    stream.set_nodelay(true).ok();
    Ok(stream)
}

pub(crate) async fn forward(
    client: &mut TcpStream,
    request: &ClientRequest,
    state: &Ipv6State,
) -> Result<(), BoxError> {
    let Some(username) = client::proxy_username(&request.headers) else {
        client::write_auth_required(client).await?;
        return Ok(());
    };
    let source = state.select_address(&username);

    if request.is_connect() {
        let (host, port) = client::split_host_port(&request.target, 443)?;
        let destination = match resolve_ipv6(&host, port).await {
            Ok(address) => address,
            Err(error) => {
                eprintln!("ipv6 resolve failed for {}: {}", host, error);
                client::write_empty_response(client, "502 Bad Gateway").await?;
                return Ok(());
            }
        };
        let mut upstream_stream = match connect_ipv6(source, destination).await {
            Ok(stream) => stream,
            Err(error) => {
                eprintln!("ipv6 connect failed for {}: {}", host, error);
                client::write_empty_response(client, "502 Bad Gateway").await?;
                return Ok(());
            }
        };
        client
            .write_all(b"HTTP/1.1 200 Connection established\r\n\r\n")
            .await?;
        if !request.leftover.is_empty() {
            upstream_stream.write_all(&request.leftover).await?;
        }
        tokio::io::copy_bidirectional(client, &mut upstream_stream).await?;
        return Ok(());
    }

    let (destination_host, destination_port, path) = if request.target.contains("://") {
        let (host, port, path) = client::absolute_url_parts(&request.target)
            .ok_or("invalid absolute URL")?;
        (host, port, path)
    } else {
        let host_header = client::header_value(&request.headers, "host")
            .ok_or("missing Host header")?;
        let (host, port) = client::split_host_port(host_header, 80)?;
        (host, port, request.target.clone())
    };
    let destination = match resolve_ipv6(&destination_host, destination_port).await {
        Ok(address) => address,
        Err(error) => {
            eprintln!("ipv6 resolve failed for {}: {}", destination_host, error);
            client::write_empty_response(client, "502 Bad Gateway").await?;
            return Ok(());
        }
    };
    let mut upstream_stream = match connect_ipv6(source, destination).await {
        Ok(stream) => stream,
        Err(error) => {
            eprintln!("ipv6 connect failed for {}: {}", destination_host, error);
            client::write_empty_response(client, "502 Bad Gateway").await?;
            return Ok(());
        }
    };
    let mut request_bytes = format!("{} {} {}\r\n", request.method, path, request.version);
    for (name, value) in &request.headers {
        if name.eq_ignore_ascii_case("proxy-authorization")
            || name.eq_ignore_ascii_case("proxy-connection")
            || name.eq_ignore_ascii_case("connection")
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

fn hash64(username: &str, attempt: u64, domain: &[u8]) -> u64 {
    let mut hasher = DefaultHasher::new();
    username.hash(&mut hasher);
    attempt.hash(&mut hasher);
    domain.hash(&mut hasher);
    hasher.finish()
}

fn select_ipv6_address(ranges: &[Ipv6Net], username: &str, attempt: u64) -> Ipv6Addr {
    let index = hash64(username, attempt, b"range") as usize % ranges.len();
    let range = ranges[index];
    let host_bits = 128 - range.prefix_len() as u32;
    let host_mask = if host_bits == 0 {
        0
    } else {
        (1u128 << host_bits) - 1
    };
    let hash = ((hash64(username, attempt, b"high") as u128) << 64)
        | hash64(username, attempt, b"low") as u128;
    let mut offset = hash & host_mask;
    if host_mask != 0 && offset == 0 {
        offset = 1;
    }
    Ipv6Addr::from(u128::from(range.network()) | offset)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ipv6_range_selects_stable_addresses_in_prefix() {
        let ranges: Vec<Ipv6Net> = vec!["2001:470:8c19::/48".parse().unwrap()];
        let first = select_ipv6_address(&ranges, "user-a", 0);
        let second = select_ipv6_address(&ranges, "user-a", 0);
        let other = select_ipv6_address(&ranges, "user-b", 0);
        assert_eq!(first, second);
        assert_ne!(first, other);
        assert_eq!(&first.segments()[..3], &[0x2001, 0x0470, 0x8c19]);

        let ranges64: Vec<Ipv6Net> = vec!["2607:8700:5501:574f::/64".parse().unwrap()];
        let address = select_ipv6_address(&ranges64, "user-a", 0);
        assert_eq!(&address.segments()[..4], &[0x2607, 0x8700, 0x5501, 0x574f]);
    }
}
