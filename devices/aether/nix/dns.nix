{ config, inputs, lib, pkgs, ... }:

let
  domain = config.homelab.domain;

  tunnelHosts = [
    "news"
    "tangled"
  ];

  hosts = lib.filter (host: !(builtins.elem host tunnelHosts)) (
    map (lib.removeSuffix ".${domain}") (builtins.attrNames config.services.caddy.virtualHosts)
  );

  dnsUtils = inputs.nixos-dns.utils;

  dnsConfig = {
    inherit (inputs.self) nixosConfigurations;
    extraConfig = { };
  };

  zones = dnsUtils.octodns.fakeSOA (dnsUtils.domains.getDnsConfig dnsConfig);

  zoneTemplate = pkgs.writeText "${domain}.zone" (dnsUtils.zonefiles.mkZoneString zones.${domain});

  octodnsSettings = {
    inherit dnsConfig;
    config = {
      providers = {
        config.check_origin = false;
        cloudflare = {
          class = "octodns_cloudflare.CloudflareProvider";
          token = "env/CF_API_TOKEN";
          pagerules = false;
        };
      };
      processors.managed-names = {
        class = "octodns.processor.filter.NameAllowlistFilter";
        allowlist = hosts;
      };
    };
    zones."${domain}." = (dnsUtils.octodns.generateZoneAttrs [ "cloudflare" ]) // {
      processors = [ "managed-names" ];
    };
  };

  octodnsConfigFile = (pkgs.formats.yaml { }).generate "octodns.yaml" (
    let
      cfg = dnsUtils.octodns.makeConfigAttrs octodnsSettings;
    in
    cfg
    // {
      providers = cfg.providers // {
        config = cfg.providers.config // {
          directory = "/run/octodns/zones";
        };
      };
    }
  );

  octodnsPkg = pkgs.octodns.withProviders (
    ps: [
      pkgs.octodns-providers.cloudflare
      pkgs.octodns-providers.bind
    ]
  );
in
{
  networking.domains = {
    enable = true;
    defaultTTL = 300;
    baseDomains.${domain} = {
      a.data = "TAILSCALE_IPV4";
      aaaa.data = "TAILSCALE_IPV6";
    };
    subDomains = lib.genAttrs (map (host: "${host}.${domain}") hosts) (_: { });
  };

  systemd.services.octodns-apply = {
    description = "Sync ${domain} DNS records to Cloudflare";
    wantedBy = [ "multi-user.target" ];
    wants = [
      "network-online.target"
      "sops-install-secrets.service"
      "tailscaled.service"
    ];
    after = [
      "network-online.target"
      "sops-install-secrets.service"
      "tailscaled.service"
    ];
    restartTriggers = [
      octodnsConfigFile
      zoneTemplate
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      EnvironmentFile = config.sops.secrets."caddy".path;
    };
    script = ''
      set -eu
      ip4=$(${config.services.tailscale.package}/bin/tailscale ip -4)
      ip6=$(${config.services.tailscale.package}/bin/tailscale ip -6)
      ${pkgs.coreutils}/bin/install -d -m 0755 /run/octodns/zones
      ${pkgs.gnused}/bin/sed \
        -e "s/TAILSCALE_IPV4/$ip4/g" \
        -e "s/TAILSCALE_IPV6/$ip6/g" \
        ${zoneTemplate} > /run/octodns/zones/${domain}
      ${octodnsPkg}/bin/octodns-sync --config-file ${octodnsConfigFile} --doit --force
    '';
  };
}
