local wezterm = require('wezterm')

---Check if a text is empty (nil, empty or only white spaces).
---@param text string?
---@return boolean
local function is_blank(text)
	return text == nil or text:match('^%s*$') ~= nil
end

---Get the index of the last non-empty output zone.
---@param pane any WezTerm pane.
---@param zones table[] Semantic zones.
---@return integer? index Index of the zone in `zones`.
---@return string? text Text of the zone.
local function find_last_output(pane, zones)
	for i = #zones, 1, -1 do
		local zone = zones[i]

		if zone.semantic_type == 'Output' then
			local text = pane:get_text_from_semantic_zone(zone)

			if not is_blank(text) then
				return i, text
			end
		end
	end
end

---Check if a prompt text is a continuation prompt (PS2). Examples: '> ', 'for> ', 'for dquote> '.
---@param text string?
---@return boolean
local function is_continuation_prompt(text)
	return text ~= nil and text:match('^[%a ]*>%s*$') ~= nil
end

---Get the command (possibly multi-line) that generated the output zone at `output_index`.
---@param pane any WezTerm pane.
---@param zones table[] All semantic zones.
---@param output_index integer Index of the output zone in `zones`.
---@return string? command
local function get_command_of_output(pane, zones, output_index)
	local lines = {}

	for i = output_index - 1, 1, -1 do
		local zone = zones[i]
		local text = pane:get_text_from_semantic_zone(zone)

		if zone.semantic_type == 'Input' then
			-- An input zone may span multiple lines. Remove trailing white spaces of each line
			local zone_lines = {}
			for line in ((text or '') .. '\n'):gmatch('(.-)\n') do
				table.insert(zone_lines, (line:gsub('%s+$', '')))
			end

			for j = #zone_lines, 1, -1 do
				table.insert(lines, 1, zone_lines[j])
			end
		elseif zone.semantic_type == 'Output' then
			-- Blank cells between input lines. A non-empty output belongs to a previous command
			if not is_blank(text) then
				break
			end
		elseif zone.semantic_type == 'Prompt' then
			-- Continuation prompts are part of the command. The primary prompt is the start of the command
			if not is_continuation_prompt(text) then
				break
			end
		end
	end

	-- Remove empty lines at the start and end
	while #lines > 0 and lines[1] == '' do
		table.remove(lines, 1)
	end

	while #lines > 0 and lines[#lines] == '' do
		table.remove(lines)
	end

	if #lines == 0 then
		return nil
	end

	return table.concat(lines, '\n')
end

-- Event to copy the output of the last non-empty output.
wezterm.on('copy-last-output', function(_, pane)
	local _, output = find_last_output(pane, pane:get_semantic_zones('Output'))

	if not output then
		return
	end

	io.popen('clip-copy --stdin', 'w'):write(output):close()
end)

-- Event to copy the last non-empty output with the command (may be multi-line) that generated it.
wezterm.on('copy-last-output-with-command', function(_, pane)
	local zones = pane:get_semantic_zones()

	local output_index, output = find_last_output(pane, zones)
	if not output_index then
		return
	end

	local command = get_command_of_output(pane, zones, output_index)
	if not command then
		return
	end

	local text = '$ ' .. command .. '\n\n' .. output

	io.popen('clip-copy --stdin', 'w'):write(text):close()
end)
