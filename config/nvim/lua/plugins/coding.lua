-- ~/.config/nvim/lua/plugins/coding.lua
local function is_markdown_buffer(bufnr)
	local ft = vim.bo[bufnr or 0].filetype
	return ft == "markdown" or ft == "markdown.mdx"
end

local function in_insert_mode()
	return vim.api.nvim_get_mode().mode:sub(1, 1) == "i"
end

local function termcodes(keys)
	return vim.api.nvim_replace_termcodes(keys, true, true, true)
end

local function install_markdown_bs(bufnr)
	bufnr = bufnr or vim.api.nvim_get_current_buf()
	if not vim.api.nvim_buf_is_valid(bufnr) or not is_markdown_buffer(bufnr) then
		return
	end
	vim.keymap.set("i", "<BS>", function()
		if require("markdown-plus").in_list_context("backspace") then
			return termcodes("<Plug>(MarkdownPlusListBackspace)")
		end
		return require("nvim-autopairs").autopairs_bs()
	end, {
		buffer = bufnr,
		expr = true,
		silent = true,
		replace_keycodes = false,
		desc = "markdown-plus list backspace + autopairs",
	})
end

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
		config = function(_, opts)
			local autopairs = require("nvim-autopairs")
			autopairs.setup(opts)

			-- autopairs maps <BS> on attach and re-attaches on buffer events.
			-- Wrap it so Markdown also gets markdown-plus list-marker deletion.
			local on_attach = autopairs.on_attach
			autopairs.on_attach = function(bufnr)
				on_attach(bufnr)
				install_markdown_bs(bufnr)
			end
			for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
				if vim.api.nvim_buf_is_loaded(bufnr) then
					install_markdown_bs(bufnr)
				end
			end
		end,
	},

	-- Auto-insert parens after accepting a function completion. The old
	-- nvim-autopairs + nvim-cmp confirm hook was a silent no-op on this
	-- config (it uses blink.cmp, not nvim-cmp). blink.cmp's native
	-- equivalent, driven by LSP semantic tokens, is LazyVim's documented
	-- recommended setting:
	{
		"saghen/blink.cmp",
		opts = function(_, opts)
			opts = vim.tbl_deep_extend("force", opts or {}, {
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
			})

			-- Compose markdown-plus list keys with blink completion and
			-- autopairs. Returning termcoded keys is required because blink
			-- installs expression maps with replace_keycodes = false.
			local function markdown_cr()
				if not in_insert_mode() or not is_markdown_buffer(0) then
					return nil
				end
				if require("markdown-plus").in_list_context("enter") then
					return termcodes("<Plug>(MarkdownPlusListEnter)")
				end
				return require("nvim-autopairs").completion_confirm()
			end

			local function markdown_tab()
				if not in_insert_mode() or not is_markdown_buffer(0) then
					return nil
				end
				if require("markdown-plus").in_list_context("indent") then
					return termcodes("<Plug>(MarkdownPlusListIndent)")
				end
				return termcodes("<Tab>")
			end

			local function markdown_s_tab()
				if not in_insert_mode() or not is_markdown_buffer(0) then
					return nil
				end
				if require("markdown-plus").in_list_context("indent") then
					return termcodes("<Plug>(MarkdownPlusListOutdent)")
				end
				return termcodes("<S-Tab>")
			end

			opts.keymap = opts.keymap or {}
			opts.keymap["<CR>"] = { "accept", markdown_cr, "fallback" }
			opts.keymap["<Tab>"] = {
				LazyVim.cmp.map({ "snippet_forward", "ai_nes", "ai_accept" }),
				markdown_tab,
				"fallback",
			}
			opts.keymap["<S-Tab>"] = { "snippet_backward", markdown_s_tab, "fallback" }
			return opts
		end,
	},
}
