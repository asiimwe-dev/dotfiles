-- ~/.config/nvim/lua/plugins/snippets.lua
-- Frictionless snippet sessions on top of LazyVim's LuaSnip extra:
--   * <Tab> / <S-Tab> jump between tabstops (blink.cmp's LuaSnip preset)
--   * <C-j> expands or jumps from insert mode
--   * <Tab> on the final tabstop exits instead of staying active
--   * leaving Insert mode stops every (nested) session
--   * moving the cursor outside the snippet's text stops the session
--
-- LuaSnip is used instead of mini.snippets because it supports the full LSP
-- snippet syntax (including regex transforms such as React's `us` snippet)
-- and loads friendly-snippets through their VSCode language scopes, which
-- fixes React/TSX coverage.

return {
	{
		"L3MON4D3/LuaSnip",
		opts = {
			-- No snippet "history": jumping into the final $0 finishes the
			-- snippet instead of keeping it around for later edits.
			history = false,
			-- Keep linked placeholders and transforms (e.g. React's
			-- useState capitalization) in sync while typing.
			update_events = { "TextChanged", "TextChangedI" },
			-- Remove snippets whose text was edited/deleted.
			delete_check_events = "TextChanged,TextChangedI",
		},
		config = function(_, opts)
			local snippets = require("luasnip")
			snippets.setup(opts)

			local group = vim.api.nvim_create_augroup("UserSnippets", { clear = true })

			local function current_node()
				return snippets.session.current_nodes[vim.api.nvim_get_current_buf()]
			end

			-- Tear down every active root, not just the innermost one.
			local function stop_all()
				local guard = 0
				while current_node() and guard < 50 do
					snippets.unlink_current()
					guard = guard + 1
				end
			end

			-- <C-j> keeps the old mini.snippets expansion key: expand when a
			-- snippet matches before the cursor, otherwise jump forward.
			vim.keymap.set("i", "<C-j>", function()
				if snippets.expand_or_jumpable() then
					snippets.expand_or_jump()
				end
			end, { desc = "Expand or jump snippet" })

			-- Stop the whole session stack as soon as we really leave Insert
			-- mode. LuaSnip temporarily sends <Esc> to select the first
			-- placeholder (<Esc> -> Visual -> Select), so an immediate
			-- InsertLeave handler would kill the snippet right after
			-- expansion. Wait a tick and only stop if we landed in Normal.
			vim.api.nvim_create_autocmd("InsertLeave", {
				group = group,
				desc = "Stop snippet sessions when leaving Insert mode",
				callback = function()
					vim.defer_fn(function()
						if vim.api.nvim_get_mode().mode == "n" then
							stop_all()
						end
					end, 30)
				end,
			})

			-- root snippet whose range is currently being edited.
			local function cursor_outside_session()
				local snippet = snippets.get_active_snip()
				if not snippet then
					return false
				end

				local ok, start_pos, end_pos = pcall(snippet.mark.pos_begin_end, snippet.mark)
				if not ok or not start_pos or not end_pos then
					return true
				end

				local cur = vim.api.nvim_win_get_cursor(0)
				local row, col = cur[1] - 1, cur[2]

				if row < start_pos[1] or row > end_pos[1] then
					return true
				end
				if row == start_pos[1] and col < start_pos[2] then
					return true
				end
				-- The cursor in Insert mode sits one column past the last byte,
				-- so the snippet's exclusive end column is still "inside".
				if row == end_pos[1] and col > end_pos[2] then
					return true
				end

				return false
			end

			-- Stop as soon as the cursor moves outside the snippet's range
			-- (arrow keys, mouse, etc.) instead of leaving stale tabstops and
			-- highlights behind.
			vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
				group = group,
				desc = "Stop snippet sessions when leaving the snippet region",
				callback = function()
					if cursor_outside_session() then
						stop_all()
					end
				end,
			})
		end,
	},
}
