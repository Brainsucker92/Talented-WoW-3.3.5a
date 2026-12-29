local Talented = _G.Talented
local L = LibStub("AceLocale-3.0"):GetLocale("Talented")

-------------------------------------------------------------------------------
-- Trees.lua
--
-- The talent trees of a class. A tree has a name, a background and its talents in
-- the order of the game. Of a talent there are
--   ranks         the spell of each rank
--   row, column   its square
--   req           the index of the talent that has to be full first, if there is one
--   twin          the index of the talent of a pet that shares the square
--   absent        true if nobody can have it now, because the pet has its twin
-- An absent talent keeps its place in the list, so that the numbers stay the same.
-- Whoever shows talents goes through them with Trees.Each, which leaves it out.
--

do
	local ipairs, select, tonumber = ipairs, select, tonumber

	local Trees = {}
	Talented.Trees = Trees

	-- the data as it comes from spelldata.lua and tabdata.lua, nobody else needs it
	local packed, tabs = Talented.spelldata, Talented.tabdata
	Talented.spelldata, Talented.tabdata = nil, nil
	local unpacked = {}

	-- A talent is written as the spells of its ranks. In front of them can stand
	-- "*" for the twin of the one before, a character for free squares or a new row,
	-- and a letter for the way to the required talent.
	local function unpack_talent(...)
		local first = (...)
		local talent, skip, new_row, req = {ranks = {}}, 0, false
		local position = 1
		local c = first:byte(position)
		if c == 42 then
			talent.absent = true
			position = position + 1
			c = first:byte(position)
		elseif c > 32 and c <= 40 then
			skip = c - 32
			if skip > 4 then
				new_row = true
				skip = skip - 4
			end
			position = position + 1
			c = first:byte(position)
		end
		if c >= 65 and c <= 90 then
			req = c - 64
			position = position + 1
		elseif c >= 97 and c <= 122 then
			req = 96 - c
			position = position + 1
		end
		talent.ranks[1] = tonumber(first:sub(position))
		for rank = 2, select("#", ...) do
			talent.ranks[rank] = tonumber((select(rank, ...)))
		end
		return talent, skip, new_row, req
	end

	local function unpack_tree(...)
		local tree = {}
		local row, column = 1, 1 -- of the next free square
		for index = 1, select("#", ...) do
			local talent, skip, new_row, req = unpack_talent(strsplit(";", (select(index, ...))))
			tree[index] = talent
			if talent.absent then
				local twin = tree[index - 1]
				talent.row, talent.column = twin.row, twin.column
				talent.twin, twin.twin = index - 1, index
			else
				if new_row then
					row, column = row + 1, skip
				else
					column = column + skip
				end
				talent.row, talent.column = row, column
				column = column + 1
				if column > 4 then
					row, column = row + 1, 1
				end
			end
			talent.req = req and req + index
			assert(not req or talent.req > 0 and talent.req <= select("#", ...))
		end
		return tree
	end

	local function unpack_trees(class, ...)
		local trees = {}
		for tab = 1, select("#", ...) do
			local tree = unpack_tree(strsplit(",", (select(tab, ...))))
			tree.name, tree.background = tabs[class][tab].name, tabs[class][tab].background
			trees[tab] = tree
		end
		return trees
	end

	-- nothing for an unknown class
	function Trees.Of(class)
		if not unpacked[class] and packed[class] then
			unpacked[class] = unpack_trees(class, strsplit("|", packed[class]))
		end
		return unpacked[class]
	end

	local function next_present(tree, index)
		repeat
			index = index + 1
		until not tree[index] or not tree[index].absent
		if tree[index] then
			return index, tree[index]
		end
	end

	-- the talents that can be had: for index, talent in Trees.Each(tree) do
	function Trees.Each(tree)
		return next_present, tree, 0
	end

	function Trees.GetName(talent)
		return (GetSpellInfo(talent.ranks[1]))
	end

	function Trees.GetIcon(talent)
		return (select(3, GetSpellInfo(talent.ranks[1])))
	end

	-- a link for the chat, without points that of the first rank
	function Trees.GetLink(talent, rank)
		return ("|cff71d5ff|Hspell:%d|h[%s]|h|r"):format(talent.ranks[math.max(rank, 1)], Trees.GetName(talent))
	end

	-- The pet has only one of two twins. Whether it has others than the pet before.
	function Trees.ChooseTwins(pet)
		local changed = false
		for tab, tree in ipairs(Trees.Of(pet.class)) do
			for index, talent in ipairs(tree) do
				if talent.twin and pet:HasTalent(tab, index) and talent.absent then
					talent.absent, tree[talent.twin].absent = nil, true
					changed = true
				end
			end
		end
		return changed
	end

	local function disable_talented(s, ...)
		if _G.TalentedFrame then
			_G.TalentedFrame:Hide()
		end
		if s:find("%", nil, true) then
			s = s:format(...)
		end
		StaticPopupDialogs.TALENTED_DISABLE = {
			button1 = OKAY,
			text = L["Talented has detected an incompatible change in the talent information that requires an update to Talented. Talented will now Disable itself and reload the user interface so that you can use the default interface."] .. "|n" .. s,
			OnAccept = function()
				DisableAddOn("Talented")
				ReloadUI()
			end,
			timeout = 0,
			exclusive = 1,
			whileDead = 1,
			interruptCinematic = 1
		}
		StaticPopup_Show("TALENTED_DISABLE")
	end

	local function compare_with_client(class)
		local trees = Trees.Of(class)
		local invalid
		if #trees > GetNumTalentTabs() then
			print("too many tabs", #trees, GetNumTalentTabs())
			invalid = true
			for i = #trees, GetNumTalentTabs() + 1, -1 do
				trees[i] = nil
			end
		end
		for tab = 1, GetNumTalentTabs() do
			local talents = trees[tab]
			if not talents then
				print("missing talents for tab", tab)
				invalid = true
				talents = {}
				trees[tab] = talents
			end
			local name, _, _, background = GetTalentTabInfo(tab)
			talents.name, talents.background = name, background -- no need to mark invalid for these
			if #talents > GetNumTalents(tab) then
				print("too many talents for tab", tab)
				invalid = true
				for i = #talents, GetNumTalents(tab) + 1, -1 do
					talents[i] = nil
				end
			end
			for index = 1, GetNumTalents(tab) do
				local talent = talents[index]
				if not talent then
					return disable_talented("%s:%d:%d MISSING TALENT", class, tab, index)
				end
				local name, icon, row, column, _, ranks = GetTalentInfo(tab, index)
				if not name then
					if not talent.absent then
						print("inactive talent", class, tab, index)
						talent.absent = true
						invalid = true
					end
				else
					if talent.absent then
						return disable_talented("%s:%d:%d NOT INACTIVE", class, tab, index)
					end
					local found
					for _, spell in ipairs(talent.ranks) do
						if GetSpellInfo(spell) == name then
							found = true
							break
						end
					end
					if not found then
						local s, n = pcall(GetSpellInfo, talent.ranks[1])
						return disable_talented("%s:%d:%d MISMATCHED %s ~= %s", class, tab, index, n or "unknown talent-" .. talent.ranks[1], name)
					end
					if row ~= talent.row then
						print("invalid row for talent", tab, index, row, talent.row)
						invalid = true
						talent.row = row
					end
					if column ~= talent.column then
						print("invalid column for talent", tab, index, column, talent.column)
						invalid = true
						talent.column = column
					end
					if ranks > #talent.ranks then
						return disable_talented("%s:%d:%d MISSING RANKS %d ~= %d", class, tab, index, #talent.ranks, ranks)
					end
					if ranks < #talent.ranks then
						invalid = true
						print("too many ranks for talent", tab, index, ranks, talent.ranks)
						for i = #talent.ranks, ranks + 1, -1 do
							talent.ranks[i] = nil
						end
					end
					local req_row, req_column, _, _, req2 = GetTalentPrereqs(tab, index)
					if req2 then
						print("too many reqs for talent", tab, index, req2)
						invalid = true
					end
					if not req_row then
						if talent.req then
							print("too many req for talent", tab, index)
							invalid = true
							talent.req = nil
						end
					else
						local req = talents[talent.req]
						if not req or req.row ~= req_row or req.column ~= req_column then
							print("invalid req for talent", tab, index, req and req.row, req_row, req and req.column, req_column)
							invalid = true
							-- it requires another pass to get the right talent.
							talent.req = 0
						end
					end
				end
			end
			for index = 1, GetNumTalents(tab) do
				local talent = talents[index]
				if talent.req == 0 then
					local row, column = GetTalentPrereqs(tab, index)
					for j = 1, GetNumTalents(tab) do
						if talents[j].row == row and talents[j].column == column then
							talent.req = j
							break
						end
					end
					assert(talent.req ~= 0)
				end
			end
		end
		if invalid then
			Talented:Print(L["WARNING: Talented has detected that its talent data is outdated. Talented will work fine for your class for this session but may have issue with other classes. You should update Talented if you can."])
		end
	end

	local compared = false

	-- Corrects the trees of the player's class by what the game says, the first time
	-- this is called. The client has to know the talents by then.
	function Trees.Check(class)
		if not compared then
			compared = true
			compare_with_client(class)
		end
	end
end
