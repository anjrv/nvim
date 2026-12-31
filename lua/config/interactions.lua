local events = { "TextYankPost" }
if vim.fn.exists("##TextPutPost") == 1 and vim.hl.hl_op then
  table.insert(events, "TextPutPost")
end
vim.api.nvim_create_autocmd(events, {
  group = vim.api.nvim_create_augroup("user-highlight-operations", { clear = true }),
  callback = function()
    local highlight = vim.hl.hl_op or vim.hl.on_yank
    highlight({ timeout = 150 })
  end,
})

Snacks.toggle.option("wrap"):map("<leader>tw")
Snacks.toggle.option("spell"):map("<leader>ts")
Snacks.toggle.option("relativenumber", { name = "Relative numbers" }):map("<leader>tr")
Snacks.toggle.option("conceallevel", { name = "Conceal", on = 2, off = 0 }):map("<leader>tc")
Snacks.toggle.indent():map("<leader>ti")
Snacks.toggle.zen():map("<leader>tz")
