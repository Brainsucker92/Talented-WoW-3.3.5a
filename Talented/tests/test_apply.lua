-- "Apply template" learns all talents of a template at once.
local check = require("check")
local wow = require("wow")

local function last(game) return (game.chat[#game.chat]:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

check.test("applying learns the talents of the template and then shows the own spec", function()
	local game = wow.new{free = {10}}
	game:openTalents()
	-- five points first, then a talent of the second tier
	game:build("Fury", {{2, 1, 3}, {2, 2, 2}, {2, 3, 2}})
	game:apply()
	game:answer()
	check.eq({game.specs[1].ranks[2][1], game.specs[1].ranks[2][2], game.specs[1].ranks[2][3]}, {3, 2, 2})
	check.eq(last(game):match("Template applied.*"), "Template applied successfully, 3 talent points remaining.")
	check.eq({game:heading(), game:shown(2), game:editing()}, {"Primary", 7, false})
	check.eq(game.cvars.previewTalents, "0")
	game:choose("Templates", "WARRIOR", "Fury")
end)

local function menu(game) game:apply() end
-- the menu does not offer a template of another class
local function command(game) game:apply("T") end

local REFUSED = {
	{"with nothing to do", menu, {}, {free = {71}}},
	{"with too few points", menu, {{1, 1, 2}}, {free = {1}}},
	{"for another class", command, {{1, 1, 1}}, {free = {71}}, "MAGE"},
}

for _, case in ipairs(REFUSED) do
	local what, apply, clicks, options, class = unpack(case)
	check.test("after an apply " .. what .. " clicks do what the check box says", function()
		for _, always in ipairs{false, true} do
			local game = wow.new(options)
			game.talented.db.profile.always_edit = always
			game:openTalents()
			game:build("T", clicks, class)
			local lines = #game.chat
			apply(game)
			check.eq(#game.chat, lines + 1)
			local before = game:shown(1)
			game:click(1, 1)
			check.eq({game:editing(), game:shown(1) > before}, {always, always})
			game:edit()
			check.eq(game:editing(), not always)
		end
	end)
end

-- A run starts with "Apply template" and ends with the answer of the server or with the window. After
-- every end the window has to be usable again.

local FAILED = "Error while applying talents! some of the request talents were not set!"

local function started(options, class)
	options = options or {free = {10}}
	local game = wow.new(options)
	game:openTalents()
	game:build("T", {{1, 1, 2}}, class)
	menu(game)
	return game
end

local function buttons(game)
	local frame = game.env.TalentedFrame
	return {frame.bactions:IsEnabled(), frame.bmode:IsEnabled(), frame.close:IsEnabled()}
end

local function check_usable(game, message)
	check.eq(last(game):match(": (.*)$"), message)
	check.eq({buttons(game), game.cvars.previewTalents, game:editing()}, {{1, 1, 1}, "0", false})
	game:choose("Templates", "WARRIOR", "T")
	local before = game:shown(1)
	game:edit()
	game:click(1, 1)
	check.eq(game:shown(1), before + 1)
end

check.test("while the server has not answered the window can't be used", function()
	local game = started()
	check.eq({buttons(game), game:editing()}, {{0, 0, 0}, false})
	game:edit()
	game:click(1, 1)
	check.eq({game:editing(), game:shown(1)}, {false, 2})
	command(game) -- once more
	game:answer()
	check_usable(game, "Template applied successfully, 8 talent points remaining.")
end)

check.test("talents the server refuses are reported", function()
	local game = started()
	game:answer(true)
	check_usable(game, FAILED)
end)

check.test("closing the window ends the run, and the late answer changes nothing", function()
	local game = started()
	game.env.TalentedFrame:Hide()
	local lines = #game.chat
	game:answer()
	check.eq(#game.chat, lines)
	game:openTalents()
	check_usable(game, "Error! Talented window has been closed during template application. Please reapply later.")
end)

check.test("a template that breaks the rules is refused before anything is sent", function()
	local game = wow.new{free = {10}}
	game:openTalents()
	game:build("T", {{1, 1, 2}})
	game:choose("Templates", "Primary")
	game:template("T")[1][4] = 1
	command(game)
	check.eq({last(game):match(": (.*)$"), game.sent, buttons(game), game.cvars.previewTalents},
		{"The given template is not a valid one!", nil, {1, 1, 1}, "0"} )
	game:choose("Templates", "WARRIOR", "T")
	check.eq(game:shown(1), 2)
end)

check.test("if the client does not take the points the run ends and nothing is sent", function()
	local game = wow.new{free = {10}}
	game.env.AddPreviewTalentPoints = function() end
	game:openTalents()
	game:build("T", {{1, 1, 2}})
	menu(game)
	check.eq({game.sent, game.specs[1].preview}, {})
	check_usable(game, FAILED)
end)

check.test("the preview setting of the player is put back", function()
	local game = wow.new{free = {10}}
	game.cvars.previewTalents = "1"
	game:openTalents()
	game:build("T", {{1, 1, 2}})
	menu(game)
	check.eq(game.cvars.previewTalents, "1")
end)

check.test("the run is judged by the template it began with, whatever is shown meanwhile", function()
	local game = started{free = {10, 10}}
	game:press(game.env.TalentedFrame.tabs.spec2)
	check.eq(game:heading(), "Secondary")
	game:answer()
	check.eq(last(game):match("Template applied.*"), "Template applied successfully, 8 talent points remaining.")
	check.eq({game:heading(), game:shown(1)}, {"Primary", 2})
end)

check.test("the talents go to the active spec", function()
	local game = started{free = {10, 10}, active = 2}
	game:answer()
	check.eq({game.specs[2].ranks[1][1], game:rank(game.specs[1], 1, 1)}, {2, 0})
end)

check.test("talents that were learned before are kept and not counted again", function()
	local game = wow.new{free = {3}}
	game:openTalents()
	game.specs[1].ranks = game:empty("WARRIOR")
	game.specs[1].ranks[1][1], game.specs[1].ranks[2][1] = 1, 2
	game:build("T", {{1, 1, 3}, {1, 2, 1}})
	menu(game)
	game:answer()
	check.eq({game.specs[1].ranks[1][1], game.specs[1].ranks[1][2], game.specs[1].ranks[2][1], game.specs[1].free},
		{3, 1, 2, 0})
end)

check.test("/talented apply takes the template of the own class, then that of the pet", function()
	local game = wow.new{class = "HUNTER", free = {10}, pet = {class = "Cunning", free = 10}}
	game:openTalents()
	game:build("T", {{1, 1, 1}}, "MAGE")
	game:apply("T")
	check.eq({game.sent, last(game):match("match your (%a+)")}, {nil, "class"})
	game:build("T", {{1, 1, 2}}, "Cunning")
	game:apply("T")
	game:answer()
	check.eq(game.pet.ranks[1][1], 2)
	game:build("T", {{1, 1, 3}})
	game:apply("T")
	game:answer()
	check.eq({game.specs[1].ranks[1][1], game.pet.ranks[1][1]}, {3, 2})
end)

-- The question before

local function asked(options, class)
	local game = wow.new(options or {free = {10}})
	game:openTalents()
	game:build("T", {{1, 1, 2}}, class)
	game:choose("Actions", "Apply template")
	return game
end

local function question(game) return game.dialog.question:gsub("|4(%a+):(%a+);", "%2") end

check.test("nothing is learned before the question is answered, and the window stays usable", function()
	local game = asked{free = {10, 10}, active = 2}
	check.eq((question(game)), 'Do you want to apply the template "T" (Secondary)? This spends 2 talent points.')
	check.eq({game.sent, buttons(game)}, {nil, {1, 1, 1}})
	game:accept()
	check.eq(buttons(game), {0, 0, 0})
	game:answer()
	check.eq(game.specs[2].ranks[1][1], 2)
end)

check.test("the question counts only the points that are missing", function()
	local game = wow.new{free = {10}}
	game:openTalents()
	game.specs[1].ranks = game:empty("WARRIOR")
	game.specs[1].ranks[1][1] = 2
	game:build("100% T", {{1, 1, 3}})
	game:choose("Actions", "Apply template")
	check.eq((question(game)), 'Do you want to apply the template "100% T" (Primary)? This spends 1 talent points.')
end)

check.test("there is no question if the player wants none or if the template is refused", function()
	local game = asked{free = {10}, profile = {confirmlearn = false}}
	check.eq({game.dialog, game.sent ~= nil}, {nil, true})
	game = asked{free = {1}}
	check.eq({game.dialog, game.sent}, {})
end)

check.test("yes changes nothing once the other spec is active or the points are gone", function()
	local game = asked{free = {10, 10}}
	game.env.SetActiveTalentGroup(2)
	game:accept()
	check.eq({game.sent, buttons(game)}, {nil, {1, 1, 1}})
	game = asked()
	game.specs[1].free = 1
	game:accept()
	check.eq({game.sent, buttons(game)}, {nil, {1, 1, 1}})
	check.eq(last(game):match("need %d"), "need 2")
end)

check.test("what is learned is what the question was about, even if the template is edited meanwhile", function()
	local game = asked()
	game:click(1, 1)
	check.eq(game:shown(1), 3)
	game:accept()
	game:answer()
	check.eq(game.specs[1].ranks[1][1], 2)
end)

check.test("the question about a build of a pet has the name of the pet", function()
	local game = asked({class = "HUNTER", free = {10}, pet = {class = "Cunning", free = 10}}, "Cunning")
	check.eq(question(game):match("%(.-%)"), "(Rex)")
	game:callPet{class = "Cunning", name = "Wolf", free = 10}
	game:accept()
	check.eq(game.sent, nil)
end)

check.test("in every language the question has the template, the spec and the points in this order", function()
	for _, language in ipairs{"deDE", "esES", "frFR", "koKR", "ruRU", "zhCN", "zhTW"} do
		local order
		for line in io.lines("Locales/" .. language .. ".lua") do
			local text = line:match('^L%["Do you want to apply the template .-"%] = (.+)')
			if text then
				order = ""
				for letter in text:gmatch("%%(%a)") do order = order .. letter end
			end
		end
		check.eq(order, "ssd", language)
	end
end)

-- Pets

local function hunter() return {class = "HUNTER", free = {10}, pet = {class = "Cunning", free = 10}} end

check.test("news about the pet is no answer for the character, and the other way round", function()
	local game = started(hunter())
	local lines = #game.chat
	game:fire("PET_TALENT_UPDATE")
	game:fire("UNIT_PET", "player")
	check.eq({#game.chat, buttons(game)}, {lines, {0, 0, 0}})
	game:answer()
	check.eq({#game.chat, buttons(game)}, {lines + 1, {1, 1, 1}})

	game = started(hunter(), "Cunning")
	lines = #game.chat
	game:fire("PLAYER_TALENT_UPDATE")
	game:fire("CHARACTER_POINTS_CHANGED", 1)
	check.eq({#game.chat, buttons(game)}, {lines, {0, 0, 0}})
	game:answer()
	check.eq({game.pet.ranks[1][1], game:heading(), buttons(game)}, {2, "Pet", {1, 1, 1}})
	check.eq(last(game):match("Template applied.*"), "Template applied successfully, 8 talent points remaining.")
end)

check.test("a build of a pet is applied tier by tier, with three points for each", function()
	math.randomseed(6)
	local game = wow.new(hunter())
	game.pet.free = 20
	local ranks = game:random("Cunning", 16)
	game:openTalents()
	game:build("T", {}, "Cunning")
	game:template("T")[1] = ranks[1]
	menu(game)
	game:answer()
	check.eq({game.pet.ranks, game.pet.free}, {ranks, 4})
end)

check.test("the run ends if the pet goes away meanwhile", function()
	local game = started(hunter(), "Cunning")
	game.pet = nil
	game:fire("UNIT_PET", "player")
	check.eq({last(game):match(": (.*)$"), buttons(game)}, {FAILED, {1, 1, 1}})
end)
