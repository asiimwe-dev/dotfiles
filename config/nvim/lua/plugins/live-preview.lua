-- ~/.config/nvim/lua/plugins/live-preview.lua
-- Static HTML/CSS/JS live preview. The wrapper in config/live_preview.lua
-- pins the server webroot to the detected project root and opens the page in
-- the OS default browser; these options also make the plugin's own commands
-- behave sensibly when used directly.
return {
	{
		"brianhuster/live-preview.nvim",
		lazy = true, -- loaded on the first require() from config/live_preview.lua
		config = function()
			require("livepreview.config").set({
				port = 5500,
				address = "127.0.0.1",
				browser = "default",
				-- The wrapper starts the server on <root>/index.html, so the
				-- server root is the project root rather than the cwd.
				dynamic_root = true,
				-- Scroll sync only matters for Markdown preview.
				sync_scroll = false,
			})
		end,
	},
}
