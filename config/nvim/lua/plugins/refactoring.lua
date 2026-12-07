-- ~/.config/nvim/lua/plugins/refactoring.lua
return {
	{
		"ThePrimeagen/refactoring.nvim",
		dependencies = {
			"nvim-lua/plenary.nvim",
			"nvim-treesitter/nvim-treesitter",
			-- Neovim 0.12 doesn't ship vim.async yet; refactoring.nvim needs
			-- this shim until 0.13.
			"lewis6991/async.nvim",
		},
		config = function()
			require("refactoring").setup()
		end,
		keys = {
			-- In Visual Mode, press <leader>r to pick an extraction action
			{
				"<leader>r",
				function()
					require("refactoring").select_refactor()
				end,
				mode = "x",
				desc = "Refactor Selection",
			},
		},
	},
}
