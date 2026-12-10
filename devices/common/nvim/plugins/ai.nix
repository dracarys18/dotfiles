{ pkgs, ... }:

{
  vim.extraPlugins = {
    minuet = {
      package = pkgs.vimPlugins.minuet-ai-nvim;
      setup = ''
        require("minuet").setup({
          provider = "openai_compatible",
          request_timeout = 20,
          debounce = 400,
          throttle = 1000,
          n_completions = 1,
          context_window = 2048,
          provider_options = {
            openai_compatible = {
              api_key = function()
                return "local"
              end,
              name = "llama.cpp",
              end_point = "http://127.0.0.1:8080/v1/chat/completions",
              model = "qwen3.5-4b-q4_k_m",
              optional = {
                max_tokens = 160,
                top_p = 0.9,
                chat_template_kwargs = { enable_thinking = false },
              },
            },
          },
        })
      '';
    };

    codecompanion = {
      package = pkgs.vimPlugins.codecompanion-nvim;
      setup = ''
        require("codecompanion").setup({
          adapters = {
            http = {
              llama_cpp = function()
                return require("codecompanion.adapters").extend("openai_compatible", {
                  env = {
                    url = "http://127.0.0.1:8080/v1",
                    api_key = "local",
                  },
                  schema = {
                    model = { default = "qwen3.5-4b-q4_k_m" },
                  },
                })
              end,
            },
          },
          interactions = {
            inline = { adapter = "llama_cpp" },
          },
        })
      '';
    };
  };
}
