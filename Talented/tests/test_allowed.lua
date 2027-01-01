-- What the player may do with a template, by its kind, and that the whole window agrees on it.
local check = require("check")
local wow = require("wow")

local function allowed(game, template)
	local names = {}
	for name, yes in pairs(game.talented:GetAllowed(template)) do
		if yes then names[#names + 1] = name end
	end
	table.sort(names)
	return table.concat(names, " ")
end

local function hunter(options)
	options = options or {}
	options.class, options.free = "HUNTER", {5, 5}
	options.pet = {class = "Cunning", free = 16}
	local game = wow.new(options)
	game:openTalents()
	return game
end

local function inspect(game, class)
	local bob = {name = "Bob", class = class}
	bob.ranks = game:empty(class)
	bob.ranks[1][1] = 2
	game:inspect(bob)
	for id, template in game.talented.Learned:EachInspected() do
		if id == "Bob - 1" then return template end
	end
end

check.test("every kind of template allows its own things", function()
	local game = hunter()
	local talented = game.talented
	check.eq(allowed(game, talented.Learned:Spec(1)), "learn")
	check.eq(allowed(game, talented.Learned:Spec(2)), "activate")
	check.eq(allowed(game, talented.Learned:Pet()), "learn")
	for class, expected in pairs{HUNTER = "apply delete edit rename set_target", MAGE = "delete edit rename",
		Cunning = "apply delete edit rename set_target", Tenacity = "delete edit rename"} do
		game:build(class, {}, class)
		check.eq(allowed(game, game:template(class)), expected, class)
	end
	check.eq(allowed(game, inspect(game, "HUNTER")), "apply edit rename")
	check.eq(allowed(game, inspect(game, "MAGE")), "edit rename")
end)

check.test("a spec with a target allows to clear it, and only its own", function()
	local game = hunter()
	game:build("Bow", {{1, 1, 2}})
	game:choose("Actions", "Set as target")
	check.eq(allowed(game, game.talented.Learned:Spec(1)), "clear_target learn")
	check.eq(allowed(game, game.talented.Learned:Spec(2)), "activate")
	check.eq(allowed(game, game.talented.Learned:Pet()), "learn")
	game:choose("Templates", "Primary")
	check.eq(game:shownBeside(1, 1), 2)
	game:choose("Actions", "Clear target")
	check.eq({game:heading(), game:shownBeside(1, 1)}, {"Primary"})
	check.eq(allowed(game, game.talented.Learned:Spec(1)), "learn")
end)

check.test("choosing the target once more takes it back", function()
	local game = hunter()
	game:build("Bow", {{1, 1, 2}})
	game:choose("Actions", "Set as target")
	game:choose("Actions", "Set as target")
	game:choose("Templates", "Primary")
	check.eq(game:heading(), "Primary")
end)

check.test("the menu offers what is allowed", function()
	local game = hunter()
	inspect(game, "HUNTER")
	local function offers()
		local result = {}
		for index, text in ipairs{"Apply template", "Switch to this Spec", "Delete template"} do
			result[index] = game:offers("Actions", text)
		end
		return result
	end
	check.eq(offers(), {false, false, false})
	game:choose("Templates", "Secondary")
	check.eq(offers(), {false, true, false})
	game:choose("Actions", "Switch to this Spec")
	check.eq(game.active, 2)
	game:build("Bow")
	check.eq({offers(), game:offers("Actions", "Set as target")}, {{true, false, true}, true})
	game:choose("Templates", "Inspected Characters", "Bob - 1")
	check.eq({offers(), game:offers("Actions", "Set as target")}, {{true, false, false}, false})
	game:choose("Templates", "View Pet Spec")
	check.eq(offers(), {false, false, false})
end)

check.test("the window shows a check box or a button to activate, as allowed", function()
	local game = hunter()
	local frame = game.env.TalentedFrame
	local function shown() return {frame.checkbox:IsShown(), frame.bactivate:IsShown(), frame.editname:IsShown()} end
	check.eq({shown(), frame.checkbox.label:GetText()}, {{true, false, false}, "Edit talents"})
	game:choose("Templates", "Secondary")
	check.eq(shown(), {false, true, false})
	game:press(frame.bactivate)
	check.eq(game.active, 2)
	check.eq({shown(), frame.checkbox.label:GetText()}, {{true, false, false}, "Edit talents"})
	game:build("Bow")
	check.eq({shown(), frame.checkbox.label:GetText()}, {{true, false, true}, "Edit template"})
end)

check.test("the tooltip offers exactly what a click does", function()
	local ADD, REMOVE = "Add a point", "Remove a point"
	local game = wow.new()
	game:openTalents()
	game:build("A")
	check.eq({game:tooltip(1, 1), game:tooltip(1, 4)}, {ADD, ""})
	game:click(1, 1)
	check.eq(game:tooltip(1, 1), ADD .. " | " .. REMOVE)
	game:build("B", {{1, 2, 5}, {1, 4, 1}})
	-- the second tier needs all five points of the first
	check.eq({game:tooltip(1, 2), game:tooltip(1, 4)}, {"", ADD .. " | " .. REMOVE})
	game:click(1, 2, "RightButton")
	check.eq(game:shown(1), 6)
	game:edit()
	check.eq(game:tooltip(1, 4), "")
end)

check.test("at the talent cap the tooltip offers no further point", function()
	math.randomseed(4)
	for _, cap in ipairs{true, false} do
		local game = wow.new{profile = {level_cap = cap}}
		game:openTalents()
		game:build("Full")
		for tab, ranks in ipairs(game:random("WARRIOR", 71)) do game:template("Full")[tab] = ranks end
		game.talented:UpdateViews()
		local offered = false
		for tab, tree in ipairs(game:trees("WARRIOR")) do
			for index in ipairs(tree) do
				if game:tooltip(tab, index):match("^Add") then offered = true end
			end
		end
		check.eq(offered, not cap)
	end
end)

check.test("the second window offers nothing, whatever the main one does", function()
	local game = wow.new()
	game:openTalents()
	game:build("A", {{1, 1, 1}})
	game:chooseShift("Templates", "WARRIOR", "A")
	check.eq({game:tooltip(1, 1), game:tooltip(1, 1, true)}, {"Add a point | Remove a point", ""})
	game:press(game:view(true):GetUIElement(1, 1))
	check.eq(game:shown(1), 1)
end)

check.test("nothing is learned for a pet that is gone", function()
	local game = hunter{profile = {confirmlearn = false, always_edit = true}}
	game:choose("Templates", "View Pet Spec")
	check.eq(game:tooltip(1, 1), "Click to learn")
	local pet, asked = game.pet, 0
	game.env.LearnTalent = function() asked = asked + 1 end
	game.pet = nil
	game:fire("UNIT_PET", "player")
	check.eq(game.env.TalentedFrame.checkbox:IsShown(), false)
	game:click(1, 1)
	check.eq({asked, game:tooltip(1, 1)}, {0, ""})
	game:callPet(pet)
	game:click(1, 1)
	check.eq(asked, 1)
end)

check.test("the points of a pet that is gone stay as they were", function()
	local game = hunter{profile = {show_level_req = false}}
	game.pet.ranks = game:empty("Cunning")
	game.pet.ranks[1][1], game.pet.free = 2, 0
	game:fire("PET_TALENT_UPDATE")
	game:choose("Templates", "View Pet Spec")
	local frame = game.env.TalentedFrame
	check.eq({frame.points:GetText(), frame.pointsleft:IsShown()}, {"2/2", false})
	game.pet = nil
	game:fire("UNIT_PET", "player")
	check.eq({frame.points:GetText(), frame.pointsleft:IsShown()}, {"2/2", false})
end)

check.test("the shown target follows a change of the pet", function()
	local game = hunter()
	game:build("Wolf", {{1, 1, 2}}, "Cunning")
	game:choose("Actions", "Set as target")
	game:choose("Templates", "View Pet Spec")
	check.eq(game:shownBeside(1, 1), 2)
	game:callPet{class = "Cunning", name = "Fang", free = 16}
	check.eq(game:shownBeside(1, 1), nil)
	game:callPet{class = "Cunning", name = "Rex", free = 16}
	check.eq(game:shownBeside(1, 1), 2)
end)

-- The tabs beside the window

check.test("only a pet with talents has a tab, and only while it is there", function()
	local game = wow.new{class = "WARLOCK", pet = {name = "Imp"}}
	game:openTalents()
	check.eq(game.env.TalentedFrame.tabs.petspec1:IsShown(), false)

	game = wow.new{class = "HUNTER"}
	game:openTalents()
	local tab = game.env.TalentedFrame.tabs.petspec1
	check.eq(tab:IsShown(), false)
	game:callPet{class = "Cunning", free = 16}
	check.eq(tab:IsShown(), true)
	game:press(tab)
	check.eq({game:heading(), tab:GetChecked()}, {"Pet", 1})
	game.pet = nil
	game:fire("UNIT_PET", "player")
	check.eq(tab:IsShown(), false)
end)

check.test("the tab of the shown spec is the lit one, also after another was activated", function()
	local game = wow.new{free = {5, 5}}
	game:openTalents()
	local tabs = game.env.TalentedFrame.tabs
	local function lit() return {tabs.spec1:GetChecked() == 1, tabs.spec2:GetChecked() == 1} end
	check.eq(lit(), {true, false})
	game:press(tabs.spec2, "RightButton")
	check.eq({game.active, game:heading(), lit()}, {2, "Primary", {true, false}})
	game:press(tabs.spec2)
	check.eq({game:heading(), lit()}, {"Secondary", {false, true}})
	game:build("A")
	check.eq(lit(), {false, false})
end)

check.test("a tab offers to activate its spec only if that is not active yet", function()
	local game = wow.new{free = {5, 5}}
	game:openTalents()
	local function offers(tab)
		tab._scripts.OnEnter(tab)
		local lines = game.env.GameTooltip._lines
		return lines[#lines] == "Right-click to activate this spec"
	end
	local tabs = game.env.TalentedFrame.tabs
	check.eq({offers(tabs.spec1), offers(tabs.spec2)}, {false, true})
	game:press(tabs.spec2)
	check.eq({offers(tabs.spec1), offers(tabs.spec2)}, {false, true})
end)
