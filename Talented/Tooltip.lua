local Talented = _G.Talented
local L = LibStub("AceLocale-3.0"):GetLocale("Talented")

-------------------------------------------------------------------------------
-- Tooltip.lua
--
-- What the mouse shows over a talent, in whichever window, and over a glyph. It knows the talent that
-- is under the mouse, and as long as there is one it follows the Alt key itself.
--

do
	local type, ipairs = type, ipairs
	local GameTooltip = GameTooltip
	local GREEN_FONT_COLOR = GREEN_FONT_COLOR
	local NORMAL_FONT_COLOR = NORMAL_FONT_COLOR
	local HIGHLIGHT_FONT_COLOR = HIGHLIGHT_FONT_COLOR
	local RED_FONT_COLOR = RED_FONT_COLOR

	local Tooltip = LibStub("AceEvent-3.0"):Embed({})
	Talented.Tooltip = Tooltip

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
	-- right side. An empty text if it says nothing; perhaps it does the next time.
	local descriptions = {}
	local function get_description(spell)
		if descriptions[spell] then
			return descriptions[spell]
		end
		if not scanner then
			create_scanner()
		end
		scanner:SetOwner(UIParent, "ANCHOR_NONE")
		scanner:ClearLines()
		scanner:SetHyperlink("spell:" .. spell)
		local count, lefts, rights = scanner:NumLines(), scanner.lefts, scanner.rights
		if not count or count < 2 then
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

	-- only what the spell does
	local function get_text(spell)
		local text = get_description(spell)
		return type(text) == "table" and text[#text].left or text
	end

	local function paint(view, tab, index)
		local template, Trees, Rules = view.template, Talented.Trees, Talented.Rules
		local tree = Trees.Of(template.class)[tab]
		local info = tree[index]
		GameTooltip:ClearLines()

		local rank = template[tab][index]
		local ranks = #info.ranks
		local tier, req = Rules.Missing(template, tab, index)
		addline(Trees.GetName(info), HIGHLIGHT_FONT_COLOR)
		addline(TOOLTIP_TALENT_RANK:format(rank, ranks), HIGHLIGHT_FONT_COLOR)
		local compared = view.compared
		if compared and compared[tab][index] ~= rank then
			addline(compared.name .. ": " .. TOOLTIP_TALENT_RANK:format(compared[tab][index], ranks), NORMAL_FONT_COLOR)
		end
		if req then
			addline(TOOLTIP_TALENT_PREREQ:format(#tree[req].ranks, Trees.GetName(tree[req])), RED_FONT_COLOR)
		end
		if tier then
			addline(TOOLTIP_TALENT_TIER_POINTS:format(tier, tree.name), RED_FONT_COLOR)
		end
		if IsAltKeyDown() then
			for i = 1, ranks do
				addline(get_text(info.ranks[i]), i == rank and HIGHLIGHT_FONT_COLOR or NORMAL_FONT_COLOR, true)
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
		local left, right = Talented:GetClicks(template, view.mode, tab, index)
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

	-- what a glyph does, as one text
	function Tooltip:GetText(spell)
		return get_text(spell)
	end

	-- Adds to the tooltip what there is to say about a slot of the glyph window: its glyph
	-- in the template (without one the client has said that already), and the glyph that is
	-- missing there. display: see Talented:GetGlyphDisplay
	function Tooltip:AddGlyph(template, slot, display)
		local Glyphs = Talented.Glyphs
		if template then
			local spell = template.glyphs[slot]
			addline(spell and Glyphs.GetName(spell) or GLYPH_EMPTY, HIGHLIGHT_FONT_COLOR)
			addline(Glyphs.SLOTS[slot] == Glyphs.MAJOR and MAJOR_GLYPH or MINOR_GLYPH, GRAY_FONT_COLOR)
			if spell then
				addline(get_text(spell), NORMAL_FONT_COLOR, true)
			end
		end
		local missing = display and display.missing[slot]
		if missing then
			addline(display.other.name .. ": " .. Glyphs.GetName(missing), RED_FONT_COLOR)
		end
		if template and display.edit then
			addline(L["Click on a slot to choose a glyph."], GREEN_FONT_COLOR)
		end
	end

	-- the talent under the mouse, nothing if there is none
	local button, view, tab, index

	-- the mouse is over the button that shows this talent of the view
	function Tooltip:Show(...)
		button, view, tab, index = ...
		self:RegisterEvent("MODIFIER_STATE_CHANGED")
		if not GameTooltip:IsOwned(button) then
			GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
		end
		paint(view, tab, index)
	end

	function Tooltip:Hide()
		if button and GameTooltip:IsOwned(button) then
			GameTooltip:Hide()
		end
		button = nil
		self:UnregisterEvent("MODIFIER_STATE_CHANGED")
	end

	-- a talent has changed, perhaps the one under the mouse; its button can be gone or
	-- show another one now
	function Tooltip:Update()
		if not button then
			return
		elseif button:IsVisible() and view:GetUIElement(tab, index) == button then
			self:Show(button, view, tab, index)
		else
			self:Hide()
		end
	end

	-- with Alt there are all ranks
	function Tooltip:MODIFIER_STATE_CHANGED(_, key)
		if key:sub(-3) == "ALT" then
			self:Update()
		end
	end
end
