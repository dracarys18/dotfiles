{ pkgs, ... }:

{
  vim = {
    lsp = {
      enable = true;
      lspconfig.enable = true;
      lspsaga.enable = true;

      servers = {
        lua_ls = {
          enable = true;
          settings.Lua = {
            diagnostics.globals = [ "vim" ];
            telemetry.enable = false;
            formatting.end_of_line = "lf";
          };
        };

        clangd = {
          enable = true;
          filetypes = [
            "c"
            "cpp"
            "objc"
            "objcpp"
          ];
        };

        zls = {
          enable = true;
          filetypes = [
            "zig"
            "zon"
          ];
          settings.zls = {
            enable_inlay_hints = true;
            inlay_hints_hide_redundant_param_names = true;
            enable_ast_check_diagnostics = true;
            warn_style = true;
            semantic_tokens = "partial";
          };
        };

        pylsp.enable = true;
        gopls.enable = true;
        bashls.enable = true;
        ts_ls.enable = true;
        terraformls.enable = true;
        ocamllsp.enable = true;
        nixd.enable = true;
      };
    };

    extraPackages = with pkgs; [
      lua-language-server
      clang-tools
      zls
      gopls
      bash-language-server
      typescript-language-server
      terraform-ls
      python3Packages.python-lsp-server
      nixd
    ];
  };
}
