-- ~/.config/nvim/lua/plugins/flash.lua
-- LazyVim's core Flash spec already provides the keys and default opts:
--   s  jump · S treesitter · r remote · R treesitter search
--   <c-s> toggle flash during / and ? · <c-space> incremental selection
-- This file only turns on the behaviour that's currently disabled by default.

return {
	{
		"folke/flash.nvim",
		opts = {
			-- Standalone `s`: search all focusable windows and wrap at the end.
			-- Keep autojump off so labels are always shown, even for one match.
			search = {
				multi_window = true,
				wrap = true,
			},
			jump = {
				jumplist = true,
				autojump = false,
			},

			modes = {
				-- Native / and ? search: label every match while typing.
				-- LazyVim already sets highlight.backdrop=false and
				-- jump.history/register/nohlsearch for this mode.
				search = {
					enabled = true,
				},

				-- f/F/t/T: show labels on the matches so the fourth (or any
				-- other) match can be picked directly. A count still jumps
				-- immediately: `4fa` = fourth `a`, with labels suppressed.
				char = {
					jump_labels = true,
					-- Put labels beside the matched character instead of
					-- overlaying/replacing it. Works for f, F, t and T.
					-- Keep the movement/operator letters free for ;/, repeat
					-- and for motions typed after a remote jump.
					label = { exclude = "hjkliardc", style = "inline" },
				},
			},

			-- Remote operations (ys, ds, cs, and `r`) edit at the labelled
			-- location, then restore every window view and the original cursor.
			-- `motion = nil` asks for a fresh motion/text-object only when the
			-- target is in another window; same-window operations stay direct.
			remote_op = {
				restore = true,
			},
			-- `nil` cannot survive a deep-merge, so apply it after merging.
			-- Keep explicit `remote` mode's `motion = true` intact for `r`.
			config = function(opts)
				if opts.mode ~= "remote" then
					opts.remote_op.motion = nil
				end
			end,
		},
	},
}
