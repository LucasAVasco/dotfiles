---@module 'my_plugins.gotmpl'
---
---Selective Go template (`gotmpl`) Tree-sitter highlighting and `gotmpl_helm_ls` LSP support
---driven by `MYVAR.gotmpl` and controllable at runtime via the `:GoTmpl` user command.

local treesitter = require('my_plugin_libs.treesitter')

local M = {}

local LSP_SERVER_NAME = 'gotmpl_helm_ls'
local NOTIFY_TITLE = 'GoTmpl'

local did_setup = false

---Normalize a buffer number (converting `nil` or `0` to the current buffer)
---@param bufnr? integer
---@return integer
local function resolve_bufnr(bufnr)
	if not bufnr or bufnr == 0 then
		return vim.api.nvim_get_current_buf()
	end
	return bufnr
end

---Raise `gotmpl` Tree-sitter highlight priority above LSP semantic tokens
---so servers like `dockerls` do not override `{{ ... }}` template highlights.
local function raise_gotmpl_highlight_priority()
	local files = vim.treesitter.query.get_files('gotmpl', 'highlights')
	if #files == 0 then
		return
	end

	local target_priority = (vim.hl.priorities.semantic_tokens or 125) + 5
	local parts = {}
	for _, file in ipairs(files) do
		local ok, lines = pcall(vim.fn.readfile, file)
		if ok then
			local content = table.concat(lines, '\n')
			-- Strip `; extends` markers when concatenating multiple query files
			content = content:gsub('^%s*;%s*extends%s*\n?', '')
			table.insert(parts, content)
		end
	end

	if #parts == 0 then
		return
	end

	local patched = table.concat(parts, '\n'):gsub('%(#set!%s+priority%s+%d+%)', ('(#set! priority %d)'):format(target_priority))
	vim.treesitter.query.set('gotmpl', 'highlights', patched)
end

---Register the `#inject-gotmpl-host-lang!` Tree-sitter directive used by `queries/gotmpl/injections.scm`
---to inject each buffer's native filetype parser into `gotmpl` `(text)` nodes.
local function register_directive()
	vim.treesitter.query.add_directive('inject-gotmpl-host-lang!', function(_, _, source, _, metadata)
		if type(source) ~= 'number' or not vim.api.nvim_buf_is_valid(source) then
			return
		end

		local ft = vim.bo[source].filetype
		if not ft or ft == '' or ft == 'gotmpl' or ft == 'helm' then
			return
		end

		local lang = vim.treesitter.language.get_lang(ft)
		if not lang or lang == 'gotmpl' or lang == 'helm' then
			return
		end

		if treesitter.lang_has_parser(lang) and pcall(vim.treesitter.language.add, lang) then
			metadata['injection.language'] = lang
		end
	end, { force = true })
end

---Check whether `bufnr` matches any rule configured in `MYVAR.gotmpl`
---@param bufnr integer
---@return boolean
function M.matches_config(bufnr)
	bufnr = resolve_bufnr(bufnr)
	if not vim.api.nvim_buf_is_valid(bufnr) or vim.bo[bufnr].buftype ~= '' then
		return false
	end

	local cfg = MYVAR.gotmpl
	if type(cfg) ~= 'table' then
		return false
	end

	local ft = vim.bo[bufnr].filetype
	if ft ~= '' and vim.tbl_contains(MYVAR.utilities_ft, ft) then
		return false
	end

	-- Match by filetype
	if ft ~= '' and type(cfg.filetypes) == 'table' and vim.tbl_contains(cfg.filetypes, ft) then
		return true
	end

	local buf_name = vim.api.nvim_buf_get_name(bufnr)
	if buf_name ~= '' then
		-- Match by exact filename
		local basename = vim.fs.basename(buf_name)
		if type(cfg.filenames) == 'table' and vim.tbl_contains(cfg.filenames, basename) then
			return true
		end

		-- Match by file extension (accepting extensions with or without a leading dot)
		local ext = vim.fn.fnamemodify(buf_name, ':e')
		if ext ~= '' and type(cfg.extensions) == 'table' then
			for _, configured_ext in ipairs(cfg.extensions) do
				if configured_ext:gsub('^%.', '') == ext then
					return true
				end
			end
		end

		-- Match by Lua pattern against full path
		if type(cfg.patterns) == 'table' then
			for _, pattern in ipairs(cfg.patterns) do
				if buf_name:match(pattern) ~= nil then
					return true
				end
			end
		end
	end

	-- Match by custom predicate functions
	if type(cfg.predicates) == 'table' then
		for _, predicate in ipairs(cfg.predicates) do
			if type(predicate) == 'function' and predicate(bufnr) == true then
				return true
			end
		end
	end

	return false
end

---Start `gotmpl` Tree-sitter highlighting on `bufnr` (installing the `gotmpl` parser if missing)
---@param bufnr integer
local function enable_treesitter(bufnr)
	local function start_gotmpl()
		if not vim.api.nvim_buf_is_valid(bufnr) or not vim.b[bufnr].gotmpl_enabled then
			return
		end

		if vim.treesitter.highlighter.active[bufnr] then
			vim.treesitter.stop(bufnr)
		end

		vim.treesitter.start(bufnr, 'gotmpl')
	end

	if pcall(vim.treesitter.language.add, 'gotmpl') then
		start_gotmpl()
		return
	end

	-- Install `gotmpl` parser asynchronously if it is not installed yet
	local ok, nvim_ts = pcall(require, 'nvim-treesitter')
	if not ok then
		return
	end

	nvim_ts.install({ 'gotmpl' }):await(function(err)
		if err then
			vim.notify('Failed to install gotmpl parser: ' .. vim.inspect(err), vim.log.levels.ERROR, { title = NOTIFY_TITLE })
			return
		end

		vim.schedule(start_gotmpl)
	end)
end

---Stop `gotmpl` Tree-sitter highlighting and restore the buffer's native filetype highlighting if available
---@param bufnr integer
local function disable_treesitter(bufnr)
	if not vim.api.nvim_buf_is_valid(bufnr) then
		return
	end

	if vim.treesitter.highlighter.active[bufnr] then
		vim.treesitter.stop(bufnr)
	end

	if treesitter.buffer_has_parser(bufnr) then
		pcall(vim.treesitter.start, bufnr)
	end
end

---Attach the `gotmpl_helm_ls` LSP server to `bufnr`
---@param bufnr integer
local function attach_lsp(bufnr)
	if MYVAR.in_vscode or vim.tbl_contains(MYVAR.lsp_servers_to_disable, LSP_SERVER_NAME) then
		return
	end

	if #vim.lsp.get_clients({ bufnr = bufnr, name = LSP_SERVER_NAME }) > 0 then
		return
	end

	-- Ensure `nvim-lspconfig` is loaded so `lsp/helm_ls.lua` is in `runtimepath` and global capabilities are configured
	if package.loaded['lazy'] then
		require('lazy').load({ plugins = { 'nvim-lspconfig' } })
	end

	local base_config = vim.lsp.config[LSP_SERVER_NAME]
	if not base_config then
		vim.notify(('LSP configuration "%s" not found'):format(LSP_SERVER_NAME), vim.log.levels.WARN, { title = NOTIFY_TITLE })
		return
	end

	local config = vim.deepcopy(base_config)
	config.name = LSP_SERVER_NAME

	if type(config.cmd) == 'table' and config.cmd[1] and vim.fn.executable(config.cmd[1]) == 0 then
		vim.notify(('LSP executable "%s" not found in PATH'):format(config.cmd[1]), vim.log.levels.WARN, { title = NOTIFY_TITLE })
		return
	end

	if type(config.root_dir) ~= 'string' then
		local buf_name = vim.api.nvim_buf_get_name(bufnr)
		local root_dir = config.root_markers and vim.fs.root(bufnr, config.root_markers) or nil
		if not root_dir and buf_name ~= '' then
			root_dir = vim.fs.dirname(buf_name)
		end
		config.root_dir = root_dir or vim.fn.getcwd()
	end

	vim.lsp.start(config, { bufnr = bufnr })
end

---Detach the `gotmpl_helm_ls` LSP server from `bufnr`
---@param bufnr integer
local function detach_lsp(bufnr)
	for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr, name = LSP_SERVER_NAME })) do
		vim.lsp.buf_detach_client(bufnr, client.id)
	end
end

---Check whether Go template support is currently enabled on `bufnr`
---@param bufnr? integer
---@return boolean
function M.is_enabled(bufnr)
	bufnr = resolve_bufnr(bufnr)
	return vim.api.nvim_buf_is_valid(bufnr) and vim.b[bufnr].gotmpl_enabled == true
end

---Enable Go template Tree-sitter highlighting and `gotmpl_helm_ls` LSP on `bufnr`
---@param bufnr? integer
function M.enable(bufnr)
	bufnr = resolve_bufnr(bufnr)
	if not vim.api.nvim_buf_is_valid(bufnr) then
		return
	end

	vim.b[bufnr].gotmpl_enabled = true
	enable_treesitter(bufnr)
	attach_lsp(bufnr)
end

---Disable Go template Tree-sitter highlighting and detach `gotmpl_helm_ls` LSP from `bufnr`
---@param bufnr? integer
function M.disable(bufnr)
	bufnr = resolve_bufnr(bufnr)
	if not vim.api.nvim_buf_is_valid(bufnr) then
		return
	end

	vim.b[bufnr].gotmpl_enabled = false
	detach_lsp(bufnr)
	disable_treesitter(bufnr)
end

---Toggle Go template support on `bufnr`
---@param bufnr? integer
function M.toggle(bufnr)
	bufnr = resolve_bufnr(bufnr)
	if M.is_enabled(bufnr) then
		M.disable(bufnr)
	else
		M.enable(bufnr)
	end
end

---Show the current Go template status for `bufnr`
---@param bufnr? integer
function M.status(bufnr)
	bufnr = resolve_bufnr(bufnr)
	local enabled = M.is_enabled(bufnr)
	local lsp_attached = #vim.lsp.get_clients({ bufnr = bufnr, name = LSP_SERVER_NAME }) > 0
	local highlighter = vim.treesitter.highlighter.active[bufnr]
	local ts_lang = highlighter and highlighter.tree:lang() or 'none'

	vim.notify(
		('GoTmpl: %s | Tree-sitter root: %s | LSP (%s): %s'):format(
			enabled and 'enabled' or 'disabled',
			ts_lang,
			LSP_SERVER_NAME,
			lsp_attached and 'attached' or 'detached'
		),
		vim.log.levels.INFO,
		{ title = NOTIFY_TITLE }
	)
end

---Setup Go template Tree-sitter directive, auto-enable autocmds, and `:GoTmpl` user command
function M.setup()
	if did_setup then
		return
	end
	did_setup = true

	register_directive()
	raise_gotmpl_highlight_priority()

	local group = vim.api.nvim_create_augroup('GoTmplAutoEnable', { clear = true })
	vim.api.nvim_create_autocmd({ 'BufReadPost', 'BufNewFile', 'FileType' }, {
		group = group,
		callback = function(args)
			local bufnr = args.buf
			-- Respect explicit runtime disable via `:GoTmpl disable`
			if vim.b[bufnr].gotmpl_enabled == false then
				return
			end

			if M.is_enabled(bufnr) or M.matches_config(bufnr) then
				M.enable(bufnr)
			end
		end,
	})

	MYFUNC.create_user_command_from_handler('GoTmpl', {
		enable = function(...)
			VALIDATE.no_args({ ... })
			M.enable(0)
		end,

		disable = function(...)
			VALIDATE.no_args({ ... })
			M.disable(0)
		end,

		toggle = function(...)
			VALIDATE.no_args({ ... })
			M.toggle(0)
		end,

		status = function(...)
			VALIDATE.no_args({ ... })
			M.status(0)
		end,
	}, {
		desc = 'Enable, disable, toggle, or inspect Go template support for the current buffer',
		nargs = '+',
	})
end

return M
