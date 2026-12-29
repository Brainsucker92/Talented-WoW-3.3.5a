-- What a template is: the ranks of all talents of its class, whatever text they were read from.
local check = require("check")
local wow = require("wow")

local game = wow.new()
local Template = game.talented.Template

local function points(template)
	local sums = {}
	for tab, tree in ipairs(template) do
		sums[tab] = 0
		for _, rank in ipairs(tree) do sums[tab] = sums[tab] + rank end
	end
	return sums
end

local function sizes(ranks)
	local result = {}
	for tab, tree in ipairs(ranks) do result[tab] = #tree end
	return result
end

check.test("a new template has a rank for every talent", function()
	for _, class in ipairs{"WARRIOR", "HUNTER", "Cunning"} do
		local template = Template.New(class)
		check.eq(template.class, class)
		check.eq(sizes(template), sizes(game:trees(class)))
	end
end)

check.test("the saved text stays what it always was", function()
	-- texts written by Talented 2.4.8
	check.eq(points(Template.FromText("MmA")), {5, 0, 0})
	check.eq(points(Template.FromText("pZZt")), {0, 0, 5})
	check.eq(points(Template.FromText("M")), {0, 0, 0})
	for _, text in ipairs{"MmA", "pZZt", "M", "AZZmtD3a", "A5mZZ0A"} do
		check.eq(Template.ToText(Template.FromText(text)), text)
	end
end)

check.test("a text that is no template gives nothing", function()
	for _, text in ipairs{"", "-", "M-", "MZZZZZ0", "M" .. ("0"):rep(200)} do
		check.eq(Template.FromText(text), nil, text)
	end
end)

check.test("a copy is complete and on its own", function()
	local template = Template.FromText("MmA")
	local copy = Template.Copy(template)
	check.eq({copy.class, points(copy)}, {"WARRIOR", {5, 0, 0}})
	copy[1][1] = 0
	check.eq(points(template), {5, 0, 0})
	check.eq(Template.Copy{class = "BARD"}, nil)
	check.eq(Template.Copy{class = "WARRIOR", {1}}, nil)
end)

check.test("of two pet talents on one square the points go to the one the pet has", function()
	local hunter = wow.new{class = "HUNTER", pet = {class = "Cunning", free = 16}}
	local Fit, New = hunter.talented.Template.Fit, hunter.talented.Template.New
	local template = New("Cunning")
	template[1][2], template[1][3] = 1, 2
	Fit(template)
	check.eq({template[1][2], template[1][3]}, {3, 0})
	hunter:callPet{class = "Cunning", name = "Owl", free = 16, twins = true}
	Fit(template)
	check.eq({template[1][2], template[1][3]}, {0, 3})
end)

check.test("the talents are compared with the game as soon as it knows them, and only once", function()
	local late = wow.new{late = true, change = function(trees) trees[2].name = "Rage" end}
	local function name() return late.talented.Trees.Of("WARRIOR")[2].name end
	check.eq(name(), "Fury")
	late.late = nil
	late:fire("PLAYER_TALENT_UPDATE")
	check.eq(name(), "Rage")
	late:trees("WARRIOR")[2].name = "Wrath"
	late:fire("PLAYER_TALENT_UPDATE")
	check.eq(name(), "Rage")
end)

check.test("talents that do not fit the game are reported once", function()
	local late = wow.new{late = true, change = function(trees) trees[1][1].name = "Something else" end}
	late.late = nil
	late:fire("PLAYER_TALENT_UPDATE")
	check.eq(late.dialog.which, "TALENTED_DISABLE")
	late.dialog = nil
	late:fire("PLAYER_TALENT_UPDATE")
	check.eq(late.dialog, nil)
end)
