{ inputs, ... }:

{
  imports = [
    inputs.nvf.homeModules.default
    ./bat.nix
    ./direnv.nix
    ./eza.nix
    ./fish.nix
    ./fzf.nix
    ./git.nix
    ./packages.nix
    ./starship.nix
    ./tmux.nix
    ./zoxide.nix
  ];

  programs.nvf = {
    enable = true;
    defaultEditor = true;
    settings = {
      imports = [ ../nvim ];
      vim = {
        viAlias = true;
        vimAlias = true;
      };
    };
  };
}
