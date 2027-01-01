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

-- glyphs that do nothing without a talent, and the first rank of that talent; made from
-- the names and descriptions in the client
local NEEDS = {
	DEATHKNIGHT = "58616:55050 58635:51271 58642:55090 58647:49143 58673:49222 58676:55233 59307:49158"
		.. " 59327:48982 63330:49028 63331:49203 63332:49194 63335:49184",
	DRUID = "54813:33917 54824:18562 54828:48505 54830:5570 62080:48505 62135:50516 62969:50334"
		.. " 62970:48438 63056:50516 65243:61336",
	HUNTER = "56824:19434 56830:19574 56842:19506 56848:19386 56856:19552 63065:53209 63066:53301"
		.. " 63069:19503",
	MAGE = "56373:31687 56374:12472 56381:12042 62126:11113 63090:44572 63091:44457 63092:44425"
		.. " 63095:11426 70937:31687",
	PALADIN = "54924:31785 54925:20375 54927:35395 54930:31935 63218:53563 63219:53595"
		.. " 63220:53385 63224:20473",
	PRIEST = "55673:724 55675:34861 55685:20711 55687:15407 55689:15473 63229:47585 63231:47788"
		.. " 63235:47540 63248:33206",
	ROGUE = "56805:14983 56807:16511 56808:13750 56814:14278 56818:13877 56819:14185 63249:51662"
		.. " 63252:51690 63253:51713 63268:1329",
	SHAMAN = "55441:16190 55444:60103 55446:17364 55452:16166 62132:51490 63270:51490 63271:51533"
		.. " 63273:61295 63279:974 63280:30706",
	WARLOCK = "56216:63108 56229:17877 56233:30108 56235:17962 56246:30146 58080:18223 63302:48181"
		.. " 63303:59672 63304:50796 63312:19028",
	WARRIOR = "58368:12294 58369:23881 58376:12975 58384:12328 58388:20243 63324:46924 63325:46968"
		.. " 63326:50720"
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
	check.eq(count, 47 * 6 - 4) -- four slots are left to the player
end)

check.test("no standard template has a glyph for a talent that it does not learn", function()
	local talented = wow.new().talented
	for class in pairs(ROLES) do
		for _, template in ipairs(talented.Standard:Of(class)) do
			local learned = {}
			for tab, tree in ipairs(talented.Trees.Of(class)) do
				for index, talent in ipairs(tree) do
					learned[talent.ranks[1]] = (template[tab][index] or 0) > 0
				end
			end
			for glyph, talent in NEEDS[class]:gmatch("(%d+):(%d+)") do
				check.eq(learned[tonumber(talent)] ~= nil, true, class .. " has the talent " .. talent)
				if talented.Glyphs.Find(template.glyphs, tonumber(glyph)) then
					check.eq(learned[tonumber(talent)], true, class .. " " .. template.name .. ", glyph " .. glyph)
				end
			end
		end
	end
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
	local standard = {"#Standard templates (preliminary)", "PvE DPS: Arms - Arms 57/14/0", "PvE DPS: Fury - Fury 18/53/0",
		"PvE Tank: Protection - Protection 15/5/51",
		"PvE Tank: Protection (Cleave) - Protection 5/13/53", "PvP DPS: Arms - Arms 60/11/0"}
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

check.test("standard templates are marked as preliminary, their copies and other templates are not", function()
	local NOTE = "Preliminary: do not rely on it blindly! Please suggest improvements in the comments."
	local game = warrior{free = {71}}
	check.eq(game:note(), nil)
	game:build("Own")
	check.eq(game:note(), nil)
	game:choose("Templates", "MAGE", "PvE DPS: Fire (FFB)")
	check.eq(game:note(), NOTE)
	game:choose("Templates", "WARRIOR", "PvE DPS: Fury")
	check.eq({game:note(), game.env.TalentedFrame.note.tooltip:match("Warperia or as an issue on GitHub")},
		{NOTE, "Warperia or as an issue on GitHub"})
	game:choose("Actions", "Compare with", "Own")
	check.eq({game:note(), game:comparison() ~= nil}, {NOTE, true})
	game:choose("Actions", "Copy template")
	check.eq(game:note(), nil)
end)

check.test("the question before a standard template is applied has the warning too", function()
	local function ask(own)
		local game = warrior{free = {71}}
		if own then
			game:build("Own", {{1, 1, 1}})
		else
			game:choose("Templates", "WARRIOR", "PvE DPS: Fury")
		end
		game:choose("Actions", "Apply template")
		return game.dialog.question:match("\n\n(.*)")
	end
	check.eq({ask(false), ask(true)}, {"Preliminary: do not rely on it blindly!"})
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

check.test("a standard template is still found under the name it had in an older release", function()
	local function mage(saved)
		local game = wow.new{class = "MAGE", free = {71}, saved = saved}
		game:openTalents()
		return game
	end
	local saved = mage():logout()
	saved.char = {["Tester - Icecrown"] = {targets = {{class = "MAGE", standard = "PvE DPS: Fire"}}}}
	local game = mage(saved)
	check.eq(game:heading(), "Target: PvE DPS: Fire (Fireball)")
	game:apply("PvE DPS: Fire")
	game:answer()
	check.eq(game.specs[1].free, 0)
	check.eq(targets(game:logout()), {{class = "MAGE", standard = "PvE DPS: Fire (Fireball)"}})
end)

check.test("a target that no longer comes with Talented is forgotten", function()
	for _, gone in ipairs{{class = "WARRIOR", standard = "PvE DPS: Bow"}, {class = "BARD", standard = "PvE DPS: Lute"}, {}} do
		local saved = warrior():logout()
		saved.char = {["Tester - Icecrown"] = {targets = {gone}}}
		local game = warrior{free = {71}, saved = saved}
		check.eq({game:heading(), targets(game:logout())}, {"Primary", {}})
	end
end)
