-- ~/.config/nvim/lua/plugins/which-key.lua
return {
	{
		"folke/which-key.nvim",
		opts = {
			spec = {
				{ "<leader>F", group = "flutter" },
				{ "<leader>P", group = "preview" },
				{ "<leader>a", group = "actions" },
				{ "<leader>h", group = "history" },
				{ "<leader>j", group = "java" },
				{ "<leader>z", group = "zk" },
			},
		},
	},
}
