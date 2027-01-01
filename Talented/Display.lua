local Talented = _G.Talented
local L = LibStub("AceLocale-3.0"):GetLocale("Talented")

-------------------------------------------------------------------------------
-- Display.lua
--
-- Decides what a window shows of a template in a mode ("edit" or "view"), perhaps
-- compared with another one, and what a click does there. Nothing is painted here,
-- that is done in View.lua and GlyphWindow.lua.
--

do
	local ipairs = ipairs

	-- whether the option "Talent cap" allows no further point
	local function is_at_cap(class, points)
		return Talented.db.profile.level_cap and points >= Talented.Rules.GetLimit(class)
	end

	-- the level that is needed to have that many points
	local function get_level(class, points)
		if not Talented.Rules.IsPet(class) then
			return points == 0 and 1 or points + 9
		elseif points == 0 then
			return 10
		elseif points > 16 then
			return 60 + (points - 15) * 4 -- this spec requires Beast Mastery
		end
		return 16 + points * 4
	end

	local function compare(value, other, less, equal, more)
		return value < other and less or value == other and equal or more
	end

	-- trees: for each tree
	--   title
	--   clear    whether its points can be taken away at once
	--   talents  for each talent, but not for one that the pet can't have:
	--     color
	--     rank   nothing if the talent is not open
	--     arrow  the color of the arrow that leads to it, if there is one
	--     beside, beside_color   a second rank: that of the target and how far it is
	--                            reached, or that of the compared template if it differs
	-- points, points_color   how many are spent
	-- left       how many the learner still has
	-- name       if it can be changed, otherwise heading
	-- checkbox   label and tooltip of the switch between the modes, if there is a choice
	-- editing    whether it is on
	-- undo       whether the last change can be taken back now
	-- activate   the number of the spec that can be activated
	-- compared   name of the compared template and how many talents differ from it
	-- note       text and tooltip of a warning, for standard templates
	-- compared is a template of the same class; as long as there is one, the target has
	-- to wait
	function Talented:GetDisplay(template, mode, compared)
		local class, editing = template.class, mode == "edit"
		local allowed = self:GetAllowed(template)
		-- whether it shows the talents of the player's own character or pet
		local own = template.kind == "spec" or template.kind == "pet"
		local target = own and not compared and self.Targets:Get(template) or nil
		local build = self.Rules.Check(template)
		local total = build.total
		local at_cap = is_at_cap(class, total)
		local differences = 0

		local trees = {}
		for tab, tree in ipairs(self.Trees.Of(class)) do
			local points, talents = build.points[tab], {}
			for index, talent in self.Trees.Each(tree) do
				local rank, state = template[tab][index], build.state[tab][index]
				local color = "green"
				if state == "unavailable" or state == "empty" and (at_cap or not editing) then
					color = "gray"
				elseif state == "full" then
					color = "gold"
				end
				local shown = {color = color, rank = color ~= "gray" and rank or nil}
				if talent.req then
					shown.arrow = color == "green" and not editing and "gold" or color
				end
				local other, beside = compared or target, false
				local wanted = other and other[tab][index] or 0
				if compared then
					beside = wanted ~= rank
					differences = differences + (beside and 1 or 0)
				elseif target then
					beside = wanted > 0 or rank > 0
				end
				if beside then
					shown.beside = wanted
					shown.beside_color = compare(rank, wanted, "blue", "gray", "red")
				end
				talents[index] = shown
			end
			trees[tab] = {
				title = L["%s (%d)"]:format(tree.name, points),
				clear = editing and allowed.edit and points > 0 or false,
				talents = talents
			}
		end

		local learner = self.Learner.For(template)
		-- nobody knows the points of a pet that is gone
		local max_points = learner and learner:GetMaxPoints() or total
		local display = {
			trees = trees,
			points = self.db.profile.show_level_req and L["Level %d"]:format(get_level(class, total))
				or L["%d/%d"]:format(total, max_points),
			points_color = compare(total, max_points, "green", "gold", "red"),
			editing = editing,
			undo = editing and allowed.edit and self.Edits.CanUndo(template) or false,
			activate = allowed.activate and template.talentGroup or nil,
			compared = compared and {name = compared.name, differences = differences}
		}
		if template.kind == "standard" then
			display.note = {
				text = L["Preliminary: do not rely on it blindly!"] .. " " .. L["Please suggest improvements in the comments."],
				tooltip = L["The standard templates are a first version. Their talents and glyphs may be wrong or not the best ones for you, so check them before you use them. What would you change? Write it in the comments on Warperia or as an issue on GitHub."]
			}
		end
		if own and max_points ~= total then
			display.left = max_points - total
		end
		if allowed.rename then
			display.name = template.name
		elseif template.kind == "spec" and allowed.learn and target then
			display.heading = L["Target: %s"]:format(target.name)
		else
			display.heading = template.name
		end
		if allowed.learn then
			display.checkbox = {label = L["Edit talents"], tooltip = L["Toggle editing of talents."]}
		elseif allowed.edit then
			display.checkbox = {label = L["Edit template"], tooltip = L["Toggle edition of the template."]}
		end
		return display
	end

	-- What the glyph window shows of a template, perhaps compared with another one of its
	-- class:
	--   edit         whether glyphs can be chosen
	--   other        the compared template or the target, if it has glyphs
	--   missing      for some slots the glyph of the other one that should be there
	--   differences  how many those are
	--   note         a warning, for standard templates
	function Talented:GetGlyphDisplay(template, compared)
		local other = compared or template.kind == "spec" and self.Targets:Get(template) or nil
		if other and not next(other.glyphs) then
			other = nil
		end
		local display = {
			edit = self:GetAllowed(template).edit,
			other = other,
			note = template.kind == "standard" and L["Preliminary: do not rely on it blindly!"] or nil
		}
		display.missing, display.differences = self.Glyphs.Missing(template.glyphs, other and other.glyphs or {})
		return display
	end

	-- What the left and the right mouse button do to a talent: "learn" it, "add" a
	-- point, "remove" a point, or nothing. "try" sends a point that the server is going
	-- to refuse, if the player wants that.
	function Talented:GetClicks(template, mode, tab, index)
		if mode ~= "edit" then return end
		local allowed, Rules = self:GetAllowed(template), self.Rules
		if allowed.learn then
			local state = Rules.Check(template).state[tab][index]
			if state ~= "full" and state ~= "unavailable" and self.Learner.For(template):GetPointsLeft() > 0 then
				return "learn"
			end
			local options = self.db.profile
			return (options.always_call_learn_talents or not options.confirmlearn) and "try" or nil
		elseif allowed.edit then
			local rank = template[tab][index]
			local at_cap = is_at_cap(template.class, Rules.Check(template).total)
			return not at_cap and Rules.MayChange(template, tab, index, rank + 1) and "add" or nil,
				Rules.MayChange(template, tab, index, rank - 1) and "remove" or nil
		end
	end
end
