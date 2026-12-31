-- The two menus of the main window, as the lists the client gets.
local check = require("check")
local wow = require("wow")

local function plain(text) return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- the texts of a menu; "-" in front of one that can't be chosen, "*" in front of the marked one
local function lines(menu)
	local result = {}
	for index, entry in ipairs(menu) do
		result[index] = (entry.disabled and "-" or "") .. (entry.checked and "*" or "") .. plain(entry.text)
	end
	return result
end

local function hunter()
	local game = wow.new{class = "HUNTER", free = {5}}
	game:openTalents()
	return game, game.talented.Menus
end

local function inspect(game, name, broken)
	local ranks = game:empty("MAGE")
	ranks[1][1] = broken and 99 or 1
	game:inspect{name = name, class = "MAGE", ranks = ranks}
end

check.test("the menu of the templates has the specs, the pet, every class and the inspected players", function()
	local game, Menus = hunter()
	game:build("B", {{1, 1, 1}}, "MAGE")
	game:build("A", {}, "MAGE")
	local menu = Menus.Templates()
	check.eq(lines(menu), {"Primary - 0/0/0", "-Secondary", "-View Pet Spec", "-", "WARRIOR", "DEATHKNIGHT", "PALADIN",
		"PRIEST", "SHAMAN", "DRUID", "ROGUE", "MAGE", "WARLOCK", "HUNTER", "-Ferocity", "-Tenacity", "-Cunning", "-",
		"-Inspected Characters"})
	local mage = lines(menu[12].menuList)
	check.eq({mage[1], mage[2], mage[3]}, {"*A - 0/0/0", "B - Arcane 1/0/0", "-"})
	game = wow.new()
	game:openTalents()
	check.eq({lines(game.talented.Menus.Templates())[3], lines(game.talented.Menus.Templates())[1]}, {"-", "*Primary - 0/0/0"})
end)

check.test("a player whose talents can't be read any more leaves the menu", function()
	local game, Menus = hunter()
	inspect(game, "Bob")
	inspect(game, "Carl")
	local function inspected()
		local menu = Menus.Templates()
		return lines(menu[#menu].menuList)
	end
	check.eq(inspected(), {"Bob - 1 - Arcane 1/0/0", "Carl - 1 - Arcane 1/0/0"})
	inspect(game, "Bob", true)
	check.eq(inspected(), {"Carl - 1 - Arcane 1/0/0"})
	inspect(game, "Carl", true)
	local menu = Menus.Templates()
	check.eq(menu[#menu].disabled, true)
end)

check.test("a menu that was opened before does not change", function()
	local game, Menus = hunter()
	game:build("A")
	local before, actions = Menus.Templates(), Menus.Actions()
	local texts = {lines(before), lines(actions)}
	game:build("B", {}, "MAGE")
	game:choose("Templates", "Primary")
	Menus.Templates()
	Menus.Actions()
	check.eq({lines(before), lines(actions)}, texts)
end)

check.test("the color of a class is always written with two digits a part, and can change", function()
	local game, Menus = hunter()
	game:build("A", {}, "DRUID")
	local function color(menu, text) return game:find(menu, text).colorCode end
	game.env.RAID_CLASS_COLORS.DRUID = {r = 0, g = 0.44, b = 1}
	check.eq(color(Menus.Templates(), "DRUID"), "|cff0070ff")
	check.eq(color(Menus.Actions()[1].menuList, "DRUID"), "|cff0070ff")
	game.env.CUSTOM_CLASS_COLORS = {DRUID = {r = 1, g = 0, b = 0}}
	check.eq(color(Menus.Templates(), "DRUID"), "|cffff0000")
	check.eq(color(Menus.Actions()[1].menuList, "MAGE"), "|cff7f7f7f")
	check.eq(color(Menus.Actions()[1].menuList, "Cunning"), "|cffe0a040")
end)

check.test("an action is done with the template that was shown when the menu opened", function()
	local game, Menus = hunter()
	game:build("A")
	local menu = Menus.Actions()
	game:build("B")
	game:find(menu, "Delete template").func()
	check.eq({game:templates(), game.env.TalentedFrame.editname:GetText()}, {{"B"}, "B"})
end)

check.test("a window can be locked and unlocked", function()
	local game = hunter()
	local frame = game.env.TalentedFrame
	local function choose()
		game:press(frame.close, "RightButton")
		local entry = game:find(game.menu, "Lock frame")
		entry.func()
		return entry.checked == true, frame:GetScript("OnMouseDown") == nil
	end
	check.eq({choose()}, {false, true})
	check.eq({choose()}, {true, false})
end)
