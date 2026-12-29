local Talented = _G.Talented
local L = LibStub("AceLocale-3.0"):GetLocale("Talented")

-------------------------------------------------------------------------------
-- Apply.lua
--
-- Learns all talents of a template at once. A template that can't be applied is
-- refused with the reason, and nothing happens. Otherwise a run begins: the points
-- go to the server, the window is locked, and the run ends with the answer or when
-- the window is closed. Every end passes through the same function, so none of them
-- leaves anything locked.
--

do
	local ipairs = ipairs
	local FAILED = L["Error while applying talents! some of the request talents were not set!"]

	-- ranks: a copy of the template at the start, learner: who gets the points,
	-- name: that of the template
	local run

	-- the points that are missing to have all the ranks
	local function count_missing(ranks, learner)
		local learned, missing = {class = ranks.class}, 0
		learner:ReadRanks(learned)
		for tab, tree in ipairs(ranks) do
			for index, rank in ipairs(tree) do
				missing = missing + math.max(0, rank - learned[tab][index])
			end
		end
		return missing
	end

	-- why the template can't be applied, or nothing
	local function get_refusal(template, learner)
		if not Talented:GetAllowed(template).apply then
			return Talented.Rules.IsPet(template.class)
				and L["Sorry, I can't apply this template because it doesn't match your pet's class!"]
				or L["Sorry, I can't apply this template because it doesn't match your class!"]
		elseif not Talented.Rules.IsValid(template) then
			return L["The given template is not a valid one!"]
		end
		local missing = count_missing(template, learner)
		if missing == 0 then
			return L["Nothing to do"]
		elseif missing > learner:GetPointsLeft() then
			return L["Sorry, I can't apply this template because you don't have enough talent points available (need %d)!"]:format(missing)
		end
	end

	local function finish(message)
		run = nil
		Talented:EnableUI(true)
		Talented:ResetMode()
		Talented:Print(message)
	end

	function Talented:IsApplying()
		return run ~= nil
	end

	function Talented:ApplyTemplate(template)
		if run then return end
		local learner = self.Learner.For(template)
		local refusal = get_refusal(template, learner)
		if refusal then
			finish(refusal)
			return
		end

		run = {ranks = self.Template.Copy(template), learner = learner, name = template.name}
		self:EnableUI(false)
		self:SetMode("view")
		if not learner:LearnAll(run.ranks) then
			finish(FAILED)
		end
	end

	-- The talents of the character, or those of the pet, have changed. For the run
	-- that waits for just that it is the answer.
	function Talented:AnswerApply(pet)
		if not run or run.learner.pet ~= pet then return end
		local answered = run
		if count_missing(answered.ranks, answered.learner) > 0 then
			finish(FAILED)
		else
			finish(L["Template applied successfully, %d talent points remaining."]:format(answered.learner:GetPointsLeft()))
		end
		self:OpenTemplate(pet and self.Learned:Pet() or self.Learned:ActiveSpec())
	end

	-- the window was closed
	function Talented:AbortApply()
		if run then
			finish(L["Error! Talented window has been closed during template application. Please reapply later."])
		end
	end
end
