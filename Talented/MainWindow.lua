local Talented = _G.Talented
local L = LibStub("AceLocale-3.0"):GetLocale("Talented")

-------------------------------------------------------------------------------
-- MainWindow.lua
--
-- The main window: the talents of a template with everything around them, that is
-- the buttons, the name, the points, the check box and the tabs. It shows one
-- template in one mode ("edit" or "view"), can be locked, and is built when it is
-- needed for the first time. Its parts are nobody else's business. What they show
-- is decided in Display.lua, the talents themselves are painted in View.lua.
--

do
	local CreateFrame, PlaySound = CreateFrame, PlaySound
	local GREEN_FONT_COLOR = GREEN_FONT_COLOR
	local ipairs, max = ipairs, math.max
	local Menus, Window = Talented.Menus, Talented.Window

	local MainWindow = {}
	Talented.MainWindow = MainWindow

	local ROW = 24 -- the height of a line of controls

	local view -- nothing before the window was built
	local locked = false
	local glyphs_shown = false
	local lockable = {} -- the buttons that can't be used while the window is locked

	-- nothing can be changed in a locked window
	local function set_mode(mode)
		if view then
			view:SetMode(locked and "view" or mode)
		end
	end

	-- Buttons ------------------------------------------------------------------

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

		lockable[#lockable + 1] = button
		return button
	end

	-- Controls -----------------------------------------------------------------

	local function build_controls(parent)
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
		e:SetScript("OnEditFocusLost", function(self) self:SetText(view.template.name) end)
		e:SetScript("OnEnterPressed", function(self)
			if Talented:UpdateTemplateName(view.template, self:GetText()) then
				Talented:UpdateViews()
				self:ClearFocus()
			end -- otherwise the name stays there to be changed; Escape brings the old one back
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
		cb:SetScript("OnClick", function() set_mode(view.mode == "edit" and "view" or "edit") end)
		Window.AddTooltip(cb)
		cb:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 14, 8)

		-- a warning at the bottom, where a template that can't be changed has nothing else
		do
			local f = CreateFrame("Frame", nil, parent)
			f:SetHeight(20)
			f:SetPoint("BOTTOMLEFT", 14, 5)
			f:SetPoint("BOTTOMRIGHT", -14, 5)
			f:SetFrameLevel(parent:GetFrameLevel() + 2)
			f:EnableMouse(true)
			Window.AddTooltip(f)
			local text = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
			text:SetTextColor(1, 0.67, 0.35) -- the ground shines through the window
			text:SetHeight(13)
			text:SetPoint("LEFT")
			text:SetPoint("RIGHT")
			f.text = text
			parent.note = f
		end

		-- in the corner where only learned talents have a text
		b = CreateFrame("Button", nil, parent)
		b:SetSize(26, 26)
		b:SetPoint("BOTTOMRIGHT", -10, 3)
		b:SetNormalTexture("Interface\\Buttons\\UI-RotationLeft-Button-Up")
		b:SetPushedTexture("Interface\\Buttons\\UI-RotationLeft-Button-Down")
		b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Round", "ADD")
		b:SetScript("OnClick", function() view:Undo() end)
		b:SetFrameLevel(parent:GetFrameLevel() + 2)
		Window.AddTooltip(b, L["Take back the last change"])
		parent.bundo = b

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

		-- a line of its own right above the talents
		do
			local f = CreateFrame("Frame", nil, parent)
			f:SetHeight(ROW)
			local close = CreateFrame("Button", nil, f)
			close:SetSize(24, 24)
			close:SetPoint("RIGHT")
			close:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
			close:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
			close:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")
			close:SetScript("OnClick", function() MainWindow:Compare() end)
			Window.AddTooltip(close, L["Stop comparing"])
			f.close = close
			local text = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
			text:SetJustifyH("LEFT")
			text:SetHeight(13) -- a long name is cut off
			text:SetPoint("LEFT", 10, 0)
			text:SetPoint("RIGHT", close, "LEFT")
			f.text = text
			parent.compared = f
		end

		parent.tabs = Talented.SpecTabs.New(parent)
		lockable[#lockable + 1] = parent.close
	end

	-- For the view: what it does not know about the window around its talents.
	local Controls = {}

	-- Puts everything where it belongs with that many trees, and while templates are
	-- compared. Returns the space that is needed above and below the talents.
	function Controls.Arrange(self, trees, comparing)
		local bglyphs, editname, targetname, points = self.bglyphs, self.editname, self.targetname, self.points
		bglyphs:ClearAllPoints()
		editname:ClearAllPoints()
		targetname:ClearAllPoints()
		points:ClearAllPoints()
		if trees == 1 then
			bglyphs:SetPoint("TOPLEFT", self.bactions, "BOTTOMLEFT", 0, -5)
			editname:SetPoint("TOPLEFT", bglyphs, "BOTTOMLEFT", 0, -4)
			targetname:SetPoint("TOPLEFT", bglyphs, "BOTTOMLEFT", 0, -5)
			points:SetPoint("TOPRIGHT", self, "TOPRIGHT", -8, -56)
		elseif trees == 2 then
			bglyphs:SetPoint("LEFT", self.bmode, "RIGHT", 14, 0)
			editname:SetPoint("TOPLEFT", bglyphs, "BOTTOMLEFT", 0, -4)
			targetname:SetPoint("TOPLEFT", bglyphs, "BOTTOMLEFT", 0, -5)
			points:SetPoint("TOPRIGHT", self, "TOPRIGHT", -8, -31)
		elseif trees == 3 then
			bglyphs:SetPoint("LEFT", self.bmode, "RIGHT", 14, 0)
			editname:SetPoint("LEFT", bglyphs, "RIGHT", 14, 1)
			targetname:SetPoint("LEFT", bglyphs, "RIGHT", 14, 0)
			points:SetPoint("TOPRIGHT", self, "TOPRIGHT", -40, -6)
		end
		local above = (4 - trees) * ROW
		self.compared:ClearAllPoints()
		self.compared:SetPoint("TOPLEFT", 4, -above - 3)
		self.compared:SetPoint("TOPRIGHT", -4, -above - 3)
		return above + (comparing and ROW or 0), Talented.db.profile.add_bottom_offset and ROW or 0
	end

	-- see Talented:GetDisplay
	function Controls.Paint(self, template, display)
		local show = Window.SetShown
		local color = Talented.View.COLORS[display.points_color]
		self.points:SetText(display.points)
		self.points:SetTextColor(color.r, color.g, color.b)

		show(self.pointsleft, display.left)
		if display.left then
			self.pointsleft.text:SetFormattedText(L["You have %d talent |4point:points; left"], display.left)
		end

		local editname = self.editname
		show(editname, display.name)
		-- leaves a name alone that is just being typed
		if display.name and not (editname:HasFocus() and editname.template == template) then
			editname:SetText(display.name)
			editname.template = template
		end
		show(self.targetname, display.heading)
		self.targetname:SetText(display.heading or "")

		local checkbox = self.checkbox
		show(checkbox, display.checkbox)
		if display.checkbox then
			checkbox.label:SetText(display.checkbox.label)
			checkbox.tooltip = display.checkbox.tooltip
		end
		checkbox:SetChecked(display.editing)

		show(self.bundo, display.undo)

		show(self.note, display.note)
		if display.note then
			self.note.text:SetText(display.note.text)
			self.note.tooltip = display.note.tooltip
		end

		local compared = display.compared
		show(self.compared, compared)
		if compared then
			self.compared.text:SetFormattedText(L["%d |4difference:differences; from %s"], compared.differences, compared.name)
		end

		show(self.bactivate, display.activate)
		self.bactivate.talentGroup = display.activate

		self.tabs:Update()
	end

	-- Window -------------------------------------------------------------------

	local function mark_glyphs()
		if glyphs_shown then
			view.frame.bglyphs:SetButtonState("PUSHED", 1)
		else
			view.frame.bglyphs:SetButtonState("NORMAL")
		end
	end

	local function build()
		view = Talented.View.New("TalentedFrame", Controls)
		local frame = view.frame
		build_controls(frame)
		mark_glyphs()
		frame:SetScript("OnShow", function()
			SetButtonPulse(TalentMicroButton, 0, 1)
			PlaySound "TalentScreenOpen"
			Talented:UpdateMicroButtons()
		end)
		frame:SetScript("OnHide", function()
			PlaySound "TalentScreenClose"
			Talented:AbortApply()
			Menus.Close()
			Talented:UpdateMicroButtons()
		end)
	end

	function MainWindow:IsShown()
		return view ~= nil and view.frame:IsShown()
	end

	-- the template it shows, nothing before it was opened
	function MainWindow:GetTemplate()
		return view and view.template
	end

	-- Shows the template, without one that of the active spec. The window stays open
	-- or closed as it is.
	function MainWindow:SetTemplate(template)
		if not view then
			build()
		end
		template = template or Talented.Learned:ActiveSpec()
		if template ~= view.template then
			view:SetTemplate(template)
			Talented.GlyphWindow:Follow(template)
		end
		self:ResetMode()
	end

	-- the template the shown one is compared with, if there is one
	function MainWindow:GetCompared()
		return view and view.compared
	end

	-- the same, but only if the shown one is this template
	function MainWindow:GetComparedWith(template)
		return view and view.template == template and view.compared or nil
	end

	-- with a template of the same class, or with none any more
	function MainWindow:Compare(template)
		view:Compare(template)
		Talented.GlyphWindow:Update()
	end

	-- back to what the option "Always edit" says
	function MainWindow:ResetMode()
		set_mode(Talented.db.profile.always_edit and "edit" or "view")
	end

	-- Opens it with the newest talents, and with the template if there is one,
	-- otherwise as it was. Returns the frame; nothing happens as long as the client
	-- does not know the talents.
	function MainWindow:Open(template)
		Talented.Learned:ReadSpecs()
		if not Talented.Learned:ActiveSpec() then return end
		if template or not self:GetTemplate() then
			self:SetTemplate(template)
		end
		Talented:UpdateViews()
		if not view.frame:IsVisible() then
			ShowUIPanel(view.frame)
			Talented.GlyphWindow:Follow(view.template)
		end
		return view.frame
	end

	function MainWindow:Toggle()
		if view and view.frame:IsVisible() then
			HideUIPanel(view.frame)
		else
			self:Open()
		end
	end

	-- while the server has not answered
	function MainWindow:Lock()
		locked = true
		for _, button in ipairs(lockable) do
			button:Disable()
		end
		set_mode("view")
	end

	function MainWindow:Unlock()
		locked = false
		for _, button in ipairs(lockable) do
			button:Enable()
		end
		self:ResetMode()
	end

	-- whether the glyph window is open, which the button for it shows
	function MainWindow:MarkGlyphs(shown)
		glyphs_shown = shown
		if view then
			mark_glyphs()
		end
	end

	local second

	-- a template in a second window in front of this one, only to look at
	function MainWindow:OpenBeside(template)
		if not view then
			build()
		end
		if not second then
			second = Talented.View.New("TalentedAltFrame")
			second.frame:SetFrameLevel(view.frame:GetFrameLevel() + 5)
		end
		second:SetTemplate(template)
		second.frame:Show()
	end
end
