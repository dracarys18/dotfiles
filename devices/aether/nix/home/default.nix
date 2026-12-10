{ inputs, ... }:

{
  imports = [
    ../../../common/home
    ./packages.nix
  ];

  home.username = "karthihegde";
  home.homeDirectory = "/home/karthihegde";
  home.stateVersion = "26.05";
}
