return {
  { "NMAC427/guess-indent.nvim", opts = {} },
  {
    "nvim-mini/mini.surround",
    main = "mini.surround",
    opts = {
      -- Keep s available for substitute and DiffBandit's stage action.
      mappings = {
        add = "gsa",
        delete = "gsd",
        replace = "gsr",
        find = "gsf",
        find_left = "gsF",
        highlight = "gsh",
      },
    },
  },
  {
    "folke/persistence.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {},
    keys = {
      {
        "<leader>ss",
        function()
          require("persistence").load()
        end,
        desc = "Restore project session",
      },
      {
        "<leader>sS",
        function()
          require("persistence").select()
        end,
        desc = "Select session",
      },
    },
  },
  {
    "CoreyKaylor/diffbandit.nvim",
    cmd = { "DiffBandit", "DiffBanditLaunch" },
    -- Keep Space available as the leader in the file list and commit editor.
    opts = {
      git = { panel = { keys = { toggle_stage = "s", toggle_amend = "A" } } },
    },
    keys = {
      { "<leader>lg", "<cmd>DiffBandit commit<cr>", desc = "Git staging and commit" },
      { "<leader>gg", "<cmd>DiffBandit commit<cr>", desc = "Staging and commit" },
      { "<leader>gd", "<cmd>DiffBandit git<cr>", desc = "Diff all changes" },
      { "<leader>gf", "<cmd>DiffBandit current<cr>", desc = "Diff current file" },
      { "<leader>gl", "<cmd>DiffBandit log<cr>", desc = "Commit history" },
      { "<leader>gb", "<cmd>DiffBandit branches<cr>", desc = "Branches" },
      { "<leader>gs", "<cmd>DiffBandit stashes<cr>", desc = "Stashes" },
    },
  },
  {
    "folke/which-key.nvim",
    event = "VimEnter",
    opts = {
      delay = 500,
      icons = { mappings = vim.g.have_nerd_font },
      spec = {
        { "<leader>b", group = "Buffers" },
        { "<leader>h", group = "Git hunks", mode = { "n", "x" } },
        { "gs", group = "Surround", mode = { "n", "x" } },
        { "<leader>f", group = "Find" },
        { "<leader>g", group = "Git" },
        { "<leader>s", group = "Search and sessions" },
        { "<leader>t", group = "Toggle" },
        { "<leader>l", group = "Language" },
        { "<leader>d", group = "Debug" },
      },
    },
  },
  {
    "nvim-telescope/telescope.nvim",
    event = "VimEnter",
    dependencies = {
      "nvim-lua/plenary.nvim",
      {
        "nvim-telescope/telescope-fzf-native.nvim",

        build = "make",

        cond = function()
          return vim.fn.executable("make") == 1
        end,
      },
      { "nvim-telescope/telescope-ui-select.nvim" },

      { "nvim-tree/nvim-web-devicons", enabled = vim.g.have_nerd_font },
    },
    config = function()
      local actions = require("telescope.actions")
      local icons = require("icons")

      require("telescope").setup({
        defaults = {
          prompt_prefix = icons.symbol_kinds.Telescope,
          selection_caret = icons.symbol_kinds.Selection,
          path_display = { "smart" },
          file_ignore_patterns = { "%.git/", "node_modules" },
          mappings = {
            i = {
              ["<Down>"] = actions.cycle_history_next,
              ["<Up>"] = actions.cycle_history_prev,
              ["<C-j>"] = actions.move_selection_next,
              ["<C-k>"] = actions.move_selection_previous,
              ["<Esc>"] = actions.close,
            },
          },
        },
        extensions = {
          ["ui-select"] = {
            require("telescope.themes").get_dropdown(),
          },
        },
      })

      pcall(require("telescope").load_extension, "fzf")
      pcall(require("telescope").load_extension, "ui-select")

      local builtin = require("telescope.builtin")
      vim.keymap.set("n", "<leader>fh", builtin.help_tags, { desc = "[F]ind [H]elp" })
      vim.keymap.set("n", "<leader>fk", builtin.keymaps, { desc = "[F]ind [K]eymaps" })
      vim.keymap.set("n", "<leader>ff", builtin.find_files, { desc = "[F]ind [F]iles" })
      vim.keymap.set("n", "<leader>fs", builtin.builtin, { desc = "[F]ind [S]elect Telescope" })
      vim.keymap.set("n", "<leader>fw", builtin.grep_string, { desc = "[F]ind current [W]ord" })
      vim.keymap.set("n", "<leader>ft", builtin.live_grep, { desc = "[F]ind by [G]rep" })
      vim.keymap.set("n", "<leader>fd", builtin.diagnostics, { desc = "[F]ind [D]iagnostics" })
      vim.keymap.set("n", "<leader>fr", builtin.resume, { desc = "[F]ind [R]esume" })
      vim.keymap.set("n", "<leader>f.", builtin.oldfiles, { desc = '[F]ind Recent Files ("." for repeat)' })
      vim.keymap.set("n", "<leader><leader>", builtin.buffers, { desc = "[ ] Find existing buffers" })

      vim.keymap.set("n", "<leader>/", function()
        builtin.current_buffer_fuzzy_find(require("telescope.themes").get_dropdown({
          winblend = 10,
          previewer = false,
        }))
      end, { desc = "[/] Fuzzily search in current buffer" })

      vim.keymap.set("n", "<leader>s/", function()
        builtin.live_grep({
          grep_open_files = true,
          prompt_title = "Live Grep in Open Files",
        })
      end, { desc = "[F]ind [/] in Open Files" })

      vim.keymap.set("n", "<leader>sn", function()
        builtin.find_files({ cwd = vim.fn.stdpath("config") })
      end, { desc = "[F]ind [N]eovim files" })
    end,
  },

  {
    "ahmedkhalf/project.nvim",
    dependencies = { "nvim-telescope/telescope.nvim" },
    config = function()
      require("project_nvim").setup({
        detection_methods = { "pattern" },
        patterns = {
          ".git",
          "_darcs",
          ".hg",
          ".bzr",
          ".svn",
          "Makefile",
          "package.json",
          "Cargo.toml",
          "build.sbt",
          "pubspec.yaml",
        },
      })
      require("telescope").load_extension("projects")
    end,
  },
  {
    "folke/todo-comments.nvim",
    event = "VimEnter",
    dependencies = { "nvim-lua/plenary.nvim" },
    opts = { signs = false },
  },
}
