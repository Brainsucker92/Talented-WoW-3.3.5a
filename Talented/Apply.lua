local Talented = _G.Talented
local L = LibStub("AceLocale-3.0"):GetLocale("Talented")

-------------------------------------------------------------------------------
-- Apply.lua
--
-- Learns all talents of a template at once. A template that can't be applied is
-- refused with the reason, and nothing happens. Otherwise the player is asked, if the
-- option says so, and a run begins: the points go to the server, the window is
-- locked, and the run ends with the answer or when the window is closed. Every end passes through the same function, so none of them
-- leaves anything locked.
--

do
	local ipairs = ipairs
	local FAILED = L["Error while applying talents! some of the request talents were not set!"]

	-- ranks: a copy of the template at the start, learner: who gets the points
	local run

	-- the points that are missing to have all the ranks
	local function count_missing(ranks, learner)
		local learned, missing = {class = ranks.class}, 0
		learner:ReadRanks(learned)
		for tab, tree in ipairs(learned) do
			for index, rank in ipairs(tree) do
				missing = missing + math.max(0, ranks[tab][index] - rank)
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
		Talented.MainWindow:Unlock()
		Talented:Print(message)
	end

	-- whether the ranks can be learned now; if not, the player hears why
	local function check(ranks, learner)
		local refusal = get_refusal(ranks, learner)
		if refusal then
			finish(refusal)
		end
		return not refusal
	end

	local function begin(ranks, learner)
		run = {ranks = ranks, learner = learner}
		Talented.MainWindow:Lock()
		if not learner:LearnAll(ranks) then
			finish(FAILED)
		end
	end

	StaticPopupDialogs.TALENTED_CONFIRM_APPLY = {
		text = "%s",
		button1 = YES,
		button2 = NO,
		OnAccept = function(self)
			-- the spec, the pet or the points may have changed since the question was asked
			if not run and self.learner:IsActive() and check(self.ranks, self.learner) then
				begin(self.ranks, self.learner)
			end
		end,
		timeout = 0,
		exclusive = 1,
		whileDead = 1,
		interruptCinematic = 1,
		hideOnEscape = 1
	}

	local function ask(template, ranks, learner)
		local owner = learner.pet and learner.name or Talented.Learned:Spec(learner.group).name
		local question = L['Do you want to apply the template "%s" (%s)? This spends %d talent |4point:points;.']
			:format(template.name, owner, count_missing(ranks, learner))
		if template.kind == "standard" then
			question = question .. "\n\n" .. L["Preliminary: do not rely on it blindly!"]
		end
		local dialog = StaticPopup_Show("TALENTED_CONFIRM_APPLY", question)
		if dialog then
			dialog.ranks, dialog.learner = ranks, learner
		end
	end

	-- what is learned is the template as it is now, even if it is edited before the answer
	function Talented:ApplyTemplate(template)
		if run then return end
		local learner = self.Learner.For(template)
		if not check(template, learner) then return end
		local ranks = self.Template.Copy(template)
		if self.db.profile.confirmlearn then
			ask(template, ranks, learner)
		else
			begin(ranks, learner)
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
