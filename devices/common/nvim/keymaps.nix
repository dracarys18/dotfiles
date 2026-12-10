{ lib, ... }:

let
  lua = mode: key: code: {
    inherit mode key;
    action = lib.generators.mkLuaInline "function() ${code} end";
  };

  map = mode: key: action: {
    inherit mode key action;
  };

  trouble = key: command: desc: {
    mode = "n";
    inherit key desc;
    action = "<cmd>Trouble ${command}<cr>";
  };
in
{
  vim = {
    lsp.mappings = {
      hover = "K";
      goToDefinition = "<C-k>";
      listImplementations = "gi";
      renameSymbol = "gn";
      format = "F";
    };

    keymaps = [
      (map [ "n" "v" ] "<Space>" "<Nop>")

      (map "n" "<F2>" "<cmd>set number! relativenumber!<cr>")

      (map "n" "<F5>" "<cmd>DapContinue<cr>")
      (map "n" "<F10>" "<cmd>DapStepOver<cr>")
      (map "n" "<F11>" "<cmd>DapStepInto<cr>")
      (map "n" "<F12>" "<cmd>DapStepOut<cr>")
      (map "n" "<leader>bb" "<cmd>DapToggleBreakpoint<cr>")
      (lua "n" "<leader>B" "require('dap').set_breakpoint(vim.fn.input('Breakpoint condition: '))")
      (lua "n" "<leader>lp" "require('dap').set_breakpoint(nil, nil, vim.fn.input('Log point message: '))")
      (map "n" "<leader>dr" "<cmd>DapToggleRepl<cr>")
      (lua "n" "<leader>dl" "require('dap').run_last()")
      (lua "n" "<leader>dd" "require('dapui').toggle()")

      (map "n" "<leader><leader>" "<c-^>")
      (map "n" "<leader>n" "<cmd>bnext<cr>")
      (map "n" "<leader>p" "<cmd>bprev<cr>")
      (map "n" "<leader>q" "<cmd>bw<cr>")
      (map "n" "<leader>v" "<cmd>Oil<cr>")

      (map "n" "<leader>ff" "<cmd>Telescope find_files<cr>")
      (map "n" "<leader>gg" "<cmd>Telescope live_grep<cr>")
      (map "n" "<leader>;" "<cmd>Telescope buffers<cr>")
      (map "n" "<leader>fh" "<cmd>Telescope help_tags<cr>")
      (map "n" "<leader>l" "<cmd>Telescope lsp_references include_current_line=true fname_width=40<cr>")
      (map "n" "<leader>i" "<cmd>Telescope lsp_incoming_calls fname_width=40<cr>")
      (map "n" "<C-c>" "<cmd>Telescope commands<cr>")

      (map "n" "<leader>gB" "<cmd>Git blame<cr>")
      (map "n" "vff" "<cmd>vertical Gdiffsplit<cr>")
      (map "n" "vff!" "<cmd>vertical Gdiffsplit!<cr>")

      (map "n" "<leader>rd" "<cmd>RustLsp debuggables<cr>")
      (map "n" "<leader>rr" "<cmd>RustLsp runnables<cr>")

      (map "n" "gt" ":BufferLineMoveNext<cr>")
      (map "n" "gT" ":BufferLineMovePrev<cr>")
      (map "n" "<C-W>%" "<cmd>vsplit<cr>")
      (map "n" "<leader>\"" "\"+")

      (trouble "<leader>o" "diagnostics toggle" "Diagnostics")
      (trouble "<leader>xX" "diagnostics toggle filter.buf=0" "Buffer Diagnostics")
      (trouble "<leader>cs" "symbols toggle focus=false" "Symbols")
      (trouble "<leader>cl" "lsp toggle focus=false win.position=right" "LSP Definitions")
      (trouble "<leader>xL" "loclist toggle" "Location List")
      (trouble "<leader>xQ" "qflist toggle" "Quickfix List")

      (map "i" "<C-j>" "<ESC>")
      (map "i" "<C-c>" "<cmd>Telescope commands<cr>")

      (map "n" "<leader>m" "<cmd>silent !mpcfzf<cr>")

      {
        mode = "n";
        key = "<leader>cA";
        action = "<cmd>CodeCompanionActions<cr>";
        desc = "AI actions";
      }
    ];
  };
}
