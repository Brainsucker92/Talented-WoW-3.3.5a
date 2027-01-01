-- Comparing the shown template with another one of its class.
local check = require("check")
local wow = require("wow")

-- "A" and "B" differ in two talents, "A" is shown
local function both(options)
	local game = wow.new(options)
	game:openTalents()
	game:build("B", {{1, 1, 3}, {1, 2, 1}, {2, 1, 2}})
	game:build("A", {{1, 1, 1}, {1, 2, 1}})
	return game
end

local function compare(game, name) game:choose("Actions", "Compare with", name) end

local function plain(text) return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- the lines of "Compare with" without the points, "*" in front of the marked one
local function offered(game)
	local result = {}
	for index, entry in ipairs(game:find(game.talented.Menus.Actions(), "Compare with").menuList) do
		result[index] = (entry.checked and "*" or "") .. plain(entry.text):gsub(" %- [^-]*$", "")
	end
	return result
end

check.test("only the talents that differ have a number, and the line above says how many there are", function()
	local game = both()
	compare(game, "B")
	check.eq(game:comparison(), "2 differences from B")
	check.eq({game:shownBeside(1, 1), game:shownBeside(1, 2) or "-", game:shownBeside(2, 1), game:shownBeside(3, 1) or "-"},
		{3, "-", 2, "-"})
	local talents = game.talented:GetDisplay(game:template("B"), "view", game:template("A")).trees
	check.eq({talents[1].talents[1].beside, talents[1].talents[1].beside_color}, {1, "red"})
	talents = game.talented:GetDisplay(game:template("A"), "view", game:template("B")).trees
	check.eq({talents[1].talents[1].beside, talents[1].talents[1].beside_color}, {3, "blue"})
end)

check.test("while the template is edited the differences follow", function()
	local game = both()
	compare(game, "B")
	check.eq(game:editing(), true)
	game:click(2, 1)
	check.eq({game:comparison(), game:shownBeside(2, 1)}, {"2 differences from B", 2})
	game:click(2, 1)
	check.eq({game:comparison(), game:shownBeside(2, 1) or "-"}, {"1 differences from B", "-"})
end)

check.test("the comparison goes on with another template of the class", function()
	local game = both()
	game:build("C")
	compare(game, "B")
	check.eq(game:comparison(), "3 differences from B")
	game:choose("Templates", "WARRIOR", "A")
	check.eq(game:comparison(), "2 differences from B")
	game.env.TalentedFrame:Hide()
	game:openTalents()
	check.eq(game:comparison(), "2 differences from B")
end)

check.test("it ends with the button, a second choice, the compared template itself or another class", function()
	local ends = {
		function(game) game:press(game.env.TalentedFrame.compared.close) end,
		function(game) compare(game, "B") end,
		function(game) game:choose("Templates", "WARRIOR", "B") end,
		function(game) game:choose("Templates", "MAGE", "PvE DPS: Fire (Fireball)") end
	}
	for index, finish in ipairs(ends) do
		local game = both()
		compare(game, "B")
		finish(game)
		check.eq(game:comparison(), nil, "way " .. index)
		check.eq(game:shownBeside(1, 1), nil, "way " .. index)
		game:choose("Templates", "WARRIOR", "A")
		check.eq(game:comparison(), nil, "way " .. index)
	end
end)

check.test("every other template of the class can be chosen, whatever its kind", function()
	local game = both{free = {5, 5}}
	local bob, mage = game:empty("WARRIOR"), game:empty("MAGE")
	bob[1][1] = 1
	game:inspect{name = "Bob", class = "WARRIOR", ranks = bob}
	game:inspect{name = "Ann", class = "MAGE", ranks = mage}
	compare(game, "B")
	check.eq(offered(game), {"Primary", "Secondary", "", "*B", "", "Standard templates (preliminary)", "PvE DPS: Arms", "PvE DPS: Fury",
		"PvE Tank: Protection", "PvE Tank: Protection (Cleave)", "PvP DPS: Arms", "", "Inspected Characters", "Bob - 1"})
	compare(game, "Bob - 1")
	check.eq(game:comparison(), "1 differences from Inspection of Bob")
	compare(game, "PvE DPS: Fury")
	check.eq(game:comparison():match("from (.*)"), "PvE DPS: Fury")
	compare(game, "Primary")
	check.eq(game:comparison(), "2 differences from Primary")
end)

check.test("without another template of the class there is nothing to choose", function()
	local game = wow.new{class = "HUNTER", pet = {class = "Cunning", free = 16}}
	game:openTalents()
	game:build("Bear", {}, "Tenacity")
	check.eq(game:offers("Actions", "Compare with"), false)
	game:build("Wolf", {}, "Cunning")
	check.eq(offered(game), {"Pet"})
end)

check.test("the target waits until the comparison ends", function()
	local game = both{free = {5}}
	game:choose("Actions", "Set as target")
	game:choose("Templates", "Primary")
	check.eq({game:heading(), game:shownBeside(1, 2), game:shownBeside(2, 1) or "-"}, {"Target: A", 1, "-"})
	compare(game, "B")
	check.eq({game:heading(), game:comparison(), game:shownBeside(2, 1)}, {"Primary", "3 differences from B", 2})
	compare(game, "B")
	check.eq({game:heading(), game:shownBeside(1, 2), game:shownBeside(2, 1) or "-"}, {"Target: A", 1, "-"})
end)

check.test("the comparison with the own talents follows what is learned", function()
	local game = both{free = {5}}
	compare(game, "Primary")
	check.eq(game:comparison(), "2 differences from Primary")
	game.env.LearnTalent(1, 1)
	check.eq({game:comparison(), game:shownBeside(1, 1) or "-"}, {"1 differences from Primary", "-"})
end)

check.test("it ends when another kind of pet comes", function()
	local game = wow.new{class = "HUNTER", pet = {class = "Cunning", free = 16}}
	game:openTalents()
	game:build("Wolf", {{1, 1, 2}}, "Cunning")
	compare(game, "Pet")
	check.eq(game:comparison(), "1 differences from Pet")
	game:callPet{class = "Tenacity", free = 16}
	check.eq(game:comparison(), nil)
	game:callPet{class = "Cunning", free = 16}
	game:choose("Templates", "View Pet Spec")
	compare(game, "Wolf")
	game:callPet{class = "Tenacity", free = 16}
	check.eq(game:comparison(), nil)
end)

check.test("the window makes room for the line above the talents only as long as it is there", function()
	local game = wow.new()
	local asked = {}
	local view = game.talented.View.New("Full", {
		Arrange = function(_, _, comparing) asked[#asked + 1] = comparing return 10, 20 end,
		Paint = function() end
	})
	local Template = game.talented.Template
	view:SetTemplate(Template.New("WARRIOR"))
	view:Compare(Template.New("WARRIOR"))
	view:SetTemplate(Template.New("WARRIOR"))
	view:SetTemplate(Template.New("MAGE"))
	check.eq(asked, {false, true, false})
end)

check.test("a template that is repaired meanwhile is compared as it is now", function()
	local game = both()
	compare(game, "B")
	game:template("B")[1][31] = 1 -- breaks the rules
	game.talented:UpdateViews()
	check.eq(game:comparison(), "3 differences from B")
	game:chooseShift("Templates", "WARRIOR", "B")
	check.eq(game:comparison(), "2 differences from B")
end)

check.test("the mouse shows the rank of the compared template where it differs, in the main window only", function()
	local game = both()
	compare(game, "B")
	game:chooseShift("Templates", "WARRIOR", "A")
	local function lines(index, second)
		game:tooltip(1, index, second)
		return table.concat(game.env.GameTooltip._lines, "\n")
	end
	check.eq(lines(1):find("B: Rank 3/3", 1, true) ~= nil, true)
	check.eq(lines(2):find("B: ", 1, true), nil)
	check.eq(lines(1, true):find("B: ", 1, true), nil)
end)

check.test("comparing changes nothing that is saved", function()
	local game = both()
	local function texts()
		local Template = game.talented.Template
		return {Template.ToText(game:template("A")), Template.ToText(game:template("B"))}
	end
	local before = texts()
	compare(game, "B")
	compare(game, "PvP DPS: Arms")
	check.eq(texts(), before)
	local templates = game:logout().global.templates
	check.eq({templates.A, templates.B}, before)
end)

check.test("in every language the line has the number first and then the name", function()
	for _, language in ipairs{"deDE", "esES", "frFR", "koKR", "ruRU", "zhCN", "zhTW"} do
		local text
		for line in io.lines("Locales/" .. language .. ".lua") do
			text = text or line:match('^L%["%%d |4difference:differences; from %%s"%] = "(.*)"')
		end
		local number, name = (text or ""):find("%d", 1, true), (text or ""):find("%s", 1, true)
		check.eq(number ~= nil and name ~= nil and number < name, true, language)
	end
end)
