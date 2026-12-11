-- ~/.config/nvim/lua/config/live_preview.lua
--
-- Live preview for plain static web projects. The HTTP server and reload
-- client come from live-preview.nvim; this module pins its webroot to the
-- detected project root and opens the page in the OS default browser.
--
-- Deliberately not a framework runner: no HMR, no SPA history fallback.

local M = {}

local DEFAULT_PORT = 5500

--- @type string|nil
local active_root
--- @type integer|nil
local active_port

--- @param message string
--- @param level? integer
local function notify(message, level)
	vim.notify(message, level or vim.log.levels.INFO, { title = "Live Preview" })
end

--- @param path string
--- @return boolean
local function is_html(path)
	return path:lower():match("%.html?$") ~= nil
end

--- @return string|nil
local function current_file()
	local name = vim.api.nvim_buf_get_name(0)
	if name == "" then
		return nil
	end
	return vim.fs.normalize(name)
end

--- @param path string
--- @param root string
--- @return boolean
local function is_inside(path, root)
	path = vim.fs.normalize(path)
	root = vim.fs.normalize(root)
	return path == root or path:sub(1, #root + 1) == root .. "/"
end

--- @param dir string
--- @return string|nil
local function nearest_index_root(dir)
	local index = vim.fs.find("index.html", {
		upward = true,
		path = dir,
		type = "file",
	})[1]
	return index and vim.fs.normalize(vim.fs.dirname(index)) or nil
end

--- @return string|nil root
--- @return string|nil file
local function find_project()
	local file = current_file()
	local start = file and vim.fs.dirname(file) or (vim.uv.cwd() or ".")

	local root = nearest_index_root(start)
	if root then
		return root, file
	end

	local cwd = vim.uv.cwd()
	if cwd and vim.fn.filereadable(vim.fs.joinpath(cwd, "index.html")) == 1 then
		return vim.fs.normalize(cwd), file
	end

	-- Single-page projects without index.html are still useful to preview.
	if file and is_html(file) then
		return vim.fs.dirname(file), file
	end

	return nil, file
end

--- @param root string
--- @param file string|nil
--- @return string|nil
local function find_entry(root, file)
	local index = vim.fs.joinpath(root, "index.html")
	if vim.fn.filereadable(index) == 1 then
		return index
	end
	if file and is_html(file) and is_inside(file, root) then
		return file
	end
	return nil
end

--- @param root string
--- @param file string|nil
--- @return string
local function page_path(root, file)
	if file and is_html(file) and is_inside(file, root) then
		local normalized_root = vim.fs.normalize(root)
		local normalized_file = vim.fs.normalize(file)
		return normalized_file:sub(#normalized_root + 2)
	end
	return "index.html"
end

--- @param port integer
--- @return boolean
local function is_port_free(port)
	if vim.fn.executable("lsof") == 1 then
		local out = vim.fn.system({
			"lsof",
			"-nP",
			("-iTCP:%d"):format(port),
			"-sTCP:LISTEN",
			"-t",
		})
		return vim.v.shell_error ~= 0 or vim.trim(out) == ""
	end

	if vim.fn.executable("ss") == 1 then
		local out = vim.fn.system({ "ss", "-ltnH", ("sport = :%d"):format(port) })
		return vim.v.shell_error ~= 0 or vim.trim(out) == ""
	end

	-- Last resort: libuv's bind may succeed on some already-listening ports
	-- (SO_REUSEPORT), so this only catches the common case.
	local probe = vim.uv.new_tcp()
	local ok = probe:bind("127.0.0.1", port)
	probe:close()
	return ok
end

--- @param preferred integer
--- @return integer
local function find_free_port(preferred)
	if is_port_free(preferred) then
		return preferred
	end

	local ephemeral = vim.uv.new_tcp()
	if not ephemeral:bind("127.0.0.1", 0) then
		ephemeral:close()
		return preferred
	end
	local name = ephemeral:getsockname()
	local port = name and name.port
	ephemeral:close()
	return port or preferred
end

--- @param url string
--- @return boolean
local function open_browser(url)
	-- Delegate to the OS default handler (xdg-open, open, cmd.exe, wslview).
	-- vim.ui.open returns nil plus an error when no opener is available.
	local ok, handle = pcall(vim.ui.open, url)
	if ok and handle then
		return true
	end

	-- Fallback for older Neovim versions without vim.ui.open.
	local cmd
	if vim.fn.has("mac") == 1 then
		cmd = { "open", url }
	elseif vim.fn.has("win32") == 1 then
		cmd = { "cmd.exe", "/c", "start", "", url }
	elseif vim.fn.executable("xdg-open") == 1 then
		cmd = { "xdg-open", url }
	elseif vim.fn.executable("wslview") == 1 then
		cmd = { "wslview", url }
	end

	return cmd ~= nil and vim.fn.jobstart(cmd, { detach = true }) > 0
end

--- @param root string
--- @param page_file string
local function start_at(root, page_file)
	local entry = find_entry(root, page_file)
	if not entry then
		notify("No HTML entry point found in " .. root, vim.log.levels.WARN)
		return
	end

	-- live-preview's dynamic_root uses the entry file's directory as the
	-- server webroot. Normally that is the project root (index.html); for an
	-- index-less project it can be the selected page's folder.
	local webroot = vim.fs.dirname(entry)
	local page = page_path(webroot, page_file)

	local ok, live = pcall(require, "livepreview")
	if not ok then
		notify("live-preview.nvim is not available: " .. tostring(live), vim.log.levels.ERROR)
		return
	end

	if live.is_running() and active_root == webroot and active_port then
		local url = ("http://127.0.0.1:%d/%s"):format(active_port, vim.uri_encode(page))
		if open_browser(url) then
			notify("Live preview: " .. url)
		else
			notify("Preview server is running at " .. url .. " (no browser found).", vim.log.levels.WARN)
		end
		return
	end

	-- Pressing <leader>Ps in a different project replaces the old server.
	local old_port = active_port
	local was_running = live.is_running()
	if was_running then
		live.close()
	end
	active_root, active_port = nil, nil

	-- Server:stop() closes the listener asynchronously. Wait for the port to
	-- be released so the new server can reuse it; otherwise bind can fail and
	-- leave a running object with no listener behind.
	if was_running then
		vim.wait(2000, function()
			return is_port_free(old_port or DEFAULT_PORT)
		end, 25)
	end

	local port = find_free_port(DEFAULT_PORT)
	if not live.start(entry, port) then
		notify("Failed to start the live preview server.", vim.log.levels.ERROR)
		return
	end

	active_root, active_port = webroot, port
	local url = ("http://127.0.0.1:%d/%s"):format(port, vim.uri_encode(page))

	if not open_browser(url) then
		notify("Preview server running at " .. url .. " (no browser found).", vim.log.levels.WARN)
		return
	end
	notify("Live preview: " .. url)
end

function M.start()
	local root, file = find_project()
	if not root then
		notify("No static web project found (need index.html or an HTML buffer).", vim.log.levels.WARN)
		return
	end

	local page_file = file and is_html(file) and file or vim.fs.joinpath(root, "index.html")
	start_at(root, page_file)
end

function M.pick()
	local ok, Snacks = pcall(require, "snacks")
	if not ok then
		notify("Snacks picker is not available: " .. tostring(Snacks), vim.log.levels.ERROR)
		return
	end

	local root = find_project() or vim.uv.cwd()
	if not root then
		notify("No directory to search for HTML pages.", vim.log.levels.WARN)
		return
	end

	Snacks.picker.files({
		cwd = root,
		ft = { "html", "htm" },
		title = "Preview Page",
		confirm = function(picker, item)
			local path = Snacks.picker.util.path(item)
			picker:close()
			if path then
				vim.schedule(function()
					start_at(root, path)
				end)
			end
		end,
	})
end

function M.stop()
	local ok, live = pcall(require, "livepreview")
	if not ok then
		notify("live-preview.nvim is not available: " .. tostring(live), vim.log.levels.ERROR)
		return
	end

	if not live.is_running() then
		notify("Live preview is not running.", vim.log.levels.WARN)
		return
	end

	live.close()
	active_root, active_port = nil, nil
	notify("Live preview stopped.")
end

return M
