-- Templates as links of talent calculators, and as text from another player.
local check = require("check")
local wow = require("wow")

local SITES = {"Altervista", "EvoWoW", "TrueWoW", "WoTLKDB"}

local function ranksOf(template)
	local ranks = {}
	for tab, tree in ipairs(template) do ranks[tab] = {unpack(tree)} end
	return ranks
end

local function sorted(glyphs)
	local list = {}
	for _, spell in pairs(glyphs) do list[#list + 1] = spell end
	table.sort(list)
	return list
end

check.test("a link brings back the build it was made from, on every site", function()
	math.randomseed(5)
	local game = wow.new()
	game:openTalents()
	for _, class in ipairs{"WARRIOR", "DEATHKNIGHT", "DRUID", "HUNTER"} do
		for _, count in ipairs{1, 40, 71} do
			local template = game:random(class, count)
			template.class, template.name, template.glyphs = class, class, game:randomGlyphs(class)
			for _, site in ipairs(SITES) do
				local url = game.talented.Links.Write(template, site)
				game:import(url)
				check.eq(ranksOf(game:template("Imported")), ranksOf(template), site .. " " .. class)
				-- Altervista knows none; which slot a glyph is in is not in a link
				check.eq(sorted(game:template("Imported").glyphs), site == "Altervista" and {} or sorted(template.glyphs), url)
				game:choose("Actions", "Delete template")
			end
		end
	end
	for _, class in ipairs{"Ferocity", "Cunning", "Tenacity"} do
		local template = game:random(class, 16)
		template.class, template.name, template.glyphs = class, class, {}
		for _, site in ipairs(SITES) do
			game:import(game.talented.Links.Write(template, site))
			check.eq(ranksOf(game:template("Imported")), ranksOf(template), site .. " " .. class)
			game:choose("Actions", "Delete template")
		end
	end
end)

-- links that Talented wrote before Links.lua existed
local KNOWN = {
	WARRIOR = {
		Altervista = "http://rpgworld.altervista.org/335/warrior.php?" .. "3200000000000000000000000000000"
			.. "000000000000000000000000000" .. "200000000000000000000000000",
		EvoWoW = "https://wotlk.evowow.com/?talent#LGZZb",
		TrueWoW = "https://truewow.org/talent-calculator#LGZZb",
		WoTLKDB = "https://www.wotlkdb.com/?talent#LGZZb",
	},
}

check.test("links look as they always did, and the menu lists the sites by name", function()
	local game = wow.new()
	game:openTalents()
	check.eq(game.talented.Links.SITES, SITES)
	for class, links in pairs(KNOWN) do
		game:build("A", {{1, 1, 3}, {1, 2, 2}, {3, 1, 2}}, class)
		for site, link in pairs(links) do
			game:choose("Actions", "Export template", site)
			check.eq(game.dialog.wideEditBox:GetText(), link)
		end
	end
	game:press(game.env.TalentedFrame.bactions)
	local names = {}
	for _, entry in ipairs(game:find(game.menu, "Export template").menuList) do names[#names + 1] = entry.text end
	check.eq(names, SITES)
end)

check.test("links as the talent calculators write them are read", function()
	for url, points in pairs{
		["http://www.wowhead.com/talent#LGZZb"] = {5, 0, 2},
		["http://www.wowhead.com/?talent#LGZZb:oM0"] = {5, 0, 2}, -- glyphs follow the colon
		["https://truewow.org/talent-calculator#LGZZb:abc"] = {5, 0, 2},
		["http://www.worldofwarcraft.com/info/classes/warrior/talents.html?tal=32" .. ("0"):rep(83)] = {5, 0, 0},
		["http://www.worldofwarcraft.com/info/classes/warrior/talents.html?32" .. ("0"):rep(83)] = {5, 0, 0},
	} do
		local game = wow.new()
		game:openTalents()
		game:import(url)
		check.eq(game.talented.Rules.Check(game:template("Imported")).points, points, url)
	end
end)

-- The numbers of the glyphs are those of the calculators themselves: these links come from
-- what https://wotlk.evowow.com/?talent shows for these items.
check.test("glyphs in links have the numbers of the talent calculators", function()
	local game = wow.new()
	game:openTalents()
	for url, glyphs in pairs{
		-- Fireball (5), Molten Armor (17), Living Bomb (24), Slow Fall (4), Arcane Intellect (0)
		["https://wotlk.evowow.com/?talent#o:ViLm0"] = {56368, 57925, 57924, 56382, nil, 63091},
		-- only Raise Dead, a minor one
		["https://www.wotlkdb.com/?talent#j:ZV"] = {nil, 60200},
		-- what makes no sense is left out: twice the same one, a number that is too high
		["https://truewow.org/talent-calculator#o:VVE"] = {56368},
	} do
		game:import(url)
		local template = game:template("Imported")
		for slot = 1, 6 do check.eq(template.glyphs[slot], glyphs[slot], url .. " " .. slot) end
		game:choose("Actions", "Delete template")
	end
	game:import("https://wotlk.evowow.com/?talent#o:ViLm0")
	check.eq(game.talented.Links.Write(game:template("Imported"), "TrueWoW"), "https://truewow.org/talent-calculator#o:ViLm0")
end)

check.test("spaces around a link do no harm", function()
	local game = wow.new()
	game:openTalents()
	game:build("A", {{1, 1, 3}})
	game:import("  " .. game.talented.Links.Write(game:template("A"), "EvoWoW") .. " \n")
	check.eq(game:templates(), {"A", "Imported"})
	check.eq(game:shown(1), 3)
end)

local BAD = {
	["no link at all"] = "hello",
	["an unknown character"] = "https://wotlk.evowow.com/?talent#LV0-bad",
	["an unknown first character"] = "https://wotlk.evowow.com/?talent#-0",
	["no text after the #"] = "https://wotlk.evowow.com/?talent#",
	["more trees than there are"] = "https://wotlk.evowow.com/?talent#LZZZZZZ0",
	["more points than there is room for"] = "https://wotlk.evowow.com/?talent#L" .. ("0"):rep(200),
	["an unknown class"] = "http://example.com/death-knight/talents.html?tal=0000",
	["a class that is not known at Altervista"] = "http://rpgworld.altervista.org/335/bard.php?0000",
	["too few numbers"] = "http://example.com/warrior/talents.html?tal=0000",
	["talents without the points they need"] = "http://rpgworld.altervista.org/335/warrior.php?" .. ("5"):rep(80),
	["an unknown character for a pet"] = "https://wotlk.evowow.com/?petcalc#0o-",
	["an unknown pet"] = "https://wotlk.evowow.com/?petcalc#Ez0",
	["no text for a pet"] = "https://wotlk.evowow.com/?petcalc#",
	["one character for a pet"] = "https://wotlk.evowow.com/?petcalc#0",
	["a percent sign"] = "https://wotlk.evowow.com/?talent#L%20%d%s",
}

for what, url in pairs(BAD) do
	check.test("a link with " .. what .. " is refused and leaves nothing behind", function()
		local game = wow.new()
		game:openTalents()
		local lines = #game.chat
		game:import(url)
		check.eq(game:templates(), {})
		check.eq(#game.chat, lines + 1)
		local reason = game.chat[#game.chat]
		check.eq(reason:find(url, 1, true) ~= nil or reason:find("not a valid one", 1, true) ~= nil, true, reason)
		game:choose("Templates", "Primary")
	end)
end

local function receive(game, name, code)
	game.talented:OnCommReceived("Talented", game.talented:Serialize(name, code), "WHISPER", "Friend")
	game:accept()
end

check.test("a template sent by another player arrives", function()
	local game = wow.new()
	game:openTalents()
	receive(game, "Gift", "MmA")
	check.eq(game:templates(), {"Gift"})
	check.eq(game:shown(1), 5)
end)

check.test("a broken template sent by another player is refused and leaves nothing behind", function()
	for _, code in ipairs{"-", "M-", "MZZZZZ0", ""} do
		local game = wow.new()
		game:openTalents()
		local lines = #game.chat
		receive(game, "Gift", code)
		check.eq(game:templates(), {}, code)
		check.eq(#game.chat, lines + 1, code)
	end
end)
