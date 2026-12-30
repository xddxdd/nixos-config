{ config, lib, ... }:
let
  inherit (config.common.nameservers) PublicNSRecords;

  externalServices = [
    {
      recordType = "CNAME";
      name = "gcore";
      target = "cl-47f440a2.gcdn.co.";
    }
    {
      recordType = "CNAME";
      name = "github-pages";
      target = "lantian1998.github.io.";
    }
    {
      recordType = "CNAME";
      name = "netlify";
      target = "lantian.netlify.com.";
    }
    {
      recordType = "A";
      name = "oracle-lb";
      address = "131.186.33.1";
    }
    {
      recordType = "AAAA";
      name = "oracle-lb";
      address = "2603:c021:8000:aaaa:ec00:e71d:1fd4:3d48";
    }
    {
      recordType = "A";
      name = "oracle-nlb";
      address = "140.238.39.120";
    }
    {
      recordType = "AAAA";
      name = "oracle-nlb";
      address = "2603:c021:8000:aaaa:c15d:d2e2:da2d:af58";
    }
    {
      recordType = "CNAME";
      name = "render";
      target = "lantian1998.onrender.com.";
    }
    {
      recordType = "CNAME";
      name = "vercel";
      target = "cname.vercel-dns.com.";
    }
    {
      recordType = "TXT";
      name = "@";
      contents = "google-site-verification=eySrj7tImhjLmyEzhvz6-esuzD2jdnQ8anx4qfIwApw";
    }
    {
      recordType = "CNAME";
      name = "edgeone";
      target = "edgeone.lantian.pub.eo.dnse4.com.";
    }
    {
      recordType = "TXT";
      name = "edgeonereclaim";
      contents = "reclaim-eo4oqvr506l0vfbfml5ndq7hk38weoxq";
    }
  ];

  internalServices = [
    {
      recordType = "CNAME";
      name = "api";
      target = "colocrossing.ltnet.lantian.pub.";
      ttl = "1h";
    }
    {
      recordType = "CNAME";
      name = "cache";
      target = "colocrossing";
      ttl = "1h";
    }
    {
      recordType = "CNAME";
      name = "comments";
      target = "colocrossing";
      ttl = "1h";
    }
    {
      recordType = "CNAME";
      name = "element";
      target = config.common.records.GeoDNSTarget;
    }
    {
      recordType = "CNAME";
      name = "flapalerted";
      target = "colocrossing";
      ttl = "1h";
    }
    {
      recordType = "CNAME";
      name = "gemini";
      target = config.common.records.GeoDNSTarget;
      ttl = "1h";
    }
    {
      recordType = "CNAME";
      name = "git";
      target = "colocrossing";
      ttl = "1h";
    }
    {
      recordType = "CNAME";
      name = "gopher";
      target = config.common.records.GeoDNSTarget;
      ttl = "1h";
    }
    {
      recordType = "CNAME";
      name = "hydra";
      target = "bwg-lax";
      ttl = "1h";
    }
    {
      recordType = "CNAME";
      name = "id";
      target = "colocrossing.ltnet.lantian.pub.";
      ttl = "1h";
    }
    {
      recordType = "CNAME";
      name = "lab";
      target = "terrahost";
      ttl = "1h";
    }
    {
      recordType = "CNAME";
      name = "lg";
      target = "colocrossing";
    }
    {
      recordType = "CNAME";
      name = "login";
      target = "colocrossing.ltnet.lantian.pub.";
      ttl = "1h";
    }
    {
      recordType = "AAAA";
      name = "manosaba";
      address = "2001:470:8c19::14";
    }
    {
      recordType = "fakeALIAS";
      name = "matrix";
      target = "colocrossing";
      ttl = "1h";
    }
    {
      recordType = "CNAME";
      name = "matrix-livekit";
      target = "colocrossing";
      ttl = "1h";
    }
    {
      recordType = "SRV";
      name = "_matrix._tcp";
      priority = 10;
      weight = 0;
      port = 8448;
      target = "matrix";
    }
    {
      recordType = "CNAME";
      name = "oidc-tester";
      target = "colocrossing.ltnet.lantian.pub.";
      ttl = "1h";
    }
    {
      recordType = "CNAME";
      name = "openpgpkey";
      target = config.common.records.GeoDNSTarget;
      ttl = "1h";
    }
    {
      # RFC 7929 DANE lookup name. Bunny DNS has no OPENPGPKEY record type, so the
      # records themselves are hosted by deSEC under lantian.eu.org
      recordType = "CNAME";
      name = "${config.common.records.openPGPKeyLabel "lantian@lantian.pub"}._openpgpkey";
      target = "${config.common.records.openPGPKeyLabel "lantian@lantian.pub"}.pgp.lantian.eu.org.";
      ttl = "1h";
    }
    {
      recordType = "CNAME";
      name = "posts";
      target = "colocrossing";
      ttl = "1h";
    }
    {
      recordType = "CNAME";
      name = "sip";
      target = "v-ps-sea";
      ttl = "1h";
    }
    {
      recordType = "CNAME";
      name = "tools";
      target = config.common.records.GeoDNSTarget;
      ttl = "1h";
    }
    {
      recordType = "CNAME";
      name = "whois";
      target = config.common.records.GeoDNSTarget;
      ttl = "1h";
    }

    (PublicNSRecords "asn")
    # # GCore doesn't support DS records
    # {
    #   recordType = "DS";
    #   name = "asn";
    #   keytag = 48539;
    #   algorithm = 13;
    #   digesttype = 2;
    #   digest = "7D653B29D41EDF8A607B3119AF7FF3F0C1AE6EBFD19AA6FA1CCF1590E74DE1B6";
    #   ttl = "1h";
    # }
    # {
    #   recordType = "DS";
    #   name = "asn";
    #   keytag = 48539;
    #   algorithm = 13;
    #   digesttype = 4;
    #   digest = "0F8035F6A9BF09C806FE665445524632ADFA53E23BFB225E2128963ADAAD5B18294831A345A0AE06FA42E9217DEA0E2A";
    #   ttl = "1h";
    # }

    # Active Directory
    (PublicNSRecords "ad")
  ];

  axisnowCDK = [
    {
      recordType = "CNAME";
      name = "_h3g5gj5r7kvndrx6._acme-challenge.axisnow";
      target = "axisnow.lantian.pub.ebe4138d1e.dcv.awsdns.io.";
    }
    {
      recordType = "CNAME";
      name = "3amcloud.axisnow";
      target = "f1bf99a1.alidns-2.com.";
    }
    {
      recordType = "CNAME";
      name = "anti-ddos.axisnow";
      target = "a166f2a0.alidns-2.com.";
    }
    {
      recordType = "CNAME";
      name = "axisnow.axisnow";
      target = "8a2a43f9.alidns-1.com.";
    }
    {
      recordType = "CNAME";
      name = "cloudbays.axisnow";
      target = "57ee4c21.alidns-2.com.";
    }
    {
      recordType = "CNAME";
      name = "cloudleadinno.axisnow";
      target = "d05d79d8.alidns-2.com.";
    }
    {
      recordType = "CNAME";
      name = "deepedge.axisnow";
      target = "deepedge-free.alidns-2.com.";
    }
    {
      recordType = "CNAME";
      name = "dreamcloud.axisnow";
      target = "f4ecf8bf.alidns-3.com.";
    }
    {
      recordType = "CNAME";
      name = "moack.axisnow";
      target = "5b0bb56c.alidns-3.com.";
    }
    {
      recordType = "CNAME";
      name = "starvm.axisnow";
      target = "5541177a.alidns-2.com.";
    }
    {
      recordType = "CNAME";
      name = "xnet.axisnow";
      target = "xnet-free.alidns-2.com.";
    }
  ];

  ATProto = [
    {
      recordType = "CNAME";
      name = "*.at";
      target = "colocrossing";
      ttl = "1h";
    }
    {
      recordType = "CNAME";
      name = "at";
      target = "colocrossing";
      ttl = "1h";
    }
    {
      recordType = "TXT";
      name = "_atproto";
      contents = "did=did:plc:bojfoltwtzihrpbrkpkj3ijm";
    }
  ];
in
{
  domains = [
    rec {
      domain = "lantian.pub";
      registrar = "porkbun";
      providers = [ "bunny" ];
      dnssec = true;
      records = lib.flatten [
        (config.common.records.GeoScriptedServers "@")
        {
          recordType = "HTTPS";
          name = "@";
          priority = 1;
          target = ".";
          modifiers = "alpn=h3,h2";
        }
        {
          recordType = "CNAME";
          name = "www";
          target = "@";
          ttl = "5m";
        }

        config.common.hostRecs.CAA
        {
          recordType = "CAA";
          name = "@";
          tag = "issue";
          value = "pki.goog";
        }
        {
          recordType = "CAA";
          name = "@";
          tag = "issuewild";
          value = "pki.goog";
        }
        (config.common.hostRecs.Normal "${domain}.")
        (config.common.records.Autoconfig "${domain}.")
        config.common.records.Email
        {
          recordType = "CNAME";
          name = "ovh8aTSUCDYt9UEJadhoo5CCoM3zPgdg._domainkey";
          target = "ovh8aTSUCDYt9UEJadhoo5CCoM3zPgdg.lantian.pub.dkim.nrt1.oracleemaildelivery.com.";
        }
        {
          recordType = "TXT";
          name = "ahasend._domainkey";
          contents = "v=DKIM1; k=rsa; p=MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAqRA74/KFh5TJqHCUaOJBTSQ1UbBUIeOY0LSjmSeFMWYnYfnXOaJgbHRGkSDi/SdCwW05M276B5g7kZKEpfvO0cFnHu6Olk806YaBj2zx8WG3tdH70YdGllY00EZbJPER9s/kY5CuCY1IiNkPsECasI6GIA5BtvCzdV8YtcyCKDb78ACEwY8TZrvEbgmxUMppp50JK1VR8xtvCs0yqg/ewyXsOVcpeGBNkpqtwmaXa3mNC491aHtVQqyT0+Zgjm4XmqJPKSY4qT/m6QoKCZgR6z64nw0Lzn6e+pPbRiYmMY39R5VZZgBR3mjHiCsfycI7ZVGRtHKjwObjF5ZcalAe7wIDAQAB";
        }
        {
          recordType = "TXT";
          name = "_token._dnswl";
          contents = "xdyg6y366ui8ihelglmjjtxhtpd7rivm";
        }
        config.common.records.Libravatar
        config.common.records.SIP

        {
          recordType = "TXT";
          name = "@";
          contents = "MS=ms22955481";
        }

        (config.common.hostRecs.LTNet "ltnet.${domain}.")
        (config.common.hostRecs.DN42 "dn42.${domain}.")
        (config.common.hostRecs.NeoNetwork "neo.${domain}.")

        externalServices
        internalServices
        ATProto
        axisnowCDK
      ];
    }
  ];
}
