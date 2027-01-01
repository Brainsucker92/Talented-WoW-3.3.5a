-- The target: a saved template whose ranks stand beside the character's own talents.
local check = require("check")
local wow = require("wow")

-- what is saved after a character made a template "Goal" with 3 points and took it as target
local function goal()
	local game = wow.new{free = {5, 5}}
	game:openTalents()
	game:build("Goal", {{1, 1, 3}})
	game:choose("Actions", "Set as target")
	return game:logout()
end

-- the next login, with another character that has these targets
local function again(saved, targets)
	saved.char["Other - Icecrown"] = {targets = targets}
	local game = wow.new{saved = saved, free = {5, 5}}
	game:openTalents()
	return game
end

local function targets(saved, name)
	return (saved.char[name .. " - Icecrown"] or {}).targets
end

check.test("a new target shows its own points, not those of the old one", function()
	local game = wow.new()
	game:openTalents()
	game:build("Old", {{1, 1, 3}})
	game:choose("Actions", "Set as target")
	game:choose("Templates", "Primary")
	check.eq({game:heading(), game:shownBeside(1, 1)}, {"Target: Old", 3})

	game:build("New", {{2, 1, 2}})
	game:choose("Actions", "Set as target")
	game:choose("Templates", "Primary")
	check.eq(game:heading(), "Target: New")
	check.eq({old = game:shownBeside(1, 1), new = game:shownBeside(2, 1)}, {new = 2})
end)

check.test("a target that is edited shows the new points", function()
	local game = wow.new()
	game:openTalents()
	game:build("Goal", {{1, 1, 1}})
	game:choose("Actions", "Set as target")
	game:choose("Templates", "Primary")
	game:choose("Templates", "WARRIOR", "Goal")
	game:edit()
	game:click(1, 1)
	game:choose("Templates", "Primary")
	check.eq(game:shownBeside(1, 1), 2)
end)

check.test("a template keeps being the target under a new name, for every character", function()
	local game = again(goal(), {"Goal"})
	game:choose("Templates", "WARRIOR", "Goal")
	game:rename("Aim")
	game:choose("Templates", "Primary")
	check.eq({game:heading(), game:shownBeside(1, 1)}, {"Target: Aim", 3})
	check.eq(targets(game:logout(), "Other"), {"Aim"})
end)

check.test("a target that was deleted is forgotten, for every spec and every character", function()
	local game = again(goal(), {"Goal"})
	-- while the other spec is the active one
	game.env.SetActiveTalentGroup(2)
	game:choose("Templates", "WARRIOR", "Goal")
	game:choose("Actions", "Delete template")
	game:choose("Templates", "Primary")
	check.eq({game:heading(), game:shownBeside(1, 1)}, {"Primary"})
	-- a new one of the same name is something else
	game:build("Goal", {{1, 1, 2}})
	game:choose("Templates", "Primary")
	check.eq(game:heading(), "Primary")
	local saved = game:logout()
	check.eq({targets(saved, "Tester") or {}, targets(saved, "Other") or {}}, {{}, {}})
end)

check.test("a target is found again when another class has a template of its name", function()
	local game = again(goal(), {"Goal"})
	game:build("Goal", {{1, 1, 1}}, "MAGE")
	local saved = game:logout()
	check.eq(targets(saved, "Other"), {{class = "WARRIOR", saved = "Goal"}})
	for _ = 1, 2 do
		game = wow.new{saved = saved, free = {5, 5}}
		game:openTalents()
		check.eq({game:heading(), game:shownBeside(1, 1)}, {"Target: Goal", 3})
		saved = game:logout()
	end
	-- and the name is enough again when it is the only one
	game = wow.new{saved = saved, free = {5, 5}}
	game:openTalents()
	game:choose("Templates", "MAGE", "Goal")
	game:choose("Actions", "Delete template")
	saved = game:logout()
	check.eq({targets(saved, "Tester"), targets(saved, "Other")}, {{"Goal"}, {"Goal"}})
end)

check.test("a target whose template became damaged meanwhile stays, whether the class is saved or not", function()
	local saved = goal()
	saved.global.templates.Goal = {"?", "-"}
	local game = again(saved, {{class = "WARRIOR", saved = "Goal"}, "Goal"})
	check.eq(game:heading(), "Primary")
	check.eq(targets(game:logout(), "Other"), {{class = "WARRIOR", saved = "Goal"}, "Goal"})
end)

check.test("a target that can't be read stays, one that is gone does not", function()
	local saved = goal()
	saved.global.templates.Broken = "no template"
	local game = again(saved, {"Broken", "Gone"})
	check.eq(targets(game:logout(), "Other"), {"Broken"})
end)

check.test("looking at talents does not change what is saved", function()
	local game = again(goal(), {})
	game:template("Goal")[1][31] = 1 -- breaks the rules
	game.talented:UpdateViews()
	check.eq(game:heading(), "Primary")
	game:template("Goal")[1][31] = 0
	game.talented:UpdateViews()
	check.eq(game:heading(), "Target: Goal")
end)

-- Pets have one short tree. What was left of a longer one made saving run forever.

local function hunter()
	local game = wow.new{class = "HUNTER", pet = {class = "Cunning", free = 16}}
	game:openTalents()
	return game
end

check.test("a hunter with a target for both the character and the pet can open a template", function()
	local game = hunter()
	game:build("Bow", {{1, 1, 5}})
	game:choose("Actions", "Set as target")
	game:build("Wolf", {{1, 1, 2}}, "Cunning")
	game:choose("Actions", "Set as target")
	game:choose("Templates", "Primary")
	game:choose("Templates", "View Pet Spec")
	check.eq(game:shownBeside(1, 1), 2)
	wow.limit(function() game:choose("Templates", "HUNTER", "Bow") end)
	check.eq(game:shown(1), 5)
	game:choose("Templates", "Primary")
	check.eq({game:heading(), game:shownBeside(1, 1)}, {"Target: Bow", 5})
end)

check.test("after a change to a pet with a shorter tree its talents can be sent and are counted right", function()
	local game = hunter()
	math.randomseed(1)
	-- the last talent of this tree has no counterpart in the shorter one
	repeat game.pet.ranks = game:random("Cunning", 20) until game.pet.ranks[1][22] == 1
	game:fire("PET_TALENT_UPDATE")
	game:choose("Templates", "View Pet Spec")
	check.eq(game:shown(1), 20)
	game:callPet{class = "Tenacity", name = "Bear", free = 16}
	check.eq(game:shown(1), 0)
	check.eq(game.talented.Rules.Check(game.talented.MainWindow:GetTemplate()).total, 0)
	local text
	wow.limit(function() text = game.talented.Template.ToText(game.talented.MainWindow:GetTemplate()) end)
	check.eq(game.talented.Template.FromText(text).class, "Tenacity")
end)

check.test("two pets of one name but another kind have a target each", function()
	local game = hunter()
	game:build("Wolf", {{1, 1, 2}}, "Cunning")
	game:choose("Actions", "Set as target")
	game:choose("Templates", "View Pet Spec")
	check.eq(game:shownBeside(1, 1), 2)
	game:callPet{class = "Tenacity", free = 16}
	check.eq(game:shownBeside(1, 1), nil)
	game:build("Bear", {{1, 1, 1}}, "Tenacity")
	game:choose("Actions", "Set as target")
	game:choose("Templates", "View Pet Spec")
	check.eq(game:shownBeside(1, 1), 1)
	game:callPet{class = "Cunning", free = 16}
	check.eq(game:shownBeside(1, 1), 2)
	check.eq(targets(game:logout(), "Tester"), {["Cunning:Rex"] = "Wolf", ["Tenacity:Rex"] = "Bear"})
end)

check.test("the target of a pet from the time when only its name was saved is still there", function()
	local game = hunter()
	game:build("Wolf", {{1, 1, 2}}, "Cunning")
	local saved = game:logout()
	saved.char = {["Tester - Icecrown"] = {targets = {Rex = "Wolf"}}}
	game = wow.new{class = "HUNTER", saved = saved, pet = {class = "Cunning", free = 16}}
	game:openTalents()
	game:choose("Templates", "View Pet Spec")
	check.eq(game:shownBeside(1, 1), 2)
	check.eq(targets(game:logout(), "Tester"), {["Cunning:Rex"] = "Wolf"})
end)

check.test("looking at the talents of a pet that is gone does not cost the target of the character", function()
	local game = hunter()
	game:build("Bow", {{1, 1, 5}})
	game:choose("Actions", "Set as target")
	game.pet = nil
	game:choose("Templates", "View Pet Spec")
	game:choose("Templates", "Primary")
	check.eq(game:heading(), "Target: Bow")
end)

check.test("a menu for the pet that is still open when the pet goes does nothing", function()
	local game = wow.new{class = "HUNTER", pet = {class = "Cunning", free = 16}}
	game:openTalents()
	game:build("A", {{1, 1, 1}}, "Cunning")
	local set = game:find(game.talented.Menus.Actions(), "Set as target")
	game:choose("Actions", "Set as target")
	local clear = game:find(game.talented.Menus.Actions(), "Set as target")
	local pet = game.pet
	game.pet = nil
	game:fire("UNIT_PET", "player")
	clear.func()
	set.func()
	game:callPet(pet)
	game:choose("Templates", "View Pet Spec")
	check.eq(game:shownBeside(1, 1), 1)
end)
