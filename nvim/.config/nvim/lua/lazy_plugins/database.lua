return {
	{
		'LucasAVasco/dbms-ui.nvim',
		dependencies = {
			'MunifTanjim/nui.nvim',
		},
		build = 'make build',
		cmd = 'Dbms',

		keys = {
			{ '<leader>Me', '<CMD>Dbms explorer<CR>', desc = 'Toggle database explorer' },
		},

		cond = MYVAR.not_in_vscode,

		opts = {},
	},
}
