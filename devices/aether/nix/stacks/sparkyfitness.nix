{ config, inputs, lib, pkgs, ... }:

let
  d = "/var/lib/stacks/sparkyfitness";
  serverPort = 3010;
  system = pkgs.stdenv.hostPlatform.system;

  fromFile = key: {
    sopsFile = ../secrets/sparkyfitness.yaml;
    inherit key;
    mode = "0400";
  };
in
{
  imports = [ inputs.sparkyfitness.nixosModules.default ];

  systemd.tmpfiles.rules = [
    "d ${d} 0755 root root -"
    "Z ${d}/uploads 0750 sparkyfitness sparkyfitness -"
  ];

  sops.secrets = {
    "sparkyfitness/app_db_password" = fromFile "app_db_password";
    "sparkyfitness/api_encryption_key" = fromFile "api_encryption_key";
    "sparkyfitness/better_auth_secret" = fromFile "better_auth_secret";
  };

  sops.templates."sparkyfitness.env" = {
    restartUnits = [ "sparkyfitness.service" ];
    content = ''
      SPARKY_FITNESS_DB_PASSWORD=${config.sops.placeholder."postgres-apps/sparky_password"}
      SPARKY_FITNESS_APP_DB_PASSWORD=${config.sops.placeholder."sparkyfitness/app_db_password"}
      SPARKY_FITNESS_API_ENCRYPTION_KEY=${config.sops.placeholder."sparkyfitness/api_encryption_key"}
      BETTER_AUTH_SECRET=${config.sops.placeholder."sparkyfitness/better_auth_secret"}
      SPARKY_FITNESS_OIDC_AUTH_ENABLED=true
      SPARKY_FITNESS_OIDC_ISSUER_URL=https://auth.${config.homelab.domain}
      SPARKY_FITNESS_OIDC_CLIENT_ID=sparkyfitness
      SPARKY_FITNESS_OIDC_CLIENT_SECRET=${config.sops.placeholder."authelia/oidc_sparkyfitness_secret"}
      SPARKY_FITNESS_OIDC_PROVIDER_SLUG=sparkyfitness
      SPARKY_FITNESS_OIDC_PROVIDER_NAME=Authelia
      SPARKY_FITNESS_OIDC_SCOPE=openid email profile
      SPARKY_FITNESS_OIDC_AUTO_REGISTER=true
      WEB_SEARCH_PROVIDER=searxng
      SEARXNG_URL=https://search.${config.homelab.domain}
    '';
  };

  services.sparkyfitness = {
    enable = true;
    backendPackage = inputs.sparkyfitness.packages.${system}.sparkyfitness-server;
    frontendPackage = inputs.sparkyfitness.packages.${system}.sparkyfitness-frontend;
    stateDir = d;
    port = serverPort;
    logLevel = "ERROR";
    frontendUrl = "https://fit.${config.homelab.domain}";
    environmentFile = config.sops.templates."sparkyfitness.env".path;
    database = {
      createLocally = false;
      host = "127.0.0.1";
      port = 5432;
      name = "sparkyfitness_db";
      user = "sparky";
      appUser = "sparky_app";
    };
    nginx.enable = false;
    extraEnvironment = {
      SPARKY_FITNESS_DISABLE_SIGNUP = "false";
      SPARKY_FITNESS_ADMIN_EMAIL = "karthihegde@${config.homelab.domain}";
      TZ = "Asia/Kolkata";
    };
  };

  services.caddy.virtualHosts."fit.${config.homelab.domain}".extraConfig = ''
    encode zstd gzip
    root * ${config.services.sparkyfitness.frontendPackage}

    handle /api/* {
      reverse_proxy 127.0.0.1:${toString serverPort} {
        flush_interval -1
      }
    }

    handle /mcp* {
      reverse_proxy 127.0.0.1:${toString serverPort} {
        flush_interval -1
      }
    }

    handle /uploads/* {
      reverse_proxy 127.0.0.1:${toString serverPort}
    }

    handle_path /health-data/* {
      rewrite * /api/health-data{uri}
      reverse_proxy 127.0.0.1:${toString serverPort}
    }

    handle /assets/* {
      header Cache-Control "public, no-transform, immutable"
      file_server
    }

    handle {
      try_files {path} {path}/ /index.html
      file_server
      header Cache-Control "no-cache, no-store, must-revalidate"
    }
  '';
}
