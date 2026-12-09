-- ~/.config/nvim/lua/plugins/java.lua
-- Java tooling on top of LazyVim's lang.java extra.
--
-- Extends (never replaces) the extra's nvim-jdtls opts: lazy.nvim calls this
-- function with the already-merged table from the extra.
return {
	{
		"mfussenegger/nvim-jdtls",
		opts = function(_, opts)
			local java_util = require("config.java")

			-- LazyVim uses vim.fs.root() and leaves root_dir nil when a loose
			-- Java file has no build file. jdtls then falls back to $PWD, which
			-- pollutes unrelated workspaces. Use the file's directory instead.
			opts.root_dir = function(path)
				return java_util.project_root(path)
			end

			opts.settings = opts.settings or {}
			opts.settings.java = opts.settings.java or {}
			local java = opts.settings.java

			-- Compile/runtime targets. jdtls runs on the mise JDK, but projects
			-- can be pinned to 17/21/25 through their own build files.
			local runtimes = java_util.runtimes()
			java.configuration = vim.tbl_deep_extend("force", java.configuration or {}, {
				updateBuildConfiguration = "automatic",
			})
			if #runtimes > 0 then
				java.configuration.runtimes = runtimes
			end

			-- Maven / Gradle import settings. Sources and Javadoc are pulled
			-- automatically. Metadata-file location is controlled by the JVM
			-- system property below — putting it in `settings` has no effect.
			java.import = vim.tbl_deep_extend("force", java.import or {}, {
				gradle = { enabled = true },
				maven = { enabled = true },
			})
			java.eclipse = vim.tbl_deep_extend("force", java.eclipse or {}, { downloadSources = true })
			java.maven = vim.tbl_deep_extend("force", java.maven or {}, { downloadSources = true })

			java.completion = vim.tbl_deep_extend("force", java.completion or {}, {
				importOrder = { "java", "javax", "org", "com" },
				favoriteStaticMembers = {
					"org.junit.jupiter.api.Assertions.*",
					"org.junit.jupiter.api.Assumptions.*",
					"org.mockito.Mockito.*",
					"org.mockito.ArgumentMatchers.*",
					"org.assertj.core.api.Assertions.*",
				},
			})
			java.sources = vim.tbl_deep_extend("force", java.sources or {}, {
				organizeImports = { staticStarThreshold = 3 },
			})
			java.referencesCodeLens = { enabled = true }
			java.implementationsCodeLens = { enabled = true }
			java.signatureHelp = { enabled = true }

			-- JVM args for the language server process itself.
			-- -Xmx2G: comfortable for multi-module builds; harmless for small ones.
			-- generatesMetadataFilesAtProjectRoot=false is a *system property*,
			-- not an LSP setting. It must be passed as -D… on the jdtls command
			-- line. When false, Maven/Gradle projects keep .project/.classpath/
			-- .settings inside the jdtls workspace storage. Plain projects that
			-- already have those files on disk (written by jgen) still use them —
			-- files present at the project root always win.
			opts.cmd = opts.cmd or {}
			local function ensure_jvm_arg(arg)
				if not vim.tbl_contains(opts.cmd, arg) then
					table.insert(opts.cmd, arg)
				end
			end
			ensure_jvm_arg("--jvm-arg=-Xmx2G")
			ensure_jvm_arg("--jvm-arg=-Djava.import.generatesMetadataFilesAtProjectRoot=false")

			-- Two projects with the same basename must not share a jdtls
			-- workspace (stale indexes and wrong build paths otherwise).
			local base_project_name = opts.project_name
			opts.project_name = function(root_dir)
				local name = base_project_name and base_project_name(root_dir)
					or (root_dir and vim.fs.basename(root_dir))
				if not name or not root_dir then
					return name
				end
				return name .. "-" .. vim.fn.sha256(root_dir):sub(1, 8)
			end

			-- Organize imports synchronously so the edits land before BufWritePre
			-- finishes. nvim-jdtls' built-in helper is async: the unorganized
			-- buffer would be written and then left modified after saving. Only
			-- the buffer in the active window is handled, so `:wall` can never
			-- edit a different buffer by accident.
			---@param buf integer
			local function organize_imports_sync(buf)
				local client = vim.lsp.get_clients({ bufnr = buf, name = "jdtls" })[1]
				if not client or vim.api.nvim_win_get_buf(0) ~= buf then
					return
				end

				local params = vim.lsp.util.make_range_params(0, client.offset_encoding)
				params.context = { diagnostics = {} }
				local response, err = client:request_sync("java/organizeImports", params, 2000, buf)
				if not response then
					vim.notify("jdtls organize imports failed: " .. (err or "no response"), vim.log.levels.WARN)
					return
				end
				if response.err then
					vim.notify("jdtls organize imports failed: " .. vim.inspect(response.err), vim.log.levels.WARN)
					return
				end
				if response.result and response.result ~= vim.NIL then
					local ok, apply_err =
						pcall(vim.lsp.util.apply_workspace_edit, response.result, client.offset_encoding)
					if not ok then
						vim.notify(
							"jdtls organize imports could not be applied: " .. tostring(apply_err),
							vim.log.levels.WARN
						)
					end
				end
			end

			-- Buffer-local Java keymaps + organize imports on save. LazyVim's
			-- extra calls opts.on_attach once the client is attached.
			opts.on_attach = function(args)
				local buf = args.buf
				local map = function(lhs, rhs, desc)
					vim.keymap.set("n", lhs, rhs, { buffer = buf, desc = desc, silent = true })
				end
				map("<leader>jc", "<cmd>JdtCompile<cr>", "Java: Compile")
				map("<leader>ju", "<cmd>JdtUpdateConfig<cr>", "Java: Update Project Config")
				map("<leader>jR", "<cmd>JdtRestart<cr>", "Java: Restart jdtls")
				map("<leader>jv", "<cmd>JdtBytecode<cr>", "Java: View Bytecode")
				map("<leader>jo", function()
					organize_imports_sync(buf)
				end, "Java: Organize Imports")

				-- Automatic rewrites are opt-in: only Google-style projects
				-- organize imports on save. <leader>jo stays manual everywhere.
				-- Recreate the augroup (clear = true) because LspAttach fires
				-- again after :JdtRestart and would otherwise add duplicates.
				local augroup = vim.api.nvim_create_augroup("jdtls_organize_imports_" .. buf, { clear = true })
				vim.api.nvim_create_autocmd("BufWritePre", {
					group = augroup,
					buffer = buf,
					desc = "jdtls: organize imports before save (Google style only)",
					callback = function()
						if require("config.java").uses_google_style(buf) then
							organize_imports_sync(buf)
						end
					end,
				})
			end

			return opts
		end,
	},
}
