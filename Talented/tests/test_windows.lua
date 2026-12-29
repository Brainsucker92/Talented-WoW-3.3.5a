-- The second window, opened by choosing a template with Shift held.
local check = require("check")
local wow = require("wow")

local function both()
	local game = wow.new()
	game:openTalents()
	game:build("A", {{1, 1, 3}})
	game:build("B", {{2, 1, 2}})
	game:choose("Templates", "WARRIOR", "A")
	game:chooseShift("Templates", "WARRIOR", "A")
	return game
end

check.test("a template stays usable in the main window when the second one moves on", function()
	local game = both()
	game:chooseShift("Templates", "WARRIOR", "B")
	game:edit()
	game:click(1, 1, "RightButton")
	check.eq(game:shown(1), 2)
end)

check.test("a template stays usable in the second window when the main one moves on", function()
	local game = both()
	game:choose("Templates", "WARRIOR", "B")
	check.eq(game:tooltip(1, 1, true), "")
	game.talented:LayoutViews()
	check.eq(game:view(true):GetUIElement(1).name:GetText(), "Arms (3)")
end)

check.test("the scale can change after the second window was closed", function()
	local game = both()
	game.env.TalentedAltFrame:Hide()
	game:choose("Templates", "WARRIOR", "B")
	game.talented:LayoutViews()
	check.eq(game:shown(2), 2)
end)

check.test("a target can be looked at in the second window", function()
	local game = both()
	game:choose("Actions", "Set as target")
	game:choose("Templates", "Primary")
	game:choose("Templates", "WARRIOR", "B")
	game.talented:LayoutViews()
	game:choose("Templates", "Primary")
	check.eq(game:shownTarget(1, 1), 3)
end)

check.test("templates of both windows are saved at logout", function()
	local game = both()
	game:chooseShift("Templates", "WARRIOR", "B")
	local saved = game:logout().global.templates
	check.eq({type(saved.A), type(saved.B)}, {"string", "string"})
end)

check.test("a tooltip goes when its talent does, with the mouse still there", function()
	local game = wow.new{class = "HUNTER", free = {5}, pet = {class = "Cunning", free = 16}}
	game:openTalents()
	game:tooltip(3, 5)
	game:choose("Templates", "View Pet Spec")
	game:fire("PET_TALENT_UPDATE")
	game:tooltip(1, 1)
	game:callPet{class = "Tenacity", free = 16}
	game:fire("MODIFIER_STATE_CHANGED", "LALT")
	check.eq(game:heading(), "Pet")
end)

check.test("the points a template can have are those of the active spec, also after a change", function()
	local game = wow.new{free = {71, 40}, profile = {show_level_req = false}}
	game:openTalents()
	game:build("A", {{1, 1, 3}})
	check.eq(game.env.TalentedFrame.points:GetText(), "3/71")
	game.env.SetActiveTalentGroup(2)
	check.eq(game.env.TalentedFrame.points:GetText(), "3/40")
end)

check.test("the points a template for a pet can have are known again when the pet is back", function()
	local game = wow.new{class = "HUNTER", profile = {show_level_req = false}, pet = {class = "Cunning", free = 16}}
	game:openTalents()
	game:build("A", {{1, 1, 1}}, "Cunning")
	local function points() return game.env.TalentedFrame.points:GetText() end
	check.eq(points(), "1/16")
	local pet = game.pet
	game.pet = nil
	game:fire("UNIT_PET", "player")
	check.eq(points(), "1/1")
	game:callPet(pet)
	check.eq(points(), "1/16")
end)

-- What all three windows have in common

local function all(options)
	local game = wow.new(options)
	game:openTalents()
	game:chooseShift("Templates", "Primary")
	game.talented:ToggleGlyphFrame()
	local env = game.env
	return game, {env.TalentedFrame, env.TalentedAltFrame, env.TalentedGlyphs}
end

local function place(frame) return {frame:GetPoint()} end

check.test("every window stays where it was dragged, also after the next login", function()
	local game, windows = all()
	for index, frame in ipairs(windows) do
		check.eq({place(frame)[1], place(frame)[4]}, {"CENTER", 0})
		check.eq(game:drag(frame, "TOPLEFT", index * 10, -index), true)
	end
	game, windows = all{saved = game:logout()}
	for index, frame in ipairs(windows) do
		check.eq({place(frame)[1], place(frame)[3], place(frame)[4], place(frame)[5]}, {"TOPLEFT", "TOPLEFT", index * 10, -index})
	end
end)

check.test("a locked window can't be dragged, also after the next login", function()
	local game, windows = all()
	for _, frame in ipairs(windows) do
		game:press(frame.close, "RightButton")
		game:find(game.menu, "Lock frame").func()
		check.eq(game:drag(frame, "TOPLEFT", 1, 1), false)
	end
	game, windows = all{saved = game:logout()}
	for _, frame in ipairs(windows) do
		check.eq(game:drag(frame, "TOPLEFT", 1, 1), false)
		game:press(frame.close, "RightButton")
		game:find(game.menu, "Lock frame").func()
		check.eq(game:drag(frame, "TOPLEFT", 1, 1), true)
	end
end)

check.test("every window closes with its button and with Escape", function()
	local game, windows = all()
	for _, frame in ipairs(windows) do
		check.eq(frame:IsShown(), true)
		game:press(frame.close)
		check.eq(frame:IsShown(), false)
		frame:Show()
	end
	game:escape()
	for _, frame in ipairs(windows) do check.eq(frame:IsShown(), false) end
end)

check.test("open windows follow a change of the profile, and back", function()
	local game, windows = all()
	local db, main = game.talented.db, windows[1]
	local function state()
		return {main.points:GetText(), game:editing(), main:GetScale(), windows[2]:GetScale(), place(main)[1],
			place(windows[3])[1], game:drag(main, place(main)[1], 0, 0)}
	end
	game:drag(main, "TOPLEFT", 5, 5)
	game:drag(windows[3], "LEFT", 5, 5)
	local before = state()
	check.eq(before, {"Level 1", false, 1, 1, "TOPLEFT", "LEFT", true})

	db:SetProfile("Other")
	check.eq({place(main)[1], place(windows[3])[1]}, {"CENTER", "CENTER"})
	game:setOption("show_level_req", false)
	game:setOption("always_edit", true)
	game:setOption("scale", 0.5)
	game:drag(main, "RIGHT", 1, 1)
	game:press(main.close, "RightButton")
	game:find(game.menu, "Lock frame").func()
	local other = {"0/71", true, 0.5, 0.5, "RIGHT", "CENTER", false}
	check.eq(state(), other)

	db:SetProfile("Tester - Icecrown")
	check.eq(state(), before)
	db:SetProfile("Other")
	check.eq(state(), other)
	db:ResetProfile()
	check.eq(state(), {"Level 1", false, 1, 1, "CENTER", "CENTER", true})
end)

check.test("a profile from the time when only the main window had a place keeps it", function()
	local saved = {profileKeys = {["Tester - Icecrown"] = "Default"},
		profiles = {Default = {point = "TOP", offsetx = 3, offsety = 4}}}
	local game = wow.new{saved = saved}
	game:openTalents()
	local point = place(game.env.TalentedFrame)
	check.eq({point[1], point[3], point[4], point[5]}, {"TOP", "TOP", 3, 4})
end)

check.test("a template that breaks the rules is repaired in whichever window it is opened", function()
	for _, choose in ipairs{"choose", "chooseShift"} do
		local game = wow.new()
		local broken = game.talented.Template.New("WARRIOR")
		broken[1][1], broken[1][4] = 1, 1
		game = wow.new{saved = {global = {templates = {Odd = game.talented.Template.ToText(broken)}}}}
		game:openTalents()
		game[choose](game, "Templates", "WARRIOR", "Odd")
		check.eq(game:view(choose == "chooseShift"):GetUIElement(1).name:GetText(), "Arms (1)")
		check.eq(game.chat[#game.chat]:find("'Odd' had inconsistencies", 1, true) ~= nil, true)
	end
end)

check.test("the button for the glyphs is pressed as long as their window is open", function()
	local game = wow.new()
	game.talented:ToggleGlyphFrame()
	game:openTalents()
	local button = game.env.TalentedFrame.bglyphs
	check.eq(button.locked_state, "PUSHED")
	game:press(button)
	check.eq({button.locked_state or false, game.env.TalentedGlyphs:IsShown()}, {false, false})
	game:press(button)
	check.eq(button.locked_state, "PUSHED")
end)

check.test("a view shows talents in any window, with or without something around them", function()
	local game = wow.new{class = "HUNTER", free = {5}}
	local asked = {}
	local controls = {
		Arrange = function(_, trees) asked[#asked + 1] = trees return 10, 20 end,
		Paint = function(_, template, display) asked[#asked + 1] = display.points end
	}
	local View, Template = game.talented.View, game.talented.Template
	local bare, full = View.New("Bare"), View.New("Full", controls)
	for _, view in ipairs{bare, full} do
		view:SetTemplate(Template.New("Cunning"))
		check.eq(view:GetUIElement(1).name:GetText(), "Cunning (0)")
	end
	check.eq(asked, {1, "Level 10"})
	check.eq(game.env.TalentedFrame, nil)
end)

check.test("the question before unlearning opens the window with the active spec, and has the cost if it is known", function()
	for _, cost in ipairs{100, false} do
		local game = wow.new{free = {5, 5}, active = 2}
		local shown
		game.env.StaticPopupDialogs.CONFIRM_TALENT_WIPE = {}
		game.env.MoneyFrame_Update = function(_, money) shown = money end
		local show = game.env.StaticPopup_Show
		game.env.StaticPopup_Show = function(which)
			local dialog = show(which)
			dialog._name = "StaticPopup1"
			return dialog
		end
		game:fire("CONFIRM_TALENT_WIPE", cost or nil)
		check.eq({shown or false, game.env.TalentedFrame:IsShown(), game:heading()}, {cost, true, "Secondary"})
	end
end)
