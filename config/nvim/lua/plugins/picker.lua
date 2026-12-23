-- ~/.config/nvim/lua/plugins/picker.lua
-- Snacks.picker tweaks (picker is enabled via the snacks_picker extra).
--
-- The old `;f ;r ;e ;j ;m` and `\\` keys were removed: `;` is Vim's
-- "repeat f/t" motion, and defining `;x` mappings made every plain `;` wait
-- out timeoutlen. LazyVim's own keys cover the same ground:
--   <leader>ff / <leader><space>  files        <leader>sg  live grep
--   <leader>sd                    diagnostics  <leader>sj  jumps
--   <leader>sm                    marks        <leader>,   buffers
return {
	{
		"folke/snacks.nvim",
		opts = function(_, opts)
			opts.picker = vim.tbl_deep_extend("force", opts.picker or {}, {
				-- filename first, truncated path after. Keep filenames in their
				-- file/directory colour; Git state lives in the right-hand badge.
				formatters = { file = { filename_first = true, git_status_hl = false } },
				sources = {
					-- Transient left-hand glass file drawer. Unlike the default
					-- `sidebar` split it floats over the editor, never shrinks or
					-- reserves a window, and closes as soon as it has done its job.
					explorer = {
						auto_close = true,
						jump = { close = true },
						layout = {
							preset = "sidebar",
							preview = false,
							-- The list has focus when the drawer opens; `/` reveals
							-- the filter. A visible boxed header would just duplicate
							-- the card title and cost tree rows.
							auto_hide = { "input" },
							config = function(layout)
								local root = layout.layout
								root.position = "float"
								root.backdrop = 60
								root.row = 1
								root.col = 1
								root.width = 34 -- + rounded border = 36 columns
								root.min_width = 30
								root.height = 0.94
								root.border = true
								root.title = "{title} {live} {flags}"
								-- Sidebar's input used to carry the title and its own
								-- frame. Leave the title on the outer card and give the
								-- filter the same thin bottom rule as normal pickers.
								for _, child in ipairs(root) do
									if child.win == "input" then
										child.height = 1
										child.border = "bottom"
										child.title = ""
									elseif child.win == "list" then
										child.border = "none"
									end
								end
								return layout
							end,
						},
					},
				},
				-- LazyVim's `s` / `<a-s>` flash action only moves the selection.
				-- `<a-S>` / `<a-o>` does the same search but also opens the result.
				actions = {
					flash_open = function(picker)
						require("flash").jump({
							pattern = "^",
							label = { after = { 0, 0 } },
							jump = { autojump = false },
							search = {
								mode = "search",
								-- Only label rows in the results list, not the
								-- input or preview windows.
								exclude = {
									function(win)
										local buf = vim.api.nvim_win_get_buf(win)
										return vim.bo[buf].filetype ~= "snacks_picker_list"
									end,
								},
							},
							action = function(match)
								local idx = picker.list:row2idx(match.pos[1])
								if not idx then
									return
								end
								picker.list:_move(idx, true, true)
								-- Use Snacks' resolved confirm action so the
								-- selected item opens exactly like <cr> does.
								vim.schedule(function()
									if not picker.closed then
										picker:action("confirm")
									end
								end)
							end,
						})
					end,
				},
				win = {
					input = {
						keys = {
							["<a-S>"] = { "flash_open", mode = { "n", "i" }, desc = "Flash Open" },
							["<a-o>"] = { "flash_open", mode = { "n", "i" }, desc = "Flash Open" },
						},
					},
					list = {
						keys = {
							["<a-S>"] = { "flash_open", mode = "n", desc = "Flash Open" },
							["<a-o>"] = { "flash_open", mode = "n", desc = "Flash Open" },
						},
					},
				},
			})

			-- Enlarge the two layout presets Snacks auto-switches between
			-- (default = wide, vertical = narrow). Done here rather than in
			-- a `config` override so LazyVim's own snacks setup stays intact.
			local ok, layouts = pcall(require, "snacks.picker.config.layouts")
			if ok then
				layouts.default = vim.tbl_deep_extend("force", layouts.default, {
					layout = { width = 0.95, height = 0.9 },
				})
				layouts.vertical = vim.tbl_deep_extend("force", layouts.vertical, {
					layout = { width = 0.9, height = 0.9 },
				})
			end
		end,
		keys = {
			-- git workflows live in lazygit: drop the snacks git pickers
			{ "<leader>gd", false }, -- Git Diff (hunks)
			{ "<leader>gD", false }, -- Git Diff (origin)
			{ "<leader>gs", false }, -- Git Status
			{ "<leader>gS", false }, -- Git Stash
			{ "<leader>fg", false }, -- Find Files (git-files)
			-- Snacks notifier is disabled (ui.lua); history lives in noice
			{ "<leader>n", "<cmd>Noice history<cr>", desc = "Notification History" },
		},
	},
}
