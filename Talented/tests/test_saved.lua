-- Templates between logout and the next login.
local check = require("check")
local wow = require("wow")

local CLASSES = {"WARRIOR", "DEATHKNIGHT", "PALADIN", "PRIEST", "SHAMAN", "DRUID", "ROGUE", "MAGE", "WARLOCK", "HUNTER",
	"Ferocity", "Cunning", "Tenacity"}

local BUILDS = {0, 1, 20, 71, 85}

check.test("a build is the same after logging out and in, whatever its class and number of points", function()
	math.randomseed(3)
	local game = wow.new()
	local texts, Template = {}, game.talented.Template
	for _, class in ipairs(CLASSES) do
		for _, count in ipairs(BUILDS) do
			local template = game:random(class, count)
			template.class = class
			texts[class .. " " .. count] = Template.ToText(template)
		end
	end

	local saved = {global = {templates = {}}}
	for name, text in pairs(texts) do saved.global.templates[name] = text end
	game = wow.new{saved = saved, profile = {level_cap = false}}
	game:openTalents()
	for name in pairs(texts) do game:choose("Templates", (name:match("^%a+")), name) end
	check.eq(game:logout().global.templates, texts)
	check.eq(game.chat, {})
end)

check.test("templates that were made, renamed and deleted are saved that way", function()
	local game = wow.new{saved = {global = {templates = {Old = "MmA", Gone = "M"}}}}
	game:openTalents()
	game:choose("Templates", "WARRIOR", "Gone")
	game:choose("Actions", "Delete template")
	game:choose("Templates", "WARRIOR", "Old")
	game:rename("Renamed")
	game:choose("Actions", "Copy template")
	game:build("New", {{1, 1, 3}, {1, 3, 2}})
	check.eq(game:logout().global.templates, {Renamed = "MmA", ["Copy of Renamed"] = "MmA", New = "MmA"})
end)

check.test("a name that is taken is not given twice", function()
	local game = wow.new{saved = {global = {templates = {A = "MmA", Broken = "-"}}}}
	game:openTalents()
	game:build("B")
	local edit = game.env.TalentedFrame.editname
	for _, name in ipairs{"A", "Broken"} do
		local lines = #game.chat
		game:rename(name)
		check.eq({#game.chat, game.chat[#game.chat]:match('named "(.-)"')}, {lines + 1, name})
		-- it can be changed right there, or given up
		check.eq({edit:GetText(), edit:HasFocus()}, {name, 1})
		edit:ClearFocus()
		check.eq(edit:GetText(), "B")
	end
	game:rename("B") -- its own name is no other one
	check.eq({#game.chat, edit:HasFocus()}, {4})
	game:choose("Actions", "New Template", "WARRIOR")
	game:choose("Actions", "New Template", "WARRIOR")
	check.eq(game:templates(), {"A", "B", "Empty", "Empty (1)"})
end)

check.test("every class can have a template of the same name, also after the next login", function()
	local game = wow.new()
	game:openTalents()
	game:build("PvE", {{1, 1, 1}})
	game:build("PvE", {{1, 1, 2}}, "MAGE")
	game:build("PvE", {{1, 1, 3}}, "PRIEST")
	game:build("Own", {{1, 1, 1}})
	check.eq(#game.chat, 0)
	for _ = 1, 2 do
		check.eq(game:templates(), {"Own", "PvE", "PvE", "PvE"})
		for class, points in pairs{WARRIOR = 1, MAGE = 2, PRIEST = 3} do
			game:choose("Templates", class, "PvE")
			check.eq(game:shown(1), points, class)
		end
		local saved = game:logout()
		-- a name of one class is saved as it always was
		check.eq({type(saved.global.templates.Own), #saved.global.templates.PvE}, {"string", 3})
		game = wow.new{saved = saved}
		game:openTalents()
	end
end)

check.test("deleting or renaming a template leaves those of other classes alone", function()
	local game = wow.new()
	game:openTalents()
	game:build("PvE", {{1, 1, 1}})
	game:build("PvE", {{1, 1, 2}}, "MAGE")
	game:rename("Fire")
	check.eq({game:template("PvE", "WARRIOR")[1][1], game:template("PvE", "MAGE")}, {1})
	game:rename("PvE")
	game:choose("Actions", "Delete template")
	check.eq(game:templates(), {"PvE"})
	check.eq(type(game:logout().global.templates.PvE), "string")
end)

check.test("of several templates with one name only the one that can't be read is damaged", function()
	local texts = {PvE = {"MmA", "?"}}
	local game = wow.new{saved = {global = {templates = texts}}}
	check.eq({game:templates(), game.chat[2]:match("PvE") ~= nil}, {{"PvE"}, true})
	game:openTalents()
	check.eq(game:menuText("WARRIOR", "PvE"), "PvE - Arms 5/0/0")
	check.eq(game:logout().global.templates, {PvE = {"MmA", "?"}})
end)

check.test("a damaged template stays saved as it is, and is named at login", function()
	local texts = {Good = "MmA", Odd = "-?", Half = "MmA-", Empty = "", Table = {class = "BARD"}}
	local game = wow.new{saved = {global = {templates = texts}}}
	check.eq(game:templates(), {"Good"})
	check.eq(#game.chat, 2)
	check.eq(game.chat[2]:match("Empty, Half, Odd, Table") ~= nil, true)
	game:openTalents()
	check.eq(game:menuText("WARRIOR", "Good"), "Good - Arms 5/0/0")
	check.eq(game:logout().global.templates,
		{Good = "MmA", Odd = "-?", Half = "MmA-", Empty = "", Table = {class = "BARD"}})
end)

check.test("a template that was saved as a table, without ever being packed, still loads", function()
	local game = wow.new()
	local template = game.talented.Template.FromText("MmA")
	template.name = "T"
	game = wow.new{saved = {global = {templates = {T = template, U = {name = "U", class = "WARRIOR", code = "MmA"}}}}}
	check.eq(game:logout().global.templates, {T = "MmA", U = "MmA"})
end)

check.test("a build that breaks the rules is repaired when it is opened, with a message", function()
	-- one point in the second tier, none in the first
	local game = wow.new()
	local template = game.talented.Template.New("WARRIOR")
	template[1][4] = 1
	local text = game.talented.Template.ToText(template)
	game = wow.new{saved = {global = {templates = {Odd = text}}}}
	check.eq(#game.chat, 0)
	game:openTalents()
	game:choose("Templates", "WARRIOR", "Odd")
	check.eq({#game.chat, game:shown(1)}, {1, 0})
end)

check.test("the menu shows the points a template has now", function()
	local game = wow.new()
	game:openTalents()
	game:build("A", {{1, 1, 3}})
	check.eq(game:menuText("WARRIOR", "A"), "A - Arms 3/0/0")
	game:click(1, 3)
	check.eq(game:menuText("WARRIOR", "A"), "A - Arms 4/0/0")
	game:press(game:view():GetUIElement(1).clear)
	check.eq(game:menuText("WARRIOR", "A"), "A - 0/0/0")
end)

check.test("an inspected build is kept by giving it a name, and the next inspection leaves it alone", function()
	local game = wow.new()
	game:openTalents()
	local bob = {name = "Bob", class = "MAGE"}
	bob.ranks = game:empty("MAGE")
	bob.ranks[1][1] = 2
	game:inspect(bob)
	check.eq(game:menuText("Inspected Characters", "Bob - 1"), "Bob - 1 - Arcane 2/0/0")
	game:choose("Templates", "Inspected Characters", "Bob - 1")
	game:rename("Bob's fire")
	check.eq(game:templates(), {"Bob's fire"})
	check.eq(game.talented.MainWindow:GetTemplate(), game:template("Bob's fire"))

	bob.ranks = game:empty("MAGE")
	bob.ranks[2][1] = 1
	game:inspect(bob)
	check.eq(game:menuText("Inspected Characters", "Bob - 1"), "Bob - 1 - Fire 0/1/0")
	check.eq(game:menuText("MAGE", "Bob's fire"), "Bob's fire - Arcane 2/0/0")
end)

check.test("a damaged template may have a percent sign in its name", function()
	local game = wow.new{saved = {global = {templates = {["50% haste %d"] = "-"}}}}
	check.eq(game.chat[#game.chat]:find("50% haste %d", 1, true) ~= nil, true)
	game:openTalents()
	check.eq(game:logout().global.templates, {["50% haste %d"] = "-"})
end)

check.test("a name that is being typed stays when talents change meanwhile", function()
	local game = wow.new()
	game:openTalents()
	game:build("Old")
	local edit = game:type("New na")
	game:fire("PLAYER_TALENT_UPDATE")
	check.eq(edit:GetText(), "New na")
	edit:ClearFocus()
	check.eq(edit:GetText(), "Old")
	-- but another template brings its own name
	game:type("New na")
	game.talented:OpenTemplate(game.talented:CreateEmptyTemplate())
	check.eq({edit:GetText(), game:templates()}, {"Empty", {"Empty", "Old"}})
end)
