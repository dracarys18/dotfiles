{ pkgs, ... }:

{
  home.packages = with pkgs; [
    fastfetch
    gh
    glow
    jq
    ripgrep
    tokei
    wget
  ];
}
