_G.MYVAR = {}
_G.MYPLUGVAR = {}

MYVAR.in_vscode = vim.g.vscode
MYVAR.not_in_vscode = not MYVAR.in_vscode

MYVAR.utilities_ft = {
	'terminal',
	'prompt',
	'NvimTree',
	'neo-tree',
	'calendar',
	'guihua',
	'lazy', -- 'lazy.nvim'
	'noice',
	'blink-cmp-menu',
	'snacks_dashboard',
	'snacks_picker_input', -- 'snacks.nvim'
	'undotree',
	'qf',
	'trouble',
	'dropbar_menu',
	'dropbar_menu_fzf',

	-- AI
	'codecompanion',
	'AvanteInput',
	'Avante',
	'AvanteSelectedFiles',

	-- Neotest
	'neotest-summary',
	'neotest-output-panel',

	-- 'Telescope' plugin
	'Telescope',
	'TelescopePrompt',

	-- 'nvim-dap-ui' plugin
	'dap-repl',
	'dapui_breakpoints',
	'dapui_console',
	'dapui_scopes',
	'dapui_stacks',
	'dapui_watches',

	-- dbms-ui.nvim
	'dbms-ui-charts',
	'dbms-ui-cloud',
	'dbms-ui-dashboard',
	'dbms-ui-data',
	'dbms-ui-discovery',
	'dbms-ui-dropdown',
	'dbms-ui-explorer',
	'dbms-ui-form',
	'dbms-ui-help',
	'dbms-ui-history',
	'dbms-ui-mcp',
	'dbms-ui-plan',
	'dbms-ui-results',
	'dbms-ui-sampling',
	'dbms-ui-schedules',
	'dbms-ui-task-runs',
	'dbms-ui-tasks',
}

---You can use this global variable to disable some LSP servers. Add their names (same used by `lspconfig`) to this list before the
---`lspconfig` configuration
---@type string[]
MYVAR.lsp_servers_to_disable = {}

-- Snippets configuration
MYVAR.snippets = {
	-- Helm configurations
	helm = {
		-- Helm helper configurations
		helper = {
			-- Enable snippets related to Helm helper. Replace some snippets to a version that uses the Helm helper
			enabled = false,

			-- Value of the 'app.kubernetes.io/part-of' label
			part_of = 'part-of',

			-- Value of the helper library
			name = 'helm',
		},
	},
}

MYVAR.formatter = {
	---List of functions that return `true` if the file should not be formatted or `false` otherwise
	---@type (fun(buffer_number: number): boolean)[]
	check_disabled = {},

	---List of filetypes that should not be formatted
	---@type string[]
	disabled_filetypes = {},
}

MYVAR.python = {
	-- Default line size value is compatible with Black and Ruff

	line_length = 88, -- Max line size as specified by E501 (https://docs.astral.sh/ruff/rules/line-too-long/)
}

---Configure which buffers automatically receive Go template Tree-sitter highlighting and LSP support.
MYVAR.gotmpl = {
	---Filetypes to enable Go template support on (e.g. `'yaml'`, `'toml'`, `'dockerfile'`).
	---@type string[]
	filetypes = {},

	---Exact file basenames to enable Go template support on (e.g. `'config.yaml'`, `'Dockerfile'`).
	---@type string[]
	filenames = {},

	---File extensions (without leading dot) to enable Go template support on (e.g. `'tmpl'`, `'tpl'`).
	---@type string[]
	extensions = {},

	---Lua patterns matched against the full buffer path (e.g. `'.*/templates/.*%.yaml$'`).
	---@type string[]
	patterns = {},

	---Predicate functions returning `true` when Go template support should be enabled for the buffer.
	---@type (fun(bufnr: integer): boolean)[]
	predicates = {},
}

MYLSPVAR = {
	ltex_plus = {
		language = 'en-US',
	},
}
