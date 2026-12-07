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
	return target
end

local function editorconfig_is_two_space(text)
	local in_java = false
	for line in text:gmatch("[^\r\n]+") do
		local section = line:match("^%s*%[([^%]]+)%]%s*$")
		if section then
			in_java = section:lower():find("java", 1, true) ~= nil
		elseif in_java then
			local size = line:match("^%s*indent_size%s*=%s*(%d+)")
			if size then
				return size == "2"
			end
			if line:match("^%s*indent_style%s*=%s*tab") then
				return false
			end
		end
	end
	return false
end

---True when the project explicitly asks for Google Java Format.
---@param target integer|string|nil
---@return boolean
function M.uses_google_style(target)
	local dir = to_dir(target)
	local markers = vim.fs.find({
		".google-java-format",
		".gjf",
		"pom.xml",
		"build.gradle",
		"build.gradle.kts",
		".editorconfig",
		".pre-commit-config.yaml",
	}, { upward = true, path = dir, type = "file", limit = math.huge })

	for _, file in ipairs(markers) do
		local name = vim.fs.basename(file)
		if name == ".google-java-format" or name == ".gjf" then
			return true
		end

		local text = read_file(file)
		if text then
			if
				text:find("google%-java%-format")
				or text:find("googleJavaFormat", 1, true)
				or text:find("fmt%-maven%-plugin")
			then
				return true
			end
			if name == ".editorconfig" and editorconfig_is_two_space(text) then
				return true
			end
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

-- High-priority markers identify the *reactor* / multi-module root.
-- Searching these first stops jdtls from attaching to a nested submodule
-- that only has its own build.gradle / pom.xml.
local ROOT_MARKERS_HIGH = {
	"settings.gradle",
	"settings.gradle.kts",
	"gradlew",
	"mvnw",
	".git",
}

-- Single-module and plain/Eclipse markers. Used only when no high-priority
-- marker was found while walking upward.
local ROOT_MARKERS_LOW = {
	"pom.xml",
	"build.gradle",
	"build.gradle.kts",
	".project",
	".classpath",
	".settings",
	"AndroidManifest.xml",
}

---Project root for jdtls.
---
---Two-pass search:
---  1. Reactor markers (settings.gradle, wrappers, .git) so multi-module
---     projects attach to the aggregator, not a nested build file.
---  2. Single-module / Eclipse markers (pom.xml, build.gradle, .project, …).
---Loose files (course projects without Maven/Gradle) fall back to a directory
---that contains `src/`, then to the file's own directory, so they never attach
---jdtls to $PWD or to this Neovim config.
---@param path string
---@return string
function M.project_root(path)
	if not path or path == "" then
		path = vim.api.nvim_buf_get_name(0)
	end

	local root = vim.fs.root(path, ROOT_MARKERS_HIGH)
	if root then
		return root
	end

	root = vim.fs.root(path, ROOT_MARKERS_LOW)
	if root then
		return root
	end

	-- No build metadata: a directory holding `src/` is the source tree root
	-- (e.g. UGSafari/src/com/… or serialization/src/simple_client_server_…).
	local dir = vim.fs.dirname(path)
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

	return vim.fs.dirname(path)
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
