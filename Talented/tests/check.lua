-- Minimal test runner: check.test(name, func), check.eq(actual, expected)
local check = {passed = 0, failed = 0}

local function show(value)
	if type(value) ~= "table" then return type(value) == "string" and ("%q"):format(value) or tostring(value) end
	local keys, parts = {}, {}
	for k in pairs(value) do keys[#keys+1] = k end
	table.sort(keys, function(a, b)
		if type(a) == "number" and type(b) == "number" then return a < b end
		return tostring(a) < tostring(b)
	end)
	for _, k in ipairs(keys) do parts[#parts+1] = tostring(k).."="..show(value[k]) end
	return "{"..table.concat(parts, ", ").."}"
end

function check.eq(actual, expected, what)
	if type(actual) == "number" and type(expected) == "number" and math.abs(actual - expected) < 1e-9 then return end
	if show(actual) ~= show(expected) then
		error((what and what..": " or "").."expected "..show(expected)..", got "..show(actual), 2)
	end
end

function check.test(name, func)
	local ok, err = xpcall(func, debug.traceback)
	if ok then
		check.passed = check.passed + 1
	else
		check.failed = check.failed + 1
		print("FAIL "..name.."\n     "..err:gsub("\n", "\n     "))
	end
end

return check
