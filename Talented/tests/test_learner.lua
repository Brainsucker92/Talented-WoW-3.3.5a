-- Whoever has learned talents: a spec of the character, the pet or an inspected player.
local check = require("check")
local wow = require("wow")

local function hunter()
	local game = wow.new{class = "HUNTER", free = {5, 7}, active = 2, pet = {class = "Cunning", free = 9}}
	game.specs[1].ranks, game.specs[2].ranks = game:empty("HUNTER"), game:empty("HUNTER")
	game.pet.ranks = game:empty("Cunning")
	game.specs[1].ranks[1][1], game.specs[2].ranks[2][1], game.pet.ranks[1][1] = 1, 2, 2
	game.inspected = {name = "Bob", class = "MAGE", free = 0, ranks = game:empty("MAGE")}
	game.inspected.ranks[3][2] = 4
	game:fire("PET_TALENT_UPDATE")
	return game, game.talented.Learner
end

local function points(game, learner, class)
	local template = {class = class}
	learner:ReadRanks(template)
	return game.talented.Rules.Check(template).points
end

check.test("each learner has its own ranks, trees and points", function()
	local game, Learner = hunter()
	local first, second, pet = Learner.OfSpec(1), Learner.OfSpec(2), Learner.OfPet()
	check.eq(points(game, first, "HUNTER"), {1, 0, 0})
	check.eq(points(game, second, "HUNTER"), {0, 2, 0})
	check.eq(points(game, pet, "Cunning"), {2})
	check.eq(points(game, Learner.OfInspected(1), "MAGE"), {0, 0, 4})
	check.eq({first:GetPointsLeft(), second:GetPointsLeft(), pet:GetPointsLeft()}, {5, 7, 9})
	check.eq({first:GetMaxPoints(), second:GetMaxPoints(), pet:GetMaxPoints()}, {6, 9, 11})
	check.eq({pet.name, pet.class, #pet:GetTrees(), #first:GetTrees()}, {"Rex", "Cunning", 1, 3})
	check.eq({second:GetTrees()[2].name, second:GetTrees()[2].points}, {"Marksmanship", 2})
end)

check.test("a template goes to the active spec or to the pet, that of a spec to this one", function()
	local game, Learner = hunter()
	game:openTalents()
	local Template = game.talented.Template
	check.eq(Learner.For(Template.New("HUNTER")).group, 2)
	check.eq(Learner.For(game.talented.Learned:Spec(1)).group, 1)
	check.eq(Learner.For(Template.New("Tenacity")).name, "Rex")
	game.pet = nil
	check.eq(Learner.For(Template.New("Cunning")), nil)
	game.pet = {name = "Imp"}
	check.eq(Learner.OfPet(), nil)
end)

check.test("points go only to the active spec and to the same pet", function()
	local game, Learner = hunter()
	local first, second, pet = Learner.OfSpec(1), Learner.OfSpec(2), Learner.OfPet()
	check.eq({first:IsActive(), second:IsActive(), pet:IsActive()}, {false, true, true})
	game.active = 1
	check.eq({first:IsActive(), second:IsActive(), pet:IsActive()}, {true, false, true})
	game.pet = {name = "Fang", class = "Cunning", free = 9}
	check.eq(pet:IsActive(), false)
	game.pet = nil
	check.eq(pet:IsActive(), false)
end)

check.test("a question about one pet teaches nothing to the next", function()
	local game = hunter()
	game:openTalents()
	game:choose("Templates", "View Pet Spec")
	game:edit()
	game:click(1, 2)
	game:callPet{name = "Fang", class = "Cunning", free = 9}
	game:accept()
	check.eq(game:rank(game.pet, 1, 2), 0)
	game:click(1, 2)
	game:accept()
	check.eq(game:rank(game.pet, 1, 2), 1)
end)

check.test("the tab of the pet never shows the talents of the character", function()
	local game = hunter()
	game:openTalents()
	local tab = game.env.TalentedFrame.tabs.petspec1
	local function trees()
		tab._scripts.OnEnter(tab)
		local names = {}
		for _, line in ipairs(game.env.GameTooltip._lines) do names[#names + 1] = line end
		return table.concat(names, ", ")
	end
	local before = trees()
	check.eq({before:find("Cunning", 1, true) ~= nil, before:find("Marksmanship", 1, true)}, {true})
	-- a new pet is there before its talents are
	game:callPet{name = "Fang"}
	check.eq({tab:IsShown(), trees()}, {true, before})
end)

check.test("points that are left are shown for the own talents only", function()
	local game = hunter()
	game:openTalents()
	local left = game.env.TalentedFrame.pointsleft
	local function shown() return left:IsShown() and left.text:GetText() or false end
	check.eq(shown(), "You have 7 talent points left")
	game:choose("Templates", "View Pet Spec")
	check.eq(shown(), "You have 9 talent points left")
	game:build("A", {{1, 1, 1}}, "HUNTER")
	check.eq(shown(), false)
	game:inspect{name = "Bob", class = "MAGE", ranks = game:empty("MAGE")}
	check.eq(shown(), false)
end)
