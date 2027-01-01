local Talented = _G.Talented

-------------------------------------------------------------------------------
-- Template.lua
--
-- A template is a table with a class and the ranks of all its talents:
-- template[tab][index] is always a number, 0 for a talent without points. Ranks
-- are read and changed right there. template.glyphs holds the glyphs (see
-- Glyphs.lua). Only this file knows how the class and the ranks are written as text.
--

do
	local ipairs, type = ipairs, type

	local Template = {}
	Talented.Template = Template

	-- every rank is 0 and no glyph is there; nothing for an unknown class
	function Template.New(class)
		local trees = class and Talented.Trees.Of(class)
		if not trees then return end
		local template = {class = class, glyphs = {}}
		for tab, tree in ipairs(trees) do
			local ranks = {}
			template[tab] = ranks
			for index = 1, #tree do
				ranks[index] = 0
			end
		end
		return template
	end

	-- the same class, ranks and glyphs; nothing if ranks are missing
	function Template.Copy(src)
		local template = Template.New(src.class)
		if not template then return end
		for tab, ranks in ipairs(template) do
			for index = 1, #ranks do
				local rank = src[tab] and src[tab][index]
				if type(rank) ~= "number" then return end
				ranks[index] = rank
			end
		end
		template.glyphs = Talented.Glyphs.Copy(src.class, src.glyphs)
		return template
	end

	-- Some talents of pets share a square, and a pet has only one of the two. Their
	-- points go to the one that the current pet has.
	function Template.Fit(template)
		for tab, tree in ipairs(Talented.Trees.Of(template.class)) do
			local ranks = template[tab]
			for index, talent in ipairs(tree) do
				if talent.absent and talent.twin then
					ranks[talent.twin] = ranks[talent.twin] + ranks[index]
					ranks[index] = 0
				end
			end
		end
	end

	-- The text: one character for the class, then one for every two talents. A tree
	-- without further points is cut short by a stop.
	local STOP = "Z"
	local CHARACTERS = "012345abcdefABCDEFmnopqrMNOPQRtuvwxy*"
	local CLASSES = {
		"DRUID",
		"HUNTER",
		"MAGE",
		"PALADIN",
		"PRIEST",
		"ROGUE",
		"SHAMAN",
		"WARLOCK",
		"WARRIOR",
		"DEATHKNIGHT",
		"Ferocity",
		"Cunning",
		"Tenacity"
	}

	-- The ranks alone. Talent calculators write them the same way, with other
	-- characters. Nothing if the text does not fit the trees of the class.
	function Template.FromRankText(class, text, characters)
		characters = characters or CHARACTERS
		local template = Template.New(class)
		if not template then return end

		local tab, index = 1, 1
		for i = 1, #text do
			if template[tab] and index > #template[tab] then
				tab, index = tab + 1, 1
			end
			local ranks = template[tab]
			if not ranks then return end

			local character = text:sub(i, i)
			if character == STOP then
				tab, index = tab + 1, 1
			else
				local value = characters:find(character, 1, true)
				if not value then return end
				local second = (value - 1) % 6
				ranks[index] = (value - 1 - second) / 6
				if index < #ranks then
					ranks[index + 1] = second
				elseif second ~= 0 then
					return
				end
				index = index + 2
			end
		end
		Template.Fit(template)
		return template
	end

	local function trim_end(text, character)
		local last = #text
		while last > 0 and text:sub(last, last) == character do
			last = last - 1
		end
		return text:sub(1, last)
	end

	function Template.ToRankText(template, characters)
		characters = characters or CHARACTERS
		local text = ""
		for _, ranks in ipairs(template) do
			for index = 1, #ranks, 2 do
				local value = ranks[index] * 6 + (ranks[index + 1] or 0) + 1
				text = text .. characters:sub(value, value)
			end
			local short = trim_end(text, characters:sub(1, 1))
			if short ~= text then
				text = short .. STOP
			end
		end
		return trim_end(text, STOP)
	end

	-- Class and ranks. Nothing if the text is not that of a template.
	function Template.FromText(text, characters)
		local position = text ~= "" and (characters or CHARACTERS):find(text:sub(1, 1), 1, true)
		local class = position and CLASSES[math.floor((position - 1) / 3) + 1]
		return class and Template.FromRankText(class, text:sub(2), characters) or nil
	end

	function Template.ToText(template, characters)
		for index, class in ipairs(CLASSES) do
			if class == template.class then
				local position = (index - 1) * 3 + 1
				return (characters or CHARACTERS):sub(position, position) .. Template.ToRankText(template, characters)
			end
		end
	end
end
