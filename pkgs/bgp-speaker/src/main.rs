use std::error::Error;
use std::fmt;
use std::io::{self, Read, Write};
use std::net::{IpAddr, Ipv4Addr, Ipv6Addr, SocketAddr, TcpStream};
use std::time::{Duration, Instant};

type Result<T> = std::result::Result<T, Box<dyn Error>>;
const HOLD_TIME: u16 = 9;

struct Config {
    peer: SocketAddr,
    local_as: u32,
    peer_as: u32,
    router_id: Ipv4Addr,
    next_hop_v6: Ipv6Addr,
    link_local_v6: Ipv6Addr,
    routes: Vec<IpAddr>,
}

impl Config {
    fn from_args() -> Result<Self> {
        let mut args = std::env::args().skip(1);
        let usage = "usage: bgp-speaker PEER:PORT LOCAL_AS PEER_AS ROUTER_ID NEXT_HOP_V6 LINK_LOCAL_V6 [HOST_IP ...]";
        let config = Self {
            peer: args.next().ok_or(usage)?.parse()?,
            local_as: args.next().ok_or(usage)?.parse()?,
            peer_as: args.next().ok_or(usage)?.parse()?,
            router_id: args.next().ok_or(usage)?.parse()?,
            next_hop_v6: args.next().ok_or(usage)?.parse()?,
            link_local_v6: args.next().ok_or(usage)?.parse()?,
            routes: args
                .map(|ip| ip.parse())
                .collect::<std::result::Result<_, _>>()?,
        };
        if !config.peer.is_ipv4()
            || config.router_id.is_unspecified()
            || config.router_id.is_multicast()
            || config.router_id.is_broadcast()
            || [config.local_as, config.peer_as]
                .iter()
                .any(|asn| [0, 23456, u32::MAX].contains(asn))
            || config.local_as == config.peer_as
            || config.next_hop_v6.is_unspecified()
            || config.next_hop_v6.is_multicast()
            || config.next_hop_v6.is_unicast_link_local()
            || !config.link_local_v6.is_unicast_link_local()
            || config
                .routes
                .iter()
                .any(|ip| ip.is_unspecified() || ip.is_multicast())
        {
            return Err("invalid eBGP configuration or next hop".into());
        }
        Ok(config)
    }
}

#[derive(Debug)]
struct ProtocolError {
    code: u8,
    subcode: u8,
    data: Vec<u8>,
    reason: &'static str,
}

impl fmt::Display for ProtocolError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(self.reason)
    }
}

impl Error for ProtocolError {}

fn protocol_error(code: u8, subcode: u8, data: &[u8], reason: &'static str) -> Box<dyn Error> {
    Box::new(ProtocolError {
        code,
        subcode,
        data: data.to_vec(),
        reason,
    })
}

fn send_message(stream: &mut TcpStream, kind: u8, body: &[u8]) -> io::Result<()> {
    assert!(body.len() <= 4096 - 19);
    let mut header = [0xff; 19];
    header[16..18].copy_from_slice(&((19 + body.len()) as u16).to_be_bytes());
    header[18] = kind;
    stream.write_all(&header)?;
    stream.write_all(body)
}

fn send_open(stream: &mut TcpStream, config: &Config) -> io::Result<()> {
    let mut body = [0; 30];
    body[0] = 4;
    // RFC 6793: AS_TRANS in the legacy field, actual ASN in capability 65.
    body[1..3].copy_from_slice(
        &u16::try_from(config.local_as)
            .unwrap_or(23456)
            .to_be_bytes(),
    );
    body[3..5].copy_from_slice(&HOLD_TIME.to_be_bytes());
    body[5..9].copy_from_slice(&config.router_id.octets());
    body[10..14].copy_from_slice(&[2, 0, 65, 4]);
    body[14..18].copy_from_slice(&config.local_as.to_be_bytes());
    let mut len = 18;
    for (afi, enabled) in [
        (1u8, config.routes.iter().any(IpAddr::is_ipv4)),
        (2u8, config.routes.iter().any(IpAddr::is_ipv6)),
    ] {
        if enabled {
            body[len..len + 6].copy_from_slice(&[1, 4, 0, afi, 0, 1]);
            len += 6;
        }
    }
    body[9] = (len - 10) as u8;
    body[11] = (len - 12) as u8;
    send_message(stream, 1, &body[..len])
}

fn take_tlv<'a>(bytes: &mut &'a [u8]) -> Result<(u8, &'a [u8])> {
    if bytes.len() < 2 || bytes.len() < 2 + usize::from(bytes[1]) {
        return Err(protocol_error(
            2,
            0,
            &[],
            "truncated OPEN parameter/capability",
        ));
    }
    let kind = bytes[0];
    let len = usize::from(bytes[1]);
    let value = &bytes[2..2 + len];
    *bytes = &bytes[2 + len..];
    Ok((kind, value))
}

fn accept_open(body: &[u8], config: &Config) -> Result<Duration> {
    if body.len() < 10 || body.len() != 10 + usize::from(body[9]) {
        return Err(protocol_error(2, 0, &[], "invalid OPEN length"));
    }
    if body[0] != 4 {
        return Err(protocol_error(2, 1, &[0, 4], "peer does not speak BGP-4"));
    }
    let peer_hold = u16::from_be_bytes([body[3], body[4]]);
    if peer_hold < 3 {
        // This private profile requires a finite hold timer, even if the peer offers zero.
        return Err(protocol_error(
            2,
            6,
            &[],
            "peer hold time must be at least 3 seconds",
        ));
    }
    let id = Ipv4Addr::new(body[5], body[6], body[7], body[8]);
    if id.is_unspecified() || id.is_multicast() || id.is_broadcast() || id == config.router_id {
        return Err(protocol_error(2, 3, &body[5..9], "invalid peer router ID"));
    }
    let mut asn = None;
    let mut ipv4 = false;
    let mut ipv6 = false;
    let mut params = &body[10..];
    while !params.is_empty() {
        let (kind, mut caps) = take_tlv(&mut params)?;
        if kind != 2 {
            return Err(protocol_error(
                2,
                4,
                &[],
                "unsupported OPEN optional parameter",
            ));
        }
        while !caps.is_empty() {
            let (code, value) = take_tlv(&mut caps)?;
            match code {
                65 if value.len() == 4 => {
                    let value = u32::from_be_bytes(value.try_into()?);
                    if asn.is_some_and(|previous| previous != value) {
                        return Err(protocol_error(2, 2, &[], "conflicting peer ASNs"));
                    }
                    asn = Some(value);
                }
                1 if value.len() == 4 => {
                    ipv4 |= value == [0, 1, 0, 1];
                    ipv6 |= value == [0, 2, 0, 1];
                }
                1 | 65 => return Err(protocol_error(2, 0, &[], "invalid capability length")),
                _ => {}
            }
        }
    }
    if asn != Some(config.peer_as)
        || u16::from_be_bytes([body[1], body[2]]) != u16::try_from(config.peer_as).unwrap_or(23456)
    {
        return Err(protocol_error(
            2,
            2,
            &[],
            "peer ASN mismatch or missing AS4 capability",
        ));
    }
    if (config.routes.iter().any(IpAddr::is_ipv4) && !ipv4)
        || (config.routes.iter().any(IpAddr::is_ipv6) && !ipv6)
    {
        return Err(protocol_error(
            6,
            0,
            &[],
            "peer did not negotiate all configured address families",
        ));
    }
    Ok(Duration::from_secs(u64::from(peer_hold.min(HOLD_TIME))))
}

fn send_update(stream: &mut TcpStream, ip: IpAddr, config: &Config) -> io::Result<()> {
    let mut body = [0; 74];
    body[4..13].copy_from_slice(&[0x40, 1, 1, 0, 0x40, 2, 6, 2, 1]);
    body[13..17].copy_from_slice(&config.local_as.to_be_bytes());
    let len = match ip {
        IpAddr::V4(ip) => {
            body[2..4].copy_from_slice(&20u16.to_be_bytes());
            body[17..20].copy_from_slice(&[0x40, 3, 4]);
            body[20..24].copy_from_slice(&config.router_id.octets());
            body[24] = 32;
            body[25..29].copy_from_slice(&ip.octets());
            29
        }
        IpAddr::V6(ip) => {
            // RFC 2545/4760: global + link-local next hop on the shared veth.
            body[2..4].copy_from_slice(&70u16.to_be_bytes());
            body[17..24].copy_from_slice(&[0x80, 14, 54, 0, 2, 1, 32]);
            body[24..40].copy_from_slice(&config.next_hop_v6.octets());
            body[40..56].copy_from_slice(&config.link_local_v6.octets());
            body[57] = 128;
            body[58..74].copy_from_slice(&ip.octets());
            74
        }
    };
    send_message(stream, 2, &body[..len])
}

fn take_message(buffer: &[u8]) -> Result<Option<(u8, &[u8])>> {
    if buffer.len() < 19 {
        return Ok(None);
    }
    if buffer[..16] != [0xff; 16] {
        return Err(protocol_error(1, 1, &[], "invalid BGP marker"));
    }
    let len = usize::from(u16::from_be_bytes([buffer[16], buffer[17]]));
    let minimum = match buffer[18] {
        1 => 29,
        2 => 23,
        3 => 21,
        4 => 19,
        _ => {
            return Err(protocol_error(
                1,
                3,
                &buffer[18..19],
                "unsupported BGP message type",
            ))
        }
    };
    if !(minimum..=4096).contains(&len) || (buffer[18] == 4 && len != 19) {
        return Err(protocol_error(
            1,
            2,
            &buffer[16..18],
            "invalid BGP message length",
        ));
    }
    if buffer.len() < len {
        return Ok(None);
    }
    Ok(Some((buffer[18], &buffer[19..len])))
}

#[derive(PartialEq)]
enum State {
    OpenSent,
    OpenConfirm,
    Established,
}

fn session(stream: &mut TcpStream, config: &Config) -> Result<()> {
    send_open(stream, config)?;
    let mut state = State::OpenSent;
    let mut hold = Duration::from_secs(u64::from(HOLD_TIME));
    let mut last_received = Instant::now();
    let mut next_keepalive = Instant::now() + hold / 3;
    let mut buffer = [0; 4096];
    let mut filled = 0;
    loop {
        let now = Instant::now();
        if now >= last_received + hold {
            return Err(protocol_error(4, 0, &[], "hold timer expired"));
        }
        if state != State::OpenSent && now >= next_keepalive {
            send_message(stream, 4, &[])?;
            next_keepalive = Instant::now() + hold / 3;
        }
        if let Some((kind, body)) = take_message(&buffer[..filled])? {
            if kind == 3 {
                return Err(format!(
                    "peer NOTIFICATION {}/{}: {:02x?}",
                    body[0],
                    body[1],
                    &body[2..]
                )
                .into());
            }
            match (&state, kind) {
                (State::OpenSent, 1) => {
                    hold = accept_open(body, config)?;
                    send_message(stream, 4, &[])?;
                    next_keepalive = Instant::now() + hold / 3;
                    state = State::OpenConfirm;
                }
                (State::OpenConfirm, 4) => {
                    for ip in &config.routes {
                        send_update(stream, *ip, config)?;
                    }
                    state = State::Established;
                    eprintln!(
                        "BGP established with {}; announced {} host routes",
                        config.peer,
                        config.routes.len()
                    );
                }
                (State::Established, 4) => {}
                (State::Established, 2) => {
                    // Import policy is unconditionally reject: do not parse or retain routes.
                    let withdrawn = usize::from(u16::from_be_bytes([body[0], body[1]]));
                    if body.len() < 4 + withdrawn {
                        return Err(protocol_error(3, 1, &[], "invalid withdrawn routes length"));
                    }
                    let attrs = usize::from(u16::from_be_bytes([
                        body[2 + withdrawn],
                        body[3 + withdrawn],
                    ]));
                    if body.len() < 4 + withdrawn + attrs {
                        return Err(protocol_error(3, 1, &[], "invalid path attributes length"));
                    }
                }
                _ => {
                    let subcode = match state {
                        State::OpenSent => 1,
                        State::OpenConfirm => 2,
                        State::Established => 3,
                    };
                    return Err(protocol_error(
                        5,
                        subcode,
                        &[],
                        "unexpected message in BGP state",
                    ));
                }
            }
            let consumed = 19 + body.len();
            buffer.copy_within(consumed..filled, 0);
            filled -= consumed;
            last_received = Instant::now();
            continue;
        }
        let mut timeout = (last_received + hold).saturating_duration_since(Instant::now());
        if state != State::OpenSent {
            timeout = timeout.min(next_keepalive.saturating_duration_since(Instant::now()));
        }
        stream.set_read_timeout(Some(timeout.max(Duration::from_millis(1))))?;
        match stream.read(&mut buffer[filled..]) {
            Ok(0) => {
                return Err(
                    io::Error::new(io::ErrorKind::UnexpectedEof, "peer closed BGP session").into(),
                )
            }
            Ok(len) => filled += len,
            Err(err)
                if [
                    io::ErrorKind::TimedOut,
                    io::ErrorKind::WouldBlock,
                    io::ErrorKind::Interrupted,
                ]
                .contains(&err.kind()) => {}
            Err(err) => return Err(err.into()),
        }
    }
}

fn run(config: &Config) -> Result<()> {
    let mut stream = TcpStream::connect_timeout(&config.peer, Duration::from_secs(3))?;
    if stream.local_addr()?.ip() != IpAddr::V4(config.router_id) {
        return Err("TCP source address does not match configured namespace IPv4 address".into());
    }
    stream.set_nodelay(true)?;
    stream.set_ttl(1)?;
    stream.set_write_timeout(Some(Duration::from_secs(1)))?;
    let result = session(&mut stream, config);
    if let Err(err) = &result {
        if let Some(err) = err.downcast_ref::<ProtocolError>() {
            let mut body = vec![err.code, err.subcode];
            body.extend_from_slice(&err.data);
            let _ = send_message(&mut stream, 3, &body);
        }
    }
    result
}

fn main() -> Result<()> {
    let config = Config::from_args()?;
    loop {
        if let Err(err) = run(&config) {
            eprintln!("bgp-speaker: {err}");
        }
        std::thread::sleep(Duration::from_secs(1));
    }
}
