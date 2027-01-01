local _G = _G
local Talented = _G.Talented
local L = LibStub("AceLocale-3.0"):GetLocale("Talented")

-------------------------------------------------------------------------------
-- GlyphWindow.lua
--
-- The window with the glyphs: those that are really in the slots of a spec, or those
-- of another template, which the player can choose here. As long as the main window is
-- open it goes with the template there. frame.template is the template that is shown,
-- nothing for a spec; that is known by its number frame.group and asked of the client
-- itself, so that everything works before the talents are known. What is missing to
-- have the glyphs of the target is decided in Display.lua.
--

local build_frame
local Talented_MakeGlyph

-- a text on the busy background; the client has no font for that
local function make_text(parent, font)
	local text = parent:CreateFontString(nil, "OVERLAY", font)
	local path, size = text:GetFont()
	text:SetFont(path, size, "OUTLINE")
	return text
end

local GlyphWindow = {}
Talented.GlyphWindow = GlyphWindow

-- whether the slot can be used, its type, the spell of its glyph and the texture of it
local function get_slot(frame, id)
	local template, Glyphs = frame.template, Talented.Glyphs
	if template then
		local spell = template.glyphs[id]
		return true, Glyphs.SLOTS[id], spell, spell and Glyphs.GetRune(template.class, spell)
	end
	return GetGlyphSocketInfo(id, frame.group)
end

-- Whether glyphs from the bags can be put in here: they always go to the active spec.
local function is_active(frame)
	return not frame.template and frame.group == GetActiveTalentGroup()
end

do
	local SLOT_COORD_BASE = {0, 0.130859375, 0.392578125, 0.5234375, 0.26171875, 0.654296875}
	local MISSING_COLOR = {r = 1, g = 0.35, b = 0.3} -- on this background the usual red is hard to read

	local function Glyph_StartAnimation(self)
		local sparkle = self.sparkle
		local enabled, _, spell = get_slot(self:GetParent(), self.id)
		if enabled and spell then
			sparkle:Show()
			sparkle.anim:Play()
		else
			sparkle:Hide()
			sparkle.anim:Stop()
		end
	end

	local function Glyph_StopAnimation(self)
		local sparkle = self.sparkle
		sparkle:Hide()
		sparkle.anim:Stop()
	end

	local function Glyph_OnEnter(self)
		local id, frame = self.id, self:GetParent()
		if get_slot(frame, id) then
			self.highlight:Show()
		end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if not frame.template then
			GameTooltip:SetGlyph(id, frame.group)
		end
		Talented.Tooltip:AddGlyph(frame.template, id, frame.display)
		GameTooltip:Show()
		self.hasCursor = true
	end

	local function Glyph_OnLeave(self)
		self.highlight:Hide()
		if GameTooltip:IsOwned(self) then
			GameTooltip:Hide()
		end
		self.hasCursor = nil
	end

	local function Glyph_Update(self)
		local id, frame = self.id, self:GetParent()
		local enabled, type, spell, icon = get_slot(frame, id)

		self.highlight:Hide()
		if not enabled then
			self.setting:SetTexture"Interface\\Spellbook\\UI-GlyphFrame-Locked"
			self.setting:SetTexCoord(.1, .9, .1, .9)
			self.background:Hide()
			self.glyph:Hide()
			self.ring:Hide()
			self.shine:Hide()
		else
			self.setting:SetTexture"Interface\\Spellbook\\UI-GlyphFrame"
			self.shine:Show()
			self.background:Show()
			self.ring:Show()

			if type == 2 then -- minor
				self.setting:SetSize(86, 86)
				self.setting:SetTexCoord(0.765625, 0.927734375, 0.15625, 0.31640625)

				self.highlight:SetSize(86, 86)
				self.highlight:SetTexCoord(0.765625, 0.927734375, 0.15625, 0.31640625)

				self.background:SetSize(64, 64)

				self.glyph:SetVertexColor(0, 0.25, 1)

				self.ring:SetSize(62, 62)
				self.ring:SetPoint("CENTER", self, 0, 1)
				self.ring:SetTexCoord(0.787109375, 0.908203125, 0.033203125, 0.154296875)

				self.shine:SetTexCoord(0.9609375, 1, 0.921875, 0.9609375)
			else
				self.setting:SetSize(108, 108)
				self.setting:SetTexCoord(0.740234375, 0.953125, 0.484375, 0.697265625)

				self.highlight:SetSize(108, 108)
				self.highlight:SetTexCoord(0.740234375, 0.953125, 0.484375, 0.697265625)

				self.background:SetSize(70, 70)

				self.glyph:SetVertexColor(1, 0.25, 0)

				self.ring:SetSize(82, 82)
				self.ring:SetPoint("CENTER", self, 0, -1)
				self.ring:SetTexCoord(0.767578125, 0.92578125, 0.32421875, 0.482421875)

				self.shine:SetTexCoord(0.9609375, 1, 0.9609375, 1)
			end
			if not spell then
				self.glyph:Hide()
				self.background:SetTexCoord(0.78125, 0.91015625, 0.69921875, 0.828125)
				if not (is_active(frame) and GlyphMatchesSocket(id)) then
					self.background:SetAlpha(1)
				end
			else
				self.glyph:Show()
				self.glyph:SetTexture(icon or "Interface\\Spellbook\\UI-Glyph-Rune1")
				local left = SLOT_COORD_BASE[id]
				self.background:SetTexCoord(left, left + 0.12890625, 0.87109375, 1)
				self.background:SetAlpha(1)
			end
		end

		-- the name, or that of the glyph that should be here
		local missing = enabled and frame.display and frame.display.missing[id]
		local shown = missing or enabled and spell
		local color = missing and MISSING_COLOR or HIGHLIGHT_FONT_COLOR
		self.name:SetText(shown and Talented.Glyphs.GetName(shown) or "")
		self.name:SetTextColor(color.r, color.g, color.b)

		self.elapsed = 0
		self.tintElapsed = 0
		self:StartAnimation()

		if GameTooltip:IsOwned(self) then
			Glyph_OnEnter(self)
		end
	end

	local function Glyph_OnClick(self, button)
		local id, frame = self.id, self:GetParent()
		local template = frame.template

		if IsModifiedClick("CHATLINK") and ChatEdit_GetActiveWindow() then
			local link
			if not template then
				link = GetGlyphLink(id, frame.group)
			elseif template.glyphs[id] then
				link = GetSpellLink(template.glyphs[id])
			end
			if link then ChatEdit_InsertLink(link) end
		elseif template then
			if frame.display.edit then
				Talented.Menus.Open(Talented.Menus.Glyphs(template, id), self)
			end
		else
			if not is_active(frame) then return end
			if button == "RightButton" then
				if IsShiftKeyDown() then
					local _, _, spell = GetGlyphSocketInfo(id)
					if spell then
						StaticPopup_Show("CONFIRM_REMOVE_GLYPH", GetSpellInfo(spell)).data = id
					end
				end
			elseif self.glyph:IsShown() and GlyphMatchesSocket(id) then
				StaticPopup_Show("CONFIRM_GLYPH_PLACEMENT").data = id
			else
				PlaceGlyphInSocket(id)
			end
		end
	end

	-- how bright an empty slot is that takes the glyph on the cursor: it fades out and
	-- in again, over and over
	local PULSE_DURATION = 1.4
	local function get_pulse(time)
		if time <= 0.6 then
			return 1 - time
		elseif time < 0.8 then
			return 0.4
		end
		return math.min(1, time - 0.4)
	end

	local function Glyph_OnUpdate(self, elapsed)
		local id, frame = self.id, self:GetParent()
		local enabled, _, spell = get_slot(frame, id)

		spell = enabled and spell
		local matches = enabled and is_active(frame) and GlyphMatchesSocket(id)

		local alpha = 0.6
		if spell or (self.elapsed or 0) > 0 then
			local time = (self.elapsed or 0) + elapsed
			if time >= 6 then
				time = 0
			elseif time <= 2 then
				alpha = 0.6 + 0.2 * time
			elseif time < 4 then
				alpha = 1
			else
				alpha = 1.8 - 0.2 * time
			end
			self.elapsed = time
		end
		self.setting:SetAlpha(alpha)

		if not spell and matches then
			local time = self.tintElapsed + elapsed
			if time >= PULSE_DURATION then
				time = 0
			end
			self.tintElapsed = time

			local left = SLOT_COORD_BASE[id]
			self.background:SetTexCoord(left, left + 0.12890625, 0.87109375, 1)
			self.background:SetAlpha(get_pulse(time))
			self.highlight:Show()
			self.highlight:SetAlpha(self.hasCursor and 0.4 or 0.4 * get_pulse(time))
		elseif not spell then
			self.tintElapsed = 0
			self.background:SetTexCoord(0.78125, 0.91015625, 0.69921875, 0.828125)
			self.background:SetAlpha(1)
			self.highlight:SetAlpha(0.4)
			if not self.hasCursor then
				self.highlight:Hide()
			end
		end

		if self.hasCursor and SpellIsTargeting() then
			SetCursor(matches and "CAST_CURSOR" or "CAST_ERROR_CURSOR")
		end
	end

	function Talented_MakeGlyph(parent, id)
		local glyph = CreateFrame("Button", nil, parent)
		glyph.id = id
	
		-- GlyphTemplate
		glyph:SetSize(72, 72)
	
		local setting = glyph:CreateTexture(nil, "BACKGROUND")
		setting:SetTexture"Interface\\Spellbook\\UI-GlyphFrame"
		setting:SetPoint"CENTER"
		glyph.setting = setting
	
		local highlight = glyph:CreateTexture(nil, "BORDER")
		highlight:SetTexture"Interface\\Spellbook\\UI-GlyphFrame"
		highlight:SetPoint"CENTER"
		highlight:SetVertexColor(1, 1, 1, .25)
		glyph.highlight = highlight
	
		local background = glyph:CreateTexture(nil, "BORDER")
		background:SetTexture"Interface\\Spellbook\\UI-GlyphFrame"
		background:SetPoint"CENTER"
		glyph.background = background
	
		local texture = glyph:CreateTexture(nil, "ARTWORK")
		texture:SetSize(53, 53)
		texture:SetPoint"CENTER"
		glyph.glyph = texture
	
		local ring = glyph:CreateTexture(nil, "OVERLAY")
		ring:SetTexture"Interface\\Spellbook\\UI-GlyphFrame"
		glyph.ring = ring
	
		local shine = glyph:CreateTexture(nil, "OVERLAY")
		shine:SetTexture"Interface\\Spellbook\\UI-GlyphFrame"
		shine:SetSize(16, 16)
		shine:SetPoint("CENTER", -9, 12)
		glyph.shine = shine

		-- Below the slot, only for the lowest one it is above, where there is more room.
		local name = make_text(glyph, "GameFontHighlightSmall")
		name:SetWidth(104)
		if id == 2 then
			name:SetPoint("BOTTOM", glyph, "CENTER", 0, 32)
		else
			name:SetPoint("TOP", glyph, "CENTER", 0, Talented.Glyphs.SLOTS[id] == Talented.Glyphs.MINOR and -32 or -42)
		end
		glyph.name = name

		glyph.Update = Glyph_Update
		glyph.StartAnimation = Glyph_StartAnimation
		glyph.StopAnimation = Glyph_StopAnimation
		glyph:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		glyph:SetScript("OnClick", Glyph_OnClick)
		glyph:SetScript("OnEnter", Glyph_OnEnter)
		glyph:SetScript("OnLeave", Glyph_OnLeave)
		glyph:SetScript("OnUpdate", Glyph_OnUpdate)
	
		return glyph
	end
end

-------------------------------------------------------------------------------

do
	local GLYPH_POSITIONS = {
		{"CENTER", -15, 140, -13, 17, 0, 83},
		{"CENTER", -14, -113, -13, 17, 0, -83},
		{"TOPLEFT", 28, -133, -13, 17, -72, 43},
		{"BOTTOMRIGHT", -66, 178, -13, 18, 74, -45},
		{"TOPRIGHT", -56, -133, -13, 17, 72, 43},
		{"BOTTOMLEFT", 40, 178, -13, 18, -74, -45}
	}

	local SPARKLE_DIMENSIONS = {7, 10, 13}
	local SPARKLE_DURATIONS = {1.25, 3, 5.4}
	local function Sparkle_Update(self)
		local sparkle = self:GetRegionParent()
		local index = math.random(#SPARKLE_DIMENSIONS)
		local size = SPARKLE_DIMENSIONS[index]
		sparkle:SetSize(size, size)
		self:SetDuration(SPARKLE_DURATIONS[index])
	end

	local function MakeSparkleAnimation(parent, x, y, dx, dy)
		local sparkle = parent:CreateTexture(nil, "ARTWORK")
		sparkle:SetTexture"Interface\\ItemSocketingFrame\\UI-ItemSockets"
		sparkle:SetPoint("CENTER", x, y)
		sparkle:SetTexCoord(0.3984375, 0.4453125, 0.40234375, 0.44921875)
		sparkle:SetBlendMode"ADD"
		local animGroup = sparkle:CreateAnimationGroup()
		local translation = animGroup:CreateAnimation"Translation"
		animGroup:SetLooping"REPEAT"
		animGroup.translation = translation
		translation:SetStartDelay(0)
		translation:SetEndDelay(0)
		translation:SetSmoothing"IN_OUT"
		translation:SetOrder(1)
		translation:SetMaxFramerate(30)
		translation:SetOffset(dx, dy)
		translation:SetScript("OnFinished", Sparkle_Update)
		Sparkle_Update(translation)
		sparkle.anim = animGroup
		return sparkle
	end

	local function GlowAnimation_Hide(self)
		self:GetParent():Hide()
	end

	local function GlyphFrame_OnEvent(self, event, ...)
		if event == "GLYPH_ADDED" or event == "GLYPH_UPDATED" or event == "GLYPH_REMOVED" then
			if not self:IsShown() or self.template then
				return
			end
			local id = ...
			self.glyphs[id]:Update()
			local _, type = GetGlyphSocketInfo(id, self.group)
			if event == "GLYPH_REMOVED" then
				PlaySound(type == 2 and "Glyph_MinorDestroy" or "Glyph_MajorDestroy")
			else
				PlaySound(type == 2 and "Glyph_MinorCreate" or "Glyph_MajorCreate")
				self:Glow()
			end
			self:UpdateGroup()
		elseif event == "UNIT_PORTRAIT_UPDATE" and (...) == "player" then
			SetPortraitTexture(self.portrait, "player")
		elseif event == "ACTIVE_TALENT_GROUP_CHANGED" then
			local policy = Talented.db.profile.glyph_on_talent_swap
			if policy == "swap" then
				self.group = 3 - self.group
			elseif policy == "active" then
				self.group = GetActiveTalentGroup()
			end
			self:Update()
		else
			self:Update()
		end
	end

	local function GlyphFrame_OnEnter(self)
		if SpellIsTargeting() then SetCursor"CAST_ERROR_CURSOR" end
	end

	local function GlyphFrame_OnShow(self)
		PlaySound"igSpellBookOpen"
		self:StartAnimations()
		Talented.MainWindow:MarkGlyphs(true)
		SetPortraitTexture(self.portrait, "player")
	end

	local function GlyphFrame_OnHide(self)
		self:StopAnimations()
		Talented.Menus.Close()
		Talented.MainWindow:MarkGlyphs(false)
	end

	local function GlyphFrame_OnUpdate(self)
		-- FIXME: remove this when Blizzard fixes their animation initialisation
		self:SetScript("OnUpdate", nil)
		self:StopAnimations()
		self:StartAnimations()
		self:Glow()
		self.glow.anim:Stop()
	end

	local function GlyphFrame_StartAnimations(self)
		for _, glyph in ipairs(self.glyphs) do
			glyph:StartAnimation()
		end
	end

	local function GlyphFrame_StopAnimations(self)
		for _, glyph in ipairs(self.glyphs) do
			glyph:StopAnimation()
		end
	end

	function build_frame()
		if _G.TalentedGlyphs then
			return
		end
		local frame = Talented.Window.New("TalentedGlyphs")
		frame:SetSize(384, 512)
		frame:SetHitRectInsets(0, 30, 0, 70)

		local t = frame:CreateTexture(nil, "BORDER")
		t:SetTexture("Interface\\Spellbook\\UI-GlyphFrame")
		t:SetSize(352, 441)
		t:SetPoint("TOPLEFT")
		t:SetTexCoord(0, 0.6875, 0, 0.861328125)
		frame.background = t

		local p = frame:CreateTexture(nil, "BACKGROUND")
		p:SetSize(64, 64)
		p:SetPoint("TOPLEFT", 5, -4)
		frame.portrait = p

		local title = frame:CreateFontString(nil, "ARTWORK")
		title:SetFontObject(GameFontNormal)
		title:SetText(GLYPHS)
		title:SetPoint("TOP", 0, -17)
		title:SetSize(230, 13) -- a long name is cut off
		frame.title = title

		-- in the middle of the circle
		local text = make_text(frame, "GameFontNormal")
		text:SetWidth(140)
		text:SetPoint("CENTER", frame, "TOPLEFT", 177, -238)
		frame.text = text

		local glow = frame:CreateTexture(nil, "OVERLAY")
		glow:Hide()
		glow:SetTexture("Interface\\Spellbook\\UI-GlyphFrame-Glow")
		glow:SetBlendMode("ADD")
		glow:SetSize(352, 441)
		glow:SetPoint("TOPLEFT", -9, -38)
		glow:SetTexCoord(0, 0.6875, 0, 0.861328125)
		frame.glow = glow

		local animGroup = glow:CreateAnimationGroup()
		local alpha = animGroup:CreateAnimation("Alpha")
		alpha:SetChange(1)
		alpha:SetDuration(0.1)
		alpha:SetOrder(1)
		alpha = animGroup:CreateAnimation("Alpha")
		alpha:SetChange(-1)
		alpha:SetDuration(1.5)
		alpha:SetOrder(2)
		glow.anim = animGroup

		animGroup:SetScript("OnStop", GlowAnimation_Hide)
		animGroup:SetScript("OnFinished", GlowAnimation_Hide)

		frame:RegisterEvent("GLYPH_ADDED")
		frame:RegisterEvent("GLYPH_REMOVED")
		frame:RegisterEvent("GLYPH_UPDATED")
		frame:RegisterEvent("USE_GLYPH")
		frame:RegisterEvent("PLAYER_LEVEL_UP")
		frame:RegisterEvent("UNIT_PORTRAIT_UPDATE")
		frame:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")

		frame:SetScript("OnEvent", GlyphFrame_OnEvent)
		frame:SetScript("OnEnter", GlyphFrame_OnEnter)
		frame:SetScript("OnLeave", function(self) SetCursor(nil) end)
		frame:SetScript("OnShow", GlyphFrame_OnShow)
		frame:SetScript("OnHide", GlyphFrame_OnHide)
		frame:SetScript("OnUpdate", GlyphFrame_OnUpdate)

		frame.Update = function(self)
			if self.group > GetNumTalentGroups() then
				self.group = GetActiveTalentGroup()
			end
			local template = self.template or Talented.Learned:Spec(self.group)
			self.display = template and Talented:GetGlyphDisplay(template, Talented.MainWindow:GetComparedWith(template))
			for _, glyph in ipairs(self.glyphs) do
				glyph:Update()
			end
			self:UpdateGroup()
		end

		frame.UpdateGroup = function(self)
			local cb, alt, display = self.checkbox, GetNumTalentGroups() > 1, self.display
			local other = display and display.other
			if other then
				self.text:SetFormattedText(L["%d |4difference:differences; from %s"], display.differences, other.name)
			else
				self.text:SetText(display and (display.note or display.edit and not next(self.template.glyphs)
					and L["Click on a slot to choose a glyph."]) or "")
			end

			if self.template then
				self.title:SetText(self.template.name)
				cb:Hide()
				SetDesaturation(self.background, false)
			elseif alt then
				self.title:SetText(self.group ~= 1 and TALENT_SPEC_SECONDARY_GLYPH or TALENT_SPEC_PRIMARY_GLYPH)
				cb:Show()
				local checked = (self.group ~= GetActiveTalentGroup())
				cb:SetChecked(checked)
				SetDesaturation(self.background, checked)
			else
				self.title:SetText(GLYPHS)
				cb:Hide()
				SetDesaturation(self.background, false)
			end
		end

		frame.OnMouseDown = GlyphFrame_StopAnimations
		frame.OnMouseUp = GlyphFrame_StartAnimations
		frame.StartAnimations = GlyphFrame_StartAnimations
		frame.StopAnimations = GlyphFrame_StopAnimations

		frame.Glow = function(self)
			local glow = self.glow
			glow:SetAlpha(0)
			glow:Show()
			glow.anim:Play()
		end

		frame.glyphs = {}
		frame.group = GetActiveTalentGroup()

		for id, position in ipairs(GLYPH_POSITIONS) do
			local glyph = Talented_MakeGlyph(frame, id)
			glyph.sparkle = MakeSparkleAnimation(frame, unpack(position, 4))
			glyph:SetPoint(unpack(position, 1, 3))
			frame.glyphs[id] = glyph
		end

		frame:SetFrameLevel(5)

		frame.close:ClearAllPoints()
		frame.close:SetPoint("TOPRIGHT", -28, -9)

		local cb = Talented.Window.NewCheckBox(frame)
		frame.checkbox = cb
		cb:SetScript("OnClick", function(self)
			local talentGroup = GetActiveTalentGroup()
			if self:GetChecked() then
				talentGroup = 3 - talentGroup
			end
			local gframe = self:GetParent()
			gframe.group = talentGroup
			gframe:Update()
		end)
		cb.label:SetText(L["View glyphs of alternate Spec"])
		cb:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 18, 82)
	end
end

-------------------------------------------------------------------------------

-- From now on the glyphs of this template. Pets have none, so for theirs, and without
-- a template, those of the spec that was shown last.
local function set_template(frame, template)
	frame.template = nil
	if template and template.kind == "spec" then
		frame.group = template.talentGroup
	elseif template and not Talented.Rules.IsPet(template.class) then
		frame.template = template
	end
end

local function open()
	_G.TalentedGlyphs:Update()
	_G.TalentedGlyphs:Show()
end

function GlyphWindow:IsShown()
	return _G.TalentedGlyphs ~= nil and _G.TalentedGlyphs:IsShown()
end

-- the main window shows this template now
function GlyphWindow:Follow(template)
	if self:IsShown() then
		set_template(_G.TalentedGlyphs, template)
		_G.TalentedGlyphs:Update()
	end
end

-- something has changed: a template, a target or what is compared
function GlyphWindow:Update()
	if self:IsShown() then
		_G.TalentedGlyphs:Update()
	end
end

-- with the glyphs of the template in the main window if that is open
function Talented:ToggleGlyphFrame()
	if GlyphWindow:IsShown() then
		_G.TalentedGlyphs:Hide()
	else
		build_frame()
		set_template(_G.TalentedGlyphs, self.MainWindow:IsShown() and self.MainWindow:GetTemplate() or nil)
		open()
	end
end

-- a glyph on the cursor can only go to the active spec
function Talented:USE_GLYPH()
	build_frame()
	set_template(_G.TalentedGlyphs)
	_G.TalentedGlyphs.group = GetActiveTalentGroup()
	open()
end

StaticPopupDialogs["CONFIRM_REMOVE_GLYPH"].OnAccept = function(self)
	if _G.TalentedGlyphs and _G.TalentedGlyphs.group == GetActiveTalentGroup() then
		RemoveGlyphFromSocket(self.data)
	end
end
