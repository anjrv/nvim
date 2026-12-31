return {
  {
    "stevearc/conform.nvim",
    event = { "BufReadPre", "BufNewFile" },
    cmd = { "ConformInfo" },
    config = function()
      local conf = require("conform")

      conf.setup({
        formatters_by_ft = {
          javascript = { "prettier" },
          typescript = { "prettier" },
          javascriptreact = { "prettier" },
          typescriptreact = { "prettier" },
          css = { "prettier" },
          html = { "prettier" },
          json = { "prettier" },
          yaml = { "prettier" },
          markdown = { "prettier" },
        },
      })

      vim.keymap.set({ "n", "v" }, "<leader>lf", function()
        conf.format({
          lsp_format = "fallback",
          async = false,
          timeout_ms = 2000,
        })
      end, { desc = "[L]anguage [F]ormat file or range (in visual mode)" })
    end,
  },
}
