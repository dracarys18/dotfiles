{ pkgs, inputs, ... }:

let
  catppuccin = pkgs.tmuxPlugins.mkTmuxPlugin {
    pluginName = "catppuccin";
    version = "0-unstable-pinned";
    src = inputs.tmux-catppuccin;
  };
in
{
  programs.tmux = {
    plugins = [
      {
        plugin = catppuccin;
        extraConfig = ''
          set -g @catppuccin_flavor "mocha"
          set -g @catppuccin_status_modules_right "battery cpu date_time"
          set -g @catppuccin_pane_default_text "#W"
          set -g @catppuccin_window_current_text "#W"
          set -g @catppuccin_date_time_text "%a %b/%d %r"
        '';
      }
      pkgs.tmuxPlugins.battery
      pkgs.tmuxPlugins.cpu
    ];

    extraConfig = ''
      set -sa terminal-features ',xterm-ghostty:RGB'

      set -g allow-passthrough on
    '';
  };
}
