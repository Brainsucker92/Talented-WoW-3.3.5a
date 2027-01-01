-- The templates that come with Talented.
local check = require("check")
local wow = require("wow")

-- what every class has to offer
local ROLES = {
	DEATHKNIGHT = {"PvE DPS", "PvE Tank", "PvP DPS"},
	DRUID = {"PvE DPS", "PvE Healer", "PvE Tank", "PvP DPS", "PvP Healer"},
	HUNTER = {"PvE DPS", "PvP DPS"},
	MAGE = {"PvE DPS", "PvP DPS"},
	PALADIN = {"PvE DPS", "PvE Healer", "PvE Tank", "PvP DPS", "PvP Healer"},
	PRIEST = {"PvE DPS", "PvE Healer", "PvP DPS", "PvP Healer"},
	ROGUE = {"PvE DPS", "PvP DPS"},
	SHAMAN = {"PvE DPS", "PvE Healer", "PvP DPS", "PvP Healer"},
	WARLOCK = {"PvE DPS", "PvP DPS"},
	WARRIOR = {"PvE DPS", "PvE Tank", "PvP DPS"}
}

local function plain(text) return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

local function warrior(options)
	local game = wow.new(options or {free = {71}})
	game:openTalents()
	return game
end

-- the saved targets of the character; one without anything saved is not there at all
local function targets(saved)
	return ((saved.char or {})["Tester - Icecrown"] or {}).targets or {}
end

check.test("every class has a standard template for each of its roles, in PvE and in PvP", function()
	local Standard = wow.new().talented.Standard
	for class, expected in pairs(ROLES) do
		local roles, names, last = {}, {}, ""
		for _, template in ipairs(Standard:Of(class)) do
			local role = template.name:match("^(Pv[EP] %a+): ")
			if role ~= roles[#roles] then roles[#roles + 1] = role end
			check.eq({names[template.name], template.name > last}, {nil, true}, class .. " " .. template.name)
			names[template.name], last = true, template.name
		end
		check.eq(roles, expected, class)
	end
	check.eq(#Standard:Of("Cunning"), 0)
end)

check.test("every standard template has 71 points, keeps the rules and is of the tree it is named after", function()
	local talented = wow.new().talented
	for class in pairs(ROLES) do
		for _, template in ipairs(talented.Standard:Of(class)) do
			local what = class .. " " .. template.name
			local build = talented.Rules.Check(template)
			check.eq({build.total, talented.Rules.IsValid(template)}, {71, true}, what)
			local tree = talented.Trees.Of(class)[build.main].name
			check.eq(template.name:match(": (%a+)"), tree:match("^%a+"), what)
		end
	end
end)

check.test("every standard template has glyphs, and all that are listed fit", function()
	local talented, count = wow.new().talented, 0
	for class in pairs(ROLES) do
		for _, template in ipairs(talented.Standard:Of(class)) do
			local kinds = {0, 0}
			for slot, kind in ipairs(talented.Glyphs.SLOTS) do
				if template.glyphs[slot] then kinds[kind], count = kinds[kind] + 1, count + 1 end
			end
			check.eq({kinds[1] >= 2, kinds[2] >= 2}, {true, true}, class .. " " .. template.name)
		end
	end
	check.eq(count, 45 * 6 - 4) -- four slots are left to the player
end)

check.test("a character of level 80 can learn every standard template of its class", function()
	for class in pairs(ROLES) do
		local game = wow.new{class = class, free = {71}}
		game:openTalents()
		for _, template in ipairs(game.talented.Standard:Of(class)) do
			game.specs[1].ranks, game.specs[1].free = nil, 71
			game:fire("PLAYER_TALENT_UPDATE")
			game:choose("Templates", class, template.name)
			game:apply()
			game:answer()
			local learned = {game.specs[1].free}
			for tab, ranks in ipairs(game.specs[1].ranks) do learned[tab + 1] = table.concat(ranks) end
			local wanted = {0}
			for tab, ranks in ipairs(template) do wanted[tab + 1] = table.concat(ranks) end
			check.eq(learned, wanted, class .. " " .. template.name)
		end
	end
end)

check.test("/talented apply knows the standard templates of the own class, after those of the player", function()
	local game = warrior()
	game:apply("PvE DPS: Fury")
	game:answer()
	check.eq({game.specs[1].free, game.specs[1].ranks[2][1]}, {0, game.talented.Standard:Get("WARRIOR", "PvE DPS: Fury")[2][1]})

	game = warrior()
	game:build("PvE DPS: Fury", {{1, 1, 1}})
	game:apply("PvE DPS: Fury")
	game:answer()
	check.eq(game.specs[1].free, 70)

	game = warrior()
	game:apply("PvE DPS: Fire") -- of another class
	check.eq(game.sent, nil)
	check.eq(game.chat[#game.chat]:find('unknown template "PvE DPS: Fire"', 1, true) ~= nil, true)
end)

check.test("the menu has the templates of the player first and then the standard ones", function()
	local game = warrior()
	local function lines()
		local result = {}
		for index, entry in ipairs(game:find(game.talented.Menus.Templates(), "WARRIOR").menuList) do
			result[index] = (entry.isTitle and "#" or "") .. plain(entry.text)
		end
		return result
	end
	local standard = {"#Standard templates", "PvE DPS: Arms - Arms 57/14/0", "PvE DPS: Fury - Fury 18/53/0",
		"PvE Tank: Protection - Protection 15/5/51", "PvP DPS: Arms - Arms 60/11/0"}
	check.eq(lines(), standard)
	game:build("Zzz")
	game:build("Own")
	check.eq(lines(), {"Own - 0/0/0", "Zzz - 0/0/0", "", unpack(standard)})
end)

check.test("a standard template can't be changed, renamed or deleted, its copy can", function()
	for _, always_edit in ipairs{false, true} do
		local game = warrior{free = {71}, profile = {always_edit = always_edit, level_cap = false}}
		local frame, name = game.env.TalentedFrame, "PvE DPS: Fury"
		game:choose("Templates", "WARRIOR", name)
		local template = game.talented.MainWindow:GetTemplate()
		check.eq({game:heading(), frame.checkbox:IsShown(), frame.editname:IsShown()}, {name, false, false})
		check.eq({game:offers("Actions", "Delete template"), game:offers("Actions", "Apply template")}, {false, true})
		local before = game.talented.Template.ToText(template)
		game:click(2, 1, "RightButton")
		game:click(3, 1)
		game.talented:UpdateTemplateName(template, "Mine")
		check.eq({game.talented.Template.ToText(template), template.name}, {before, name})

		game:choose("Actions", "Copy template")
		if not game:editing() then game:edit() end
		check.eq({game:templates(), game:shown(3)}, {{"Copy of " .. name}, 0})
		game:click(3, 1)
		check.eq({game:shown(3), game.talented.Template.ToText(template)}, {1, before})
	end
end)

check.test("standard templates of other classes can only be looked at and copied", function()
	local game = warrior()
	game:choose("Templates", "MAGE", "PvP DPS: Frost")
	check.eq({game:offers("Actions", "Apply template"), game:offers("Actions", "Set as target"),
		game:offers("Actions", "Copy template")}, {false, false, true})
end)

check.test("standard templates are not saved, and those of the player stay as they are", function()
	local game = warrior()
	game:build("PvE DPS: Fury", {{1, 1, 2}})
	game:choose("Templates", "WARRIOR", "PvP DPS: Arms")
	local saved = game:logout()
	local names = {}
	for name in pairs(saved.global.templates) do names[#names + 1] = name end
	check.eq(names, {"PvE DPS: Fury"})
	game = warrior{free = {71}, saved = saved}
	check.eq({game:templates(), game:template("PvE DPS: Fury")[1][1]}, {{"PvE DPS: Fury"}, 2})
end)

check.test("a standard template can be the target, also after the next login", function()
	local game = warrior()
	-- one of the player with the same name is something else
	game:build("PvE Tank: Protection", {{1, 1, 1}})
	local tank = game.talented.Standard:Get("WARRIOR", "PvE Tank: Protection")
	game.talented:OpenTemplate(tank)
	game:choose("Actions", "Set as target")
	game:choose("Templates", "Primary")
	check.eq({game:heading(), game:shownBeside(3, 2)}, {"Target: PvE Tank: Protection", tank[3][2]})
	local saved = game:logout()
	check.eq(targets(saved), {{class = "WARRIOR", standard = "PvE Tank: Protection"}})

	game = warrior{free = {71}, saved = saved}
	check.eq({game:heading(), game:shownBeside(3, 2)}, {"Target: PvE Tank: Protection", tank[3][2]})
	game:choose("Actions", "Clear target")
	check.eq({game:heading(), targets(game:logout())}, {"Primary", {}})
end)

check.test("a target that no longer comes with Talented is forgotten", function()
	for _, gone in ipairs{{class = "WARRIOR", standard = "PvE DPS: Bow"}, {class = "BARD", standard = "PvE DPS: Lute"}, {}} do
		local saved = warrior():logout()
		saved.char = {["Tester - Icecrown"] = {targets = {gone}}}
		local game = warrior{free = {71}, saved = saved}
		check.eq({game:heading(), targets(game:logout())}, {"Primary", {}})
	end
end)
