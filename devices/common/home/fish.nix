{ config, ... }:

{
  programs.fish = {
    enable = true;
    shellAliases = {
      cat = "bat";
      loc = "tokei";
    };
  };

  home.sessionPath = [ "${config.home.homeDirectory}/.local/bin" ];
}
