-- What the mouse shows over a talent.
local check = require("check")
local wow = require("wow")

-- the second window shows "A" with one of three points in the first talent
local function both()
	local game = wow.new()
	game.describe = function(spell) return "Text " .. spell end
	game:openTalents()
	game:build("A", {{1, 1, 1}})
	game:chooseShift("Templates", "WARRIOR", "A")
	return game
end

local function text(game) return table.concat(game.env.GameTooltip._lines, "\n") end

local function has(game, spell) return text(game):find("Text " .. spell, 1, true) ~= nil end

local function spells(game)
	local ranks = game.talented.Trees.Of("WARRIOR")[1][1].ranks
	return {has(game, ranks[1]), has(game, ranks[2]), has(game, ranks[3])}
end

check.test("it describes the rank and the next one, and with Alt all of them", function()
	local game = both()
	game:tooltip(1, 1)
	check.eq(spells(game), {true, true, false})
	game:pressAlt(true)
	check.eq(spells(game), {true, true, true})
	game:pressAlt(false)
	check.eq(spells(game), {true, true, false})
end)

check.test("Alt works in the second window, whether the main one is open or not", function()
	local game = both()
	for _, open in ipairs{true, false} do
		if not open then game.env.TalentedFrame:Hide() end
		game:tooltip(1, 1, true)
		check.eq(spells(game), {true, true, false})
		game:pressAlt(true)
		check.eq(spells(game), {true, true, true})
		game:pressAlt(false)
	end
end)

check.test("a spell without a text is no error, and it is asked for again", function()
	local game = both()
	game.describe = function() return false end
	game:pressAlt(true)
	check.eq(game:tooltip(1, 1), "Add a point | Remove a point")
	game.describe = function(spell) return "Text " .. spell end
	game:tooltip(1, 1)
	check.eq(spells(game), {true, true, true})
end)

check.test("it follows a change of the talent, but does not come back once the window is closed", function()
	local game = both()
	local tooltip = game.env.GameTooltip
	game:tooltip(1, 1)
	game:click(1, 1)
	check.eq(text(game):find("Rank 2/3", 1, true) ~= nil, true)
	game.env.TalentedFrame:Hide()
	tooltip:Hide()
	game:fire("PLAYER_TALENT_UPDATE")
	game:pressAlt(true)
	check.eq(tooltip:IsShown(), false)
end)

check.test("a tooltip of somebody else stays", function()
	local game = both()
	local tooltip, button = game.env.GameTooltip, game:view():GetUIElement(1, 1)
	game:tooltip(1, 1)
	tooltip:SetOwner(game.env.UIParent)
	button._scripts.OnLeave(button)
	check.eq(tooltip:IsShown(), true)
	game:tooltip(1, 1)
	button._scripts.OnLeave(button)
	check.eq(tooltip:IsShown(), false)
end)
