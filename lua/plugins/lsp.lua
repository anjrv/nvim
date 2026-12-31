local platform = require("config.platform")

return {
  { "smjonas/inc-rename.nvim", event = "LspAttach", cmd = "IncRename", opts = {} },
  {
    "neovim/nvim-lspconfig",
    dependencies = {
      { "mason-org/mason.nvim", enabled = platform.use_mason, opts = {} },
      { "mason-org/mason-lspconfig.nvim", enabled = platform.use_mason },
      { "j-hui/fidget.nvim", opts = {} },
      "saghen/blink.cmp",
      { "mrcjkb/rustaceanvim", version = "^6", lazy = false },
    },
    config = function()
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("user-lsp-attach", { clear = true }),
        callback = function(event)
          local map = function(keys, func, desc, mode)
            mode = mode or "n"
            vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = "LSP: " .. desc })
          end

          vim.keymap.set("n", "<leader>lr", function()
            return ":IncRename " .. vim.fn.expand("<cword>")
          end, { expr = true, buffer = event.buf, desc = "LSP: Rename with preview" })
          map("gl", vim.diagnostic.open_float, "[G]oto Diagnostics [L]ist")
          map("gra", vim.lsp.buf.code_action, "[G]oto Code [A]ction", { "n", "x" })
          map("grr", require("telescope.builtin").lsp_references, "[G]oto [R]eferences")
          map("gi", require("telescope.builtin").lsp_implementations, "[G]oto [I]mplementation")
          map("gd", require("telescope.builtin").lsp_definitions, "[G]oto [D]efinition")
          map("gD", vim.lsp.buf.declaration, "[G]oto [D]eclaration")
          map("gO", require("telescope.builtin").lsp_document_symbols, "Open Document Symbols")
          map("gW", require("telescope.builtin").lsp_dynamic_workspace_symbols, "Open Workspace Symbols")
          map("gt", require("telescope.builtin").lsp_type_definitions, "[G]oto [T]ype Definition")

          local client = vim.lsp.get_client_by_id(event.data.client_id)

          if
            client
            and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint, event.buf)
          then
            map("<leader>th", function()
              vim.lsp.inlay_hint.enable(
                not vim.lsp.inlay_hint.is_enabled({ bufnr = event.buf }),
                { bufnr = event.buf }
              )
            end, "[T]oggle Inlay [H]ints")
          end
        end,
      })

      vim.diagnostic.config({
        severity_sort = true,
        float = { border = "rounded", source = "if_many" },
        underline = { severity = vim.diagnostic.severity.ERROR },
        signs = vim.g.have_nerd_font and {
          text = {
            [vim.diagnostic.severity.ERROR] = "󰅚 ",
            [vim.diagnostic.severity.WARN] = "󰀪 ",
            [vim.diagnostic.severity.INFO] = "󰋽 ",
            [vim.diagnostic.severity.HINT] = "󰌶 ",
          },
        } or {},
      })

      local function expanded_diagnostics(enabled)
        local text = { source = "if_many", spacing = 2 }
        local lines = { current_line = true, source = "if_many" }
        if enabled then
          text.current_line = false
          if vim.fn.has("nvim-0.13") == 1 then
            lines.overflow = "wrap"
          end
        end
        vim.diagnostic.config({ virtual_text = text, virtual_lines = enabled and lines })
      end
      expanded_diagnostics(true)
      vim.keymap.set("n", "<leader>td", function()
        expanded_diagnostics(not vim.diagnostic.config().virtual_lines)
      end, { desc = "Toggle expanded diagnostics" })

      local capabilities = require("blink.cmp").get_lsp_capabilities()

      local servers = {
        ts_ls = {},
        cssls = {},
        eslint = {},
        postgres_lsp = {
          root_dir = function(bufnr, on_dir)
            require("dbee_lsp").root_dir(bufnr, on_dir)
          end,
          workspace_required = false,
        },
        lua_ls = {
          settings = {
            Lua = {
              completion = {
                callSnippet = "Replace",
              },
            },
          },
        },
      }

      if platform.is_nixos then
        servers.nil_ls = {}
      end
      for server, opts in pairs(servers) do
        opts.capabilities = vim.tbl_deep_extend("force", {}, capabilities, opts.capabilities or {})
        vim.lsp.config(server, opts)
      end

      local names = vim.tbl_keys(servers)
      if platform.use_mason then
        require("mason-lspconfig").setup({ ensure_installed = names, automatic_enable = names })
      else
        vim.lsp.enable(names)
      end
    end,
  },
  {
    "akinsho/flutter-tools.nvim",
    ft = "dart",
    event = { "BufReadPre pubspec.yaml", "BufNewFile pubspec.yaml" },
    dependencies = {
      "nvim-lua/plenary.nvim",
    },
    config = true,
    opts = {
      widget_guides = { enabled = false },
    },
  },
}
