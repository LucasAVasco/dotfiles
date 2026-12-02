if vim.env.ALLOW_EXTERNAL_SOFTWARE == 'y' then
	-- Configuration based on the official documentation at: https://github.com/nvim-treesitter/nvim-treesitter-textobjects
	-- And on the following video: https://www.youtube.com/watch?v=CEMPq_r8UYQ
	local ts_text_objects = {
		select = {
			['ih'] = { query = '@frame.inner', desc = 'Inner part of a frame' },
			['ah'] = { query = '@frame.outer', desc = 'Outer part of a frame' },
		},

		move = {
			goto_previous_start = {
				['[h'] = { query = '@frame.outer', desc = 'Outer part of a frame' },
			},

			goto_previous_end = {
				['[H'] = { query = '@frame.outer', desc = 'Outer part of a frame' },
			},

			goto_next_start = {
				[']h'] = { query = '@frame.outer', desc = 'Outer part of a frame' },
			},

			goto_next_end = {
				[']H'] = { query = '@frame.outer', desc = 'Outer part of a frame' },
			},
		},
	}

	-- Select text objects

	for k, v in pairs(ts_text_objects.select) do
		vim.keymap.set({ 'x', 'o' }, k, function()
			require('nvim-treesitter-textobjects.select').select_textobject(v.query, 'textobjects')
		end, { buffer = true, desc = v.desc })
	end

	-- Move text objects

	for k, v in pairs(ts_text_objects.move.goto_previous_start) do
		vim.keymap.set({ 'n', 'x', 'o' }, k, function()
			require('nvim-treesitter-textobjects.move').goto_previous_start(v.query, 'textobjects')
		end, { buffer = true, desc = v.desc })
	end

	for k, v in pairs(ts_text_objects.move.goto_previous_end) do
		vim.keymap.set({ 'n', 'x', 'o' }, k, function()
			require('nvim-treesitter-textobjects.move').goto_previous_end(v.query, 'textobjects')
		end, { buffer = true, desc = v.desc })
	end

	for k, v in pairs(ts_text_objects.move.goto_next_start) do
		vim.keymap.set({ 'n', 'x', 'o' }, k, function()
			require('nvim-treesitter-textobjects.move').goto_next_start(v.query, 'textobjects')
		end, { buffer = true, desc = v.desc })
	end

	for k, v in pairs(ts_text_objects.move.goto_next_end) do
		vim.keymap.set({ 'n', 'x', 'o' }, k, function()
			require('nvim-treesitter-textobjects.move').goto_next_end(v.query, 'textobjects')
		end, { desc = v.desc })
	end
end
