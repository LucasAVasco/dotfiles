local M = {}

function file_exists(path)
	local file = io.open(path, "r")
	if file then
		file:close()
		return true
	end
	return false
end

---@class KeyboardLayout
---@field layout string
---@field variant? string

---Gets the keyboard layouts.
---@return table<string, KeyboardLayout> KeyboardToLayout Map each keyboard name to its layout.
function M.get_keyboard_layout_map()
	local dir = os.getenv("HOME") .. "/.local/state/custom-desktop/"
	local file_path = dir .. "/keyboard-layouts"

	if not file_exists(file_path) then
		return {}
	end

	---@type table<string, KeyboardLayout>
	local response = {}
	for line in io.lines(file_path) do
		local layout
		local variant

		-- Device

		---@cast line string
		local layout_index = line:find("\t", 0, true)
		assert(layout_index, "Can not find separator")

		local device = line:sub(0, layout_index - 1)

		-- Variant ad layout

		local variant_index = line:find("\t", layout_index + 1, true)
		if variant_index then
			layout = line:sub(layout_index + 1, variant_index - 1)
			variant = line:sub(variant_index + 1, #line)
		else
			layout = line:sub(layout_index + 1, #line)
		end
		response[device] = {
			layout = layout,
			variant = variant,
		}
	end

	return response
end

return M
