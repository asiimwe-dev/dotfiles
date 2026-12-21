-- ~/.config/nvim/lua/config/sql.lua
-- Loads local database connections (kept outside both repositories so
-- credentials never reach git) and derives both vim-dadbod (`vim.g.dbs`)
-- and sqls LSP connection settings from the same list.
--
-- ~/.config/sqls/connections.lua returns a list of tables:
--   {
--     name = "my_db",                       -- shown in DBUI and sqls
--     driver = "postgresql",                -- sqls driver: postgresql|mysql|sqlite3|...
--     dsn = "host=... dbname=...",          -- sqls dataSourceName
--     url = "postgresql://user:pass@host/db", -- vim-dadbod URL
--   }
local M = { connections = {}, dbs = {} }

local path = vim.fn.expand("~/.config/sqls/connections.lua")

local function load_connections()
	if vim.fn.filereadable(path) == 0 then
		return {}
	end

	local chunk, load_err = loadfile(path)
	if not chunk then
		vim.notify("SQL connections: " .. tostring(load_err), vim.log.levels.WARN)
		return {}
	end

	local ok, list = pcall(chunk)
	if not ok then
		vim.notify("SQL connections: " .. tostring(list), vim.log.levels.WARN)
		return {}
	end
	if type(list) ~= "table" then
		vim.notify("SQL connections: " .. path .. " must return a table", vim.log.levels.WARN)
		return {}
	end
	return list
end

for _, conn in ipairs(load_connections()) do
	if
		type(conn) == "table"
		and type(conn.name) == "string"
		and type(conn.driver) == "string"
		and type(conn.dsn) == "string"
		and type(conn.url) == "string"
	then
		table.insert(M.connections, {
			alias = conn.name,
			driver = conn.driver,
			dataSourceName = conn.dsn,
		})
		table.insert(M.dbs, { name = conn.name, url = conn.url })
	else
		vim.notify(
			"SQL connections: every entry in " .. path .. " needs name, driver, dsn and url",
			vim.log.levels.WARN
		)
	end
end

return M
