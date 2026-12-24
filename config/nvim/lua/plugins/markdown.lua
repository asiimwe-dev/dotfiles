-- ~/.config/nvim/lua/plugins/markdown.lua
-- LazyVim's markdown extra registers `.mdx` in on_very_lazy, which is too late
-- for filetype-triggered plugin specs on the first file. Register it while
-- specs are still loading so `ft = { "markdown.mdx" }` below and LazyVim's own
-- extra both work on startup.
vim.filetype.add({ extension = { mdx = "markdown.mdx" } })

return {
	{
		"yousefhadder/markdown-plus.nvim",
		ft = { "markdown", "markdown.mdx" },
		opts = {
			filetypes = { "markdown", "markdown.mdx" },
			keymaps = { enabled = true },
			list = {
				whitespace = "single",
				checkbox_completion = { enabled = false },
				checkbox_sync = false,
			},
		},
	},
	{
		"MeanderingProgrammer/render-markdown.nvim",
		ft = { "markdown.mdx" },
		opts = function(_, opts)
			opts.checkbox = opts.checkbox or {}
			opts.checkbox.enabled = true
		end,
	},
}
