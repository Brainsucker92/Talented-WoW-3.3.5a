-- The glyphs of templates: saved, copied, sent, chosen in the glyph window and compared.
local check = require("check")
local wow = require("wow")

local CLASSES = {"WARRIOR", "DEATHKNIGHT", "PALADIN", "PRIEST", "SHAMAN", "DRUID", "ROGUE", "MAGE", "WARLOCK", "HUNTER"}

-- glyphs of warriors: major ones, minor ones, and one of mages
local RENDING, REVENGE, BLOCKING, TAUNT = 58385, 58364, 58375, 58353
local BATTLE, CHARGE = 58095, 58097
local FIREBALL = 56368

-- all six slots, "-" for an empty one
local function slots(list)
	local result = {}
	for slot = 1, 6 do result[slot] = list[slot] and list[slot] ~= "" and list[slot] or "-" end
	return result
end

local function names(...)
	local result = {...}
	for slot, spell in ipairs(result) do result[slot] = spell == 0 and "-" or "Spell " .. spell end
	return result
end

local function open(options)
	local game = wow.new(options)
	game:openTalents()
	return game
end

local function window(game)
	game:press(game.env.TalentedFrame.bglyphs)
	return game.env.TalentedGlyphs
end

check.test("every class has glyphs of both types, each of them once", function()
	local game = wow.new()
	local Glyphs, seen, count = game.talented.Glyphs, {}, 0
	for _, class in ipairs(CLASSES) do
		check.eq({#Glyphs.Of(class, Glyphs.MAJOR) >= 27, #Glyphs.Of(class, Glyphs.MINOR) >= 6}, {true, true}, class)
		for kind = 1, 2 do
			for _, spell in ipairs(Glyphs.Of(class, kind)) do
				check.eq(seen[spell], nil, spell)
				check.eq(Glyphs.GetRune(class, spell):match("^Interface\\Spellbook\\UI%-Glyph%-Rune%-?%d+$") ~= nil, true, spell)
				seen[spell], count = class, count + 1
			end
		end
	end
	check.eq(count, 346)
	check.eq(#Glyphs.Of("Cunning", 1), 0)
end)

check.test("a template with glyphs is the same after logging out and in", function()
	math.randomseed(9)
	local game, wanted = open(), {}
	for _, class in ipairs(CLASSES) do
		for number = 1, 4 do
			local name = "Build " .. number -- the same names for every class
			game:build(name, {{1, 1, number == 1 and 0 or 1}}, class)
			local template = game:template(name, class)
			template.glyphs = number == 1 and {} or game:randomGlyphs(class)
			wanted[class .. number] = slots(template.glyphs)
		end
	end
	for _ = 1, 2 do
		game = open{saved = game:logout()}
		for _, class in ipairs(CLASSES) do
			for number = 1, 4 do
				local template = game:template("Build " .. number, class)
				check.eq(slots(template.glyphs), wanted[class .. number], class .. number)
				check.eq(game.talented.Rules.Check(template).total, number == 1 and 0 or 1)
			end
		end
	end
	check.eq(game.chat, {})
end)

check.test("only a template with glyphs is saved in another way than before, one that older versions can read", function()
	local game = open()
	game:build("Without", {{1, 1, 3}})
	game:build("With", {{1, 1, 3}})
	game:template("With").glyphs = {[4] = REVENGE, [2] = BATTLE}
	check.eq(game:logout().global.templates, {Without = "Mm", With = {code = "Mm", glyphs = {[4] = REVENGE, [2] = BATTLE}}})
end)

check.test("glyphs that make no sense are left out, the template stays", function()
	local game = open{saved = {global = {templates = {
		A = {code = "MmA", glyphs = {BATTLE, RENDING, "x", REVENGE, FIREBALL, REVENGE, CHARGE}},
		B = {code = "MmA", glyphs = "text"},
		Broken = {code = "-", glyphs = {REVENGE}},
	}}}}
	check.eq(slots(game:template("A").glyphs), {"-", "-", "-", REVENGE, "-", "-"})
	check.eq(slots(game:template("B").glyphs), {"-", "-", "-", "-", "-", "-"})
	check.eq(game:logout().global.templates.Broken, {code = "-", glyphs = {REVENGE}})
end)

check.test("a copy of a spec has the glyphs of that spec, and is no longer changed by it", function()
	local game = open{free = {5, 5}}
	game.glyphs[2] = {[1] = TAUNT}
	game:inscribe(1, REVENGE)
	game:inscribe(3, CHARGE)
	game:choose("Actions", "Copy template")
	check.eq(slots(game:template("Copy of Primary").glyphs), {REVENGE, "-", CHARGE, "-", "-", "-"})
	game:inscribe(1, nil)
	check.eq(slots(game:template("Copy of Primary").glyphs), {REVENGE, "-", CHARGE, "-", "-", "-"})
	game:choose("Templates", "Primary")
	game:inscribe(2, BATTLE)
	game:inscribe(3, nil)
	game:choose("Actions", "Copy template")
	check.eq(slots(game:template("Copy of Primary (1)").glyphs), {"-", BATTLE, "-", "-", "-", "-"})
	game:choose("Templates", "Secondary")
	game:choose("Actions", "Export template", "EvoWoW")
	check.eq(game.dialog.wideEditBox:GetText():match("#(.*)"), "L:i")
end)

check.test("a glyph that the talent calculators do not know is left out of links, not out of the template", function()
	local PENGUIN, ARCANE_INTELLECT = 52648, 57924
	local game = open()
	game:build("A", nil, "MAGE")
	game:template("A").glyphs = {[2] = PENGUIN, [3] = ARCANE_INTELLECT}
	local Links = game.talented.Links
	check.eq(Links.Write(game:template("A"), "EvoWoW"):match("#(.*)"), "o:Z0")
	check.eq(Links.Read("https://wotlk.evowow.com/?talent#o:Zo").glyphs, {}) -- it would be the seventh minor one
	game = open{saved = game:logout()}
	check.eq(slots(game:template("A").glyphs), {"-", PENGUIN, ARCANE_INTELLECT, "-", "-", "-"})
end)

check.test("a template is sent with its glyphs, and nonsense from others does no harm", function()
	local game = open()
	game:build("A", {{1, 1, 3}})
	game:template("A").glyphs = {REVENGE, CHARGE}
	local message
	game.talented.SendCommMessage = function(_, _, text) message = text end
	game:choose("Actions", "Send to ...")
	game:accept("Friend")

	local other = open()
	other.talented:OnCommReceived("Talented", message, "WHISPER", "Tester")
	other:accept()
	check.eq(slots(other:template("A").glyphs), {REVENGE, CHARGE, "-", "-", "-", "-"})
	check.eq((select(3, other.talented:Deserialize(message))), "Mm") -- older versions read this

	for index, glyphs in ipairs{"text", 5, {CHARGE, {}, -1, [99] = 1}, {{}}} do
		other.talented:OnCommReceived("Talented", other.talented:Serialize("Bad " .. index, "Mm", glyphs), "WHISPER", "Tester")
		other:accept()
		check.eq(slots(other:template("Bad " .. index).glyphs), {"-", "-", "-", "-", "-", "-"}, index)
	end
end)

check.test("the glyphs of a template are chosen in the window, each of them once", function()
	local game = open()
	game:build("A")
	local frame = window(game)
	check.eq({frame.title:GetText(), frame.text:GetText()}, {"A", "Click on a slot to choose a glyph."})
	check.eq(game:chooseGlyph(1, "Spell " .. REVENGE), true)
	check.eq(game:chooseGlyph(3, "Spell " .. CHARGE), true)
	check.eq(slots(game:glyphNames()), names(REVENGE, 0, CHARGE, 0, 0, 0))
	check.eq({frame.text:GetText(), frame.glyphs[1].glyph:IsShown(), frame.glyphs[2].glyph:IsShown()}, {"", true, false})

	-- the menu of another slot of that type
	game:press(game:slot(4))
	check.eq({game.menu[1].text, #game.menu}, {"Major Glyph", 2 + #game.talented.Glyphs.Of("WARRIOR", 1)})
	local line = game:find(game.menu, "Spell " .. REVENGE)
	check.eq({line.disabled, line.checked}, {true, false})
	check.eq(game:find(game.menu, "Empty").checked, true)
	game:press(game:slot(1))
	line = game:find(game.menu, "Spell " .. REVENGE)
	check.eq({line.disabled, line.checked}, {false, true})
	game:press(game:slot(2))
	check.eq({game.menu[1].text, #game.menu}, {"Minor Glyph", 2 + #game.talented.Glyphs.Of("WARRIOR", 2)})

	game:chooseGlyph(1, "Spell " .. TAUNT)
	game:chooseGlyph(3, "Empty")
	check.eq(slots(game:template("A").glyphs), {TAUNT, "-", "-", "-", "-", "-"})
end)

check.test("a copy has glyphs of its own", function()
	local game = open()
	game:build("A")
	game:template("A").glyphs = {REVENGE}
	game:choose("Actions", "Copy template")
	window(game)
	game:chooseGlyph(1, "Spell " .. TAUNT)
	check.eq({game:template("A").glyphs[1], game:template("Copy of A").glyphs[1]}, {REVENGE, TAUNT})
end)

check.test("a glyph that does not fit is not put into a template", function()
	local game = open()
	game:build("A")
	local template, Set = game:template("A"), game.talented.Glyphs.Set
	Set(template, 1, REVENGE)
	Set(template, 4, REVENGE) -- is in another slot already
	Set(template, 2, TAUNT) -- a major one
	Set(template, 6, FIREBALL) -- one of mages
	check.eq(slots(template.glyphs), {REVENGE, "-", "-", "-", "-", "-"})
end)

check.test("the glyphs of a standard template can be looked at but not changed", function()
	local game = open()
	game:choose("Templates", "WARRIOR", "PvE DPS: Fury")
	local frame = window(game)
	check.eq(frame.title:GetText(), "PvE DPS: Fury")
	check.eq(frame.text:GetText(), "Preliminary: do not rely on it blindly!")
	check.eq(game:chooseGlyph(1, "Empty"), false)
	game:choose("Actions", "Copy template")
	check.eq(frame.text:GetText(), "")
end)

check.test("glyphs planned for an inspected player are kept when the template gets a name", function()
	local game = open()
	game:inspect{name = "Bob", class = "MAGE"}
	game:choose("Templates", "Inspected Characters", "Bob - 1")
	window(game)
	game:chooseGlyph(1, "Spell " .. FIREBALL)
	game:rename("Bob's")
	check.eq(slots(game:template("Bob's").glyphs), {FIREBALL, "-", "-", "-", "-", "-"})
end)

check.test("the window goes with the template of the main window", function()
	local game = open{class = "HUNTER", free = {5, 5}, pet = {class = "Cunning", free = 16}}
	local frame = window(game)
	check.eq({frame.title:GetText(), frame.checkbox:IsShown()}, {"Primary Glyphs", true})
	game:build("A")
	check.eq({frame.title:GetText(), frame.checkbox:IsShown()}, {"A", false})
	game:rename("B")
	check.eq(frame.title:GetText(), "B")
	game:choose("Templates", "Secondary")
	check.eq({frame.title:GetText(), frame.checkbox:IsShown(), frame.checkbox:GetChecked()}, {"Secondary Glyphs", true, 1})
	game:choose("Templates", "HUNTER", "B")
	game:choose("Templates", "View Pet Spec")
	check.eq(frame.title:GetText(), "Secondary Glyphs") -- pets have none, these were the last ones
	game:choose("Templates", "HUNTER", "B")
	game:choose("Actions", "Delete template")
	check.eq(frame.title:GetText(), "Primary Glyphs")
end)

check.test("without the main window there are the own glyphs", function()
	local game = open()
	game:build("A")
	game:openTalents() -- closes it
	game.talented:ToggleGlyphFrame()
	local frame = game.env.TalentedGlyphs
	check.eq(frame.title:GetText(), "Glyphs")
	game:openTalents()
	check.eq(frame.title:GetText(), "A")
	-- a deleted template does not stay there either
	game:openTalents()
	game.talented:DeleteTemplate(game:template("A"))
	check.eq(frame.title:GetText(), "Glyphs")
end)

check.test("a glyph from the bags brings up the own ones, and does not pulse in a template", function()
	local game = open()
	game:build("A")
	local frame = window(game)
	game.glyphInHand = 1
	local slot = game:slot(1)
	slot:GetScript("OnUpdate")(slot, 0.5)
	check.eq(slot.background:GetAlpha(), 1)
	game:fire("USE_GLYPH")
	check.eq(frame.title:GetText(), "Glyphs")
	slot:GetScript("OnUpdate")(slot, 0.5)
	check.eq(slot.background:GetAlpha() < 1, true)
end)

check.test("glyphs of the target that are missing have their names in the slots, in any order", function()
	local game = open()
	game:inscribe(1, RENDING)
	game:inscribe(4, REVENGE)
	game:inscribe(2, CHARGE)
	game:build("A")
	game:template("A").glyphs = {REVENGE, CHARGE, BATTLE, BLOCKING}
	game:choose("Actions", "Set as target")
	game:choose("Templates", "Primary")
	local frame = window(game)
	-- Rending is not wanted, so Blocking goes there; Revenge is fine where it is
	check.eq(slots(game:glyphNames()), names(BLOCKING, CHARGE, BATTLE, REVENGE, 0, 0))
	check.eq(frame.text:GetText(), "2 differences from A")
	local lines = game:glyphTooltip(1)
	check.eq(lines[#lines], "A: Spell " .. BLOCKING)
	check.eq(#game:glyphTooltip(4), 0)
	game:inscribe(6, BLOCKING)
	game:inscribe(5, BATTLE)
	check.eq(slots(game:glyphNames()), names(RENDING, CHARGE, 0, REVENGE, BATTLE, BLOCKING))
	check.eq(frame.text:GetText(), "0 differences from A")
	game:choose("Actions", "Clear target")
	check.eq(frame.text:GetText(), "")
end)

check.test("a target without glyphs says nothing about glyphs", function()
	local game = open()
	game:inscribe(1, RENDING)
	game:build("A", {{1, 1, 1}})
	game:choose("Actions", "Set as target")
	game:choose("Templates", "Primary")
	local frame = window(game)
	check.eq({frame.text:GetText(), slots(game:glyphNames())}, {"", names(RENDING, 0, 0, 0, 0, 0)})
end)

check.test("while templates are compared, their glyphs are too", function()
	local game = open()
	game:build("B")
	game:template("B").glyphs = {REVENGE, CHARGE}
	game:build("A")
	game:template("A").glyphs = {[6] = REVENGE}
	local frame = window(game)
	check.eq(frame.text:GetText(), "")
	game:choose("Actions", "Compare with", "B")
	check.eq({frame.text:GetText(), slots(game:glyphNames())}, {"1 differences from B", names(0, CHARGE, 0, 0, 0, REVENGE)})
	check.eq(game:glyphTooltip(2), {"Empty", "Minor Glyph", "B: Spell " .. CHARGE, "Click on a slot to choose a glyph."})
	game:choose("Templates", "WARRIOR", "B")
	game:press(game.env.TalentedFrame.compared.close)
	check.eq({frame.text:GetText(), slots(game:glyphNames())}, {"", names(REVENGE, CHARGE, 0, 0, 0, 0)})
end)

check.test("with what is missing all the other glyphs are there, and nothing that fits is replaced", function()
	math.randomseed(4)
	local game = wow.new()
	local Glyphs = game.talented.Glyphs
	for _ = 1, 500 do
		local class = CLASSES[math.random(#CLASSES)]
		-- few glyphs, so that both often have the same ones
		local function pick()
			local glyphs = {}
			for slot, kind in ipairs(Glyphs.SLOTS) do
				if math.random(4) > 1 then glyphs[slot] = Glyphs.Of(class, kind)[math.random(4)] end
			end
			return Glyphs.Copy(class, glyphs)
		end
		local own, others = pick(), pick()
		local missing, count = Glyphs.Missing(own, others)
		local together, changes = {}, 0
		for slot = 1, 6 do
			together[slot] = missing[slot] or own[slot]
			if missing[slot] then
				changes = changes + 1
				check.eq(own[slot] and Glyphs.Find(others, own[slot]), nil)
			end
		end
		check.eq(changes, count)
		check.eq(slots(Glyphs.Copy(class, together)), slots(together)) -- they fit there, each of them once
		for slot = 1, 6 do
			if others[slot] then check.eq(Glyphs.Find(together, others[slot]) ~= nil, true) end
		end
	end
end)

check.test("the menu says what every glyph does, in short lines", function()
	local game = wow.new()
	game.describe = function(spell) return "Increases the damage of " .. spell .. " by 10% " .. ("and more "):rep(12) .. "ä." end
	game:openTalents()
	game:build("A")
	window(game)
	game:press(game:slot(1))
	local line = game:find(game.menu, "Spell " .. REVENGE)
	check.eq({line.tooltipTitle, line.tooltipOnButton}, {"Spell " .. REVENGE, true})
	check.eq(line.tooltipText:gsub("\n", " "), (game.describe(REVENGE)))
	for text in line.tooltipText:gmatch("[^\n]+") do check.eq(#text <= 51, true, text) end
	line.func(nil, line.arg1)
	check.eq(game:glyphTooltip(1), {"Spell " .. REVENGE, "Major Glyph", game.describe(REVENGE), "Click on a slot to choose a glyph."})
end)
