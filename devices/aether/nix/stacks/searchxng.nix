{ config, ... }:

let
  d = "/var/lib/stacks/searchxng";
  port = "6996";
in
{
  services.caddy.virtualHosts."search.${config.homelab.domain}".extraConfig = "import proxy ${port}";

  systemd.tmpfiles.rules = [
    "d ${d} 0755 root root -"
    "d ${d}/core-config 0755 root root -"
    "d ${d}/core-data 0755 root root -"
  ];

  virtualisation.oci-containers.containers.searxng-core = {
    image = "docker.io/searxng/searxng@sha256:98cd9865379b7e9140baffe5f2f6682a707ace5360c1f8dc4b47ae94f3790fa8";
    environmentFiles = [ config.sops.secrets."searchxng".path ];
    volumes = [
      "${d}/core-config:/etc/searxng"
      "${d}/core-data:/var/cache/searxng"
    ];
    ports = [ "127.0.0.1:${port}:${port}" ];
  };
}
