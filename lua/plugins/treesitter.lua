return {
  {
    "nvim-treesitter/nvim-treesitter-context",
    event = { "BufReadPost", "BufNewFile" },
    opts = {
      max_lines = 3,
      min_window_height = 16,
      on_attach = function(buf)
        return vim.bo[buf].buftype == "" and vim.bo[buf].filetype ~= "bigfile"
      end,
    },
  },
  {
    "nvim-treesitter/nvim-treesitter",
    lazy = false,
    branch = "main",
    build = ":TSUpdate",
    dependencies = {
      { "folke/ts-comments.nvim", opts = {} },
    },
    config = function()
      local treesitter = require("nvim-treesitter")
      treesitter.setup({})

      local function enable_treesitter(buf)
        if
          not vim.api.nvim_buf_is_loaded(buf)
          or vim.bo[buf].buftype ~= ""
          or vim.bo[buf].filetype == "bigfile"
        then
          return
        end
        local parser = vim.treesitter.get_parser(buf)
        if not parser then
          return
        end
        if not vim.treesitter.highlighter.active[buf] then
          vim.treesitter.start(buf)
        end
        if vim.bo[buf].filetype == "ruby" then
          vim.bo[buf].syntax = "ruby"
        elseif vim.treesitter.query.get(parser:lang(), "indents") then
          vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
        vim.api.nvim_buf_call(buf, function()
          vim.wo.foldmethod = "expr"
          vim.wo.foldexpr = "v:lua.vim.treesitter.foldexpr()"
        end)
      end

      vim.api.nvim_create_autocmd({ "FileType", "BufWinEnter" }, {
        group = vim.api.nvim_create_augroup("user-treesitter", { clear = true }),
        callback = function(event)
          enable_treesitter(event.buf)
        end,
      })

      local languages = {
        "bash",
        "diff",
        "html",
        "css",
        "lua",
        "luadoc",
        "markdown",
        "markdown_inline",
        "query",
        "vim",
        "vimdoc",
        "scala",
        "dart",
        "rust",
        "nix",
        "javascript",
        "typescript",
        "tsx",
        "json",
        "yaml",
        "java",
        "ruby",
      }
      -- Respect parsers provided by Neovim or the system (including Nix).
      local missing = vim.tbl_filter(function(lang)
        return #vim.api.nvim_get_runtime_file("parser/" .. lang .. ".*", false) == 0
      end, languages)
      if #missing == 0 then
        return
      end
      treesitter.install(missing):await(vim.schedule_wrap(function(err)
        if err then
          vim.notify("Tree-sitter installation failed: " .. tostring(err), vim.log.levels.ERROR)
          return
        end
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
          if vim.api.nvim_buf_is_loaded(buf) and not vim.treesitter.highlighter.active[buf] then
            enable_treesitter(buf)
          end
        end
      end))
    end,
  },

  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    event = "VeryLazy",

    branch = "main",

    keys = function()
      local keys = {}
      for key, capture in pairs({ f = "@function.outer", a = "@parameter.outer", s = "@block.outer" }) do
        for prefix, direction in pairs({ ["["] = "previous", ["]"] = "next" }) do
          for _, edge in ipairs({ "start", "end" }) do
            local method = "goto_" .. direction .. "_" .. edge
            table.insert(keys, {
              prefix .. (edge == "end" and key:upper() or key),
              function()
                require("nvim-treesitter-textobjects.move")[method](capture, "textobjects")
              end,
              desc = direction .. " " .. capture:match("%w+") .. " " .. edge,
              mode = { "n", "x", "o" },
            })
          end
        end
      end
      for lhs, direction in pairs({ gan = "next", gap = "previous" }) do
        table.insert(keys, {
          lhs,
          function()
            require("nvim-treesitter-textobjects.swap")["swap_" .. direction]("@parameter.inner")
          end,
          desc = "Swap " .. direction .. " argument",
        })
      end
      return keys
    end,
    opts = {},
  },
}
