local platform = require("config.platform")

return {
  {
    "kndndrj/nvim-dbee",
    keys = {
      {
        "<leader>D",
        function()
          require("dbee_iam").toggle()
        end,
        desc = "Toggle Database Explorer",
      },
    },
    cmd = { "DbeeIamRefresh" },
    dependencies = {
      "MunifTanjim/nui.nvim",
    },
    build = function()
      require("dbee").install(platform.is_nixos and "go" or nil)
    end,
    config = function()
      require("dbee_iam").setup()
    end,
  },
}
