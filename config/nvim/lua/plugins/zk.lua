-- ~/.config/nvim/lua/plugins/zk.lua
-- zk-nvim: note taking on top of the `zk` notebook in ~/Documents/Notes.
--
-- zk-nvim starts the `zk lsp` server for Markdown buffers inside a notebook.
-- The pickers use Snacks (already enabled by the snacks_picker extra), so no
-- Telescope dependency is needed.
vim.env.ZK_NOTEBOOK_DIR = vim.fn.expand("~/Documents/Notes")

return {
	"zk-org/zk-nvim",
	name = "zk",
	ft = "markdown",
	cmd = {
		"ZkNew",
		"ZkNewFromTitleSelection",
		"ZkNewFromContentSelection",
		"ZkNotes",
		"ZkBuffers",
		"ZkTags",
		"ZkBacklinks",
		"ZkLinks",
		"ZkInsertLink",
		"ZkInsertLinkAtSelection",
		"ZkMatch",
		"ZkIndex",
		"ZkCd",
	},
	opts = {
		picker = "snacks_picker",
		lsp = {
			-- Point the client at the notebook even when Neovim starts outside
			-- of it (e.g. `:ZkNew` from a scratch buffer).
			config = { root_dir = vim.env.ZK_NOTEBOOK_DIR },
		},
	},
	keys = {
		{
			"<leader>zn",
			function()
				vim.ui.input({ prompt = "Note title: " }, function(title)
					if title and title ~= "" then
						require("zk").new({ title = title })
					end
				end)
			end,
			desc = "New note",
		},
		{
			"<leader>zn",
			mode = "v",
			":'<,'>ZkNewFromTitleSelection<cr>",
			desc = "New note from selection",
		},
		{
			"<leader>zd",
			function()
				-- zk returns the existing note if today's daily file is already
				-- there, so this is safe to press repeatedly.
				require("zk").new({ dir = "daily", date = "today" })
			end,
			desc = "Today's daily note",
		},
		{
			"<leader>zf",
			"<cmd>ZkNotes { sort = { 'modified' } }<cr>",
			desc = "Find notes",
		},
		{ "<leader>zt", "<cmd>ZkTags<cr>", desc = "Tags" },
		{ "<leader>zb", "<cmd>ZkBacklinks<cr>", desc = "Backlinks" },
		{ "<leader>zl", "<cmd>ZkLinks<cr>", desc = "Outgoing links" },
		{ "<leader>zi", "<cmd>ZkInsertLink<cr>", desc = "Insert link" },
		{
			"<leader>zi",
			mode = "v",
			":'<,'>ZkInsertLinkAtSelection<cr>",
			desc = "Link selection",
		},
		{ "<leader>zr", "<cmd>ZkIndex<cr>", desc = "Reindex notebook" },
	},
	config = function(_, opts)
		require("zk").setup(opts)

		-- LazyVim's Markdown extra installs marksman. Inside the zk notebook,
		-- zk should own link completion, hover, and diagnostics; elsewhere
		-- marksman keeps working as usual.
		local function drop_marksman(buf)
			if not vim.fs.root(buf, ".zk") then
				return
			end
			for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
				if client.name == "marksman" then
					vim.lsp.buf_detach_client(buf, client.id)
				end
			end
		end

		vim.api.nvim_create_autocmd("LspAttach", {
			callback = function(ev)
				drop_marksman(ev.buf)
			end,
		})
		-- Handles the current buffer in case marksman attached before zk loaded.
		drop_marksman(vim.api.nvim_get_current_buf())
	end,
}
