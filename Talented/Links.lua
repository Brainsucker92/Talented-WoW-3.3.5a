local Talented = _G.Talented
local L = LibStub("AceLocale-3.0"):GetLocale("Talented")

-------------------------------------------------------------------------------
-- Links.lua
--
-- Templates as links of talent calculators. Reading a link gives a finished
-- template or the reason why there is none, and nothing is saved here. A new site
-- is one more entry in WRITERS, if it writes the talents in a way that is known.
--

do
	local ipairs, pairs, tonumber = ipairs, pairs, tonumber

	local Links = {}
	Talented.Links = Links

	-- the characters of wowhead and of the sites that work like it
	local CHARACTERS = "0zMcmVokRsaqbdrfwihuGINALpTjnyxtgevE"

	-- One digit for every talent.

	local function read_digits(class, digits)
		local template = Talented.Template.New(class:upper())
		local count = 0
		for _, ranks in ipairs(template or {}) do
			for index = 1, #ranks do
				count = count + 1
				ranks[index] = tonumber(digits:sub(count, count))
				if not ranks[index] then return end
			end
		end
		return template
	end

	local function write_digits(template, url)
		local digits = ""
		for _, ranks in ipairs(template) do
			digits = digits .. table.concat(ranks)
		end
		return url:format(template.class:lower(), digits)
	end

	-- One character for every glyph: its number among those of the class. At first there
	-- are the major ones, then the minor ones; a stop is between them if a major one is
	-- missing.

	local STOP = "Z"

	local function read_glyphs(class, text)
		local Glyphs, glyphs, position = Talented.Glyphs, {}, 1
		for character in text:gmatch(".") do
			local slot, number = Glyphs.ORDER[position], CHARACTERS:find(character, 1, true)
			if character == STOP then
				position = 4
			elseif slot then
				glyphs[slot] = number and Glyphs.ByNumber(class, Glyphs.SLOTS[slot], number)
				position = position + 1
			end
		end
		return Glyphs.Copy(class, glyphs)
	end

	local function write_glyphs(template)
		local Glyphs, texts = Talented.Glyphs, {"", ""}
		for slot, kind in ipairs(Glyphs.SLOTS) do
			local number = template.glyphs[slot] and Glyphs.GetNumber(template.class, template.glyphs[slot])
			if number then
				texts[kind] = texts[kind] .. CHARACTERS:sub(number, number)
			end
		end
		local major, minor = unpack(texts)
		return major .. (#major < 3 and minor ~= "" and STOP or "") .. minor
	end

	-- One character for the class, then the ranks, and the glyphs after a colon.

	local function read_code(code, glyphs)
		local template = Talented.Template.FromText(code, CHARACTERS)
		if template then
			template.glyphs = read_glyphs(template.class, glyphs)
		end
		return template
	end

	local function write_code(template, url)
		local glyphs = write_glyphs(template)
		return url:format(Talented.Template.ToText(template, CHARACTERS) .. (glyphs ~= "" and ":" .. glyphs or ""))
	end

	-- Pets have two characters for the family, then the ranks. This is the class of
	-- each family, by its number.

	local FAMILIES = "FFCTTTFTT FF       TT  CFCC  CCTCCC FCF CTTFFF"
	local PET_CLASSES = {F = "Ferocity", C = "Cunning", T = "Tenacity"}

	local function read_pet_code(code)
		local tens = CHARACTERS:find(code:sub(1, 1), 1, true)
		local units = CHARACTERS:find(code:sub(2, 2), 1, true)
		if #code < 2 or not tens or not units then return end
		local family = (tens - 1) * 10 + math.floor((units - 1) / 2)
		local class = PET_CLASSES[FAMILIES:sub(family, family)]
		return class and Talented.Template.FromRankText(class, code:sub(3), CHARACTERS)
	end

	local function write_pet_code(template, url)
		-- any family of the class will do
		local family = FAMILIES:find(template.class:sub(1, 1), 1, true)
		local tens = math.floor(family / 10)
		local units = (family - tens * 10) * 2
		return url:format(CHARACTERS:sub(tens + 1, tens + 1) .. CHARACTERS:sub(units + 1, units + 1)
			.. Talented.Template.ToRankText(template, CHARACTERS))
	end

	-- How links are recognized, on whatever site. What the pattern captures goes to
	-- the function.
	local READERS = {
		{"/%??talent#([^:]*):?(.*)$", read_code},
		{"/talent%-calculator#([^:]*):?(.*)$", read_code},
		{"/%??petcalc#(.*)$", read_pet_code},
		{"rpgworld%.altervista%.org/335/([^=]+)%.php%?([0-5]+)", read_digits},
		{"/([^/]*)/talents%..-%?t?a?l?=?(%d+)$", read_digits}
	}

	-- Not every site knows pets; those give the link of one that does.
	local PETS = "https://wotlk.evowow.com/?petcalc#%s"
	local WRITERS = {
		Altervista = {write_digits, "http://rpgworld.altervista.org/335/%s.php?%s", PETS},
		EvoWoW = {write_code, "https://wotlk.evowow.com/?talent#%s", PETS},
		TrueWoW = {write_code, "https://truewow.org/talent-calculator#%s", PETS},
		WoTLKDB = {write_code, "https://www.wotlkdb.com/?talent#%s", "https://www.wotlkdb.com/?petcalc#%s"}
	}

	-- the names of the sites, sorted
	Links.SITES = {}
	for site in pairs(WRITERS) do
		table.insert(Links.SITES, site)
	end
	table.sort(Links.SITES)

	-- the template, or nothing and the reason
	function Links.Read(url)
		url = url:trim()
		for _, reader in ipairs(READERS) do
			local pattern, read = reader[1], reader[2]
			if url:find(pattern) then
				local template = read(url:match(pattern))
				if template and Talented.Rules.IsValid(template) then
					return template
				elseif template then
					return nil, L["The given template is not a valid one!"]
				end
			end
		end
		return nil, L['"%s" does not appear to be a valid URL!']:format(url)
	end

	function Links.Write(template, site)
		local writer = WRITERS[site]
		if Talented.Rules.IsPet(template.class) then
			return write_pet_code(template, writer[3])
		end
		return writer[1](template, writer[2])
	end
end
