-- Clicks on the character's own talents spend real points.
local check = require("check")
local wow = require("wow")

local function editing(options)
	local game = wow.new(options)
	game:openTalents()
	game:edit()
	return game
end

local function learned(game)
	local sums = {}
	for group, spec in ipairs(game.specs) do
		sums[group] = 0
		for tab, tree in ipairs(spec.ranks or {}) do
			for _, rank in ipairs(tree) do sums[group] = sums[group] + rank end
		end
	end
	return sums
end

check.test("a click learns a talent of the active spec, after a question", function()
	local game = editing{free = {5, 5}}
	game:click(1, 1)
	check.eq(learned(game), {0, 0})
	game:accept()
	check.eq(learned(game), {1, 0})
	check.eq(game:shown(1), 1)
end)

check.test("nothing is learned after a change of spec while the old one is still shown", function()
	for _, ask in ipairs{true, false} do
		local game = editing{free = {5, 5}, profile = {confirmlearn = ask}}
		local tabs = game.env.TalentedFrame.tabs
		game:press(tabs.spec2, "RightButton")
		check.eq(game.active, 2)
		game:click(1, 1)
		check.eq(game.dialog ~= nil, false, "a question is open")
		check.eq(learned(game), {0, 0})
	end
end)

check.test("nothing is learned from the inactive spec with \"always edit\"", function()
	local game = editing{free = {5, 5}, profile = {always_edit = true, confirmlearn = false}}
	game:choose("Templates", "Secondary")
	game:click(1, 1)
	check.eq(learned(game), {0, 0})
	check.eq(game:tooltip(1, 1) ~= "Click to learn", true)
	game:choose("Templates", "Primary")
	check.eq(game:tooltip(1, 1), "Click to learn")
	game:click(1, 1)
	check.eq(learned(game), {1, 0})
end)

check.test("a question about one spec learns nothing once the other is active", function()
	local game = editing{free = {5, 5}}
	game:click(1, 1)
	game.env.SetActiveTalentGroup(2)
	game:accept()
	check.eq(learned(game), {0, 0})
end)

check.test("talents of the pet are learned whatever spec is active", function()
	local game = wow.new{class = "HUNTER", free = {5, 5}, active = 2, pet = {class = "Cunning", free = 16}}
	game:openTalents()
	game:choose("Templates", "View Pet Spec")
	game:edit()
	check.eq(game:tooltip(1, 1), "Click to learn")
	game:click(1, 1)
	game:accept()
	check.eq(game.pet.ranks[1][1], 1)
	check.eq(game:shown(1), 1)
end)

check.test("without points the tooltip promises nothing, and a click does nothing", function()
	local game = editing{free = {1}}
	check.eq({game:tooltip(1, 1), game:tooltip(1, 4) ~= "Click to learn"}, {"Click to learn", true})
	game:click(1, 1)
	game:accept()
	check.eq(game:tooltip(1, 1) ~= "Click to learn", true)
	game:click(1, 1)
	check.eq(game.dialog ~= nil, false, "a question is open")
end)

check.test("the option to always try sends a point even if nothing can be learned, but promises nothing", function()
	for _, case in ipairs{{true, false, 0}, {true, true, 1}, {false, false, 1}} do
		local ask, always, expected = unpack(case)
		local game = editing{free = {0}, profile = {confirmlearn = ask, always_call_learn_talents = always}}
		local sent = 0
		game.env.LearnTalent = function() sent = sent + 1 end
		check.eq(game:tooltip(1, 1) ~= "Click to learn", true)
		game:click(1, 1)
		if game.dialog then game:accept() end
		game:click(1, 1, "RightButton")
		check.eq({sent, game.dialog ~= nil}, {expected, false})
	end
end)

check.test("the question about a full talent does not name a rank that does not exist", function()
	local game = editing{free = {5}, profile = {always_call_learn_talents = true}}
	for _ = 1, 3 do
		game:click(1, 1)
		game:accept()
	end
	game:click(1, 1)
	check.eq(game.env.StaticPopupDialogs[game.dialog.which].text:match("%((%d+/%d+)%)"), "3/3")
end)
