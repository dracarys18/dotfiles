{ pkgs, ... }:

{
  vim = {
    utility = {
      oil-nvim.enable = true;
      diffview-nvim.enable = true;
    };

    terminal.toggleterm = {
      enable = true;
      setupOpts = {
        size = 70;
        open_mapping = "[[<c-\\>]]";
        hide_numbers = true;
        shade_terminals = true;
        shading_factor = "1";
        start_in_insert = true;
        persist_size = true;
        direction = "float";
        close_on_exit = true;
        float_opts = {
          border = "single";
          width = 200;
          height = 50;
          winblend = 3;
          highlights = {
            border = "Normal";
            background = "Normal";
          };
        };
      };
    };

    lsp.trouble.enable = true;

    git = {
      gitsigns = {
        enable = true;
        setupOpts.current_line_blame = true;
      };

      vim-fugitive.enable = true;
    };

    extraPlugins = {
      commentary.package = pkgs.vimPlugins.vim-commentary;
      vim-repeat.package = pkgs.vimPlugins.vim-repeat;
      vim-surround.package = pkgs.vimPlugins.vim-surround;
      abolish.package = pkgs.vimPlugins.vim-abolish;
      vim-speeddating.package = pkgs.vimPlugins.vim-speeddating;
      vim-mergetool.package = pkgs.vimPlugins.vim-mergetool;
    };
  };
}
