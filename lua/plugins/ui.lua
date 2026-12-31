return {
  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    keys = {
      {
        "<leader>tt",
        function()
          Snacks.terminal.toggle(nil, {
            win = {
              position = "float",
              width = 0.8,
              height = 0.8,
              border = "rounded",
              keys = {
                term_normal = {
                  "<Esc>",
                  function(win)
                    win:hide()
                  end,
                  mode = "t",
                  expr = false,
                  desc = "Hide terminal",
                },
              },
            },
          })
        end,
        desc = "Toggle floating terminal",
      },
      {
        "<leader>lg",
        function()
          Snacks.lazygit()
        end,
        desc = "LazyGit",
      },
      {
        "<leader>bz",
        function()
          Snacks.zen()
        end,
        desc = "Toggle Zen Mode",
        mode = "n",
      },
    },
    opts = {
      bigfile = { enabled = true },
      dashboard = {
        preset = {

          keys = {
            {
              icon = " ",
              key = "f",
              desc = "Find File",
              action = ":lua Snacks.dashboard.pick('files')",
            },
            { icon = " ", key = "n", desc = "New File", action = ":ene | startinsert" },
            {
              icon = " ",
              key = "g",
              desc = "Find Text",
              action = ":lua Snacks.dashboard.pick('live_grep')",
            },
            {
              icon = " ",
              key = "r",
              desc = "Recent Files",
              action = ":lua Snacks.dashboard.pick('oldfiles')",
            },
            {
              icon = " ",
              key = "c",
              desc = "Config",
              action = ":lua Snacks.dashboard.pick('files', {cwd = vim.fn.stdpath('config')})",
            },
            { icon = " ", key = "s", desc = "Restore Session", section = "session" },
            {
              icon = "󰒲 ",
              key = "l",
              desc = "Lazy",
              action = ":Lazy",
              enabled = package.loaded.lazy ~= nil,
            },
            { icon = " ", key = "q", desc = "Quit", action = ":qa" },
          },
          header = [[
                                                      
               ████ ██████           █████      ██
              ███████████             █████ 
              █████████ ███████████████████ ███   ███████████
             █████████  ███    █████████████ █████ ██████████████
            █████████ ██████████ █████████ █████ █████ ████ █████
          ███████████ ███    ███ █████████ █████ █████ ████ █████
         ██████  █████████████████████ ████ █████ █████ ████ ██████
      ]],
        },
        sections = {
          { section = "header" },
          {
            section = "keys",
            indent = 1,
            padding = 1,
          },
          { section = "recent_files", icon = " ", title = "Recent Files", indent = 3, padding = 2 },
          { section = "startup" },
        },
      },
      explorer = { enabled = false },
      indent = { enabled = true },
      input = { enabled = true },
      picker = { enabled = false },
      notifier = { enabled = true },
      quickfile = { enabled = true },
      scope = { enabled = true },
      scroll = { enabled = true },
      statuscolumn = { enabled = true },
      words = { enabled = true },
      zen = {
        enabled = true,
        toggles = {

          dim = true,
          git_signs = false,
          diagnostics = false,
          line_number = false,
          relative_number = false,
          signcolumn = "no",
          indent = false,
        },
      },
    },
  },

  {
    "folke/noice.nvim",
    dependencies = {
      "MunifTanjim/nui.nvim",
    },
    opts = {
      lsp = {
        progress = { enabled = false },
        message = { enabled = false },
        override = {
          ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
          ["vim.lsp.util.stylize_markdown"] = true,
        },
      },
      presets = {
        bottom_search = true,
        command_palette = true,
        long_message_to_split = true,
        inc_rename = false,
        lsp_doc_border = true,
      },
    },
  },

  {
    "folke/trouble.nvim",
    opts = {},
    cmd = "Trouble",
    keys = {
      {
        "<leader>xx",
        "<cmd>Trouble diagnostics toggle<cr>",
        desc = "Diagnostics (Trouble)",
      },
      {
        "<leader>xX",
        "<cmd>Trouble diagnostics toggle filter.buf=0<cr>",
        desc = "Buffer Diagnostics (Trouble)",
      },
      {
        "<leader>cs",
        "<cmd>Trouble symbols toggle focus=false<cr>",
        desc = "Symbols (Trouble)",
      },
      {
        "<leader>cl",
        "<cmd>Trouble lsp toggle focus=false win.position=right<cr>",
        desc = "LSP Definitions / references / ... (Trouble)",
      },
      {
        "<leader>xL",
        "<cmd>Trouble loclist toggle<cr>",
        desc = "Location List (Trouble)",
      },
      {
        "<leader>xQ",
        "<cmd>Trouble qflist toggle<cr>",
        desc = "Quickfix List (Trouble)",
      },
    },
  },

  {
    "nvim-neo-tree/neo-tree.nvim",
    version = "*",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-tree/nvim-web-devicons",
      "MunifTanjim/nui.nvim",
    },
    lazy = false,
    keys = {
      { "<leader>e", ":Neotree toggle<CR>", desc = "Toggle Neo-tree", silent = true },
    },
    opts = {
      buffers = { show_unloaded = true },
      default_component_configs = {
        created = { enabled = true, required_width = 110 },
        git_status = { symbols = { added = "", modified = "" } },
        icon = { folder_empty = "󰜌" },
        indent = { indent_size = 1 },
        modified = { symbol = "[+]" },
        type = { required_width = 122 },
      },
      filesystem = {
        follow_current_file = { enabled = true, leave_dirs_open = true },
        hijack_netrw_behavior = "open_current",
        window = { mappings = { ["<c-x>"] = "clear_filter" } },
      },
      git_status = { window = { position = "float" } },
      open_files_do_not_replace_types = { "terminal", "trouble", "qf" },
      popup_border_style = "rounded",
      window = { mappings = { i = "show_file_details" } },
    },
  },
  {
    "Mofiqul/dracula.nvim",
    priority = 1000,
    config = function()
      require("dracula").setup({ italic_comment = false, transparent_bg = true })
      vim.cmd.colorscheme("dracula")
    end,
  },
  {
    "akinsho/bufferline.nvim",
    dependencies = "nvim-tree/nvim-web-devicons",
    opts = {},
  },
}
