local Talented = _G.Talented
local L = LibStub("AceLocale-3.0"):GetLocale("Talented")

-- globals
local CreateFrame = CreateFrame
local GREEN_FONT_COLOR = GREEN_FONT_COLOR
local max = math.max
local GameTooltip = GameTooltip

-------------------------------------------------------------------------------
-- ui\base.lua
--

do
	local PlaySound, Menus, Window = PlaySound, Talented.Menus, Talented.Window

	Talented.uielements = {}

	-- All this exists so that a UIPanelButtonTemplate2 like button correctly works
	-- with :SetButtonState(). This is because the state is only updated after
	-- :OnMouse{Up|Down}().

	local BUTTON_TEXTURES = {
		NORMAL = "Interface\\Buttons\\UI-Panel-Button-Up",
		PUSHED = "Interface\\Buttons\\UI-Panel-Button-Down",
		DISABLED = "Interface\\Buttons\\UI-Panel-Button-Disabled",
		PUSHED_DISABLED = "Interface\\Buttons\\UI-Panel-Button-Disabled-Down"
	}
	local DefaultButton_Enable = GameMenuButtonOptions.Enable
	local DefaultButton_Disable = GameMenuButtonOptions.Disable
	local DefaultButton_SetButtonState = GameMenuButtonOptions.SetButtonState
	local function Button_SetState(self, state)
		if not state then
			if self:IsEnabled() == 0 then
				state = "DISABLED"
			else
				state = self:GetButtonState()
			end
		end
		if state == "DISABLED" and self.locked_state == "PUSHED" then
			state = "PUSHED_DISABLED"
		end
		local texture = BUTTON_TEXTURES[state]
		self.left:SetTexture(texture)
		self.middle:SetTexture(texture)
		self.right:SetTexture(texture)
	end

	local function Button_SetButtonState(self, state, locked)
		self.locked_state = locked and state
		if self:IsEnabled() ~= 0 then
			DefaultButton_SetButtonState(self, state, locked)
		end
		Button_SetState(self)
	end

	local function Button_OnMouseDown(self)
		Button_SetState(self, self:IsEnabled() == 0 and "DISABLED" or "PUSHED")
	end

	local function Button_OnMouseUp(self)
		Button_SetState(self, self:IsEnabled() == 0 and "DISABLED" or "NORMAL")
	end

	local function Button_Enable(self)
		DefaultButton_Enable(self)
		if self.locked_state then
			Button_SetButtonState(self, self.locked_state, true)
		else
			Button_SetState(self)
		end
	end

	local function Button_Disable(self)
		DefaultButton_Disable(self)
		Button_SetState(self)
	end

	local function MakeButton(parent)
		local button = CreateFrame("Button", nil, parent)
		button:SetNormalFontObject(GameFontNormal)
		button:SetHighlightFontObject(GameFontHighlight)
		button:SetDisabledFontObject(GameFontDisable)
	
		local texture = button:CreateTexture()
		texture:SetTexCoord(0, 0.09375, 0, 0.6875)
		texture:SetPoint"LEFT"
		texture:SetSize(12, 22)
		button.left = texture
	
		texture = button:CreateTexture()
		texture:SetTexCoord(0.53125, 0.625, 0, 0.6875)
		texture:SetPoint"RIGHT"
		texture:SetSize(12, 22)
		button.right = texture
	
		texture = button:CreateTexture()
		texture:SetTexCoord(0.09375, 0.53125, 0, 0.6875)
		texture:SetPoint("LEFT", button.left, "RIGHT")
		texture:SetPoint("RIGHT", button.right, "LEFT")
		texture:SetHeight(22)
		button.middle = texture
	
		texture = button:CreateTexture()
		texture:SetTexture"Interface\\Buttons\\UI-Panel-Button-Highlight"
		texture:SetBlendMode"ADD"
		texture:SetTexCoord(0, 0.625, 0, 0.6875)
		texture:SetAllPoints(button)
		button:SetHighlightTexture(texture)
	
		button:SetScript("OnMouseDown", Button_OnMouseDown)
		button:SetScript("OnMouseUp", Button_OnMouseUp)
		button:SetScript("OnShow", Button_SetState)
		button.Enable = Button_Enable
		button.Disable = Button_Disable
		button.SetButtonState = Button_SetButtonState
	
		table.insert(Talented.uielements, button)
		return button
	end

	local function CreateBaseButtons(parent)
		local b = MakeButton(parent)
		b:SetText(L["Actions"])
		b:SetSize(max(110, b:GetTextWidth() + 22), 22)
		b:SetScript("OnClick", function(self) Menus.Open(Menus.Actions(), self) end)
		b:SetPoint("TOPLEFT", 14, -4)
		parent.bactions = b

		b = MakeButton(parent)
		b:SetText(L["Templates"])
		b:SetSize(max(110, b:GetTextWidth() + 22), 22)
		b:SetScript("OnClick", function(self) Menus.Open(Menus.Templates(), self) end)
		b:SetPoint("LEFT", parent.bactions, "RIGHT", 14, 0)
		parent.bmode = b

		b = MakeButton(parent)
		b:SetText(GLYPHS)
		b:SetSize(max(110, b:GetTextWidth() + 22), 22)
		b:SetScript("OnClick", function(self) Talented:ToggleGlyphFrame() end)
		b:SetPoint("LEFT", parent.bmode, "RIGHT", 14, 0)
		parent.bglyphs = b

		local e = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
		e:SetFontObject(ChatFontNormal)
		e:SetTextColor(GREEN_FONT_COLOR.r, GREEN_FONT_COLOR.g, GREEN_FONT_COLOR.b)
		e:SetSize(200, 13)
		e:SetAutoFocus(false)
		e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
		e:SetScript("OnEditFocusLost", function(self) self:SetText(Talented:GetShownTemplate().name) end)
		e:SetScript("OnEnterPressed", function(self)
			Talented:UpdateTemplateName(Talented:GetShownTemplate(), self:GetText())
			Talented:UpdateViews()
			self:ClearFocus()
		end)
		e:SetPoint("LEFT", parent.bglyphs, "RIGHT", 14, 1)
		Window.AddTooltip(e, L["You can edit the name of the template here. You must press the Enter key to save your changes."])
		parent.editname = e

		local targetname = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		targetname:SetJustifyH("LEFT")
		targetname:SetSize(200, 13)
		targetname:SetPoint("LEFT", parent.bglyphs, "RIGHT", 14, 0)
		parent.targetname = targetname

		do
			local f = CreateFrame("Frame", nil, parent)
			local text = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
			text:SetJustifyH("RIGHT")
			text:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -14, 8)
			f:SetPoint("BOTTOMRIGHT")
			f:SetFrameLevel(parent:GetFrameLevel() + 2)
			f.text = text
			parent.pointsleft = f
		end

		local cb = Window.NewCheckBox(parent)
		parent.checkbox = cb
		cb:SetScript("OnClick", function() Talented:SetMode(parent.view.mode == "edit" and "view" or "edit") end)
		Window.AddTooltip(cb)
		cb:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 14, 8)

		local points = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		points:SetJustifyH("RIGHT")
		points:SetSize(80, 14)
		points:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -40, -6)
		parent.points = points

		b = MakeButton(parent)
		b:SetText(TALENT_SPEC_ACTIVATE)
		b:SetSize(b:GetTextWidth() + 40, 22)
		b:SetScript("OnClick", function(self)
			if self.talentGroup then
				SetActiveTalentGroup(self.talentGroup)
			end
		end)
		b:SetPoint("BOTTOM", 0, 6)
		b:SetFrameLevel(parent:GetFrameLevel() + 2)
		parent.bactivate = b
	end

	local function BaseFrame_SetTabSize(self, tabs)
		tabs = tabs or 3
		local bglyphs, editname, targetname, points = self.bglyphs, self.editname, self.targetname, self.points
		bglyphs:ClearAllPoints()
		editname:ClearAllPoints()
		targetname:ClearAllPoints()
		points:ClearAllPoints()
		if tabs == 1 then
			bglyphs:SetPoint("TOPLEFT", self.bactions, "BOTTOMLEFT", 0, -5)
			editname:SetPoint("TOPLEFT", bglyphs, "BOTTOMLEFT", 0, -4)
			targetname:SetPoint("TOPLEFT", bglyphs, "BOTTOMLEFT", 0, -5)
			points:SetPoint("TOPRIGHT", self, "TOPRIGHT", -8, -56)
		elseif tabs == 2 then
			bglyphs:SetPoint("LEFT", self.bmode, "RIGHT", 14, 0)
			editname:SetPoint("TOPLEFT", bglyphs, "BOTTOMLEFT", 0, -4)
			targetname:SetPoint("TOPLEFT", bglyphs, "BOTTOMLEFT", 0, -5)
			points:SetPoint("TOPRIGHT", self, "TOPRIGHT", -8, -31)
		elseif tabs == 3 then
			bglyphs:SetPoint("LEFT", self.bmode, "RIGHT", 14, 0)
			editname:SetPoint("LEFT", bglyphs, "RIGHT", 14, 1)
			targetname:SetPoint("LEFT", bglyphs, "RIGHT", 14, 0)
			points:SetPoint("TOPRIGHT", self, "TOPRIGHT", -40, -6)
		end
	end

	-- a window for the talents of a template
	local function new_talent_window(self, name)
		local frame = Window.New(name)
		frame:SetSize(50, 50)
		frame:SetBackdrop({
			bgFile = "Interface\\TutorialFrame\\TutorialFrameBackground",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			tile = true,
			edgeSize = 16,
			tileSize = 32,
			insets = {left = 5, right = 5, top = 5, bottom = 5}
		})
		frame.view = self.View.New(frame)
		return frame
	end

	-- the main window, a new one the first time
	function Talented:CreateBaseFrame()
		if self.base then
			return self.base
		end
		local frame = new_talent_window(self, "TalentedFrame")
		self.base = frame
		table.insert(self.uielements, frame.close)
		CreateBaseButtons(frame)
		frame.SetTabSize = BaseFrame_SetTabSize

		frame:SetScript("OnShow", function()
			Talented:RegisterEvent("MODIFIER_STATE_CHANGED")
			SetButtonPulse(TalentMicroButton, 0, 1)
			PlaySound "TalentScreenOpen"
			Talented:UpdateMicroButtons()
		end)
		frame:SetScript("OnHide", function()
			PlaySound "TalentScreenClose"
			Talented:AbortApply()
			Menus.Close()
			Talented:UpdateMicroButtons()
			Talented:UnregisterEvent("MODIFIER_STATE_CHANGED")
		end)
		self:CreateTabs(frame)
		return frame
	end

	-- the second window, a new one the first time
	function Talented:MakeAlternateView()
		if not self.altView then
			self.altView = new_talent_window(self, "TalentedAltFrame")
			self.altView:SetFrameLevel(self:CreateBaseFrame():GetFrameLevel() + 5)
		end
		return self.altView
	end

	function Talented:EnableUI(enable)
		if enable then
			for _, element in ipairs(self.uielements) do
				element:Enable()
			end
		else
			for _, element in ipairs(self.uielements) do
				element:Disable()
			end
		end
	end
end

-------------------------------------------------------------------------------
-- ui\spectabs.lua
--

do
	local specs = {
		["spec1"] = {
			talentGroup = 1,
			tooltip = TALENT_SPEC_PRIMARY,
			trees = {}
		},
		["spec2"] = {
			talentGroup = 2,
			tooltip = TALENT_SPEC_SECONDARY,
			trees = {}
		},
		["petspec1"] = {
			pet = true,
			tooltip = TALENT_SPEC_PET_PRIMARY,
			trees = {}
		}
	}

	local function UpdateSpecInfo(info)
		local Learner = Talented.Learner
		local learner
		if info.pet then
			learner = Learner.OfPet()
		else
			learner = Learner.OfSpec(info.talentGroup)
		end
		local trees, points = learner and learner:GetTrees() or {}, {}
		if #trees == 0 then return end -- they may come later
		for tab, tree in ipairs(trees) do
			points[tab] = tree.points
		end
		info.trees, info.primary = trees, Talented.Rules.MainTree(points)
		return info
	end

	local function TabFrame_OnEnter(self)
		local info = specs[self.type]
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(info.tooltip)
		for index, tree in ipairs(info.trees) do
			local color = info.primary == index and GREEN_FONT_COLOR or HIGHLIGHT_FONT_COLOR
			GameTooltip:AddDoubleLine(tree.name, tree.points, HIGHLIGHT_FONT_COLOR.r, HIGHLIGHT_FONT_COLOR.g, HIGHLIGHT_FONT_COLOR.b, color.r, color.g, color.b, 1)
		end
		if self:MayActivate() then
			GameTooltip:AddLine(L["Right-click to activate this spec"], GREEN_FONT_COLOR.r, GREEN_FONT_COLOR.g, GREEN_FONT_COLOR.b, 1)
		end
		GameTooltip:Show()
	end

	local function TabFrame_OnLeave(self)
		GameTooltip:Hide()
	end

	local function GetTabTemplate(tab)
		local info = specs[tab.type]
		if info.pet then
			return Talented.Learned:Pet()
		end
		return Talented.Learned:Spec(info.talentGroup)
	end

	-- the tab of the template in the window is the lit one
	local function Tabs_UpdateCheck(self)
		local shown = Talented:GetShownTemplate()
		for _, tab in ipairs{self.spec1, self.spec2, self.petspec1} do
			tab:SetChecked(shown ~= nil and shown == GetTabTemplate(tab))
		end
	end

	local function TabFrame_MayActivate(self)
		local template = GetTabTemplate(self)
		return template and Talented:GetAllowed(template).activate
	end

	local function TabFrame_OnClick(self, button)
		local template = GetTabTemplate(self)
		if button == "RightButton" then
			if self:MayActivate() and not InCombatLockdown() then
				SetActiveTalentGroup(template.talentGroup)
			end
		elseif template then
			Talented:OpenTemplate(template)
		end
		Tabs_UpdateCheck(Talented.tabs) -- the click has changed the mark
	end

	local function TabFrame_Update(self)
		local info = UpdateSpecInfo(specs[self.type])
		if info then
			self.texture:SetTexture(info.trees[info.primary or 1].icon)
		end
	end

	local function MakeTab(parent, type)
		local tab = CreateFrame("CheckButton", nil, parent)
		tab:SetSize(32, 32)
		local t = tab:CreateTexture(nil, "BACKGROUND")
		t:SetTexture "Interface\\SpellBook\\SpellBook-SkillLineTab"
		t:SetSize(64, 64)
		t:SetPoint("TOPLEFT", -3, 11)

		t = tab:CreateTexture()
		t:SetTexture "Interface\\Buttons\\ButtonHilight-Square"
		t:SetBlendMode "ADD"
		t:SetAllPoints()
		tab:SetHighlightTexture(t)
		t = tab:CreateTexture()
		t:SetTexture "Interface\\Buttons\\CheckButtonHilight"
		t:SetBlendMode "ADD"
		t:SetAllPoints()
		tab:SetCheckedTexture(t)
		t = tab:CreateTexture()
		t:SetAllPoints()
		tab:SetNormalTexture(t)
		tab.texture = t

		tab.type = type
		tab.Update = TabFrame_Update
		tab.MayActivate = TabFrame_MayActivate

		tab:SetScript("OnEnter", TabFrame_OnEnter)
		tab:SetScript("OnLeave", TabFrame_OnLeave)

		tab:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		tab:SetScript("OnClick", TabFrame_OnClick)

		return tab
	end

	local function Tabs_Update(self)
		local anchor = self.spec1
		anchor:SetPoint "TOPLEFT"
		anchor:Update()

		if GetNumTalentGroups() > 1 then
			local spec2 = self.spec2
			spec2:Show()
			spec2:SetPoint("TOP", anchor, "BOTTOM", 0, -20)
			spec2:Update()
			anchor = spec2
		else
			self.spec2:Hide()
		end
		if UnitExists "pet" and Talented.Learned:Pet() then
			local petspec1 = self.petspec1
			petspec1:Show()
			petspec1:Update()
			petspec1:SetPoint("TOP", anchor, "BOTTOM", 0, -20)
		else
			self.petspec1:Hide()
		end
	end

	local function Tabs_OnEvent(self, event, ...)
		if event ~= "UNIT_PET" or (...) == "player" then
			Tabs_Update(self)
		end
	end

	function Talented:CreateTabs(parent)
		local f = CreateFrame("Frame", nil, parent)

		f.spec1 = MakeTab(f, "spec1")
		f.spec2 = MakeTab(f, "spec2")
		f.petspec1 = MakeTab(f, "petspec1")

		f:SetPoint("TOPLEFT", parent, "TOPRIGHT", -2, -40)
		f:SetSize(32, 150)

		f:SetScript("OnEvent", Tabs_OnEvent)

		f:RegisterEvent("UNIT_PET")
		f:RegisterEvent("PLAYER_LEVEL_UP")
		f:RegisterEvent("PLAYER_TALENT_UPDATE")
		f:RegisterEvent("PET_TALENT_UPDATE")
		f:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")

		f.Update = Tabs_Update
		f.UpdateCheck = Tabs_UpdateCheck
		self.tabs = f
		f:Update()
		f:UpdateCheck()
	end
end
