{ config, inputs, pkgs, ... }:

{
  imports = [
    ../../../common/home
    ./programs
    ./packages.nix
    ./catppuccin.nix
    ./vesktop.nix
    ./yazi.nix
    ./mpv.nix
    ./default-apps.nix
    ./files.nix
    ./librewolf.nix
    ./llama-cpp.nix
    ./obs.nix
    ./autostart.nix
  ];

  home.username = "karthihegde";
  home.homeDirectory = "/Users/karthihegde";
  home.stateVersion = "26.05";

  targets.darwin.copyApps.enable = false;
  targets.darwin.linkApps.enable = true;

  programs.nvf.settings.vim = {
    extraPlugins.vellum = {
      package = inputs.vellum.packages.${pkgs.stdenv.hostPlatform.system}.default;
      setup = "require('vellum').setup({})";
    };
    extraPackages = [ pkgs.nodejs ];
  };

  _module.args.writable =
    path: config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/${path}";
}
