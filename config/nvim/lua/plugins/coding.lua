-- ~/.config/nvim/lua/plugins/coding.lua
return {
	-- Disable LazyVim's default mini.pairs (updated repository namespace)
	{ "nvim-mini/mini.pairs", enabled = false },

	-- Debugging is provided by lazyvim.plugins.extras.dap.core; the Python
	-- extra wires nvim-dap-python/debugpy, and Flutter uses flutter-tools' DAP
	-- integration. No language debugger is disabled here.

	-- Auto-close & auto-rename HTML/JSX/XML tags
	{
		"windwp/nvim-ts-autotag",
		event = "LazyFile",
		opts = {},
	},

	-- Auto-pairs for brackets and quotes while typing. This part is
	-- independent of the completion engine — it just pairs (), [], {}, "",
	-- '' as you type, regardless of what's providing completions.
	{
		"windwp/nvim-autopairs",
		event = "InsertEnter",
		opts = {
			check_ts = true,
			ts_config = {
				lua = { "string" },
				javascript = { "template_string" },
			},
		},
	},

	-- Auto-insert parens after accepting a function completion. The old
	-- nvim-autopairs + nvim-cmp confirm hook was a silent no-op on this
	-- config (it uses blink.cmp, not nvim-cmp). blink.cmp's native
	-- equivalent, driven by LSP semantic tokens, is LazyVim's documented
	-- recommended setting:
	{
		"saghen/blink.cmp",
		opts = {
			completion = {
				accept = {
					auto_brackets = { enabled = true },
				},
				ghost_text = {
					-- Blink's inline preview is only useful while Copilot is
					-- off. With both on, copilot.lua's hide_during_completion
					-- can't see blink's floating menu (it only checks
					-- pumvisible()), so the two ghost texts draw over each
					-- other at the cursor.
					enabled = function()
						local ok, ai = pcall(require, "config.ai")
						return not (ok and ai.is_active())
					end,
					-- Menu open: the selected item is already previewed there.
					show_with_menu = false,
				},
				-- Keep the menu snappy on huge result sets (default 200).
				list = { max_items = 100 },
				-- Give the selection a beat longer before the docs popup opens.
				documentation = { auto_show_delay_ms = 500 },
			},
			-- The prebuilt frizbee library is present; fail loud instead of
			-- silently falling back to the slower Lua matcher.
			fuzzy = { implementation = "rust" },
		},
	},
}
