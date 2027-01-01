local Talented = _G.Talented

-------------------------------------------------------------------------------
-- Glyphs.lua
--
-- The glyphs of a template: template.glyphs[slot] is the spell of the glyph in that
-- slot, as the client reports it for a character, or nothing. The slots are those of
-- the client. Only this file knows which glyphs a class has (from glyphdata.lua) and
-- where they fit. Pets have none.
--

do
	local ipairs, type = ipairs, type

	local Glyphs = {}
	Talented.Glyphs = Glyphs

	local MAJOR, MINOR = 1, 2 -- the same numbers as those of the client
	Glyphs.MAJOR, Glyphs.MINOR = MAJOR, MINOR

	-- what fits into every slot
	Glyphs.SLOTS = {MAJOR, MINOR, MINOR, MAJOR, MINOR, MAJOR}
	-- the slots for the major ones, then those for the minor ones
	Glyphs.ORDER = {1, 4, 6, 2, 3, 5}

	-- The lists of a class are made when they are needed for the first time.
	-- types: for every glyph its type, runes: its texture, numbers: its number in the
	-- talent calculators, if they know it
	local lists = {}
	local function get_lists(class)
		if not lists[class] then
			local list = {{}, {}, types = {}, runes = {}, numbers = {}}
			for part, text in ipairs(Talented.glyphdata[class] or {}) do
				local kind = part == MAJOR and MAJOR or MINOR
				for spell, rune in text:gmatch("(%d+):(%-?%d+)") do
					spell = tonumber(spell)
					table.insert(list[kind], spell)
					list.types[spell] = kind
					list.numbers[spell] = part == kind and #list[kind] or nil
					list.runes[spell] = "Interface\\Spellbook\\UI-Glyph-Rune" .. rune
				end
			end
			lists[class] = list
		end
		return lists[class]
	end

	-- all major or minor glyphs of a class
	function Glyphs.Of(class, kind)
		return get_lists(class)[kind]
	end

	-- The number of a glyph in the talent calculators, and the other way round; major and
	-- minor ones are numbered on their own. Nothing if they don't know it.
	function Glyphs.GetNumber(class, spell)
		return get_lists(class).numbers[spell]
	end

	function Glyphs.ByNumber(class, kind, number)
		local spell = get_lists(class)[kind][number]
		return spell and Glyphs.GetNumber(class, spell) and spell
	end

	function Glyphs.GetRune(class, spell)
		return get_lists(class).runes[spell]
	end

	function Glyphs.GetName(spell)
		return (GetSpellInfo(spell))
	end

	-- the slot the glyph is in, nothing if it is in none
	local function find(glyphs, spell)
		for slot in ipairs(Glyphs.SLOTS) do
			if glyphs[slot] == spell then
				return slot
			end
		end
	end
	Glyphs.Find = find

	-- a copy with everything that makes sense for the class: known glyphs that fit into
	-- their slot, each of them once
	function Glyphs.Copy(class, glyphs)
		local copy, types = {}, get_lists(class).types
		if type(glyphs) == "table" then
			for slot, kind in ipairs(Glyphs.SLOTS) do
				local spell = glyphs[slot]
				if spell and types[spell] == kind and not find(copy, spell) then
					copy[slot] = spell
				end
			end
		end
		return copy
	end

	-- Puts a glyph into a slot, or none. Nothing happens if it does not fit there or is
	-- in another slot already.
	function Glyphs.Set(template, slot, spell)
		if spell and (get_lists(template.class).types[spell] ~= Glyphs.SLOTS[slot] or find(template.glyphs, spell)) then
			return
		end
		template.glyphs[slot] = spell
	end

	-- What is missing to have the other glyphs too: for some slots the glyph that should
	-- be there, and how many that are. In which slot a glyph is does not matter, so a
	-- slot only counts if its own glyph is none of the others.
	function Glyphs.Missing(glyphs, others)
		local missing, count = {}, 0
		for other, kind in ipairs(Glyphs.SLOTS) do
			local wanted = others[other]
			if wanted and not find(glyphs, wanted) then
				for slot, fitting in ipairs(Glyphs.SLOTS) do
					if fitting == kind and not missing[slot] and not (glyphs[slot] and find(others, glyphs[slot])) then
						missing[slot], count = wanted, count + 1
						break
					end
				end
			end
		end
		return missing, count
	end
end
