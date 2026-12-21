{ pkgs, lib, ... }:
let
  formatName =
    name: reverse: if reverse then "REV(${builtins.toJSON name})" else (builtins.toJSON name);

  record =
    recordType: args: params:
    let
      configString = builtins.concatStringsSep ", " (
        [ (formatName args.name args.reverse) ]
        ++ (builtins.map builtins.toJSON params)
        ++ (lib.optionals (args ? meta) (builtins.map builtins.toJSON [ args.meta ]))
        ++ (lib.optional (args.ttl != null) "TTL(${builtins.toJSON (builtins.toString args.ttl)})")
        ++ (lib.optional (args.cloudflare != null && args.cloudflare) "CF_PROXY_ON")
        ++ (lib.optional (args.cloudflare != null && !args.cloudflare) "CF_PROXY_OFF")
      );
    in
    [ "${recordType}(${configString})" ];
in
{
  recordHandlers = rec {
    A = args: record "A" args [ args.address ];
    AAAA = args: record "AAAA" args [ args.address ];
    ALIAS = args: record "ALIAS" args [ args.target ];
    AUTO = args: if lib.hasInfix ":" args.address then AAAA args else A args;
    BUNNY_DNS_SCRIPT =
      args:
      record "BUNNY_DNS_SCRIPT" args [
        args.code
      ];
    CAA =
      args:
      record "CAA" args [
        args.tag
        args.value
      ];
    CNAME = args: record "CNAME" args [ args.target ];
    DS =
      args:
      record "DS" args [
        args.keytag
        args.algorithm
        args.digesttype
        args.digest
      ];
    HTTPS =
      args:
      record "HTTPS" args [
        args.priority
        args.target
        args.modifiers
      ];
    IGNORE = args: record "IGNORE" args [ args.type ];
    MX =
      args:
      record "MX" args [
        args.priority
        args.target
      ];
    NAMESERVER = args: record "NAMESERVER" args [ ];
    NAPTR =
      args:
      record "NAPTR" args [
        args.order
        args.preference
        args.terminalFlag
        args.service
        # Workaround DNSControl bug: NAPTR regexp is emitted unescaped, so pre-double the backslash
        (lib.replaceStrings [ "\\" ] [ "\\\\" ] args.regexp)
        args.target
      ];
    NS = args: record "NS" args [ args.target ];
    OPENPGPKEY = args: record "OPENPGPKEY" args [ args.publicKey ];
    PTR = args: record "PTR" args [ args.target ];
    SOA =
      args:
      record "SOA" args [
        args.nameserver
        args.email
        args.refresh
        args.retry
        args.expire
        args.minimum
      ];
    SRV =
      args:
      record "SRV" args [
        args.priority
        args.weight
        args.port
        args.target
      ];
    SSHFP =
      args:
      record "SSHFP" args [
        args.algorithm
        args.type
        args.value
      ];
    SVCB =
      args:
      record "SVCB" args [
        args.priority
        args.target
        args.modifiers
      ];
    TLSA =
      args:
      record "TLSA" args [
        args.usage
        args.selector
        args.type
        args.certificate
      ];
    TXT = args: record "TXT" args [ args.contents ];

    SSHFP_RSA_SHA1 =
      { pubkey, ... }@args:
      SSHFP (
        args
        // {
          algorithm = 1;
          type = 1;
          value = builtins.readFile (
            pkgs.runCommandLocal "sshfp-rsa-sha1.txt" { } ''
              echo ${builtins.toJSON pubkey} | cut -d' ' -f2 | base64 --decode | sha1sum | cut -d' ' -f1 | tr -d '\n' > $out
            ''
          );
        }
      );
    SSHFP_RSA_SHA256 =
      { pubkey, ... }@args:
      SSHFP (
        args
        // {
          algorithm = 1;
          type = 2;
          value = builtins.readFile (
            pkgs.runCommandLocal "sshfp-rsa-sha256.txt" { } ''
              echo ${builtins.toJSON pubkey} | cut -d' ' -f2 | base64 --decode | sha256sum | cut -d' ' -f1 | tr -d '\n' > $out
            ''
          );
        }
      );
    SSHFP_ED25519_SHA1 =
      { pubkey, ... }@args:
      SSHFP (
        args
        // {
          algorithm = 4;
          type = 1;
          value = builtins.readFile (
            pkgs.runCommandLocal "sshfp-ed25519-sha1.txt" { } ''
              echo ${builtins.toJSON pubkey} | cut -d' ' -f2 | base64 --decode | sha1sum | cut -d' ' -f1 | tr -d '\n' > $out
            ''
          );
        }
      );
    SSHFP_ED25519_SHA256 =
      { pubkey, ... }@args:
      SSHFP (
        args
        // {
          algorithm = 4;
          type = 2;
          value = builtins.readFile (
            pkgs.runCommandLocal "sshfp-ed25519-sha256.txt" { } ''
              echo ${builtins.toJSON pubkey} | cut -d' ' -f2 | base64 --decode | sha256sum | cut -d' ' -f1 | tr -d '\n' > $out
            ''
          );
        }
      );
  };
}
