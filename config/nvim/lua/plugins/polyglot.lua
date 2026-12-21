-- ~/.config/nvim/lua/plugins/polyglot.lua
-- Treesitter parsers. LSP servers are declared in plugins/lsp.lua (LazyVim
-- installs them through Mason), formatters in plugins/formatting.lua.
-- LazyVim and the enabled extras already bring bash, c, html, javascript,
-- json, lua, markdown, python, regex, tsx, typescript, xml, yaml, …; only
-- what this setup adds on top is listed here.

-- Compose YAML is plain `yaml` to Neovim, so compose-language-service would
-- never attach. Give compose files their own filetype (also recognized by
-- yamlls) and map it onto the YAML parser. Registered at spec-read time so it
-- also applies to files opened immediately after startup.
vim.filetype.add({
	filename = {
		["compose.yml"] = "yaml.docker-compose",
		["compose.yaml"] = "yaml.docker-compose",
		["docker-compose.yml"] = "yaml.docker-compose",
		["docker-compose.yaml"] = "yaml.docker-compose",
	},
	pattern = {
		[".*/docker%-compose[^/]*%.ya?ml"] = "yaml.docker-compose",
		[".*/compose[%-%.][^/]*%.ya?ml"] = "yaml.docker-compose",
	},
})
vim.treesitter.language.register("yaml", "yaml.docker-compose")

return {
	{
		"nvim-treesitter/nvim-treesitter",
		opts = {
			ensure_installed = {
				"dart",
				"java",
				"kotlin",
				"groovy", -- JVM + Gradle build files
				"cpp",
				"rust",
				"css",
				"scss",
				"vue",
				"svelte",
				"graphql",
				"toml",
				"dockerfile",
				"sql",
				"php",
				"markdown",
				"markdown_inline",
				"gitcommit",
				"gitignore",
				"git_config",
			},
		},
	},
}
