-- Taking back what was changed in a template.
local check = require("check")
local wow = require("wow")

local function build(options, class)
	local game = wow.new(options)
	game:openTalents()
	game:build("A", {{1, 1, 2}, {2, 1, 1}}, class)
	return game
end

local function shown(game) return {game:shown(1), game:shown(2), game:mayUndo()} end

check.test("every click is taken back on its own, the last one first", function()
	local game = build()
	game:click(1, 1, "RightButton")
	check.eq(shown(game), {1, 1, true})
	game:undo()
	check.eq(shown(game), {2, 1, true})
	game:undo()
	check.eq(shown(game), {2, 0, true})
	game:undo()
	game:undo()
	check.eq(shown(game), {0, 0, false})
end)

check.test("a tree that was emptied comes back in one step", function()
	local game = build()
	game:click(1, 2)
	local before = game.talented.Template.ToText(game:template("A"))
	game:press(game:view():GetUIElement(1).clear)
	check.eq(shown(game), {0, 1, true})
	game:undo()
	check.eq(game.talented.Template.ToText(game:template("A")), before)
end)

check.test("a click that changes nothing is no step", function()
	local game = build()
	game:click(1, 31) -- closed
	game:undo()
	check.eq(shown(game), {2, 0, true})
end)

check.test("each template has steps of its own, which are still there after looking at another one", function()
	local game = build()
	game:build("B", {{3, 1, 1}})
	game:choose("Templates", "WARRIOR", "A")
	check.eq(game:mayUndo(), false, "without editing")
	game:edit()
	game:undo()
	check.eq(shown(game), {2, 0, true})
	game:choose("Templates", "WARRIOR", "B")
	game:edit()
	game:undo()
	check.eq({game:shown(3), game:mayUndo()}, {0, false})
end)

check.test("a new template, a copy and learned talents have nothing to take back", function()
	local game = build{free = {5}}
	game:choose("Actions", "Copy template")
	game:edit()
	check.eq(game:mayUndo(), false)
	game:build("New")
	check.eq(game:mayUndo(), false)
	game:choose("Templates", "Primary")
	game:edit()
	game:click(1, 1)
	game:accept()
	check.eq(shown(game), {1, 0, false})
end)

check.test("a name that is changed does not cost the steps", function()
	local game = build()
	game:rename("Z")
	game:undo()
	check.eq(shown(game), {2, 0, true})
end)

check.test("the window for an apply run offers no step", function()
	local game = build{free = {10}}
	game:apply()
	check.eq(game:mayUndo(), false)
	game:answer()
	game:choose("Templates", "WARRIOR", "A")
	game:edit()
	check.eq(game:mayUndo(), true)
end)

check.test("what was changed before a new inspection stays", function()
	local game = wow.new()
	game:openTalents()
	local function inspect(rank)
		local ranks = game:empty("WARRIOR")
		ranks[1][1] = rank
		game:inspect{name = "Bob", class = "WARRIOR", ranks = ranks}
	end
	inspect(1)
	game:choose("Templates", "Inspected Characters", "Bob - 1")
	game:edit()
	game:click(1, 1)
	check.eq({game:shown(1), game:mayUndo()}, {2, true})
	inspect(3)
	check.eq({game:shown(1), game:mayUndo()}, {3, false})
	game.talented.Edits.Undo(game.talented.MainWindow:GetTemplate())
	check.eq(game:shown(1), 3)
end)

check.test("the points of a twin come back as those the pet has now", function()
	local game = wow.new{class = "HUNTER", pet = {class = "Cunning", free = 16}}
	local first -- of two twins, the one this pet has
	for index, talent in ipairs(game:trees("Cunning")[1]) do
		if talent.twin and talent.row == 1 and not game:petLacks(1, index) then first = first or index end
	end
	local second = game:trees("Cunning")[1][first].twin
	game:openTalents()
	game:build("A", {{1, first, 1}}, "Cunning")
	game:click(1, first, "RightButton")
	game:callPet{class = "Cunning", free = 16, twins = true}
	check.eq(game:petLacks(1, first), true)
	game:undo()
	local ranks = game:template("A")[1]
	check.eq({ranks[first], ranks[second], game:shown(1)}, {0, 1, 1})
end)

check.test("the numbers of a comparison and the saved text follow", function()
	local game = build()
	game:build("B", {{1, 1, 2}, {2, 1, 2}})
	game:choose("Actions", "Compare with", "A")
	check.eq(game:comparison(), "1 differences from A")
	game:undo()
	check.eq(game:comparison(), "0 differences from A")
	local text = game.talented.Template.ToText(game:template("A"))
	check.eq(game:logout().global.templates.B, text)
end)
