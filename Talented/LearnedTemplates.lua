local Talented = _G.Talented
local L = LibStub("AceLocale-3.0"):GetLocale("Talented")

-------------------------------------------------------------------------------
-- LearnedTemplates.lua
--
-- The templates of those who have learned talents: the specs of the character, the
-- pet and the players that were inspected. The counterpart to the saved ones. They
-- are read again whenever the client reports a change, but a spec or a pet keeps
-- its template, so that a window that shows it always shows the newest talents.
--

do
	local pairs, ipairs = pairs, ipairs

	local Learned = {specs = {}, inspected = {}}
	Talented.Learned = Learned

	-- nothing happens as long as the client does not know the talents
	function Learned:ReadSpecs()
		if GetNumTalentTabs() == 0 then return end
		local class = select(2, UnitClass "player")
		Talented.Trees.Check(class)
		for group = 1, GetNumTalentGroups() do
			local template = self.specs[group] or {
				kind = "spec",
				talentGroup = group,
				name = group == 1 and TALENT_SPEC_PRIMARY or TALENT_SPEC_SECONDARY,
				class = class
			}
			local learner = Talented.Learner.OfSpec(group)
			learner:ReadRanks(template)
			learner:ReadGlyphs(template)
			self.specs[group] = template
		end
	end

	-- nothing if there is no such spec, or while the client does not know the talents
	function Learned:Spec(group)
		if not self.specs[1] then
			self:ReadSpecs()
		end
		return self.specs[group]
	end

	function Learned:ActiveSpec()
		return self:Spec(GetActiveTalentGroup())
	end

	-- Whether the talents of the pet are known; they may come later than the pet.
	function Learned:ReadPet()
		local learner = Talented.Learner.OfPet()
		if not learner or not (learner:HasTalent(1, 1) or learner:HasTalent(1, 2)) then return false end
		local template = self.pet or {kind = "pet", name = TALENT_SPEC_PET_PRIMARY}
		template.class = learner.class
		learner:ReadRanks(template)
		learner:ReadGlyphs(template)
		self.pet = template
		return true
	end

	-- That of the pet that was there last. Nothing if there was none yet.
	function Learned:Pet()
		return self.pet
	end

	-- The specs of the player whose talents were inspected just now. Returns the one
	-- that is active, if it makes sense.
	function Learned:ReadInspected(unit)
		local name, class = UnitName(unit), select(2, UnitClass(unit))
		if not name then return end
		local active
		for group = 1, GetNumTalentGroups(true) do
			local learner, id = Talented.Learner.OfInspected(group), name .. " - " .. group
			local ranks = {class = class}
			learner:ReadRanks(ranks)
			if Talented.Rules.IsValid(ranks) then
				local template = self.inspected[id]
				if not template or template.class ~= class then -- another player of that name
					template = {kind = "inspected", class = class}
					learner:ReadGlyphs(template)
					self.inspected[id] = template
				end
				template.name = L["Inspection of %s"]:format(name) .. (learner:IsActive() and "" or L[" (alt)"])
				for tab, tree in ipairs(ranks) do
					template[tab] = tree
				end
				active = learner:IsActive() and template or active
			else
				self.inspected[id] = nil
			end
		end
		return active
	end

	-- for id, template in Learned:EachInspected() do
	function Learned:EachInspected()
		return pairs(self.inspected)
	end
end
