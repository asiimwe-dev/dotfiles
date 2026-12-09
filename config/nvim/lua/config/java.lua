-- ~/.config/nvim/lua/config/java.lua
-- Shared Java project helpers.
--
-- Formatting policy: google-java-format is opt-in per project. A project is
-- considered "Google style" when it carries an explicit marker (Spotless with
-- googleJavaFormat, fmt-maven-plugin, a .google-java-format marker, a Java
-- .editorconfig section with indent_size = 2, …). Everything else keeps its
-- own 4-space layout and is formatted manually, so saving a file never
-- rewrites a course/IDE project the user did not ask to reformat.
local M = {}

local function read_file(path)
	local f = io.open(path, "r")
	if not f then
		return nil
	end
	local text = f:read("*a")
	f:close()
	return text
end

---@param target integer|string|nil buffer number, file, or directory
---@return string
local function to_dir(target)
	if type(target) == "number" then
		target = vim.api.nvim_buf_get_name(target)
	end
	if not target or target == "" then
		target = vim.fn.getcwd()
	end
	if vim.fn.isdirectory(target) == 0 then
		target = vim.fs.dirname(target)
	end
	return vim.fs.normalize(target)
end

---Whether an EditorConfig section applies to Java files.
---Uses frontiers so `[*.javascript]` does not count as Java.
---@param section string
---@return boolean
local function section_targets_java(section)
	return section:lower():find("%f[%w_]java%f[%W]") ~= nil
end

---Java indentation declared by one .editorconfig file.
---Within a file, later sections override earlier ones (EditorConfig rules).
---@param text string
---@return boolean|nil true = 2-space Java, false = explicitly non-2-space, nil = no Java setting
---@return boolean root true when this file declares `root = true`
local function editorconfig_java_indent(text)
	local in_section = false
	local in_java = false
	local size, style = nil, nil
	local root = false
	for line in text:gmatch("[^\r\n]+") do
		local section = line:match("^%s*%[([^%]]+)%]%s*$")
		if section then
			in_section = true
			in_java = section_targets_java(section)
		elseif not in_section then
			local r = line:match("^%s*root%s*=%s*(%a+)")
			if r then
				root = r:lower() == "true"
			end
		elseif in_java and not line:match("^%s*[#;]") then
			local n = line:match("^%s*indent_size%s*=%s*(%d+)")
			if n then
				size = tonumber(n)
			elseif line:match("^%s*indent_size%s*=%s*tab%s*$") then
				style = "tab"
			end
			local s = line:match("^%s*indent_style%s*=%s*(%a+)")
			if s then
				style = s:lower()
			end
		end
	end
	if style == "tab" then
		return false, root
	end
	if size then
		return size == 2, root
	end
	return nil, root
end

---Whether `path` is `root` itself or below it.
---@param path string
---@param root string
---@return boolean
local function is_within(path, root)
	if path == root then
		return true
	end
	local prefix = root:sub(-1) == "/" and root or root .. "/"
	return path:sub(1, #prefix) == prefix
end

local GOOGLE_MARKERS = {
	".google-java-format",
	".gjf",
	"pom.xml",
	"build.gradle",
	"build.gradle.kts",
	".pre-commit-config.yaml",
}

---Look for Google Java Format in the project's own build/format files.
---
---The search stops at the resolved project root. A parent repository's
---Spotless/fmt configuration must not reformat an independent nested project.
---@param dir string
---@return boolean
local function build_files_use_google(dir)
	local root = M.project_root(dir)
	local current = dir
	while current do
		for _, name in ipairs(GOOGLE_MARKERS) do
			local file = current .. "/" .. name
			if vim.fn.filereadable(file) == 1 then
				if name == ".google-java-format" or name == ".gjf" then
					return true
				end
				local text = read_file(file)
				if
					text
					and (
						text:find("google%-java%-format")
						or text:find("googleJavaFormat", 1, true)
						or text:find("fmt%-maven%-plugin")
					)
				then
					return true
				end
			end
		end

		if current == root then
			break
		end
		local parent = vim.fs.dirname(current)
		if not parent or parent == current or parent == "" or not is_within(parent, root) then
			break
		end
		current = parent
	end
	return false
end

---True when the project explicitly asks for Google Java Format.
---@param target integer|string|nil
---@return boolean
function M.uses_google_style(target)
	local dir = to_dir(target)

	-- Build files only count at or below the resolved project root.
	if build_files_use_google(dir) then
		return true
	end

	-- .editorconfig is hierarchical by design: walk from the file upward and
	-- let the nearest file that actually configures Java indentation decide.
	-- `root = true` ends inheritance, exactly like EditorConfig itself.
	local editorconfigs = vim.fs.find({ ".editorconfig" }, {
		upward = true,
		path = dir,
		type = "file",
		limit = math.huge,
	})
	for _, file in ipairs(editorconfigs) do
		local verdict, root = editorconfig_java_indent(read_file(file) or "")
		if verdict ~= nil then
			return verdict
		end
		if root then
			return false
		end
	end
	return false
end

---Indent width for a Java file (2 for Google style, 4 otherwise).
---@param target integer|string|nil
---@return integer
function M.indent_width(target)
	return M.uses_google_style(target) and 2 or 4
end

-- True reactor markers. These identify a multi-module build root, so they
-- must win over a nested module's own build file.
local ROOT_MARKERS_REACTOR = {
	"settings.gradle",
	"settings.gradle.kts",
	"gradlew",
	"mvnw",
}

-- Single-module, Ant and Eclipse/Android project markers.
local ROOT_MARKERS_PROJECT = {
	"build.xml",
	"pom.xml",
	"build.gradle",
	"build.gradle.kts",
	".project",
	".classpath",
	".settings",
	"AndroidManifest.xml",
}

---Directory containing the nearest marker, regardless of marker type.
---
---`vim.fs.root` checks marker names in list order before distance, so an outer
---`pom.xml` would beat a nearer `.classpath`. For single-project markers we
---want proximity: a plain Eclipse project nested in a Maven repository is its
---own project. Reactor markers below remain name-prioritized on purpose.
---@param path string
---@param markers string[]
---@return string|nil
local function nearest_marker_root(path, markers)
	local dir = vim.fn.isdirectory(path) == 1 and path or vim.fs.dirname(path)
	while dir and dir ~= "" do
		for _, name in ipairs(markers) do
			if vim.uv.fs_stat(dir .. "/" .. name) ~= nil then
				return dir
			end
		end
		local parent = vim.fs.dirname(dir)
		if parent == dir then
			break
		end
		dir = parent
	end
	return nil
end

---Project root for jdtls.
---
---Search order:
---  1. Reactor markers (settings.gradle*, wrappers) so multi-module builds
---     attach to the aggregator instead of a nested module.
---  2. Nearest single-module / Ant / Eclipse / Android marker, so a plain
---     project wins over an unrelated build file further up the tree.
---  3. Nearest ancestor containing `src/` (course projects without metadata).
---  4. Nearest `.git`, deliberately last: a plain project nested in an
---     unrelated repository must not attach to the enclosing repo.
---  5. The file's own directory.
---@param path string|integer|nil file, directory, or buffer
---@return string
function M.project_root(path)
	if type(path) == "number" then
		path = vim.api.nvim_buf_get_name(path)
	end
	if not path or path == "" then
		path = vim.api.nvim_buf_get_name(0)
	end
	if not path or path == "" then
		path = vim.fn.getcwd()
	end
	path = vim.fs.normalize(path)

	local root = vim.fs.root(path, ROOT_MARKERS_REACTOR)
	if root then
		return root
	end

	root = nearest_marker_root(path, ROOT_MARKERS_PROJECT)
	if root then
		return root
	end

	-- No build metadata: a directory holding `src/` is the source tree root
	-- (e.g. UGSafari/src/com/… or serialization/src/simple_client_server_…).
	local dir = vim.fn.isdirectory(path) == 1 and path or vim.fs.dirname(path)
	while dir and dir ~= "" do
		if vim.fn.isdirectory(dir .. "/src") == 1 then
			return dir
		end
		local parent = vim.fs.dirname(dir)
		if parent == dir then
			break
		end
		dir = parent
	end

	root = vim.fs.root(path, { ".git" })
	if root then
		return root
	end

	return vim.fn.isdirectory(path) == 1 and path or vim.fs.dirname(path)
end

local function java_home_of(bin)
	local home = vim.fs.dirname(vim.fs.dirname(bin))
	if vim.fn.filereadable(home .. "/release") == 1 then
		return home
	end
	return nil
end

local function major_of(release)
	local version = release:match('JAVA_VERSION="([^"]+)"') or release:match('JAVA_RUNTIME_VERSION="([^"]+)"')
	if not version then
		return nil
	end
	local major = version:match("^(%d+)")
	if major == "1" then
		major = version:match("^1%.(%d+)")
	end
	return tonumber(major)
end

---Installed JDKs, newest first, deduplicated by real path and major version.
---Used for jdtls' java.configuration.runtimes so projects can target 17/21/25
---even when jdtls itself runs on whichever JDK mise puts on PATH.
---@return {name:string, path:string}[]
function M.runtimes()
	local globs = {
		vim.fn.expand("~/.local/share/mise/installs/java") .. "/*/bin/java",
		vim.fn.expand("~/.sdkman/candidates/java") .. "/*/bin/java",
		vim.fn.expand("~/.jdks") .. "/*/bin/java",
		"/usr/lib/jvm/*/bin/java",
		"/Library/Java/JavaVirtualMachines/*/Contents/Home/bin/java",
	}

	local candidates = {}
	for _, pattern in ipairs(globs) do
		vim.list_extend(candidates, vim.fn.glob(pattern, false, true))
	end

	local ret, seen_paths, seen_majors = {}, {}, {}
	for _, bin in ipairs(candidates) do
		local home = java_home_of(bin)
		if home and vim.fn.executable(bin) == 1 then
			local real = vim.uv.fs_realpath(home) or home
			local major = major_of(read_file(home .. "/release") or "")
			local name = major and ("JavaSE-" .. major)
			if name and not seen_paths[real] and not seen_majors[name] then
				seen_paths[real] = true
				seen_majors[name] = true
				ret[#ret + 1] = { name = name, path = home }
			end
		end
	end

	table.sort(ret, function(a, b)
		return (tonumber(a.name:match("%-(%d+)$")) or 0) > (tonumber(b.name:match("%-(%d+)$")) or 0)
	end)
	return ret
end

return M
