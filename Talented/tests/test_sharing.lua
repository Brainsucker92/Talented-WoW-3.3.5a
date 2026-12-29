-- Templates that players send each other.
local check = require("check")
local wow = require("wow")

-- what the addon sends: {template name, text, player}
local function record(game)
	local sent = {}
	game.talented.SendCommMessage = function(self, _, message, _, player)
		local _, name, text = self:Deserialize(message)
		sent[#sent + 1] = {name, text, player}
	end
	return sent
end

local function receive(game, name, text)
	game.talented:OnCommReceived("Talented", game.talented:Serialize(name, text), "WHISPER", "Friend")
end

check.test("the template that was shown when \"Send to\" was chosen is the one that is sent", function()
	local game = wow.new()
	game:openTalents()
	game:build("A", {{1, 1, 1}})
	local text = game.talented.Template.ToText(game:template("A"))
	game:build("B", {{2, 1, 1}})
	local sent = record(game)
	game:choose("Templates", "WARRIOR", "A")
	game:choose("Actions", "Send to ...")
	game:choose("Templates", "WARRIOR", "B")
	game:accept(" Bob ")
	check.eq(sent, {{"A", text, "Bob"}})
	game:choose("Actions", "Send to ...")
	game:accept(" ")
	check.eq(#sent, 1)
end)

check.test("a received template is saved after a question, under a name in any case", function()
	local game = wow.new()
	game:openTalents()
	for _, name in ipairs{"Fury", "", "  "} do receive(game, name, "MmA") game:accept() end
	check.eq(game:templates(), {"Fury", "Imported", "Imported (1)"})
	receive(game, "Bad", "?")
	game:accept()
	check.eq(#game:templates(), 3)
end)

check.test("in every language the question names the template first and then the player", function()
	for _, language in ipairs{"enUS", "deDE", "frFR", "esES", "ruRU", "koKR", "zhCN", "zhTW"} do
		local count = 0
		for line in io.lines("Locales/" .. language .. ".lua") do
			local text = line:match('^L%["Do you want to add the template .-"%] = (.+)')
			if text and text:sub(1, 4) ~= "true" then
				count = select(2, text:gsub("%%s", ""))
			elseif text then
				count = 2
			end
		end
		check.eq(count, 2, language)
	end
end)
