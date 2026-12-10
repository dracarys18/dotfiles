{ config, inputs, ... }:

{
  imports = [ inputs.sops-nix.darwinModules.default ];

  sops = {
    age.keyFile = "/Users/karthihegde/Library/Application Support/sops/age/keys.txt";
    defaultSopsFile = ../secrets/secrets.yaml;

    secrets = {
      "litellm/api_key" = {
        owner = "karthihegde";
        mode = "0400";
      };
      "litellm/base_url" = {
        owner = "karthihegde";
        mode = "0400";
      };
      "deepseek/api_key" = {
        owner = "karthihegde";
        mode = "0400";
      };
      "obs/websocket_password" = {
        owner = "karthihegde";
        mode = "0400";
      };
    };

    templates = {
      "litellm.fish" = {
        owner = "karthihegde";
        content = ''
          set -gx LITELLM_API_KEY ${config.sops.placeholder."litellm/api_key"}
          set -gx LITELLM_BASE_URL ${config.sops.placeholder."litellm/base_url"}
        '';
      };

      "obs-websocket.json" = {
        path = "/Users/karthihegde/Library/Application Support/obs-studio/plugin_config/obs-websocket/config.json";
        owner = "karthihegde";
        mode = "0600";
        content = builtins.toJSON {
          alerts_enabled = false;
          auth_required = true;
          first_load = false;
          server_enabled = true;
          server_password = config.sops.placeholder."obs/websocket_password";
          server_port = 4455;
        };
      };
    };
  };
}
