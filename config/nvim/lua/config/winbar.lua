-- lua/config/winbar.lua
-- Per-split filename pill using the native winbar (replaces incline.nvim,
-- whose floating windows made the global statusline blink in splits).
-- Shown only when the tabpage has two or more normal windows.
local M = {}
local P = require("config.palette")

local BAR = "%{%v:lua.require'config.winbar'.render()%}"

local EXCLUDED_FILETYPES = {
	help = true,
	qf = true,
	trouble = true,
	["neo-tree"] = true,
	NvimTree = true,
	Oil = true,
	lazy = true,
	mason = true,
	TelescopePrompt = true,
	snacks_picker_input = true,
	snacks_dashboard = true,
}

local mini_icons = nil
local mini_icons_checked = false
local icon_cache = {}
local icon_hl_cache = {}
local active_win = nil
local pending = false

local function get_mini_icons()
	if not mini_icons_checked then
		mini_icons_checked = true
		local ok, mod = pcall(require, "mini.icons")
		if ok then
			mini_icons = mod
		end
	end
	return mini_icons
end

local function clear_caches()
	icon_cache = {}
	icon_hl_cache = {}
end

local function set_highlights()
	clear_caches()
	local hl = vim.api.nvim_set_hl
	-- Keep the row behind the pill transparent (the theme fills it with teal).
	hl(0, "WinBar", { bg = "NONE" })
	hl(0, "WinBarNC", { bg = "NONE" })
	for name, c in pairs({
		Active = { bg = P.bg_alt, fg = P.teal, ro = P.peach },
		Inactive = { bg = P.bg_base, fg = P.muted, ro = P.muted },
	}) do
		hl(0, "PillText" .. name, { bg = c.bg, fg = c.fg, bold = true })
		hl(0, "PillEdge" .. name, { fg = c.bg, bg = "NONE" })
		hl(0, "PillMod" .. name, { bg = c.bg, fg = P.yellow, bold = true })
		hl(0, "PillRO" .. name, { bg = c.bg, fg = c.ro, bold = true })
	end
end

local function resolve_icon_hl(source_hl, pill_bg, state)
	local key = table.concat({ source_hl or "", state }, ":")
	local cached = icon_hl_cache[key]
	if cached ~= nil then
		return cached
	end

	if not source_hl or source_hl == "" then
		icon_hl_cache[key] = "PillText" .. state
		return icon_hl_cache[key]
	end

	local ok, resolved = pcall(vim.api.nvim_get_hl, 0, { name = source_hl, link = false })
	local fg = (ok and resolved and resolved.fg) or nil
	local group = "WinbarPillIcon_" .. state .. "_" .. source_hl:gsub("[^%w_]", "_")

	vim.api.nvim_set_hl(0, group, {
		fg = fg,
		bg = pill_bg,
		bold = true,
	})

	icon_hl_cache[key] = group
	return group
end

local function get_file_icon(buf, tail, pill_bg, state)
	local icons = get_mini_icons()
	if not icons then
		return ""
	end

	local ft = vim.bo[buf].filetype
	local cache_key = table.concat({
		tostring(buf),
		ft,
		tail,
		state,
	}, "|")

	local cached = icon_cache[cache_key]
	if cached ~= nil then
		return cached
	end

	local icon, hl_name = "", ""
	local ok, i, h = pcall(function()
		if ft ~= "" then
			return icons.get("filetype", ft)
		end
		return icons.get("file", tail)
	end)
	if ok then
		icon = i or ""
		hl_name = h or ""
	end

	local seg = ""
	if icon ~= "" then
		local group = resolve_icon_hl(hl_name, pill_bg, state)
		seg = "%#" .. group .. "#" .. icon .. " "
	end

	icon_cache[cache_key] = seg
	return seg
end

local function is_normal_win(win)
	if not vim.api.nvim_win_is_valid(win) then
		return false
	end
	local cfg = vim.api.nvim_win_get_config(win)
	return cfg.relative == "" and cfg.external == false
end

local function get_display_names(wins)
	local tails = {}
	local counts = {}
	local paths = {}

	for _, win in ipairs(wins) do
		local buf = vim.api.nvim_win_get_buf(win)
		local path = vim.api.nvim_buf_get_name(buf)
		paths[win] = path
		local tail = path ~= "" and vim.fn.fnamemodify(path, ":t") or "[No Name]"
		tails[win] = tail
		if path ~= "" then
			counts[tail] = (counts[tail] or 0) + 1
		end
	end

	local labels = {}
	for _, win in ipairs(wins) do
		local path = paths[win]
		local tail = tails[win]
		if path == "" then
			labels[win] = "[No Name]"
		elseif (counts[tail] or 0) > 1 then
			local parent = vim.fn.fnamemodify(path, ":h:t")
			if parent ~= "" and parent ~= "." then
				labels[win] = parent .. "/" .. tail
			else
				labels[win] = tail
			end
		else
			labels[win] = tail
		end
	end

	return labels, tails
end

local display_labels = {}
local display_tails = {}

function M.render()
	local win = vim.api.nvim_get_current_win()
	if not vim.api.nvim_win_is_valid(win) then
		return ""
	end

	local buf = vim.api.nvim_win_get_buf(win)
	local current = active_win or vim.api.nvim_get_current_win()
	local focused = (win == current)
	local state = focused and "Active" or "Inactive"
	local pill_bg = focused and P.bg_alt or P.bg_base

	local path = vim.api.nvim_buf_get_name(buf)
	local tail = display_tails[win] or (path ~= "" and vim.fn.fnamemodify(path, ":t") or "[No Name]")
	local label = display_labels[win] or tail
	local escaped_label = label:gsub("%%", "%%%%")

	local icon_seg = get_file_icon(buf, tail, pill_bg, state)

	local mark = ""
	if vim.bo[buf].modified then
		mark = " %#PillMod" .. state .. "#[+]"
	elseif vim.bo[buf].readonly then
		mark = " %#PillRO" .. state .. "#󰌾"
	end

	return table.concat({
		"%=",
		"%#PillEdge",
		state,
		"#\u{e0b6}",
		"%#PillText",
		state,
		"#",
		icon_seg,
		"%#PillText",
		state,
		"#",
		escaped_label,
		mark,
		" %#PillEdge",
		state,
		"#\u{e0b4} ",
	})
end

local function should_show_winbar(win, normal_count)
	if normal_count <= 1 then
		return false
	end
	if vim.api.nvim_win_get_height(win) <= 1 then
		return false
	end
	local buf = vim.api.nvim_win_get_buf(win)
	if not vim.api.nvim_buf_is_valid(buf) then
		return false
	end
	if vim.bo[buf].buftype ~= "" then
		return false
	end
	if EXCLUDED_FILETYPES[vim.bo[buf].filetype] then
		return false
	end
	return true
end

local function update()
	local tab = vim.api.nvim_get_current_tabpage()
	local all_wins = vim.api.nvim_tabpage_list_wins(tab)
	local normal_wins = {}
	for _, win in ipairs(all_wins) do
		if is_normal_win(win) then
			table.insert(normal_wins, win)
		end
	end

	display_labels, display_tails = get_display_names(normal_wins)

	local cur = vim.api.nvim_get_current_win()
	if is_normal_win(cur) then
		active_win = cur
	end

	for _, win in ipairs(normal_wins) do
		local want = should_show_winbar(win, #normal_wins) and BAR or ""
		local have = vim.wo[win].winbar
		-- Never overwrite a winbar that another plugin (e.g. dap-ui) owns.
		if have ~= want and (have == "" or have == BAR) then
			vim.api.nvim_set_option_value("winbar", want, { win = win })
		end
	end
end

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

function M.setup(opts)
	opts = opts or {}
	if opts.excluded_filetypes then
		for ft, enabled in pairs(opts.excluded_filetypes) do
			EXCLUDED_FILETYPES[ft] = enabled or nil
		end
	end

	set_highlights()

	local group = vim.api.nvim_create_augroup("UserWinbar", { clear = true })

	vim.api.nvim_create_autocmd("ColorScheme", {
		group = group,
		callback = function()
			set_highlights()
			schedule_update()
		end,
	})

	vim.api.nvim_create_autocmd("WinEnter", {
		group = group,
		callback = function(ev)
			if is_normal_win(ev.win) then
				active_win = ev.win
			end
			schedule_update()
		end,
	})

	vim.api.nvim_create_autocmd({
		"WinNew",
		"WinClosed",
		"WinResized",
		"BufWinEnter",
		"TabEnter",
		"TabClosed",
		"TermOpen",
	}, {
		group = group,
		callback = schedule_update,
	})

	vim.api.nvim_create_autocmd({ "FileType", "BufFilePost" }, {
		group = group,
		callback = function(ev)
			local prefix = tostring(ev.buf) .. "|"
			for k in pairs(icon_cache) do
				if k:sub(1, #prefix) == prefix then
					icon_cache[k] = nil
				end
			end
			schedule_update()
		end,
	})

	schedule_update()
end

return M
