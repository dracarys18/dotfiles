{
  config,
  lib,
  pkgs,
  ...
}:

let
  d = "/var/lib/stacks/mediastack";
  linuxserverEnv = {
    PUID = "1000";
    PGID = "1000";
    TZ = "Asia/Kolkata";
  };
  resolvConf = pkgs.writeText "mediastack-resolv.conf" ''
    nameserver 193.138.218.74
  '';

  ssoOidc = pkgs.fetchzip {
    url = "https://github.com/aussierk/jellyfin-plugin-oidc/releases/download/v2.1.0.1/oidc-rbac.zip";
    hash = "sha256-EZ16RNEIzDgUCSH1GnDzYiWLUeHLhQyrhJygLXZjvTM=";
    stripRoot = false;
  };

  bazarrPlugin = pkgs.fetchzip {
    url = "https://github.com/enoch85/bazarr-jellyfin/releases/download/v2.0.5/Jellyfin.Plugin.Bazarr.zip";
    hash = "sha256-H6Fpl0Q71SEq6VHS7HZBGobk57GG+47qIMYuXAsWvfQ=";
    stripRoot = false;
  };

  introSkipperPlugin = pkgs.fetchzip {
    url = "https://github.com/intro-skipper/intro-skipper/releases/download/12.0/v12.0.8.0/intro-skipper-v12.0.8.0.zip";
    hash = "sha256-cX7ygtQOhJdvAcVrpMpdxpyOmZMPQeCAExswme5J18A=";
    stripRoot = false;
  };

  arrProfiles = {
    sonarr = {
      port = 8989;
      config = "${d}/config/sonarr/config.xml";
      profiles = {
        "HD-1080p" = {
          allowed = [ "HDTV-1080p" "WEB 1080p" "Bluray-1080p" ];
          cutoff = "WEB 1080p";
        };
        "Ultra-HD" = {
          allowed = [ "HDTV-2160p" "WEB 2160p" ];
          cutoff = "HDTV-2160p";
        };
      };
    };
    radarr = {
      port = 7878;
      config = "${d}/config/radarr/config.xml";
      profiles = {
        "HD-1080p" = {
          allowed = [ "HDTV-1080p" "WEB 1080p" "Bluray-1080p" ];
          cutoff = "WEB 1080p";
        };
      };
    };
  };
in
{
  services.caddy.virtualHosts."media.${config.homelab.domain}".extraConfig = ''
    @plainRoot {
      path /
      not header Referer */sso/OIDC/Callback/*
    }
    redir @plainRoot /sso/OIDC/Start/authelia 302
    reverse_proxy 127.0.0.1:8096
  '';

  services.caddy.virtualHosts."requests.${config.homelab.domain}".extraConfig = ''
    import auth
    reverse_proxy 127.0.0.1:5055 {
      header_up Cookie "connect.sid={env.SEERR_SESSION_COOKIE}"
    }
  '';

  services.caddy.virtualHosts."radarr.${config.homelab.domain}".extraConfig = "import gated 7878";
  services.caddy.virtualHosts."sonarr.${config.homelab.domain}".extraConfig = "import gated 8989";
  services.caddy.virtualHosts."prowlarr.${config.homelab.domain}".extraConfig = "import gated-user 9696";
  services.caddy.virtualHosts."torrent.${config.homelab.domain}".extraConfig = "import gated 8080";

  systemd.tmpfiles.rules = [
    "d ${d} 0755 root root -"
    "d ${d}/config 0755 root root -"
    "d ${d}/config/jellyfin 0755 1000 1000 -"
    "d ${d}/config/jellyfin/data/plugins/Jellyfin.Plugin.Bazarr 0755 1000 1000 -"
    "d ${d}/config/jellyfin/data/plugins 0755 1000 1000 -"
    "d ${d}/config/jellyfin/data/plugins/configurations 0755 1000 1000 -"
    "d ${d}/config/jellyfin/data/plugins/IntroSkipper 0755 1000 1000 -"
    "C+ ${d}/config/jellyfin/data/plugins/IntroSkipper/IntroSkipper.dll 0644 1000 1000 - ${introSkipperPlugin}/IntroSkipper.dll"
    "R ${d}/config/jellyfin/data/plugins/Jellyfin.Plugin.Bazarr"
    "C+ ${d}/config/jellyfin/data/plugins/Jellyfin.Plugin.Bazarr 0755 1000 1000 - ${bazarrPlugin}"
    "C+ ${d}/config/jellyfin/data/plugins/configurations/Jellyfin.Plugin.Bazarr.xml 0644 1000 1000 - ${config.sops.templates."jellyfin-bazarr.xml".path}"
    "z ${d}/config/jellyfin/data/plugins/configurations/Jellyfin.Plugin.Bazarr.xml 0644 1000 1000 -"
    "d ${d}/config/radarr 0755 1000 1000 -"
    "d ${d}/config/sonarr 0755 1000 1000 -"
    "d ${d}/config/prowlarr 0755 1000 1000 -"
    "d ${d}/config/bazarr 0755 1000 1000 -"
    "d ${d}/config/qbittorrent 0755 1000 1000 -"
    "z ${d}/config/jellyfin 0755 1000 1000 -"
    "z ${d}/config/radarr 0755 1000 1000 -"
    "z ${d}/config/sonarr 0755 1000 1000 -"
    "z ${d}/config/prowlarr 0755 1000 1000 -"
    "z ${d}/config/bazarr 0755 1000 1000 -"
    "z ${d}/config/qbittorrent 0755 1000 1000 -"
    "d ${d}/config/seerr 0775 1000 1000 -"
    "d ${d}/config/maintainerr 0775 1000 1000 -"
    "d ${d}/config/prefetcharr 0775 1000 1000 -"
    "d ${d}/config/tailscale 0755 root root -"
    "d ${d}/data 0755 root root -"
    "d ${d}/data/media 0755 root root -"
    "d ${d}/data/media/movies 0775 1000 1000 -"
    "d ${d}/data/media/tv 0775 1000 1000 -"
    "d ${d}/data/downloads 0775 1000 1000 -"
    "d ${d}/data/downloads/movies 0775 1000 1000 -"
    "d ${d}/data/downloads/tv 0775 1000 1000 -"
  ];

  sops.templates."seerr-db.env" = {
    restartUnits = [ "podman-seerr.service" ];
    content = ''
      DB_PASS=${config.sops.placeholder."postgres-apps/seerr_password"}
    '';
  };

  sops.secrets."jellyfin/client_secret" = {
    sopsFile = ../secrets/authelia.yaml;
    key = "jellyfin_client_secret";
    uid = 1000;
    gid = 1000;
    mode = "0400";
    restartUnits = [ "podman-jellyfin.service" ];
  };

  sops.secrets."bazarr/apikey" = {
    sopsFile = ../secrets/bazarr.yaml;
    key = "apikey";
    mode = "0400";
    restartUnits = [ "podman-jellyfin.service" ];
  };

  sops.templates."jellyfin-bazarr.xml" = {
    restartUnits = [ "podman-jellyfin.service" ];
    owner = "karthihegde";
    group = "users";
    mode = "0400";
    content = ''
      <?xml version="1.0" encoding="utf-8"?>
      <PluginConfiguration xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
        <BazarrUrl>http://bazarr:6767</BazarrUrl>
        <BazarrApiKey>${config.sops.placeholder."bazarr/apikey"}</BazarrApiKey>
        <EnableForMovies>true</EnableForMovies>
        <EnableForEpisodes>true</EnableForEpisodes>
        <SearchTimeoutSeconds>25</SearchTimeoutSeconds>
      </PluginConfiguration>
    '';
  };

  sops.secrets."prefetcharr/jellyfin_api_key" = {
    sopsFile = ../secrets/prefetcharr.yaml;
    key = "jellyfin_api_key";
    mode = "0400";
  };

  sops.secrets."prefetcharr/sonarr_api_key" = {
    sopsFile = ../secrets/prefetcharr.yaml;
    key = "sonarr_api_key";
    mode = "0400";
  };

  sops.templates."prefetcharr.toml" = {
    restartUnits = [ "podman-prefetcharr.service" ];
    owner = "karthihegde";
    mode = "0400";
    content = ''
      interval = 120
      log_dir = "/log"
      log_level = "Info"
      prefetch_num = 2
      request_seasons = false
      append_to_queue = false
      connection_retries = 6

      [media_server]
      type = "Jellyfin"
      url = "http://jellyfin:8096"
      api_key = "${config.sops.placeholder."prefetcharr/jellyfin_api_key"}"
      users = [ "karthihegde" ]

      [sonarr]
      url = "http://sonarr:8989"
      api_key = "${config.sops.placeholder."prefetcharr/sonarr_api_key"}"
    '';
  };


  virtualisation.oci-containers.containers = {
    jellyfin = {
      image = "lscr.io/linuxserver/jellyfin@sha256:934dee66596a9e6c81ea838cb9c436ca22f6fa34642c2b87ca1b36c8e975e924";
      environment = linuxserverEnv;
      volumes = [
        "${d}/config/jellyfin:/config"
        "${d}/data/media:/data/media"
        "${ssoOidc}:/config/data/plugins/Jellyfin.Plugin.OIDC:ro"
        "${./media/Jellyfin.Plugin.OIDC.xml}:/config/data/plugins/configurations/Jellyfin.Plugin.OIDC.xml:ro"
        "${bazarrPlugin}/Jellyfin.Plugin.Bazarr.dll:/config/data/plugins/Jellyfin.Plugin.Bazarr/Jellyfin.Plugin.Bazarr.dll:ro"
        "${bazarrPlugin}/Jellyfin.Plugin.Bazarr.pdb:/config/data/plugins/Jellyfin.Plugin.Bazarr/Jellyfin.Plugin.Bazarr.pdb:ro"
        "${bazarrPlugin}/Jellyfin.Plugin.Bazarr.xml:/config/data/plugins/Jellyfin.Plugin.Bazarr/Jellyfin.Plugin.Bazarr.xml:ro"
        "${bazarrPlugin}/Jellyfin.Plugin.Bazarr.deps.json:/config/data/plugins/Jellyfin.Plugin.Bazarr/Jellyfin.Plugin.Bazarr.deps.json:ro"
        "${config.sops.secrets."jellyfin/client_secret".path}:/run/secrets/jellyfin/client_secret:ro"
      ];
      ports = [ "127.0.0.1:8096:8096" ];
    };

    radarr = {
      image = "lscr.io/linuxserver/radarr@sha256:19c62708aa10459ab1a71261e0b3d4827f619a08a6b0d9b10deea854b587f25a";
      environment = linuxserverEnv;
      volumes = [
        "${d}/config/radarr:/config"
        "${d}/data:/data"
      ];
      ports = [ "127.0.0.1:7878:7878" ];
    };

    sonarr = {
      image = "lscr.io/linuxserver/sonarr@sha256:c8c4a3dcb49e1bd3ee19cf33e128837fdd6615e7a6b69cf02326133e193e4c29";
      environment = linuxserverEnv;
      volumes = [
        "${d}/config/sonarr:/config"
        "${d}/data:/data"
      ];
      ports = [ "127.0.0.1:8989:8989" ];
    };

    prowlarr = {
      image = "lscr.io/linuxserver/prowlarr@sha256:1e7ebf860496bf38d1fd2886a8589ec13b833f56f41e5a02f2ced826292673ae";
      environment = linuxserverEnv;
      volumes = [ "${d}/config/prowlarr:/config" ];
      ports = [ "127.0.0.1:9696:9696" ];
    };

    bazarr = {
      image = "lscr.io/linuxserver/bazarr@sha256:492fc7168d647b0e01d4b1ebe4189f5d860aa67f58672cb91ea92bfd450831d9";
      environment = linuxserverEnv;
      dependsOn = [
        "radarr"
        "sonarr"
      ];
      volumes = [
        "${d}/config/bazarr:/config"
        "${d}/data/media:/data/media"
      ];
      ports = [ "127.0.0.1:6767:6767" ];
    };

    tailscale = {
      image = "tailscale/tailscale@sha256:c5566a976f36ba480daa74c8cb059eba6004e902c9998c08ab876a643ce050b4";
      environment = {
        TS_EXTRA_ARGS = "--exit-node=100.110.81.102 --accept-routes --exit-node-allow-lan-access --accept-dns=false";
        TS_STATE_DIR = "/var/lib/tailscale";
        TS_OUTBOUND_HTTP_PROXY_LISTEN = ":8118";
        TS_USERSPACE = "false";
      };
      environmentFiles = [ config.sops.secrets."media".path ];
      volumes = [
        "${d}/config/tailscale:/var/lib/tailscale"
        "${resolvConf}:/etc/resolv.conf:ro"
        "/dev/net/tun:/dev/net/tun"
      ];
      ports = [
        "127.0.0.1:8080:8080"
        "127.0.0.1:8118:8118"
      ];
      extraOptions = [
        "--hostname=qbittorrent-vpn"
        "--dns=193.138.218.74"
        "--network=podman:alias=vpn-tunnel"
        "--cap-add=net_admin"
        "--cap-add=sys_module"
      ];
    };

    qbittorrent = {
      image = "lscr.io/linuxserver/qbittorrent@sha256:5f60c84225b8798b5e5d80773b5f9788858062ae925984be76718bea912f32a7";
      environment = linuxserverEnv // {
        WEBUI_PORT = "8080";
      };
      volumes = [
        "${d}/config/qbittorrent:/config"
        "${d}/data:/data"
        "${resolvConf}:/etc/resolv.conf:ro"
      ];
      dependsOn = [ "tailscale" ];
      extraOptions = [
        "--network=container:tailscale"
      ];
    };

    flaresolverr = {
      image = "ghcr.io/flaresolverr/flaresolverr@sha256:c80ae007ce2ccdcd217a12426e4f039ef763ff90738c808d38810c3e59323767";
      environment = {
        LOG_LEVEL = "info";
        TZ = "Asia/Kolkata";
      };
    };

    seerr = {
      image = "ghcr.io/seerr-team/seerr@sha256:aadee014b40e28cf9aa4928bc9d1183a6eb08f8c44d543cddc9efdcb16549be2";
      dependsOn = [ "postgres" ];
      environment = linuxserverEnv // {
        DB_TYPE = "postgres";
        DB_HOST = "postgres";
        DB_PORT = "5432";
        DB_USER = "seerr";
        DB_NAME = "seerr";
      };
      environmentFiles = [ config.sops.templates."seerr-db.env".path ];
      volumes = [ "${d}/config/seerr:/app/config" ];
      ports = [ "127.0.0.1:5055:5055" ];
    };

    prefetcharr = {
      image = "docker.io/phueber/prefetcharr@sha256:97eeea177f7e6b2a1a85514cae68d38736bbae21a40bc62696699001d7ed84f7";
      environment = { TZ = "Asia/Kolkata"; };
      volumes = [
        "${config.sops.templates."prefetcharr.toml".path}:/config:ro"
        "${d}/config/prefetcharr:/log"
      ];
      extraOptions = [ "--user=1000:1000" ];
      dependsOn = [
        "sonarr"
        "jellyfin"
      ];
    };

    maintainerr = {
      image = "ghcr.io/maintainerr/maintainerr@sha256:ed961c3beeaffe85a5863f18deee58a73ab9877041f6724770aca10efe054b56";
      environment = {
        TZ = "Asia/Kolkata";
        TELEMETRY = "off";
      };
      volumes = [ "${d}/config/maintainerr:/opt/data" ];
      ports = [ "127.0.0.1:6246:6246" ];
      extraOptions = [ "--user=1000:1000" ];
      dependsOn = [
        "sonarr"
        "jellyfin"
      ];
    };
  };

  systemd.services.podman-jellyfin.preStart = ''
    ${pkgs.coreutils}/bin/install -m 0644 -o 1000 -g 1000 \
      ${config.sops.templates."jellyfin-bazarr.xml".path} \
      ${d}/config/jellyfin/data/plugins/configurations/Jellyfin.Plugin.Bazarr.xml
  '';

  systemd.services.podman-flaresolverr.serviceConfig.MemoryHigh = "4G";

  systemd.services.arr-quality-profiles = {
    wantedBy = [ "multi-user.target" ];
    after = [ "podman-sonarr.service" "podman-radarr.service" ];
    wants = [ "podman-sonarr.service" "podman-radarr.service" ];
    path = [ pkgs.curl pkgs.jq pkgs.gnugrep pkgs.coreutils ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      set -eu

      wait_for_api() {
        port=$1 key=$2
        for _ in $(seq 1 60); do
          if [ "$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 -H "X-Api-Key: $key" "http://127.0.0.1:$port/api/v3/system/status")" = "200" ]; then
            return 0
          fi
          sleep 2
        done
        echo "arr-quality-profiles: timed out waiting for port $port" >&2
        return 1
      }

      apply_profile() {
        port=$1 config=$2 profile=$3 allowed=$4 cutoff=$5
        api_key=$(grep -o '<ApiKey>[^<]*' "$config" | head -n 1 | cut -c9-)
        if [ -z "$api_key" ]; then
          echo "arr-quality-profiles: no API key in $config" >&2
          return 1
        fi
        wait_for_api "$port" "$api_key"
        base="http://127.0.0.1:$port/api/v3/qualityprofile"
        id=$(curl -sS --max-time 30 -H "X-Api-Key: $api_key" "$base" | jq -r --arg name "$profile" '.[] | select(.name == $name) | .id' | head -n 1)
        if [ -z "$id" ]; then
          echo "arr-quality-profiles: profile $profile not found on port $port" >&2
          return 1
        fi
        case "$id" in
          *[!0-9]*)
            echo "arr-quality-profiles: invalid profile id $id on port $port" >&2
            return 1
            ;;
        esac
        current=$(curl -sS --max-time 30 -H "X-Api-Key: $api_key" "$base/$id")
        updated=$(printf '%s' "$current" | jq --argjson allowed "$allowed" --arg cutoff "$cutoff" '
          def qname: if .quality then .quality.name else .name end;
          .items |= map(
            if .quality then
              .allowed = (.quality.name as $n | ($allowed | index($n)) != null)
            else
              (.name as $n | ($allowed | index($n)) != null) as $group_allowed
              | .allowed = $group_allowed
              | .items |= map(.allowed = $group_allowed)
            end
          )
          | .cutoff = (
              [.items[] | select(qname == $cutoff)] as $match
              | if ($match | length) == 0 then .cutoff
                elif $match[0].quality then $match[0].quality.id
                else $match[0].id
                end
            )
        ')
        if [ "$(printf '%s' "$current" | jq -cS .)" = "$(printf '%s' "$updated" | jq -cS .)" ]; then
          echo "arr-quality-profiles: port $port profile $profile already in sync"
          return 0
        fi
        code=$(printf '%s' "$updated" | curl -sS --max-time 30 -o /dev/null -w '%{http_code}' -X PUT -H "X-Api-Key: $api_key" -H 'Content-Type: application/json' --data-binary @- "$base/$id")
        if [ "$code" != "202" ]; then
          echo "arr-quality-profiles: port $port profile $profile update failed ($code)" >&2
          return 1
        fi
        echo "arr-quality-profiles: port $port profile $profile updated"
      }

      ${lib.concatStrings (lib.concatLists (lib.mapAttrsToList (app: cfg:
        lib.mapAttrsToList (name: spec: ''
          apply_profile ${toString cfg.port} ${lib.escapeShellArg cfg.config} ${lib.escapeShellArg name} '${builtins.toJSON spec.allowed}' ${lib.escapeShellArg spec.cutoff}
        '') cfg.profiles
      ) arrProfiles))}
    '';
  };

  # qbittorrent-vpn is reachable from the internet, so tailscaled logs peers
  # timing out every few seconds; drop just those lines from the journal.
  systemd.services.podman-tailscale.serviceConfig.LogFilterPatterns = [
    "~open-conn-track"
    "~\\[RATELIMIT\\]"
  ];
}
