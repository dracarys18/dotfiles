{ lib, ... }:

{
  vim.autocomplete.blink-cmp = {
    enable = true;
    setupOpts = {
      keymap = {
        preset = "super-tab";
        "<CR>" = [
          "accept"
          "fallback"
        ];
        "<A-y>" = [
          (lib.generators.mkLuaInline ''
            function(cmp)
              return require("minuet").make_blink_map()[1](cmp)
            end
          '')
        ];
      };
      appearance.nerd_font_variant = "mono";
      sources = {
        default = lib.mkForce [
          "lsp"
          "path"
          "buffer"
          "snippets"
          "minuet"
        ];
        providers.minuet = {
          name = "minuet";
          module = "minuet.blink";
          async = true;
          timeout_ms = 5000;
          score_offset = 50;
        };
      };
      completion = {
        documentation = {
          auto_show = true;
          auto_show_delay_ms = 200;
        };
        ghost_text.enabled = true;
        trigger.prefetch_on_insert = false;
      };
      signature.enabled = true;
    };
  };
}
