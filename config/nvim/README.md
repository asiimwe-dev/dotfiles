# Neovim config

LazyVim-based, Neovim **0.11+** (the config refuses to start on older versions).

```
init.lua                 version guard → config.lazy
lua/config/              options, keymaps, autocmds, palette, ai (Copilot), java_creator, line_number_hl
lua/plugins/             one file per concern (lsp, formatting, ui, lualine, dashboard, …)
scripts/smoke-test.sh    headless boot + stylua check (also run by CI)
lazyvim.json             enabled LazyVim extras
```

## Conventions

- **Colours** live in `lua/config/palette.lua` only.
- **Options** in `options.lua` are only those that differ from LazyVim defaults.
- Anything that `require`s a plugin module inside a spec must be inside an
  `opts = function(_, opts)` — plain tables are evaluated before the plugin exists.
- Avoid prefix mappings on high-frequency keys (`s`, `n`, `;`, `j`): they make
  Neovim wait `timeoutlen` on every press.

## First run on a new machine

```sh
nvim --headless "+Lazy! restore" +qa   # install exactly what lazy-lock.json pins
nvim                                   # then :Copilot auth once, :checkhealth
```

After pulling this audit's changes on an existing machine run `:Lazy clean`
then `:Lazy sync`, and commit the updated `lazy-lock.json`.

## Local SQL connections

Database credentials are deliberately **not** tracked in this repo (or the
dotfiles snapshot). Put them in `~/.config/sqls/connections.lua` (mode `600`):

```lua
return {
	{
		name = "peerpass", -- shown in DBUI and sqls
		driver = "postgresql", -- sqls driver (postgresql, sqlite3, mysql, ...)
		dsn = "host=localhost port=5432 user=peerpass password=... dbname=peerpass sslmode=disable",
		url = "postgresql://peerpass:...@localhost:5432/peerpass?sslmode=disable",
	},
	{
		name = "sovereign_gate",
		driver = "sqlite3",
		dsn = "/path/to/sovereign_gate.db",
		url = "sqlite:/path/to/sovereign_gate.db",
	},
}
```

`lua/config/sql.lua` feeds that list to both `vim-dadbod`/DBUI (`vim.g.dbs`)
and the `sqls` LSP (`settings.sqls.connections` plus the first entry as
`initializationOptions`). SQL buffers get completion, diagnostics and
`sqls.nvim` commands: `:SqlsExecuteQuery` / `:SqlsExecuteQueryVertical`,
`:SqlsShowTables`, `:SqlsShowConnections`, `:SqlsSwitchConnection`,
`:SqlsShowDatabases`, `:SqlsSwitchDatabase`. DBUI is on `<leader>D` and runs
queries from its SQL buffers on `<leader>S`.

## Key changes vs. the previous config

| Removed | Use instead |
|---|---|
| `ss sv sh sj sk sl sc sq` | `<C-h/j/k/l>` (tmux-navigator), `<leader>-` / `<leader>\|` splits, `<leader>wd` close |
| `ns` (flash) | flash's default `s` is back |
| `;f ;r ;e ;j ;m`, `\\` | `<leader>ff` `<leader>sg` `<leader>sd` `<leader>sj` `<leader>sm` `<leader>,` |
| `jj` / `jk` mappings | better-escape.nvim (same keys, no delay) |
| bufferline, dressing.nvim, Snacks notifier, `ai.copilot` extra | native winbar pill (config/winbar.lua), Snacks.input/picker, nvim-notify + noice, `config/ai.lua` |
| `:JavaNewFile` | `:JavaNew` |
