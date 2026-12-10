{ pkgs, ... }:

{
  home.packages = with pkgs; [
    fd
    yq

    btop
    ncdu
    tree
    file
    less

    rsync
    unzip
    zip
    curl
    openssl

    git
    delta
  ];
}
