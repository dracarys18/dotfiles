{ pkgs, ... }:

{
  vim = {
    globals = {
      zig_fmt_parse_errors = 0;
      zig_fmt_autosave = 1;
    };

    extraPlugins = {
      rustaceanvim.package = pkgs.vimPlugins.rustaceanvim;
      zig-vim.package = pkgs.vimPlugins.zig-vim;
      guihua.package = pkgs.vimPlugins.guihua-lua;
      d2.package = pkgs.vimPlugins.d2-vim;

      go-nvim = {
        package = pkgs.vimPlugins.go-nvim;
        setup = ''
          require('go').setup({
            lsp_goimports = true,
            textobjects = false,
          })

          local function refuse(bin)
            if bin and vim.fn.executable(bin) == 1 then return true end
            vim.notify((bin or 'Go tools') .. ' not installed: add it to home.packages in ~/dotfiles', vim.log.levels.WARN)
            return false
          end
          local installer = require('go.install')
          for _, name in ipairs({ 'install', 'update', 'update_sync', 'install_all', 'install_all_sync', 'update_all', 'update_all_sync' }) do
            installer[name] = refuse
          end
        '';
      };
    };
  };
}
