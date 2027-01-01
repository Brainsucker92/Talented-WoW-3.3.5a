local Talented = _G.Talented

-------------------------------------------------------------------------------
-- Learner.lua
--
-- A learner is whoever has learned talents: a spec of the character, the pet or an
-- inspected player. All questions about their talents, and all points that are
-- spent, go through here; nobody else has to know how the game wants to be asked.
-- (Trees.lua only compares the talents themselves with the game, once.)
--

do
	local ipairs, select = ipairs, select
	local GetTalentInfo, GetTalentTabInfo = GetTalentInfo, GetTalentTabInfo

	local Learner = {}
	Learner.__index = Learner
	Talented.Learner = Learner

	-- inspect, pet and group are the arguments that all functions of the game take
	local function new(inspect, pet, group, class)
		return setmetatable({inspect = inspect, pet = pet, group = group, class = class}, Learner)
	end

	function Learner.OfSpec(group)
		return new(false, false, group, select(2, UnitClass "player"))
	end

	-- the player inspected last
	function Learner.OfInspected(group)
		return new(true, false, group)
	end

	-- nothing if there is no pet, or one without talents
	function Learner.OfPet()
		local texture = select(4, GetTalentTabInfo(1, false, true))
		if not texture then return end
		local pet = new(false, true, GetActiveTalentGroup(false, true), texture:sub(10)) -- after "HunterPet"
		pet.name = UnitName "PET"
		return pet
	end

	-- The spec or pet the template shows, or else the one that would learn it if the
	-- class is the right one. Nothing if that is a pet and there is none.
	function Learner.For(template)
		if Talented.Rules.IsPet(template.class) then
			return Learner.OfPet()
		end
		return Learner.OfSpec(template.talentGroup or GetActiveTalentGroup())
	end

	-- The same, but only if the class is the right one: who has learned the template
	-- or could learn it now. Nothing for the class of somebody else.
	function Learner.Fitting(template)
		local learner = Learner.For(template)
		if learner and learner.class == template.class then
			return learner
		end
	end

	-- whether points that are spent now go to this spec or to this pet
	function Learner:IsActive()
		if self.pet then
			local pet = Learner.OfPet()
			return pet ~= nil and pet.name == self.name and pet.class == self.class
		end
		return self.group == GetActiveTalentGroup(self.inspect, false)
	end

	-- puts what was learned into the template
	function Learner:ReadRanks(template)
		for tab, tree in ipairs(Talented.Trees.Of(template.class)) do
			local ranks = {}
			template[tab] = ranks
			for index = 1, #tree do
				ranks[index] = select(5, GetTalentInfo(tab, index, self.inspect, self.pet, self.group)) or 0
			end
		end
	end

	-- Puts the glyphs into the template that are in the slots now. The client only knows
	-- those of the character.
	function Learner:ReadGlyphs(template)
		local glyphs = {}
		if not self.inspect and not self.pet then
			for slot in ipairs(Talented.Glyphs.SLOTS) do
				glyphs[slot] = select(3, GetGlyphSocketInfo(slot, self.group)) or nil
			end
		end
		template.glyphs = Talented.Glyphs.Copy(template.class, glyphs)
	end

	-- a pet has only one of two talents that share a square
	function Learner:HasTalent(tab, index)
		return GetTalentInfo(tab, index, self.inspect, self.pet, self.group) ~= nil
	end

	-- name, icon and points of every tree
	function Learner:GetTrees()
		local trees = {}
		for tab = 1, GetNumTalentTabs(self.inspect, self.pet) do
			local name, icon, points = GetTalentTabInfo(tab, self.inspect, self.pet, self.group)
			trees[tab] = {name = name, icon = icon, points = points}
		end
		return trees
	end

	function Learner:GetPointsLeft()
		return GetUnspentTalentPoints(self.inspect, self.pet, self.group)
	end

	-- the points that are spent and those that are left
	function Learner:GetMaxPoints()
		local points = self:GetPointsLeft()
		for _, tree in ipairs(self:GetTrees()) do
			points = points + tree.points
		end
		return points
	end

	function Learner:Learn(tab, index)
		LearnTalent(tab, index, self.pet)
	end

	function Learner:GetPreviewRank(tab, index)
		return select(9, GetTalentInfo(tab, index, self.inspect, self.pet, self.group)) or 0
	end

	-- Puts the points into the preview of the client. That takes several rounds,
	-- because a talent opens only when the points above it are there. Whether all
	-- ranks were reached.
	local function fill_preview(self, wanted)
		while true do
			local missing, progress = false, false
			for tab, tree in ipairs(wanted) do
				for index, rank in ipairs(tree) do
					local before = self:GetPreviewRank(tab, index)
					if before < rank then
						AddPreviewTalentPoints(tab, index, rank - before, self.pet, self.group)
						local reached = self:GetPreviewRank(tab, index)
						missing = missing or reached < rank
						progress = progress or reached > before
					end
				end
			end
			if not missing then
				return true
			elseif not progress then
				return false
			end
		end
	end

	-- Learns everything up to these ranks at once. Whether the points were sent to
	-- the server; its answer comes later.
	function Learner:LearnAll(ranks)
		local setting = GetCVar "previewTalents"
		SetCVar("previewTalents", "1")
		ResetGroupPreviewTalentPoints(self.pet, self.group)
		local complete = fill_preview(self, ranks)
		if complete then
			LearnPreviewTalents(self.pet)
		else
			ResetGroupPreviewTalentPoints(self.pet, self.group)
		end
		SetCVar("previewTalents", setting)
		return complete
	end
end
