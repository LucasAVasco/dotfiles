require("lib.help").handle_help_message([[
Sort the input rows by a comparator expression.

USAGE
sort-expr [-h | --help]
	Show this help message.

sort-expr <sort-expression>
	Prints the rows sorted by the given Lua comparator expression.

SORT EXPRESSION
	The expression is a Lua boolean expression receiving `a` and `b` (two rows),
	returning `true` when `a` should come before `b`.
	Examples: `a.name < b.name`, `a.size > b.size`, `(a.priority or 0) < (b.priority or 0)`.
]])

local parser = require("lib.json_parser")
local expression = require("lib.expression")

---@return string?
local function main()
	local sort_expression = table.concat(arg, " ")
	if sort_expression == "" then
		return "missing sort expression"
	end

	local compare_function, err = expression.compile_function({ "a", "b" }, "return " .. sort_expression)
	if err then
		return "error compiling sort expression function: " .. err
	end

	local rows = {}

	err = parser.handle_input(function(input)
		table.insert(rows, input)
	end)

	if err then
		return "error handling input: " .. err
	end

	table.sort(rows, function(a, b)
		return compare_function(a, b) and true or false
	end)

	for _, row in ipairs(rows) do
		parser.write_table_output(row)
	end
end

local err = main()
if err then
	print(err)
end
