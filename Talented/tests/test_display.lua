-- What a window shows of a template, without any window.
local check = require("check")
local wow = require("wow")

-- a template with these ranks: {{tab, index, rank}, ...}
local function make(game, class, ranks, kind)
	local template = game.talented.Template.New(class)
	template.name, template.kind = "A", kind or "saved"
	for _, rank in ipairs(ranks) do template[rank[1]][rank[2]] = rank[3] end
	return template
end

local function talent(display, tab, index)
	local shown = display.trees[tab].talents[index]
	return {shown.rank or "-", shown.color}
end

check.test("a talent is green while it has room, gold when it is full, gray when it is closed", function()
	local game = wow.new()
	local full = game:trees("WARRIOR")[1][2].ranks
	local display = game.talented:GetDisplay(make(game, "WARRIOR", {{1, 1, 1}, {1, 2, full}}), "view")
	check.eq(talent(display, 1, 1), {1, "green"})
	check.eq(talent(display, 1, 2), {full, "gold"})
	check.eq(talent(display, 1, 31), {"-", "gray"})
end)

check.test("open talents without points show only while editing, and not at the cap", function()
	local game = wow.new{class = "HUNTER"}
	local T = game.talented
	local template = make(game, "HUNTER", {})
	check.eq(talent(T:GetDisplay(template, "view"), 1, 1), {"-", "gray"})
	check.eq(talent(T:GetDisplay(template, "edit"), 1, 1), {0, "green"})
	local full = game:random("HUNTER", 71)
	full.class, full.name, full.kind = "HUNTER", "B", "saved"
	local function open()
		local count = 0
		for _, tree in ipairs(T:GetDisplay(full, "edit").trees) do
			for _, shown in pairs(tree.talents) do if shown.rank == 0 then count = count + 1 end end
		end
		return count > 0
	end
	check.eq(open(), false)
	T.db.profile.level_cap = false
	check.eq(open(), true)
end)

check.test("the points of a tree can be cleared only where they may be edited", function()
	local game = wow.new()
	game:openTalents()
	local T = game.talented
	local function clear(template, mode)
		local list = {}
		for tab, tree in ipairs(T:GetDisplay(template, mode).trees) do list[tab] = tree.clear end
		return list
	end
	local ranks = {{2, 1, 2}}
	check.eq(clear(make(game, "WARRIOR", ranks), "edit"), {false, true, false})
	check.eq(clear(make(game, "WARRIOR", ranks), "view"), {false, false, false})
	T.Learned:Spec(1)[2][1] = 2
	check.eq(clear(T.Learned:Spec(1), "edit"), {false, false, false})
end)

check.test("each kind of template has its own parts around the talents", function()
	local game = wow.new{free = {5, 7}, profile = {show_level_req = false}}
	game:openTalents()
	local T = game.talented
	local function parts(template, mode)
		local d = T:GetDisplay(template, mode or "view")
		return {d.points, d.points_color, d.left or "-", d.name or "-", d.heading or "-",
			d.checkbox and d.checkbox.label or "-", d.activate or "-", d.editing}
	end
	check.eq(parts(T.Learned:Spec(1), "edit"), {"0/5", "green", 5, "-", "Primary", "Edit talents", "-", true})
	check.eq(parts(T.Learned:Spec(2)), {"0/7", "green", 7, "-", "Secondary", "-", 2, false})
	check.eq(parts(make(game, "WARRIOR", {{1, 1, 3}, {2, 1, 2}})), {"5/5", "gold", "-", "A", "-", "Edit template", "-", false})
	check.eq(parts(make(game, "MAGE", {}, "inspected")), {"0/5", "green", "-", "A", "-", "Edit template", "-", false})
	game:setOption("show_level_req", true)
	check.eq(parts(make(game, "WARRIOR", {{1, 1, 3}, {2, 1, 3}}))[1], "Level 15")
end)

check.test("the target stands beside the talents, with how far it is reached", function()
	local game = wow.new{free = {5}}
	game:openTalents()
	local T = game.talented
	local target = T.Saved:Add(make(game, "WARRIOR", {{1, 1, 2}, {2, 1, 1}}), "Goal")
	T.Targets:Set(target)
	local spec = T.Learned:Spec(1)
	spec[1][1], spec[2][1], spec[3][1] = 1, 1, 1
	local display = T:GetDisplay(spec, "view")
	local function shown(tab, index)
		local talent = display.trees[tab].talents[index]
		return {talent.target or "-", talent.target_color or "-"}
	end
	check.eq({shown(1, 1), shown(2, 1), shown(3, 1), shown(1, 2)}, {{2, "blue"}, {1, "gray"}, {0, "red"}, {"-", "-"}})
	check.eq(display.heading, "Target: Goal")
end)

check.test("a talent that the pet can't have is not shown", function()
	local game = wow.new{class = "HUNTER", pet = {class = "Cunning", free = 16}}
	game:openTalents()
	local display = game.talented:GetDisplay(game.talented.Learned:Pet(), "edit")
	local hidden = 0
	for index in ipairs(game:trees("Cunning")[1]) do
		local lacks = game:petLacks(1, index) == true
		check.eq(display.trees[1].talents[index] == nil, lacks, "talent " .. index)
		if lacks then hidden = hidden + 1 end
	end
	check.eq(hidden > 0, true)
end)
