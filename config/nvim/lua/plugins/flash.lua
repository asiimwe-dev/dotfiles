-- ~/.config/nvim/lua/plugins/flash.lua
-- LazyVim's core Flash spec already provides the keys and default opts:
--   s  jump · S treesitter · r remote · R treesitter search
--   <c-s> toggle flash during / and ? · <c-space> incremental selection
-- Only overrides that differ from flash.nvim's defaults live here.

return {
	{
		"folke/flash.nvim",
		---@type Flash.Config
		opts = {
			modes = {
				-- Native / and ? search labels are intentionally left off:
				-- selecting a match requires appending an extra label char,
				-- and labels are reassigned while the pattern changes.
				-- LazyVim's <c-s> toggle still enables them on demand.

				-- f/F/t/T: show labels on matches so any occurrence can be
				-- picked directly (a count like `4fa` still suppresses labels).
				-- Keeps Flash's default `label` (`style = "overlay"`,
				-- `exclude = "hjkliardc"`) so labels don't shift line text.
				char = {
					jump_labels = true,
				},
			},
		},
	},
}
