local Talented = _G.Talented
local L = LibStub("AceLocale-3.0"):GetLocale("Talented")

-------------------------------------------------------------------------------
-- SpecTabs.lua
--
-- The tabs beside the main window: one for each spec of the character and one for
-- the pet. A click opens the template, the right button activates the spec.
--

do
	local CreateFrame, GameTooltip, ipairs = CreateFrame, GameTooltip, ipairs
	local GREEN_FONT_COLOR, HIGHLIGHT_FONT_COLOR = GREEN_FONT_COLOR, HIGHLIGHT_FONT_COLOR

	local SpecTabs = {}
	Talented.SpecTabs = SpecTabs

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
		info.trees, info.main = trees, Talented.Rules.MainTree(points)
		return info
	end

	local function TabFrame_OnEnter(self)
		local info = specs[self.type]
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(info.tooltip)
		for index, tree in ipairs(info.trees) do
			local color = info.main == index and GREEN_FONT_COLOR or HIGHLIGHT_FONT_COLOR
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
		self:GetParent():Update() -- the click has changed the mark
	end

	local function TabFrame_Update(self)
		local info = UpdateSpecInfo(specs[self.type])
		if info then
			self.texture:SetTexture(info.trees[info.main or 1].icon)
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

		-- the tab of the template in the window is the lit one
		local shown = Talented.MainWindow:GetTemplate()
		for _, tab in ipairs{self.spec1, self.spec2, self.petspec1} do
			tab:SetChecked(shown ~= nil and shown == GetTabTemplate(tab))
		end
	end

	local function Tabs_OnEvent(self, event, ...)
		if event ~= "UNIT_PET" or (...) == "player" then
			Tabs_Update(self)
		end
	end

	-- the tabs on the right side of the window; Update brings them up to date
	function SpecTabs.New(parent)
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
		return f
	end
end
