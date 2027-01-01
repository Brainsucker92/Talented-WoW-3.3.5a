local Talented = LibStub("AceAddon-3.0"):NewAddon("Talented", "AceEvent-3.0", "AceHook-3.0", "AceConsole-3.0", "AceComm-3.0", "AceSerializer-3.0")
_G.Talented = Talented

local L = LibStub("AceLocale-3.0"):GetLocale("Talented")

-------------------------------------------------------------------------------
-- Talented.lua
--
-- The addon itself: login, commands on templates, and what comes in from the client
-- and from other players. Everything else has a file of its own.
--

do
	Talented.prev_Print = Talented.Print
	function Talented:Print(s, ...)
		if select("#", ...) > 0 and type(s) == "string" and s:find("%", nil, true) then
			self:prev_Print(s:format(...))
		else
			self:prev_Print(s, ...)
		end
	end

	function Talented:OnInitialize()
		self.db = LibStub("AceDB-3.0"):New("TalentedDB", self.defaults)
		for _, event in ipairs{"OnProfileChanged", "OnProfileCopied", "OnProfileReset"} do
			self.db.RegisterCallback(self, event, "ProfileChanged")
		end
		self:UpgradeProfile()
		self:LoadTemplates()

		local AceDBOptions = LibStub("AceDBOptions-3.0", true)
		if AceDBOptions then
			self.options.args.profiles = AceDBOptions:GetOptionsTable(self.db)
			self.options.args.profiles.order = 200
		end

		LibStub("AceConfig-3.0"):RegisterOptionsTable("Talented", self.options)
		LibStub("AceConfigDialog-3.0"):AddToBlizOptions("Talented", "Talented")
		self:RegisterChatCommand("talented", "OnChatCommand")

		self:RegisterComm("Talented")
		self.OnInitialize = nil
	end

	function Talented:OnChatCommand(input)
		if not input or input:trim() == "" then
			self:OpenOptionsFrame()
		else
			LibStub("AceConfigCmd-3.0").HandleCommand(self, "talented", "Talented", input)
		end
	end

	function Talented:DeleteTemplate(template)
		if not self:GetAllowed(template).delete then return end
		self.Saved:Remove(template)
		if template == self.MainWindow:GetTemplate() then
			self.MainWindow:SetTemplate()
		end
	end

	-- False if the name is taken, which the player is told; then another one is needed.
	function Talented:UpdateTemplateName(template, newname)
		if newname == "" or newname == template.name or not self:GetAllowed(template).rename then return true end
		if template.kind == "inspected" then
			-- keep what it is now, the next inspection changes it
			self:OpenTemplate(self.Saved:Add(self.Template.Copy(template), newname))
		elseif not self.Saved:Rename(template, newname) then
			self:Print(L['There is already a template named "%s" for this class. Please enter another name.'], newname)
			return false
		end
		return true
	end

	function Talented:CopyTemplate(src)
		return self.Saved:Add(self.Template.Copy(src), format(L["Copy of %s"], src.name))
	end

	function Talented:CreateEmptyTemplate(class)
		class = class or select(2, UnitClass "player")
		return self.Saved:Add(self.Template.New(class), L["Empty"])
	end

	-- the new saved template, or nothing if the link is no good
	function Talented:ImportTemplate(url)
		local template, reason = self.Links.Read(url)
		if template then
			return self.Saved:Add(template, L["Imported"])
		end
		self:Print(reason)
	end

	-- In the main window or in the second one. Both stay closed as long as the client
	-- does not know the talents.
	function Talented:OpenTemplate(template, second)
		if not self.Learned:ActiveSpec() then return end
		if self.Rules.Repair(template) then
			self:Print(L["The template '%s' had inconsistencies and has been fixed. Please check it before applying."], template.name)
			self:UpdateViews(template)
		end
		if second then
			self.MainWindow:OpenBeside(template)
		else
			self.MainWindow:Open(template)
		end
	end

	function Talented:ResetMode()
		self.MainWindow:ResetMode()
	end

	function Talented:OnEnable()
		self:RawHook("ToggleTalentFrame", true)
		self:RawHook("ToggleGlyphFrame", true)
		self:SecureHook("UpdateMicroButtons")
		self:CheckHookInspectUI()

		UIParent:UnregisterEvent("USE_GLYPH")
		UIParent:UnregisterEvent("CONFIRM_TALENT_WIPE")
		self:RegisterEvent("USE_GLYPH")
		self:RegisterEvent("CONFIRM_TALENT_WIPE")
		self:ListenToTalents()
		TalentMicroButton:SetScript("OnClick", ToggleTalentFrame)
	end

	function Talented:OnDisable()
		self:UnhookInspectUI()
		UIParent:RegisterEvent"USE_GLYPH"
		UIParent:RegisterEvent"CONFIRM_TALENT_WIPE"
	end

	function Talented:CONFIRM_TALENT_WIPE(_, cost)
		local dialog = StaticPopup_Show("CONFIRM_TALENT_WIPE")
		if dialog then
			if cost then
				MoneyFrame_Update(dialog:GetName() .. "MoneyFrame", cost)
			end
			local frame = self.MainWindow:Open(self.Learned:ActiveSpec())
			if frame then
				dialog:SetFrameLevel(frame:GetFrameLevel() + 5)
			end
		end
	end

	function Talented:UpdateMicroButtons()
		local button = TalentMicroButton
		if self.MainWindow:IsShown() then
			button:SetButtonState("PUSHED", 1)
		else
			button:SetButtonState("NORMAL")
		end
	end

	function Talented:ToggleTalentFrame()
		self.MainWindow:Toggle()
	end

	function Talented:LoadTemplates()
		local damaged = self.Saved:Load(self.db.global.templates)
		if next(damaged) then
			self:Print(L["The following templates are damaged. They stay saved, but Talented can't show them:"])
			self:Print(table.concat(damaged, ", "))
		end

		local char = self.db.char
		if char.target then -- from the time when there was one for all specs
			char.targets[1], char.target = char.target, nil
		end
		self.Targets:Load(self.db.sv.char, char)

		self.OnDatabaseShutdown = function(self)
			self.Saved:Save()
			self.Targets:Save()
			self.db = nil
		end
		self.db.RegisterCallback(self, "OnDatabaseShutdown")
		self.LoadTemplates = nil
	end
end

-------------------------------------------------------------------------------
-- The question before a point is spent
--

do
	local StaticPopupDialogs = StaticPopupDialogs

	local function ShowDialog(text, tab, index, learner)
		StaticPopupDialogs.TALENTED_CONFIRM_LEARN = {
			button1 = YES,
			button2 = NO,
			OnAccept = function(self)
				-- the spec or the pet may have changed since the question was asked
				if self.learner:IsActive() then
					self.learner:Learn(self.talent_tab, self.talent_index)
				end
			end,
			timeout = 0,
			exclusive = 1,
			whileDead = 1,
			interruptCinematic = 1
		}
		ShowDialog = function(text, tab, index, learner)
			StaticPopupDialogs.TALENTED_CONFIRM_LEARN.text = text
			local dlg = StaticPopup_Show "TALENTED_CONFIRM_LEARN"
			dlg.talent_tab = tab
			dlg.talent_index = index
			dlg.learner = learner
			return dlg
		end
		return ShowDialog(text, tab, index, learner)
	end

	-- at once or after a question; whether it can be learned is decided in Display.lua
	function Talented:LearnTalent(template, tab, index)
		local learner = self.Learner.For(template)
		if not self.db.profile.confirmlearn then
			learner:Learn(tab, index)
			return
		end

		local talent = self.Trees.Of(template.class)[tab][index]
		local ranks = #talent.ranks -- there is no further one, even if the player wants to try
		ShowDialog(L['Are you sure that you want to learn "%s (%d/%d)" ?']:format(self.Trees.GetName(talent), math.min(template[tab][index] + 1, ranks), ranks), tab, index, learner)
	end
end

-------------------------------------------------------------------------------
-- Templates that players send each other
--

do
	local function ShowDialog(sender, name, code, glyphs)
		StaticPopupDialogs.TALENTED_CONFIRM_SHARE_TEMPLATE = {
			button1 = YES,
			button2 = NO,
			text = L['Do you want to add the template "%s" that %s sent you ?'],
			OnAccept = function(self)
				local template = Talented.Template.FromText(self.code)
				if template then
					template.glyphs = Talented.Glyphs.Copy(template.class, self.glyphs)
					Talented:OpenTemplate(Talented.Saved:Add(template, self.name))
				else
					Talented:Print(L["The given template is not a valid one!"])
				end
			end,
			timeout = 0,
			exclusive = 1,
			whileDead = 1,
			interruptCinematic = 1
		}
		ShowDialog = function(sender, name, code, glyphs)
			local dlg = StaticPopup_Show("TALENTED_CONFIRM_SHARE_TEMPLATE", name, sender)
			dlg.name = name
			dlg.code = code
			dlg.glyphs = glyphs
		end
		return ShowDialog(sender, name, code, glyphs)
	end

	function Talented:OnCommReceived(prefix, message, distribution, sender)
		local status, name, code, glyphs = self:Deserialize(message)
		if not status or type(name) ~= "string" or type(code) ~= "string" then return end
		if name:trim() == "" then
			name = L["Imported"]
		end
		ShowDialog(sender, name, code, glyphs)
	end

	-- the glyphs come last, older versions of Talented only read what is before them
	function Talented:ExportTemplateToUser(template, name)
		name = name and name:trim()
		if not name or name == "" then return end
		local message = self:Serialize(template.name, self.Template.ToText(template), template.glyphs)
		self:SendCommMessage("Talented", message, "WHISPER", name)
	end
end

-------------------------------------------------------------------------------
-- Links in the chat or in a dialog
--

do
	function Talented:WriteToChat(text)
		local edit = ChatEdit_GetLastActiveWindow and ChatEdit_GetLastActiveWindow() or DEFAULT_CHAT_FRAME.editBox
		local type = edit:GetAttribute("chatType")
		local lang = edit.language
		if type == "WHISPER" then
			local target = edit:GetAttribute("tellTarget")
			SendChatMessage(text, type, lang, target)
		elseif type == "CHANNEL" then
			local channel = edit:GetAttribute("channelTarget")
			SendChatMessage(text, type, lang, channel)
		else
			SendChatMessage(text, type, lang)
		end
	end

	local function GetDialog()
		StaticPopupDialogs.TALENTED_SHOW_DIALOG = {
			text = L["URL:"],
			button1 = OKAY,
			hasEditBox = 1,
			hasWideEditBox = 1,
			timeout = 0,
			whileDead = 1,
			hideOnEscape = 1,
			OnShow = function (self)
				self.button1:SetPoint("TOP", self.editBox, "BOTTOM", 0, -8)
			end,
		}
		GetDialog = function () return StaticPopup_Show"TALENTED_SHOW_DIALOG" end
		return GetDialog()
	end

	function Talented:ShowInDialog(text)
		local edit = GetDialog().wideEditBox
		edit:SetText(text)
		edit:HighlightText()
	end
end

-------------------------------------------------------------------------------
-- Inspecting other players
--

do
	local prev_script
	local new_script = function()
		local template = Talented:INSPECT_TALENT_READY()
		if template then
			Talented:OpenTemplate(template)
		end
	end

	function Talented:HookInspectUI()
		if not prev_script then
			prev_script = InspectFrameTab3:GetScript("OnClick")
			InspectFrameTab3:SetScript("OnClick", new_script)
		end
	end

	function Talented:UnhookInspectUI()
		if prev_script then
			InspectFrameTab3:SetScript("OnClick", prev_script)
			prev_script = nil
		end
	end

	function Talented:CheckHookInspectUI()
		self:RegisterEvent("INSPECT_TALENT_READY")
		if self.db.profile.hook_inspect_ui then
			if IsAddOnLoaded("Blizzard_InspectUI") then
				self:HookInspectUI()
			else
				self:RegisterEvent("ADDON_LOADED")
			end
		else
			if IsAddOnLoaded("Blizzard_InspectUI") then
				self:UnhookInspectUI()
			else
				self:UnregisterEvent("ADDON_LOADED")
			end
		end
	end

	function Talented:ADDON_LOADED(_, addon)
		if addon == "Blizzard_InspectUI" then
			self:UnregisterEvent("ADDON_LOADED")
			self.ADDON_LOADED = nil
			self:HookInspectUI()
		end
	end

	-- returns the template of the active spec, if there is a good one
	function Talented:INSPECT_TALENT_READY()
		local unit = InspectFrame and InspectFrame.unit
		if not unit then return end
		local template = self.Learned:ReadInspected(unit)
		self:UpdateViews()
		return template
	end
end

-------------------------------------------------------------------------------
-- What the client reports about talents. Everything about talents hears of it from
-- here and always in the same order: the talents are read, the windows are painted
-- with everything in them, and then the run that waits for the server is told.
-- (The glyph window listens for itself too, to what happens in its slots.)
--

do
	local function specs_changed(self)
		self.Learned:ReadSpecs()
		self:UpdateViews()
	end

	Talented.PLAYER_TALENT_UPDATE = specs_changed
	Talented.ACTIVE_TALENT_GROUP_CHANGED = specs_changed
	Talented.PLAYER_LEVEL_UP = specs_changed
	Talented.GLYPH_ADDED = specs_changed
	Talented.GLYPH_REMOVED = specs_changed
	Talented.GLYPH_UPDATED = specs_changed

	-- the last one after talents were learned, only now are the points right as well
	function Talented:CHARACTER_POINTS_CHANGED()
		specs_changed(self)
		self:AnswerApply(false)
	end

	function Talented:PET_TALENT_UPDATE()
		local known = self.Learned:ReadPet()
		local pet = self.Learner.OfPet()
		if known and self.Trees.ChooseTwins(pet) then
			for _, template in self.Saved:Each(pet.class) do
				self.Template.Fit(template)
			end
			self:LayoutViews(pet.class)
		end
		self:UpdateViews()
		-- a pet can be there before its talents are; without one nothing more can be learned
		if known or not pet then
			self:AnswerApply(true)
		end
	end

	function Talented:UNIT_PET(_, unit)
		if unit == "player" then
			self:PET_TALENT_UPDATE()
		end
	end

	-- from now on, and at first what is known already
	function Talented:ListenToTalents()
		for _, event in ipairs{"PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_LEVEL_UP",
			"GLYPH_ADDED", "GLYPH_REMOVED", "GLYPH_UPDATED",
			"CHARACTER_POINTS_CHANGED", "PET_TALENT_UPDATE", "UNIT_PET"} do
			self:RegisterEvent(event)
		end
		self:PET_TALENT_UPDATE()
	end
end
