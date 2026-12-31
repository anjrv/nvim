return {
  {
    "lewis6991/gitsigns.nvim",
    opts = {
      on_attach = function(buf)
        local gs = require("gitsigns")
        local function map(lhs, action, desc, mode)
          vim.keymap.set(mode or "n", lhs, action, { buffer = buf, desc = desc })
        end

        -- DiffBandit owns its local navigation. Native diff windows use built-in motions.
        local existing = {}
        for _, mapping in ipairs(vim.api.nvim_buf_get_keymap(buf, "n")) do
          existing[mapping.lhs] = true
        end
        for key, direction in pairs({ ["]c"] = "next", ["[c"] = "prev" }) do
          if not existing[key] then
            map(key, function()
              if vim.wo.diff then
                vim.cmd.normal({ vim.v.count1 .. key, bang = true })
              else
                gs.nav_hunk(direction)
              end
            end, "Go to " .. direction .. " hunk")
          end
        end

        map("<leader>hs", gs.stage_hunk, "Stage or unstage hunk")
        map("<leader>hr", gs.reset_hunk, "Reset hunk")
        map("<leader>hs", function()
          gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
        end, "Stage selected lines", "x")
        map("<leader>hr", function()
          gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
        end, "Reset selected lines", "x")
        map("<leader>hp", gs.preview_hunk_inline, "Preview hunk inline")
        map("<leader>hb", gs.blame_line, "Blame line")
        map("<leader>hd", gs.diffthis, "Diff against index")
        map("<leader>tb", gs.toggle_current_line_blame, "Toggle line blame")
        map("ih", gs.select_hunk, "Select Git hunk", { "o", "x" })
      end,
    },
  },
}
