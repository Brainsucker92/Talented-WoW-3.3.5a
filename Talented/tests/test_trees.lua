-- The talent trees: read from the packed data, corrected by the client, chosen by the pet.
local check = require("check")
local wow = require("wow")

local function hunter(pet)
	pet = pet or {}
	pet.class, pet.free = pet.class or "Cunning", 16
	local game = wow.new{class = "HUNTER", pet = pet}
	game:openTalents()
	return game, game.talented.Trees
end

check.test("every class has its trees, an unknown one has none", function()
	local game, Trees = hunter()
	local sizes = {}
	for _, class in ipairs{"WARRIOR", "HUNTER", "Cunning", "Ferocity", "Tenacity"} do
		sizes[class] = {}
		for tab, tree in ipairs(Trees.Of(class)) do sizes[class][tab] = #tree end
	end
	check.eq(sizes, {WARRIOR = {31, 27, 27}, HUNTER = {26, 27, 28}, Cunning = {22}, Ferocity = {21}, Tenacity = {20}})
	check.eq({Trees.Of("WARRIOR")[2].name, Trees.Of("WARRIOR")[2].background}, {"Fury", "WarriorFury"})
	check.eq(Trees.Of("BARD"), nil)
end)

check.test("no two talents that can be had share a square", function()
	local game, Trees = hunter()
	for _, class in ipairs{"WARRIOR", "DEATHKNIGHT", "PALADIN", "PRIEST", "SHAMAN", "DRUID", "ROGUE", "MAGE", "WARLOCK",
		"HUNTER", "Ferocity", "Cunning", "Tenacity"} do
		for _, tree in ipairs(Trees.Of(class)) do
			local squares = {}
			for index, talent in Trees.Each(tree) do
				local square = talent.row .. "/" .. talent.column
				check.eq(squares[square], nil, class .. " " .. index)
				check.eq(talent.column >= 1 and talent.column <= 4, true)
				squares[square] = index
			end
		end
	end
end)

check.test("only the talents of the pet have their arrows", function()
	local game = hunter()
	game:choose("Templates", "View Pet Spec")
	-- two pairs of twins: Dash or Dive, and below that the talent that requires the one or the other
	local function arrows()
		return {game:view():GetUIElement(1, 7, 2) ~= nil, game:view():GetUIElement(1, 8, 3) ~= nil}
	end
	check.eq(arrows(), {true, false})
	game:callPet{class = "Cunning", name = "Owl", free = 16, twins = true}
	check.eq(arrows(), {false, true})
end)

check.test("saved templates follow the pet to the other twin and back", function()
	local game, Trees = hunter()
	game:build("A", {{1, 2, 1}}, "Cunning")
	check.eq({game:template("A")[1][2], game:template("A")[1][3]}, {1, 0})
	game:callPet{class = "Cunning", name = "Owl", free = 16, twins = true}
	check.eq({game:template("A")[1][2], game:template("A")[1][3], game:shown(1)}, {0, 1, 1})
	check.eq(Trees.ChooseTwins(game.talented.Learner.OfPet()), false)
	game:callPet{class = "Cunning", free = 16}
	check.eq({game:template("A")[1][2], game:template("A")[1][3]}, {1, 0})
end)

-- a client that says something else about the first talent of a warrior than the data
local function differing(change)
	local game = wow.new{late = true}
	game.env.print = function() end
	local known = game.env.GetTalentInfo
	game.env.GetTalentInfo = function(tab, index, ...)
		local info = {known(tab, index, ...)}
		if tab == 1 and index == 1 then change(info) end
		return unpack(info, 1, 10)
	end
	game.late = nil
	game:fire("PLAYER_TALENT_UPDATE")
	local warned = false
	for _, line in ipairs(game.chat) do warned = warned or line:find("WARNING", 1, true) ~= nil end
	return game.talented.Trees.Of("WARRIOR")[1][1], warned, game
end

check.test("where the client disagrees about a talent it is right", function()
	local talent, warned = differing(function() end)
	check.eq({#talent.ranks, talent.row, talent.column, warned}, {3, 1, 1, false})
	talent, warned = differing(function(info) info[6] = 2 end)
	check.eq({#talent.ranks, warned}, {2, true})
	talent, warned = differing(function(info) info[4] = 4 end)
	check.eq({talent.column, warned}, {4, true})
	talent, warned = differing(function(info) info[1] = nil end)
	check.eq({talent.absent, warned}, {true, true})
end)

check.test("a talent with more ranks than the data can't be corrected", function()
	local _, _, game = differing(function(info) info[6] = 5 end)
	check.eq(game.dialog.which, "TALENTED_DISABLE")
end)
