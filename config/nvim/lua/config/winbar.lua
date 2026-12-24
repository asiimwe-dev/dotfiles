-- lua/config/winbar.lua
-- Per-split filename pill using the native winbar (replaces incline.nvim,
-- whose floating windows made the global statusline blink in splits).
-- Shown only when the tabpage has two or more normal windows.
local M = {}
local P = require("config.palette")

local BAR = "%{%v:lua.require'config.winbar'.render()%}"

local function set_highlights()
	local hl = vim.api.nvim_set_hl
	-- Keep the row behind the pill transparent (the theme fills it with teal).
	hl(0, "WinBar", { bg = "NONE" })
	hl(0, "WinBarNC", { bg = "NONE" })
	for name, c in pairs({ Active = { P.bg_alt, P.teal }, Inactive = { P.bg_base, P.muted } }) do
		hl(0, "PillText" .. name, { bg = c[1], fg = c[2], bold = true })
		hl(0, "PillEdge" .. name, { fg = c[1] })
		hl(0, "PillMod" .. name, { bg = c[1], fg = P.yellow, bold = true })
	end
end

function M.render()
	-- Inside `%{% %}` the window being drawn is temporarily current;
	-- g:actual_curwin names the window that really has focus.
	local win = vim.api.nvim_get_current_win()
	local buf = vim.api.nvim_win_get_buf(win)
	local state = win == tonumber(vim.g.actual_curwin) and "Active" or "Inactive"
	local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":t")
	name = name ~= "" and name or "[No Name]"

	local icon, icon_hl = "", ""
	local ok, icons = pcall(require, "mini.icons")
	if ok then
		icon, icon_hl = icons.get("file", name)
	end

	local mark = ""
	if vim.bo[buf].modified then
		mark = " %#PillMod" .. state .. "#[+]"
	elseif vim.bo[buf].readonly then
		mark = " 󰌾"
	end

	return table.concat({
		"%=",
		"%#PillEdge",
		state,
		"#\u{e0b6}",
		"%#PillText",
		state,
		"#",
		icon ~= "" and ("%#" .. icon_hl .. "#" .. icon .. " ") or "",
		"%#PillText",
		state,
		"#",
		(name:gsub("%%", "%%%%")),
		mark,
		" ",
		"%#PillEdge",
		state,
		"#\u{e0b4} ",
	})
end

local function is_normal(win)
	return vim.api.nvim_win_get_config(win).relative == ""
end

local function update()
	local wins = vim.tbl_filter(is_normal, vim.api.nvim_tabpage_list_wins(0))
	for _, win in ipairs(wins) do
		local buf = vim.api.nvim_win_get_buf(win)
		local want = (#wins > 1 and vim.bo[buf].buftype == "" and vim.api.nvim_win_get_height(win) > 1) and BAR or ""
		local have = vim.wo[win].winbar
		-- Never overwrite a winbar that another plugin (e.g. dap-ui) owns.
		if have ~= want and (have == "" or have == BAR) then
			vim.wo[win][0].winbar = want
		end
	end
end

local pending = false
local function schedule_update()
	if pending then
		return
	end
	pending = true
	vim.schedule(function()
		pending = false
		update()
	end)
end

function M.setup()
	set_highlights()
	local group = vim.api.nvim_create_augroup("UserWinbar", { clear = true })
	vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = set_highlights })
	vim.api.nvim_create_autocmd(
		{ "WinNew", "WinClosed", "BufWinEnter", "TabEnter", "TermOpen" },
		{ group = group, callback = schedule_update }
	)
	schedule_update()
end

return M
