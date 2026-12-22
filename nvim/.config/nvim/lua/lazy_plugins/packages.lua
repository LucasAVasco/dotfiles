--[[
	Plugins to manage external packages

	Add the `MYPLUGFUNC.ensure_mason_package_installed()` function to ensure that `mason.nvim` will install a package. You can use this
	function in any part of you `lazy.nvim` configuration code (inside the `config` and `init` functions). The package will be installed
	after `mason.nvim` setup (call to `require('mason')`)
]]

-- API to ensure that a `mason.nvim` package is installed {{{

---@class lazy_plugins.packages.mason_install_callbacks
---@field on_success? fun(receipt: InstallReceipt) Called when the package is successfully installed
---@field on_failure? fun(error: any) Called when the package fails to install
---@field on_after? fun() Called whether the package is installed or not (after the `on_success` or `on_failure` callbacks)

---Packages waiting for `mason.nvim` to be ready
---@type { name: string, callbacks: lazy_plugins.packages.mason_install_callbacks }[]
local mason_packages_to_install = {}

---`mason.nvim` is configured and all its registries are loaded (local registries are loaded in background)
local mason_ready = false

---Install a package if it is not installed. `mason.nvim` must be ready
---@param package_name string
---@param callbacks lazy_plugins.packages.mason_install_callbacks
local function install_mason_package(package_name, callbacks)
	local registry = require('mason-registry')

	if not registry.has_package(package_name) then
		local message = 'Mason package "' .. package_name .. '" not found in any registry'
		vim.notify(message, vim.log.levels.ERROR)
		callbacks.on_failure(message)
		callbacks.on_after()
		return
	end

	local package = registry.get_package(package_name)
	if not package:is_installed() then
		package:install({}, function(success, receipt)
			if success then
				callbacks.on_success(receipt)
			else
				callbacks.on_failure(receipt)
			end
			callbacks.on_after()
		end)
	end
end

---Mark `mason.nvim` as ready and install the pending packages
local function set_mason_ready()
	mason_ready = true

	local pending_packages = mason_packages_to_install
	mason_packages_to_install = {}
	for _, package in ipairs(pending_packages) do
		install_mason_package(package.name, package.callbacks)
	end
end

---Set a package to be installed after `mason.nvim` configuration
---
---If called before `mason.nvim` is ready (configured and with all registries loaded), save the package. All pending packages are
---installed when it becomes ready. After this, any call to the current function will install the package instead of save it. This
---function does not starts `mason.nvim`. You need to do it by calling `require('mason')`.
---
---You can use this function inside the `init` or `config` function in your `lazy.nvim` configuration. Using it outside of these functions
---may result in it being called before `ensure_mason_package_installed()` is loaded.
---@param package_name string Package name. The same shown with the ':Mason' command
---@param callbacks? lazy_plugins.packages.mason_install_callbacks Callbacks.
function MYPLUGFUNC.ensure_mason_package_installed(package_name, callbacks)
	callbacks = callbacks or {}
	callbacks.on_success = callbacks.on_success or function() end
	callbacks.on_failure = callbacks.on_failure or function() end
	callbacks.on_after = callbacks.on_after or function() end

	if mason_ready then
		install_mason_package(package_name, callbacks)
	else
		table.insert(mason_packages_to_install, { name = package_name, callbacks = callbacks })
	end
end

---Ensure that a list of `mason.nvim` packages are installed.
---@param packages string[] List of package names.
function MYPLUGFUNC.ensure_mason_packages_are_installed(packages)
	for _, package in pairs(packages) do
		MYPLUGFUNC.ensure_mason_package_installed(package)
	end
end

-- }}}

return {
	{
		'williamboman/mason.nvim',

		build = ':MasonUpdate',

		---@module 'mason.settings'
		---@type MasonSettings
		opts = {
			registries = {
				'file:' .. MYPATHS.config .. '/mason-registry/',
				'github:mason-org/mason-registry',
			},
		},

		---@param opts MasonSettings
		config = function(_, opts)
			-- My fork of Mason registry (overrides already existing packages)
			local mason_registry_fork = MYPATHS.dev .. 'mason-registry/'
			if vim.fn.isdirectory(mason_registry_fork) == 1 then
				table.insert(opts.registries, 1, 'file:' .. mason_registry_fork)
			end

			-- Fallback packages (are overridden by already existing packages)
			mason_registry_fork = MYPATHS.dev .. 'mason-registry-fallback/'
			if vim.fn.isdirectory(mason_registry_fork) == 1 then
				table.insert(opts.registries, 'file:' .. mason_registry_fork)
			end

			-- Setup
			require('mason').setup(opts)

			-- Local ('file:') registries are only kept in memory, so they are not installed when Neovim starts. Loads them in background.
			-- `require('mason-registry').refresh()` is not used because it also updates the GitHub registry (network request) when any
			-- source is not installed. Emits 'update:success' when done, so 'mason-lspconfig' clears its package-to-server cache and the
			-- LSP configuration can lazy load the new servers. The pending packages are only installed after this (they may come from a
			-- local registry)
			local registry = require('mason-registry')
			local ok, err = pcall(function()
				---@type RegistrySource[]
				local pending_sources = {}
				for source in registry.sources:iterate({ include_uninstalled = true, include_synthesized = false }) do
					if not source:is_installed() then
						table.insert(pending_sources, source)
					end
				end

				if #pending_sources == 0 then
					set_mason_ready()
					return
				end

				require('mason-core.async').run(function()
					for _, source in ipairs(pending_sources) do
						source:install()
					end
				end, function()
					vim.schedule(function()
						local installed_sources = vim.tbl_filter(function(source)
							return source:is_installed()
						end, pending_sources)

						if #installed_sources > 0 then
							registry:emit('update:success', installed_sources)
						end

						set_mason_ready()
					end)
				end)
			end)

			-- Fallback if the internal API changes
			if not ok and not mason_ready then
				vim.notify('Failed to load the Mason registries in background: ' .. tostring(err), vim.log.levels.WARN)
				registry.refresh(function()
					vim.schedule(set_mason_ready)
				end)
			end
		end,
	},
	{
		'williamboman/mason-lspconfig.nvim',

		cmd = {
			'LspInstall',
			'LspUninstall',
		},
	},
}
