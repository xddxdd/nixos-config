{ lib, osConfig, ... }:
{
  programs.firefox.profiles.lantian.settings = {
    # Firefox's fingerprinting resistance takes precedence over navigator overrides.
    "privacy.resistFingerprinting" = false;
    "privacy.resistFingerprinting.letterboxing" = false;

    # FF150 fingerprintingProtection — enabled by default (or remotely via
    # Mozilla webcompat overrides). FP Pro detects the side-effects and
    # flips `privacy_settings: true`. On FF146 these were all off → false.
    # Force off so FP Pro reports privacy_settings:false (matches FF146).
    "privacy.fingerprintingProtection" = false;
    "privacy.fingerprintingProtection.pbmode" = false;
    "privacy.fingerprintingProtection.remoteOverrides.enabled" = false;

    # Use Firefox’s mDNS obfuscation for WebRTC host candidates.
    "media.peerconnection.enabled" = true;
    "media.peerconnection.ice.no_host" = false;
    "media.peerconnection.ice.default_address_only" = false;
    "media.peerconnection.ice.obfuscate_host_addresses" = true;
    "media.peerconnection.ice.disableIPv6" = true;
    "media.peerconnection.ice.proxy_only" = false;
    "media.peerconnection.ice.relay_only" = false;
    "media.peerconnection.use_document_iceservers" = true;

    # Proxy — route DNS through SOCKS proxies to avoid local DNS leaks.
    "network.proxy.socks_remote_dns" = true;
    "network.proxy.failover_direct" = false;

    # Safebrowsing — chatty and fingerprintable.
    "browser.safebrowsing.malware.enabled" = false;
    "browser.safebrowsing.phishing.enabled" = false;
    "browser.safebrowsing.downloads.enabled" = false;
    "browser.safebrowsing.downloads.remote.enabled" = false;

    # First-run / welcome UI noise.
    "browser.startup.page" = 0;
    "browser.shell.checkDefaultBrowser" = false;
    "browser.aboutwelcome.enabled" = false;
    "browser.startup.upgradeDialog.enabled" = false;
    "termsofuse.acceptedVersion" = 999;

    # Disable about:newtab auto-load — TopSitesFeed.sys.mjs auto-fetches when
    # a tab opens, triggering a cross-process BC swap that hijacks the first
    # page.goto() (NS_BINDING_ABORTED on creepjs/peet/sannysoft/fppro).
    "browser.newtabpage.enabled" = false;
    "browser.newtab.preload" = false;
    "browser.newtabpage.activity-stream.feeds.topsites" = false;
    "browser.newtabpage.activity-stream.feeds.section.topstories" = false;
    "browser.newtabpage.activity-stream.enabled" = false;

    "media.webspeech.synth.enabled" = true;

    # Firefox omits the patch version in both UA tokens.
    "general.useragent.override" =
      let
        firefoxVersion = lib.versions.majorMinor osConfig.programs.firefox.package.version;
      in
      "Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:${firefoxVersion}) Gecko/20100101 Firefox/${firefoxVersion}";
    "general.platform.override" = "Win32";
    "general.oscpu.override" = "Windows NT 10.0; Win64; x64";
    "general.appversion.override" = "5.0 (Windows)";

    "webgl.msaa-samples" = 4;
    "webgl.msaa-force" = true;
  };
}
