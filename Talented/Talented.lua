local Talented = LibStub("AceAddon-3.0"):NewAddon("Talented", "AceEvent-3.0", "AceHook-3.0", "AceConsole-3.0", "AceComm-3.0", "AceSerializer-3.0")
_G.Talented = Talented

local L = LibStub("AceLocale-3.0"):GetLocale("Talented")

-------------------------------------------------------------------------------
-- core.lua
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

	-- the template in the main window, nothing before that was opened
	function Talented:GetShownTemplate()
		return self.base and self.base.view.template
	end

	-- switches the main window to "edit" or "view"
	function Talented:SetMode(mode)
		if self.base then
			-- nothing changes until the server has answered
			self.base.view:SetMode(self:IsApplying() and "view" or mode)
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
		self.optionsFrame = LibStub("AceConfigDialog-3.0"):AddToBlizOptions("Talented", "Talented")
		self:RegisterChatCommand("talented", "OnChatCommand")

		self:RegisterComm("Talented")
		if self.InitializePet then
			self:InitializePet()
		end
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
		if template == self:GetShownTemplate() then
			self:SetTemplate()
		end
	end

	function Talented:UpdateTemplateName(template, newname)
		if newname == "" or newname == template.name or not self:GetAllowed(template).rename then return end
		if template.kind == "inspected" then
			-- keep what it is now, the next inspection changes it
			self:OpenTemplate(self.Saved:Add(self.Template.Copy(template), newname))
		else
			self.Saved:Rename(template, newname)
		end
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

	-- in the main window; that stays closed as long as the client does not know the talents
	function Talented:OpenTemplate(template)
		if not self.Learned:ActiveSpec() then return end
		if self.Rules.Repair(template) then
			self:Print(L["The template '%s' had inconsistencies and has been fixed. Please check it before applying."], template.name)
			self:UpdateViews(template)
		end
		local base = self:CreateBaseFrame()
		self:SetTemplate(template)
		if not base:IsVisible() then
			ShowUIPanel(base)
		end
	end

	-- without a template it is that of the active spec
	function Talented:SetTemplate(template)
		template = template or self.Learned:ActiveSpec()
		local view = self:CreateBaseFrame().view
		if template ~= view.template then
			view:SetTemplate(template)
			self.tabs:UpdateCheck()
		end
		self:ResetMode()
	end

	-- back to what the option "Always edit" says
	function Talented:ResetMode()
		self:SetMode(self.db.profile.always_edit and "edit" or "view")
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
		self:RegisterEvent("CHARACTER_POINTS_CHANGED")
		self:RegisterEvent("PLAYER_TALENT_UPDATE")
		TalentMicroButton:SetScript("OnClick", ToggleTalentFrame)
	end

	function Talented:OnDisable()
		self:UnhookInspectUI()
		UIParent:RegisterEvent"USE_GLYPH"
		UIParent:RegisterEvent"CONFIRM_TALENT_WIPE"
	end

	function Talented:PLAYER_TALENT_UPDATE()
		self.Learned:ReadSpecs()
		self:UpdateViews()
	end

	function Talented:CONFIRM_TALENT_WIPE(_, cost)
		local dialog = StaticPopup_Show("CONFIRM_TALENT_WIPE")
		if dialog then
			if cost then
				MoneyFrame_Update(dialog:GetName() .. "MoneyFrame", cost)
			end
			local frame = self:Update()
			if frame then
				self:SetTemplate()
				if not frame:IsVisible() then
					ShowUIPanel(frame)
				end
				dialog:SetFrameLevel(frame:GetFrameLevel() + 5)
			end
		end
	end

	function Talented:CHARACTER_POINTS_CHANGED()
		self.Learned:ReadSpecs()
		self:UpdateViews()
		self:AnswerApply(false)
	end

	function Talented:UpdateMicroButtons()
		local button = TalentMicroButton
		if self.base and self.base:IsShown() then
			button:SetButtonState("PUSHED", 1)
		else
			button:SetButtonState("NORMAL")
		end
	end

	function Talented:ToggleTalentFrame()
		local frame = self.base
		if frame and frame:IsVisible() then
			HideUIPanel(frame)
		else
			frame = self:Update()
			if frame then
				ShowUIPanel(frame)
			end
		end
	end

	-- The main window, with the newest talents. Nothing as long as the client does
	-- not know them.
	function Talented:Update()
		self.Learned:ReadSpecs()
		if not self.Learned:ActiveSpec() then return end
		local frame = self:CreateBaseFrame()
		if not self:GetShownTemplate() then
			self:SetTemplate()
		end
		self:UpdateViews()
		return frame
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
-- learn.lua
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
-- other.lua
--

do
	local function ShowDialog(sender, name, code)
		StaticPopupDialogs.TALENTED_CONFIRM_SHARE_TEMPLATE = {
			button1 = YES,
			button2 = NO,
			text = L['Do you want to add the template "%s" that %s sent you ?'],
			OnAccept = function(self)
				local template = Talented.Template.FromText(self.code)
				if template then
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
		ShowDialog = function(sender, name, code)
			local dlg = StaticPopup_Show("TALENTED_CONFIRM_SHARE_TEMPLATE", name, sender)
			dlg.name = name
			dlg.code = code
		end
		return ShowDialog(sender, name, code)
	end

	function Talented:OnCommReceived(prefix, message, distribution, sender)
		local status, name, code = self:Deserialize(message)
		if not status or type(name) ~= "string" or type(code) ~= "string" then return end
		if name:trim() == "" then
			name = L["Imported"]
		end
		ShowDialog(sender, name, code)
	end

	function Talented:ExportTemplateToUser(template, name)
		name = name and name:trim()
		if not name or name == "" then return end
		local message = self:Serialize(template.name, self.Template.ToText(template))
		self:SendCommMessage("Talented", message, "WHISPER", name)
	end
end

-------------------------------------------------------------------------------
-- chat.lua
--

do
	local ipairs, format = ipairs, string.format

	function Talented:WriteToChat(text, ...)
		if text:find("%", 1, true) then text = text:format(...) end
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

	function Talented:ShowInDialog(text, ...)
		if text:find("%", 1, true) then text = text:format(...) end
		local edit = GetDialog().wideEditBox
		edit:SetText(text)
		edit:HighlightText()
	end
end

-------------------------------------------------------------------------------
-- tips.lua
--

do
	local type = type
	local ipairs = ipairs
	local GameTooltip = GameTooltip
	local IsAltKeyDown = IsAltKeyDown
	local GREEN_FONT_COLOR = GREEN_FONT_COLOR
	local NORMAL_FONT_COLOR = NORMAL_FONT_COLOR
	local HIGHLIGHT_FONT_COLOR = HIGHLIGHT_FONT_COLOR
	local RED_FONT_COLOR = RED_FONT_COLOR

	local function addline(line, color, split)
		GameTooltip:AddLine(line, color.r, color.g, color.b, split)
	end

	local function addtipline(tip)
		local color = HIGHLIGHT_FONT_COLOR
		tip = tip or ""
		if type(tip) == "string" then
			addline(tip, NORMAL_FONT_COLOR, true)
		else
			for _, i in ipairs(tip) do
				if (_ == #tip) then color = NORMAL_FONT_COLOR end
				if i.right then
					GameTooltip:AddDoubleLine(i.left, i.right, color.r, color.g, color.b, color.r, color.g, color.b)
				else
					addline(i.left, color, true)
				end
			end
		end
	end

	local scanner
	local function create_scanner()
		scanner = CreateFrame "GameTooltip"
		scanner.lefts, scanner.rights = {}, {}
		for i = 1, 5 do
			local left, right = scanner:CreateFontString(), scanner:CreateFontString()
			left:SetFontObject(GameFontNormal)
			right:SetFontObject(GameFontNormal)
			scanner:AddFontStrings(left, right)
			scanner.lefts[i], scanner.rights[i] = left, right
		end
	end

	-- What the game says about a spell: a text, or a list of lines with a left and a
	-- right side.
	local descriptions = {}
	local function get_description(spell)
		if descriptions[spell] then
			return descriptions[spell]
		end
		if not scanner then
			create_scanner()
		end
		scanner:SetOwner(_G.TalentedFrame)
		scanner:ClearLines()
		scanner:SetHyperlink("spell:" .. spell)
		local count, lefts, rights = scanner:NumLines(), scanner.lefts, scanner.rights
		if not count then
			return ""
		end
		local description
		if count == 2 and not rights[2]:GetText() then
			description = lefts[2]:GetText()
		else
			description = {}
			for i = 2, count do
				description[i - 1] = {left = lefts[i]:GetText(), right = rights[i]:GetText()}
			end
		end
		if _G.CowTip then
			scanner:Hide() -- CowTip forces the Tooltip to Show, for some reason
		end
		descriptions[spell] = description
		return description
	end

	local lastTooltipInfo = {}
	function Talented:SetTooltipInfo(frame, view, tab, index)
		lastTooltipInfo[1] = frame
		lastTooltipInfo[2] = view
		lastTooltipInfo[3] = tab
		lastTooltipInfo[4] = index
		if not GameTooltip:IsOwned(frame) then
			GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
		end

		local template, Trees = view.template, self.Trees
		local tree = Trees.Of(template.class)[tab]
		local info = tree[index]
		GameTooltip:ClearLines()

		local rank = template[tab][index]
		local ranks = #info.ranks
		local tier, req = self.Rules.Missing(template, tab, index)
		addline(Trees.GetName(info), HIGHLIGHT_FONT_COLOR)
		addline(TOOLTIP_TALENT_RANK:format(rank, ranks), HIGHLIGHT_FONT_COLOR)
		if req then
			addline(TOOLTIP_TALENT_PREREQ:format(#tree[req].ranks, Trees.GetName(tree[req])), RED_FONT_COLOR)
		end
		if tier then
			addline(TOOLTIP_TALENT_TIER_POINTS:format(tier, tree.name), RED_FONT_COLOR)
		end
		if IsAltKeyDown() then
			for i = 1, ranks do
				local tip = get_description(info.ranks[i])
				if type(tip) == "table" then
					tip = tip[#tip].left
				end
				addline(tip, i == rank and HIGHLIGHT_FONT_COLOR or NORMAL_FONT_COLOR, true)
			end
		else
			if rank > 0 then
				addtipline(get_description(info.ranks[rank]))
			end
			if rank < ranks then
				if rank > 0 then
					addline("|n" .. TOOLTIP_TALENT_NEXT_RANK, HIGHLIGHT_FONT_COLOR)
				end
				addtipline(get_description(info.ranks[rank + 1]))
			end
		end
		local left, right = self:GetClicks(template, view.mode, tab, index)
		if left == "learn" then
			addline(TOOLTIP_TALENT_LEARN, GREEN_FONT_COLOR)
		elseif left == "add" and right then
			GameTooltip:AddDoubleLine(
				TALENT_TOOLTIP_ADDPREVIEWPOINT,
				TALENT_TOOLTIP_REMOVEPREVIEWPOINT,
				GREEN_FONT_COLOR.r,
				GREEN_FONT_COLOR.g,
				GREEN_FONT_COLOR.b,
				GREEN_FONT_COLOR.r,
				GREEN_FONT_COLOR.g,
				GREEN_FONT_COLOR.b
			)
		elseif left == "add" or right then
			addline(left and TALENT_TOOLTIP_ADDPREVIEWPOINT or TALENT_TOOLTIP_REMOVEPREVIEWPOINT, GREEN_FONT_COLOR)
		end
		GameTooltip:Show()
	end

	function Talented:HideTooltipInfo()
		GameTooltip:Hide()
		wipe(lastTooltipInfo)
	end

	function Talented:UpdateTooltip()
		local frame, view, tab, index = unpack(lastTooltipInfo)
		if not frame then
			return
		elseif view:GetUIElement(tab, index) == frame then
			self:SetTooltipInfo(frame, view, tab, index)
		else -- this talent is no longer under the mouse
			self:HideTooltipInfo()
		end
	end

	function Talented:MODIFIER_STATE_CHANGED(_, mod)
		if mod:sub(-3) == "ALT" then
			self:UpdateTooltip()
		end
	end
end

-------------------------------------------------------------------------------
-- inspectui.lua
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
-- pet.lua
--

do
	function Talented:PET_TALENT_UPDATE()
		if not self.Learned:ReadPet() then return end
		local pet = self.Learner.OfPet()
		if self.Trees.ChooseTwins(pet) then
			for _, template in self.Saved:Each() do
				if template.class == pet.class then
					self.Template.Fit(template)
				end
			end
			self:LayoutViews(pet.class)
		end
		self:UpdateViews()
		if self.tabs then
			self.tabs:Update()
		end
		self:AnswerApply(true)
	end

	function Talented:UNIT_PET(_, unit)
		if unit == "player" then
			self:PET_TALENT_UPDATE()
			if not self.Learner.OfPet() then
				-- the pet is gone, nothing can be learned for it
				self:UpdateViews()
				self:AnswerApply(true)
			end
		end
	end

	function Talented:InitializePet()
		self:RegisterEvent"UNIT_PET"
		self:RegisterEvent"PET_TALENT_UPDATE"
		self:PET_TALENT_UPDATE()
	end
end
