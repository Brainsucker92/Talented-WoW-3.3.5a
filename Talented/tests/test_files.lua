-- The client warns about a file that an addon lists and does not have.
local check = require("check")

local function listed(list, missing)
	local file = assert(io.open(list, "rb"))
	local text = file:read("*a"):gsub("^\239\187\191", ""):gsub("<!%-%-.-%-%->", "")
	file:close()

	local names = {}
	if list:match("%.toc$") then
		for line in text:gmatch("[^\r\n]+") do
			local name = line:match("^%s*([^#%s].-)%s*$")
			if name then names[#names + 1] = name end
		end
	else
		for tag in text:gmatch("<%a+%s[^>]*>") do
			local name = (tag:match("^<Script%s") or tag:match("^<Include%s")) and tag:match('%sfile%s*=%s*"([^"]+)"')
			if name then names[#names + 1] = name end
		end
	end

	for _, name in ipairs(names) do
		-- a .toc names files from the addon folder, an .xml from its own
		local path = (list:match("^(.*/)") or "") .. name:gsub("\\", "/")
		local found = io.open(path, "rb")
		if not found then
			missing[#missing + 1] = path
		else
			found:close()
			if path:match("%.xml$") then listed(path, missing) end
		end
	end
end

check.test("every file Talented lists is there", function()
	local missing = {}
	listed("Talented.toc", missing)
	check.eq(missing, {})
end)
