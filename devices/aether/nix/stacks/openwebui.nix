{ config, ... }:

let
  d = "/var/lib/stacks/openwebui";
in
{
  services.caddy.virtualHosts."chat.${config.homelab.domain}".extraConfig = ''
    reverse_proxy 127.0.0.1:3001 {
      flush_interval -1
    }
  '';

  systemd.tmpfiles.rules = [
    "d ${d} 0755 root root -"
  ];

  sops.secrets."openwebui/secret_key" = {
    sopsFile = ../secrets/openwebui.yaml;
    key = "secret_key";
    mode = "0400";
  };

  sops.secrets."openwebui/openrouter_api_key" = {
    sopsFile = ../secrets/sparkyfitness.yaml;
    key = "openrouter_api_key";
    mode = "0400";
  };

  sops.templates."openwebui.env" = {
    restartUnits = [ "podman-open-webui.service" ];
    mode = "0400";
    content = ''
      DATABASE_URL=postgresql://openwebui:${config.sops.placeholder."postgres-apps/openwebui_password"}@postgres:5432/openwebui
      VECTOR_DB=pgvector
      PGVECTOR_DB_URL=postgresql://openwebui:${config.sops.placeholder."postgres-apps/openwebui_password"}@postgres:5432/openwebui
      OPENAI_API_BASE_URL=https://openrouter.ai/api/v1
      OPENAI_API_KEY=${config.sops.placeholder."openwebui/openrouter_api_key"}
      ENABLE_OPENAI_API=true
      ENABLE_OLLAMA_API=false
      ENABLE_WEB_SEARCH=true
      WEB_SEARCH_ENGINE=searxng
      SEARXNG_QUERY_URL=http://searxng-core:6996/search?q=<query>
      WEBUI_URL=https://chat.${config.homelab.domain}
      WEBUI_SECRET_KEY=${config.sops.placeholder."openwebui/secret_key"}
      ENABLE_SIGNUP=false
      ENABLE_LOGIN_FORM=false
      ENABLE_OAUTH_SIGNUP=true
      OAUTH_PROVIDER_NAME=Authelia
      OAUTH_CLIENT_ID=openwebui
      OAUTH_CLIENT_SECRET=${config.sops.placeholder."authelia/oidc_openwebui_secret"}
      OPENID_PROVIDER_URL=https://auth.${config.homelab.domain}/.well-known/openid-configuration
      OPENID_REDIRECT_URI=https://chat.${config.homelab.domain}/oauth/oidc/callback
      OAUTH_SCOPES=openid email profile
      OAUTH_USERNAME_CLAIM=preferred_username
      OAUTH_TOKEN_ENDPOINT_AUTH_METHOD=client_secret_post
      OAUTH_AUTO_REDIRECT=true
      DEFAULT_USER_ROLE=user
      ENABLE_PERSISTENT_CONFIG=false
      ENABLE_VERSION_UPDATE_CHECK=false
    '';
  };

  virtualisation.oci-containers.containers.open-webui = {
    image = "ghcr.io/open-webui/open-webui@sha256:e395a16445712837b23b3ac3a23b9c02040a06b0db9fb6a5b95e68893ee5ee6c";
    dependsOn = [ "postgres" ];
    environment = {
      TZ = "Asia/Kolkata";
      DEFAULT_MODEL_METADATA = ''{"defaultFeatureIds":["web_search"]}'';
      DEFAULT_INTERFACE_SETTINGS = ''{"webSearch":"always"}'';
    };
    environmentFiles = [ config.sops.templates."openwebui.env".path ];
    volumes = [
      "${d}:/app/backend/data"
    ];
    ports = [ "127.0.0.1:3001:8080" ];
  };
}
