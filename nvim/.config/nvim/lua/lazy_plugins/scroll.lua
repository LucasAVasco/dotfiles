return {
	{
		'petertriho/nvim-scrollbar',
		lazy = false,

		keys = {
			{
				'<leader>mj',
				function()
					require('scrollbar').jump()
				end,
				mode = 'n',
			},
			{
				'<leader>mp',
				function()
					require('scrollbar').peek()
				end,
				mode = 'n',
			},
			{
				'<leader>mg',
				function()
					require('scrollbar').glance()
				end,
				mode = 'n',
			},
		},

		---@module 'scrollbar.types'
		---@type ScrollbarUserConfig
		opts = {
			exclude = {
				filetypes = MYVAR.utilities_ft,

				when = function(ctx)
					local win = ctx.winid

					-- Disables when window is smaller than 80 characters
					return vim.api.nvim_win_get_width(win) < 80
				end,
			},

			providers = {
				gitsigns = true,
			},

			scrollbar = {
				preset = 'intellij',
			},

			minimap = {
				enabled = true,
				preset = 'zed',
			},
		},
	},
}
