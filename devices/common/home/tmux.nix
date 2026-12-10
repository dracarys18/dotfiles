{ config, lib, ... }:

{
  home.sessionVariables.TMUX_TMPDIR =
    lib.mkForce "${config.home.homeDirectory}/.local/state";

  programs.tmux = {
    enable = true;
    prefix = "C-s";
    keyMode = "vi";
    mouse = true;
    sensibleOnTop = false;
    terminal = "tmux-256color";
    clock24 = true;

    extraConfig = ''
      bind r source-file ~/.config/tmux/tmux.conf
      set -g status-keys vi

      bind h previous-window
      bind l next-window
      bind K confirm kill-window
      bind H split-window -h
      bind V split-window -v
      bind-key n command-prompt 'rename-window "%%"'
      bind-key N command-prompt 'rename-session "%%"'

      set -g extended-keys on
      set -g extended-keys-format csi-u
    '';
  };
}
