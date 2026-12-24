-- ~/.config/nvim/lua/config/autocmds.lua
-- All autocmds live here. Options belong in options.lua.
--
-- Removed in the audit:
--   * VimEnter session restore — LazyVim loads this file at VeryLazy when
--     nvim starts with no args, i.e. AFTER VimEnter, so it never fired. The
--     dashboard's `s` shortcut restores the session for the current cwd.
--   * vim.highlight.on_yank — deprecated, and LazyVim already highlights yanks.
local augroup = vim.api.nvim_create_augroup("UserAutocmds", { clear = true })

-- (The blanket "no diagnostics in markdown" autocmd was removed: markdownlint
-- runs through nvim-lint in plugins/formatting.lua, and disabling every
-- diagnostic namespace would also silence any future markdown LSP.)

-- Ecosystem-standard 2-space indentation (prettier/most style guides) so what
-- you type already matches what the formatter will produce on save.
vim.api.nvim_create_autocmd("FileType", {
	group = augroup,
	pattern = {
		"dart",
		"javascript",
		"javascriptreact",
		"typescript",
		"typescriptreact",
		"json",
		"jsonc",
		"yaml",
		"yaml.docker-compose",
		"html",
		"css",
		"scss",
		"less",
		"vue",
		"svelte",
		"graphql",
		"markdown",
		"markdown.mdx",
	},
	callback = function(ev)
		local bo = vim.bo[ev.buf]
		bo.shiftwidth = 2
		bo.tabstop = 2
		bo.softtabstop = 2
	end,
})

-- Java indentation and autoformat are project-aware:
--   * Google-style projects (Spotless/googleJavaFormat, fmt-maven-plugin,
--     .google-java-format marker, or a Java .editorconfig with indent_size=2)
--     use 2 spaces and google-java-format on save.
--   * Everything else keeps 4 spaces and is never auto-reformatted. Manual
--     :LazyFormat uses google-java-format's AOSP flavour (4-space), because
--     jdtls does not implement textDocument/formatting.
vim.api.nvim_create_autocmd("FileType", {
	group = augroup,
	pattern = "java",
	callback = function(ev)
		local java = require("config.java")
		local width = java.indent_width(ev.buf)
		local bo = vim.bo[ev.buf]
		bo.shiftwidth = width
		bo.tabstop = width
		bo.softtabstop = width
		vim.b[ev.buf].autoformat = java.uses_google_style(ev.buf)
	end,
})

-- Auto-wrap lines when a window's usable text area drops below 100 columns
-- (e.g. narrow terminals, tiled half-screen panes, or vertical splits), and
-- unwrap once wide enough again. Prose filetypes stay wrapped via LazyVim's
-- `wrap_spell` autocmd, and manual `<leader>uw` toggles are preserved until
-- the window actually crosses the threshold.
local WRAP_TEXT_WIDTH = 100
-- Keep in sync with LazyVim's `wrap_spell` FileType list.
local PROSE_FILETYPES = {
	text = true,
	plaintex = true,
	typst = true,
	gitcommit = true,
	markdown = true,
	-- `markdown.mdx` stays out of PROSE_FILETYPES: it should only wrap when
	-- the window is narrow, not spellcheck JSX/ESM tokens.
}
-- Window options that affect `getwininfo().textoff` without resizing the
-- window itself.
local WIDTH_OPTIONS = {
	"number",
	"relativenumber",
	"numberwidth",
	"signcolumn",
	"foldcolumn",
	"statuscolumn",
}

local function line_count_digits(buf)
	local lines = vim.api.nvim_buf_line_count(buf)
	local digits = 1
	while lines >= 10 do
		lines = math.floor(lines / 10)
		digits = digits + 1
	end
	return digits
end

local function update_window_wrap(win)
	if not vim.api.nvim_win_is_valid(win) then
		return
	end
	if vim.api.nvim_win_get_config(win).relative ~= "" then
		return
	end

	local buf = vim.api.nvim_win_get_buf(win)
	local bo = vim.bo[buf]
	if bo.buftype ~= "" then
		return
	end

	if vim.b[buf]._auto_wrap_line_digits == nil then
		vim.b[buf]._auto_wrap_line_digits = line_count_digits(buf)
	end

	if PROSE_FILETYPES[bo.filetype] then
		vim.w[win]._auto_wrap_prose = true
		return
	end

	local info = vim.fn.getwininfo(win)[1]
	local text_width = info and (info.width - info.textoff) or vim.api.nvim_win_get_width(win)
	local should_wrap = text_width < WRAP_TEXT_WIDTH

	local left_prose = vim.w[win]._auto_wrap_prose
	vim.w[win]._auto_wrap_prose = false

	if left_prose or vim.w[win]._auto_wrap_target ~= should_wrap then
		vim.w[win]._auto_wrap_target = should_wrap
		vim.wo[win].wrap = should_wrap
	end
end

local function update_buffer_windows_wrap(buf)
	for _, win in ipairs(vim.fn.win_findbuf(buf)) do
		update_window_wrap(win)
	end
end

local function update_all_windows_wrap()
	for _, win in ipairs(vim.api.nvim_list_wins()) do
		update_window_wrap(win)
	end
end

-- Defer layout-wide scans until after the current layout operation finishes
-- and collapse multiple split/close events into a single pass.
local all_update_scheduled = false
local function schedule_update_all_windows_wrap()
	if all_update_scheduled then
		return
	end
	all_update_scheduled = true
	vim.schedule(function()
		all_update_scheduled = false
		update_all_windows_wrap()
	end)
end

vim.api.nvim_create_autocmd({ "VimResized", "WinResized", "VimResume", "UIEnter" }, {
	group = augroup,
	callback = function(ev)
		local wins = ev.event == "WinResized" and (vim.v.event and vim.v.event.windows) or nil
		if wins and #wins > 0 then
			for _, win in ipairs(wins) do
				update_window_wrap(win)
			end
		else
			update_all_windows_wrap()
		end
	end,
})

vim.api.nvim_create_autocmd({ "BufWinEnter", "FileType" }, {
	group = augroup,
	callback = function(ev)
		update_buffer_windows_wrap(ev.buf)
	end,
})

vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "TextChangedP", "InsertLeave" }, {
	group = augroup,
	callback = function(ev)
		local digits = line_count_digits(ev.buf)
		if vim.b[ev.buf]._auto_wrap_line_digits == digits then
			return
		end
		vim.b[ev.buf]._auto_wrap_line_digits = digits
		-- Number gutters grow or shrink at digit boundaries (for example
		-- 999 -> 1000 lines). Refresh the status column before remeasuring.
		vim.cmd("redrawstatus!")
		update_buffer_windows_wrap(ev.buf)
	end,
})

vim.api.nvim_create_autocmd("OptionSet", {
	group = augroup,
	pattern = WIDTH_OPTIONS,
	callback = function()
		-- Status-column/gutter widths are finalized on status redraw; force it
		-- before measuring `textoff` so option changes don't read stale widths.
		vim.cmd("redrawstatus!")
		update_all_windows_wrap()
	end,
})

-- Splitting or closing a window changes neighbouring windows' widths, and
-- WinClosed fires before removal; schedule so final layouts are visible.
vim.api.nvim_create_autocmd({ "WinNew", "WinClosed" }, {
	group = augroup,
	callback = schedule_update_all_windows_wrap,
})

-- LazyVim loads autocmds on VeryLazy (after initial buffers open), so apply
-- the initial state once existing windows have settled.
schedule_update_all_windows_wrap()

-- Filename pill on each split (native winbar).
require("config.winbar").setup()
