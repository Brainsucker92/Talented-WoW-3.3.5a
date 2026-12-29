-- The templates of those who have learned talents.
local check = require("check")
local wow = require("wow")

check.test("the window opens as soon as the client knows the talents, and not before", function()
	local game = wow.new{late = true, free = {5, 5}}
	local talented = game.talented
	check.eq({talented.Learned:Spec(1), talented.Learned:ActiveSpec()}, {})
	game:openTalents()
	talented:OpenTemplate(talented:CreateEmptyTemplate())
	check.eq(game.env.TalentedFrame, nil)
	game.late = false
	game:openTalents()
	check.eq({game.env.TalentedFrame:IsShown(), game:heading()}, {true, "Primary"})
	check.eq({talented.Learned:Spec(2).name, talented.Learned:Spec(3)}, {"Secondary"})
end)

check.test("a spec keeps its template, which always has the newest ranks", function()
	local game = wow.new{free = {5}, profile = {confirmlearn = false}}
	game:openTalents()
	local spec = game.talented.Learned:ActiveSpec()
	game:edit()
	game:click(1, 1)
	check.eq({spec == game.talented.Learned:ActiveSpec(), spec[1][1]}, {true, 1})
end)

check.test("there is no template of a pet before its talents are there, and it stays when the pet goes", function()
	local game = wow.new{class = "HUNTER"}
	local Learned = game.talented.Learned
	game:callPet{name = "Rex"}
	check.eq(Learned:Pet(), nil)
	game:callPet{name = "Rex", class = "Cunning", free = 16}
	local pet = Learned:Pet()
	check.eq({pet.class, pet.kind}, {"Cunning", "pet"})
	game.pet = nil
	game:fire("UNIT_PET", "player")
	check.eq(Learned:Pet() == pet, true)
end)

check.test("the talents of an inspected player stay in the window when the next ones make no sense", function()
	local game = wow.new()
	game:openTalents()
	local ranks = game:empty("MAGE")
	ranks[1][1] = 1
	game:inspect{name = "Bob", class = "MAGE", ranks = ranks}
	game:choose("Templates", "Inspected Characters", "Bob - 1")
	check.eq({game:shown(1), game.env.TalentedFrame.editname:GetText()}, {1, "Inspection of Bob"})
	ranks = game:empty("MAGE")
	ranks[1][1] = 99
	game:inspect{name = "Bob", class = "MAGE", ranks = ranks}
	check.eq(game:shown(1), 1)
	ranks[1][1] = 2
	game:inspect{name = "Bob", class = "MAGE", ranks = ranks}
	game:choose("Templates", "Inspected Characters", "Bob - 1")
	check.eq(game:shown(1), 2)
end)

check.test("the pet can be looked at in the second window, like every other template", function()
	local game = wow.new{class = "HUNTER", pet = {class = "Cunning", free = 16}}
	game:openTalents()
	game:chooseShift("Templates", "View Pet Spec")
	check.eq({game:heading(), game:view(true).template.kind}, {"Primary", "pet"})
end)

check.test("the window and its tabs follow every event the client may report a change with", function()
	for _, event in ipairs{"PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED", "CHARACTER_POINTS_CHANGED", "PLAYER_LEVEL_UP"} do
		local game = wow.new{free = {5, 5}}
		game:openTalents()
		local frame = game.env.TalentedFrame
		local function tab()
			frame.tabs.spec1._scripts.OnEnter(frame.tabs.spec1)
			return table.concat(game.env.GameTooltip._lines, ", "):match("Arms | (%d)")
		end
		check.eq({frame.checkbox:IsShown(), frame.bactivate:IsShown(), tab()}, {true, false, "0"})
		game.specs[1].ranks[1][1], game.active = 2, 2
		game:fire(event)
		check.eq({frame.checkbox:IsShown(), frame.bactivate:IsShown(), tab(), game:shown(1)}, {false, true, "2", 2}, event)
	end
end)
