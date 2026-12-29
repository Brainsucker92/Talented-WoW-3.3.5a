-- What the talent rules say about a build. The Arms tree of a warrior starts like this:
--   1 Improved Heroic Strike (3)   2 Deflection (5)   3 Improved Rend (2)      no points needed
--   4 Improved Charge (2)          5 Iron Will (3)    6 Tactical Mastery (3)   5 points in the tree
local check = require("check")
local wow = require("wow")

local game = wow.new()
local Rules, Template = game.talented.Rules, game.talented.Template

local function build(class, ...)
	local template = Template.New(class)
	for _, click in ipairs{...} do template[click[1]][click[2]] = click[3] end
	return template
end

check.test("the state of a talent follows from its rank and from the points above it", function()
	local result = Rules.Check(build("WARRIOR", {1, 1, 3}, {1, 2, 1}))
	check.eq({result.state[1][1], result.state[1][2], result.state[1][3], result.state[1][4], result.state[2][1]},
		{"full", "available", "empty", "unavailable", "empty"})
	result = Rules.Check(build("WARRIOR", {1, 1, 3}, {1, 2, 2}))
	check.eq(result.state[1][4], "empty")
end)

check.test("a talent waits for the one it requires, and the reason is given", function()
	local tree = game:trees("WARRIOR")[1]
	local index
	for i, talent in ipairs(tree) do if talent.req and not index then index = i end end
	local req, tier = tree[index].req, (tree[index].row - 1) * 5
	local template = build("WARRIOR", {1, 2, 5}, {1, 1, 3}, {1, 3, 2}, {1, 6, 3}, {1, 5, 3}, {1, 4, 2})
	template[1][req] = #tree[req].ranks - 1
	check.eq(Rules.Check(template).points[1] >= tier, true)
	check.eq(Rules.Check(template).state[1][index], "unavailable")
	check.eq({Rules.Missing(template, 1, index)}, {nil, req})
	template[1][req] = #tree[req].ranks
	check.eq(Rules.Check(template).state[1][index], "empty")
	check.eq({Rules.Missing(template, 1, index)}, {})
	check.eq({Rules.Missing(build("WARRIOR"), 1, index)}, {tier, req})
end)

check.test("points are counted by tree and in total", function()
	local result = Rules.Check(build("WARRIOR", {1, 1, 3}, {3, 1, 2}))
	check.eq({result.points, result.total}, {{3, 0, 2}, 5})
end)

check.test("the main tree is the one clearly ahead of the others", function()
	for _, case in ipairs{
		{{41, 15, 15}, 1}, {{0, 0, 71}, 3}, {{10, 51, 10}, 2}, {{3, 0, 0}, 1},
		{{0, 0, 0}}, {{35, 35, 1}}, {{30, 25, 16}, 1}, {{30, 26, 15}}, {{20}},
	} do check.eq(Rules.MainTree(case[1]), case[2], table.concat(case[1], "/")) end
end)

check.test("a change is allowed as long as the whole build keeps the rules", function()
	local template = build("WARRIOR", {1, 2, 5}, {1, 4, 1})
	check.eq(Rules.MayChange(template, 1, 4, 2), true)
	check.eq(Rules.MayChange(template, 1, 4, 3), false, "more than the talent has")
	check.eq(Rules.MayChange(template, 1, 1, -1), false, "less than nothing")
	check.eq(Rules.MayChange(template, 1, 2, 4), false, "the second tier needs these points")
	check.eq(Rules.MayChange(template, 1, 4, 0), true)
	check.eq(template[1][4], 1)
end)

check.test("pets need three points for a tier, characters five", function()
	check.eq({Rules.IsPet("Cunning"), Rules.IsPet("WARRIOR")}, {true, false})
	local tree = game:trees("Cunning")[1]
	local second
	for index, talent in ipairs(tree) do if talent.row == 2 and not talent.req and not second then second = index end end
	check.eq({Rules.Missing(Template.New("Cunning"), 1, second)}, {3})
	check.eq({Rules.Missing(Template.New("WARRIOR"), 1, 4)}, {5})
end)

check.test("a repair takes away what breaks the rules and nothing else", function()
	local good = build("WARRIOR", {1, 2, 5}, {1, 4, 2})
	check.eq({Rules.IsValid(good), Rules.Repair(good)}, {true, false})
	local odd = build("WARRIOR", {1, 2, 4}, {1, 4, 2}, {2, 1, 3})
	check.eq({Rules.IsValid(odd), Rules.Repair(odd), Rules.IsValid(odd)}, {false, true, true})
	check.eq({odd[1][2], odd[1][4], odd[2][1]}, {4, 0, 3})
end)

check.test("no build is too large by itself, the limit is only an option", function()
	math.randomseed(2)
	local template = game:random("WARRIOR", 85)
	template.class = "WARRIOR"
	check.eq({Rules.Check(template).total, Rules.IsValid(template)}, {85, true})

	for _, limit in ipairs{true, false} do
		local player = wow.new{profile = {level_cap = limit}}
		player:openTalents()
		player:build("Full")
		local full = player:random("WARRIOR", 71)
		for tab, ranks in ipairs(full) do player:template("Full")[tab] = ranks end
		player.talented:UpdateViews()
		local before, after = player:view(), 0
		for tab, tree in ipairs(player:trees("WARRIOR")) do
			for index in ipairs(tree) do player:click(tab, index) end
		end
		after = player.talented.Rules.Check(player:template("Full")).total
		check.eq(after > 71, not limit)
	end
end)

check.test("one learned talent does not count the trees again and again", function()
	local player = wow.new()
	player:openTalents()
	local rules, checks = player.talented.Rules, 0
	local original = rules.Check
	rules.Check = function(...) checks = checks + 1 return original(...) end
	player:fire("PLAYER_TALENT_UPDATE")
	check.eq(checks <= 1, true, checks .. " checks")
end)
