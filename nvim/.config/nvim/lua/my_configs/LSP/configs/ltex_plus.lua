---@module "my_configs.LSP.types"
---@type my_configs.LSP.LspServerConfig
local Config = {
	settings = {
		ltex = {
			language = MYLSPVAR.ltex_plus.language,
			latex = {
				environments = {
					outputbox = 'ignore',
				},
				commands = {
					['\\inputimg[]{}'] = 'ignore',
					['\\inputimg{}'] = 'ignore',
					['\\inputsvg[]{}'] = 'ignore',
					['\\inputsvg{}'] = 'ignore',
					['\\inputcsv{}'] = 'ignore',
					['\\inputcodeinline{}{}'] = 'ignore',
					['\\inputcodeheadless{}{}'] = 'ignore',
					['\\inputcode{}{}'] = 'ignore',
				},
			},
		},
	},
}

return Config
