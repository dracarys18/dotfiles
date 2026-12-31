{ config, ... }:

let
  d = "/var/lib/stacks/diun";
in
{
  systemd.tmpfiles.rules = [
    "d ${d} 0755 root root -"
    "d ${d}/data 0755 root root -"
  ];

  sops.secrets."diun/discord_webhook" = {
    sopsFile = ../secrets/grafana.env;
    format = "dotenv";
    key = "discord_webhook";
    mode = "0400";
  };

  virtualisation.oci-containers.containers.diun = {
    image = "docker.io/crazymax/diun:4.34.0@sha256:f350e8e7cc0e3b33d500e2fc462ac9273d8954327f32e2501b34b6bef5a0de3e";
    environment = {
      TZ = "Asia/Kolkata";
      DIUN_WATCH_SCHEDULE = "0 */6 * * *";
      DIUN_PROVIDERS_DOCKER = "true";
      DIUN_PROVIDERS_DOCKER_WATCHBYDEFAULT = "true";
      DIUN_PROVIDERS_DOCKER_WATCHSTOPPED = "true";
      DIUN_NOTIF_DISCORD_WEBHOOKURLFILE = "/run/secrets/discord_webhook";
    };
    volumes = [
      "/var/run/docker.sock:/var/run/docker.sock:ro"
      "${d}/data:/data"
      "${config.sops.secrets."diun/discord_webhook".path}:/run/secrets/discord_webhook:ro"
    ];
  };
}
