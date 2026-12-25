{ pkgs, ... }:

{
  vim.treesitter = {
    enable = true;
    indent.enable = false;

    grammars = with pkgs.vimPlugins.nvim-treesitter.grammarPlugins; [
      bash
      c
      cmake
      cpp
      css
      fish
      go
      gomod
      gowork
      html
      json
      lua
      make
      markdown
      markdown_inline
      nix
      ocaml
      python
      rust
      terraform
      toml
      typescript
      typst
      vim
      yaml
      zig
    ];

    queries = [
      {
        type = "injections";
        loadtype = "overwrite";
        filetypes = [ "markdown" ];
        query = builtins.readFile ../queries/markdown/injections.scm;
      }
    ];
  };
}
