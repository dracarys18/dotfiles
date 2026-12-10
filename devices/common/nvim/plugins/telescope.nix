{ pkgs, ... }:

{
  vim.telescope = {
    enable = true;

    setupOpts = {
      defaults = {
        initial_mode = "insert";
        color_devicons = true;
      };
    };

    extensions = [
      {
        name = "fzf";
        packages = [ pkgs.vimPlugins.telescope-fzf-native-nvim ];
        setup.fzf = {
          fuzzy = true;
          override_generic_sorter = true;
          override_file_sorter = true;
          case_mode = "smart_case";
        };
      }
      {
        name = "ui-select";
        packages = [ pkgs.vimPlugins.telescope-ui-select-nvim ];
      }
    ];
  };
}
