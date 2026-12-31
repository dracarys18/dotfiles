{ config, pkgs, ... }:

let
  d = "/var/lib/stacks/cartero";
  cfg = ./cartero;

  anubisPolicy = config.sops.templates."anubis-policy.yaml".path;
in
{
  services.caddy.virtualHosts."news.${config.homelab.domain}".extraConfig = "import proxy 8034";

  systemd.tmpfiles.rules = [
    "d ${d} 0755 root root -"
    "d ${d}/data 0755 root root -"
  ];

  systemd.services.cartero-partitions = {
    description = "Maintain monthly partitions for cartero's Postgres tables";
    after = [ "podman-postgres.service" "podman-cartero.service" ];
    wants = [ "podman-postgres.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = false;
      TimeoutStartSec = "120s";
    };
    script = ''
      set -eu
      tries=0
      until ${pkgs.podman}/bin/podman exec postgres pg_isready -U postgres -q; do
        tries=$((tries + 1))
        [ "$tries" -ge 30 ] && exit 1
        sleep 2
      done
      ${pkgs.podman}/bin/podman exec -i postgres psql -v ON_ERROR_STOP=1 -q -U postgres -d cartero < ${./cartero/partition.sql}
    '';
  };

  systemd.timers.cartero-partitions = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "daily";
      Persistent = true;
    };
  };

  sops.secrets = {
    "cartero-config/jev_api_key" = {
      sopsFile = ../secrets/cartero-config.yaml;
      key = "jev_api_key";
      mode = "0400";
    };
    "cartero-config/discord_bot_token" = {
      sopsFile = ../secrets/cartero-config.yaml;
      key = "discord_bot_token";
      mode = "0400";
    };
    "cartero-config/bluesky_password" = {
      sopsFile = ../secrets/cartero-config.yaml;
      key = "bluesky_password";
      mode = "0400";
    };
    "cartero-config/telegram_bot_token" = {
      sopsFile = ../secrets/cartero-config.yaml;
      key = "telegram_bot_token";
      mode = "0400";
    };
    "cartero-config/app_token" = {
      sopsFile = ../secrets/cartero-config.yaml;
      key = "app_token";
      mode = "0400";
    };
  };

  sops.templates."anubis-policy.yaml" = {
    restartUnits = [ "podman-anubis-news.service" ];
    mode = "0400";
    uid = 1000;
    gid = 0;
    content = ''
      bots:
        - name: cartero-app
          headers_regex:
            X-Cartero-Client: "^${config.sops.placeholder."cartero-config/app_token"}$"
          action: ALLOW
        - name: cartero-app-ua
          user_agent_regex: "(?i)cartero/"
          action: ALLOW
        - name: mobile-feeds
          path_regex: ^/feed\.(rss|atom|json)$
          action: ALLOW
        - name: health
          path_regex: ^/health$
          action: ALLOW
        - name: api
          path_regex: ^/search(/|\?|$)
          action: ALLOW
        - name: ai-crawlers
          user_agent_regex: "(?i:gptbot|chatgpt-user|oai-searchbot|claudebot|claude-web|anthropic-ai|ccbot|bytespider|amazonbot|google-extended|applebot-extended|perplexity|cohere-ai|diffbot|imagesiftbot|omgilibot|timpibot|youbot|ai2bot|meta-externalagent|velenpublicwebcrawler|keenable)"
          action: DENY
        - name: seo-crawlers
          user_agent_regex: "(?i:ahrefsbot|semrushbot|mj12bot|dotbot|dataforseobot|petalbot)"
          action: DENY
        - name: everything-else
          path_regex: .*
          action: CHALLENGE
          challenge:
            algorithm: argon2id
            difficulty: 8
    '';
  };

  sops.templates."cartero-config.toml" = {
    restartUnits = [ "podman-cartero.service" ];
    content = builtins.replaceStrings
      [
        "@JEV_API_KEY@"
        "@DISCORD_BOT_TOKEN@"
        "@BLUESKY_PASSWORD@"
        "@TELEGRAM_BOT_TOKEN@"
        "@REDIS_PASSWORD@"
      ]
      [
        config.sops.placeholder."cartero-config/jev_api_key"
        config.sops.placeholder."cartero-config/discord_bot_token"
        config.sops.placeholder."cartero-config/bluesky_password"
        config.sops.placeholder."cartero-config/telegram_bot_token"
        config.sops.placeholder."redis-apps/cartero_password"
      ]
      (builtins.readFile (cfg + "/config.toml"));
  };

  virtualisation.oci-containers.containers = {
    cartero = {
      image = "ghcr.io/dracarys18/cartero@sha256:05c7043afcbd42b062c2dfd1c99b73679c4322d2ec884af522bcfb48ac68a4d4";
      environment = {
        TZ = "UTC";
        OLLAMA_HOST = "http://host.docker.internal:11434";
        CARTERO_QUEUE_PREFIX = "cartero";
      };
      environmentFiles = [ config.sops.secrets."cartero".path ];
      volumes = [
        "${config.sops.templates."cartero-config.toml".path}:/app/config.toml:ro"
        "${cfg}/myfeed.opml:/app/myfeed.opml:ro"
        "${cfg}/keywords.json:/app/keywords.json:ro"
        "${cfg}/spamlist.txt:/app/spamlist.txt:ro"
        "${cfg}/templates:/app/templates:ro"
        "${d}/data:/app/data"
      ];
      ports = [ "127.0.0.1:8034:8080" ];
      cmd = [
        "-config"
        "/app/config.toml"
      ];
      dependsOn = [
        "postgres"
        "redis"
        "flaresolverr"
      ];
      extraOptions = [
        "--add-host=host.docker.internal:host-gateway"
        "--sysctl=net.ipv6.conf.all.disable_ipv6=1"
      ];
    };

    anubis-news = {
      image = "ghcr.io/techarohq/anubis@sha256:077444e53e9b6b92ed8c6a71074b5327911109a6a8e1c87b57aa8ef03919f76d";
      environment = {
        BIND = ":8923";
        TARGET = "http://cartero:8080";
        PUBLIC_URL = "https://news.${config.homelab.domain}";
        POLICY_FNAME = "/etc/anubis/policy.yaml";
        CUSTOM_REAL_IP_HEADER = "CF-Connecting-IP";
      };
      volumes = [ "${anubisPolicy}:/etc/anubis/policy.yaml:ro" ];
      dependsOn = [ "cartero" ];
    };

    cloudflare-tunnel = {
      image = "cloudflare/cloudflared@sha256:1984c699f48667554b8249e4f4953bf3d217ec20a9f6974a3770fb79712087e4";
      cmd = [
        "tunnel"
        "--no-autoupdate"
        "run"
      ];
      environmentFiles = [ config.sops.secrets."cartero".path ];
      autoStart = true;
    };

    cartero-reader = {
      image = "ghcr.io/jina-ai/reader@sha256:9d045800ffa1bc95021cd4836899bd08cb2dcf343f65e60734ff2f274bd77f3e";
      autoStart = false;
      extraOptions = [
        "--memory=2g"
        "--memory-swap=2g"
        "--shm-size=1gb"
        "--cpus=2"
        "--security-opt=seccomp=unconfined"
        "--sysctl=net.ipv6.conf.all.disable_ipv6=1"
      ];
    };
  };
}
