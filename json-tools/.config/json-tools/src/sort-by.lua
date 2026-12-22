require("lib.help").handle_help_message([[
Sort the input rows by an expression.

USAGE
sort-by [-h | --help]
	Show this help message.

sort-by <sort-expression>
	Prints the rows sorted by the given Lua expression.

SORT EXPRESSION
	The expression is a Lua code that evaluates to a sort key (or comparable value).
	Examples: `i.name`, `i.size`, `tonumber(i.count)`.
	You can access the row fields via the `i` table.
]])

local parser = require("lib.json_parser")
local expression = require("lib.expression")

---@param a any
---@param b any
---@return boolean
local function default_less(a, b)
	if a == b then
		return false
	end
	if a == nil then
		return false -- push nils to the end
	end
	if b == nil then
		return true
	end
	if type(a) == type(b) and (type(a) == "number" or type(a) == "string") then
		return a < b
	end
	return tostring(a) < tostring(b)
end

---@return string?
local function main()
	local sort_expression = table.concat(arg, " ")
	if sort_expression == "" then
		return "missing sort expression"
	end

	local key_function, err = expression.compile_function({ "i" }, "return " .. sort_expression)
	if err then
		return "error compiling sort expression function: " .. err
	end

	local rows = {}

	err = parser.handle_input(function(input)
		local key = key_function(input)
		table.insert(rows, {
			row = input,
			key = key,
		})
	end)

	if err then
		return "error handling input: " .. err
	end

	table.sort(rows, function(a, b)
		return default_less(a.key, b.key)
	end)

	for _, entry in ipairs(rows) do
		parser.write_table_output(entry.row)
	end
end

local err = main()
if err then
	print(err)
end
