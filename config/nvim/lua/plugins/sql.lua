-- ~/.config/nvim/lua/plugins/sql.lua
-- SQL editor integration on top of lazyvim.plugins.extras.lang.sql:
--   * sqls.nvim wires sqls' LSP commands (execute query, switch connection/
--     database, inspect schemas/tables) and buffer commands. It ships lsp/sqls.lua
--     which merges into the server config discovered by Neovim.
--   * Connections come from ~/.config/sqls/connections.lua (see config/sql.lua),
--     which is loaded into DBUI and the sqls LSP from one local-only list.
local sql = require("config.sql")

if #sql.dbs > 0 then
	vim.g.dbs = sql.dbs
end

local sqls_opts = {
	-- .git gives SQL files the project root as workspace; config.yml
	-- is sqls' native per-project config marker.
	root_markers = { ".git", "config.yml" },
	settings = {
		sqls = {
			connections = sql.connections,
		},
	},
}

-- sqls only reads `settings` after initialize, so pass the primary connection
-- as initializationOptions too. Without it every SQL buffer shows a
-- "no database connection" message until workspace/didChangeConfiguration.
if sql.connections[1] then
	sqls_opts.init_options = { connectionConfig = sql.connections[1] }
end

return {
	{
		"nanotee/sqls.nvim",
		lazy = false,
	},
	{
		"neovim/nvim-lspconfig",
		opts = {
			servers = {
				sqls = sqls_opts,
			},
		},
	},
}
