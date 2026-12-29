local Talented = _G.Talented
local L = LibStub("AceLocale-3.0"):GetLocale("Talented")

-------------------------------------------------------------------------------
-- View.lua
--
-- The talents of a template in a window. Each view knows its template and its mode
-- ("edit" or "view"), nobody else keeps them. What is shown is decided in
-- Display.lua; here the parts are built, laid out and painted, and nobody else
-- touches them.
--

do
	local ipairs, Trees = ipairs, Talented.Trees

	-- Parts --------------------------------------------------------------------
	--
	-- The client can't delete a frame. A part that a view does not need any more goes
	-- back to its pool, and the next view that needs one takes it from there.

	local function new_pool(create)
		return {create = create, free = {}}
	end

	local function take(self, pool, parent)
		local part = table.remove(pool.free)
		if part then
			part:SetParent(parent)
			part:Show()
		else
			part = pool.create(parent)
		end
		self.parts[#self.parts + 1] = {part = part, pool = pool}
		return part
	end

	local function give_back(self)
		for index, taken in ipairs(self.parts) do
			taken.part:Hide()
			table.insert(taken.pool.free, taken.part)
			self.parts[index] = nil
		end
	end

	local function make_texture(frame, layer, path, blend)
		local texture = frame:CreateTexture(nil, layer)
		if path then
			texture:SetTexture(path)
		end
		if blend then
			texture:SetBlendMode(blend)
		end
		return texture
	end

	-- one tree: its background, its name and the button that clears it
	local tree_frames = new_pool(function(parent)
		local frame = CreateFrame("Frame", nil, parent)
		frame:SetPoint("TOPLEFT")

		frame.topleft = make_texture(frame, "BACKGROUND")
		frame.topleft:SetPoint("TOPLEFT")
		frame.topright = make_texture(frame, "BACKGROUND")
		frame.topright:SetPoint("TOPLEFT", frame.topleft, "TOPRIGHT")
		frame.bottomleft = make_texture(frame, "BACKGROUND")
		frame.bottomleft:SetPoint("TOPLEFT", frame.topleft, "BOTTOMLEFT")
		frame.bottomright = make_texture(frame, "BACKGROUND")
		frame.bottomright:SetPoint("TOPLEFT", frame.topleft, "BOTTOMRIGHT")

		local name = frame:CreateFontString(nil, "BACKGROUND", "GameFontNormal")
		name:SetPoint("TOP", 0, -4)
		name:SetJustifyH("CENTER")
		frame.name = name

		-- arrow heads lie above the talents
		local overlay = CreateFrame("Frame", nil, frame)
		overlay:SetAllPoints(frame)
		frame.overlay = overlay

		local clear = CreateFrame("Button", nil, frame)
		local function texture(path, blend)
			local t = make_texture(clear, nil, path, blend)
			t:SetAllPoints(clear)
			return t
		end
		clear:SetNormalTexture(texture("Interface\\Buttons\\CancelButton-Up"))
		clear:SetPushedTexture(texture("Interface\\Buttons\\CancelButton-Down"))
		clear:SetHighlightTexture(texture("Interface\\Buttons\\CancelButton-Highlight", "ADD"))
		clear:SetScript("OnClick", function() frame.view:ClearTalentTab(frame.tab) end)
		Talented.Window.AddTooltip(clear, L["Remove all talent points from this tree."])
		clear:SetSize(32, 32)
		clear:SetPoint("TOPRIGHT", -4, -4)
		frame.clear = clear
		return frame
	end)

	-- the four parts of the background keep their proportions
	local function resize_tree(frame, width, height)
		local left, right = width / 300 * 256, width / 300 * 64
		local top, bottom = height / 331 * 256, height / 331 * 128
		frame:SetSize(width, height)
		frame.topleft:SetSize(left, top)
		frame.topright:SetSize(right, top)
		frame.bottomleft:SetSize(left, bottom)
		frame.bottomright:SetSize(right, bottom)
		frame.name:SetWidth(width)
	end

	-- a number in a small frame of its own, on a corner of the button
	local function make_rank(button, corner)
		local border = make_texture(button, "OVERLAY", "Interface\\Addons\\Talented\\Textures\\border")
		border:SetSize(32, 32)
		border:SetPoint("CENTER", button, corner)
		local rank = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		rank.texture = border
		rank:SetPoint("CENTER", border)
		return rank
	end

	-- one talent; the frame of its tree knows the view
	local talent_buttons = new_pool(function(parent)
		local button = CreateFrame("Button", nil, parent)
		-- ItemButtonTemplate (minus Count and Slot)
		button:SetSize(37, 37)
		local t = make_texture(button, "BORDER")
		t:SetSize(64, 64)
		t:SetAllPoints(button)
		button.texture = t
		t = make_texture(button, nil, "Interface\\Buttons\\UI-Quickslot2")
		t:SetSize(64, 64)
		t:SetPoint("CENTER", 0, -1)
		button:SetNormalTexture(t)
		t = make_texture(button, nil, "Interface\\Buttons\\UI-Quickslot-Depress")
		t:SetSize(36, 36)
		t:SetPoint("CENTER")
		button:SetPushedTexture(t)
		t = make_texture(button, nil, "Interface\\Buttons\\ButtonHilight-Square", "ADD")
		t:SetSize(36, 36)
		t:SetPoint("CENTER")
		button:SetHighlightTexture(t)
		-- TalentButtonTemplate
		t = make_texture(button, "BACKGROUND", "Interface\\Buttons\\UI-EmptySlot-White")
		t:SetSize(64, 64)
		t:SetPoint("CENTER", 0, -1)
		button.slot = t

		button.rank = make_rank(button, "BOTTOMRIGHT")

		button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		button:SetScript("OnEnter", function(self)
			local tree = self:GetParent()
			Talented:SetTooltipInfo(self, tree.view, tree.tab, self.id)
		end)
		button:SetScript("OnLeave", function()
			Talented:HideTooltipInfo()
		end)
		button:SetScript("OnClick", function(self, click)
			local tree = self:GetParent()
			tree.view:OnTalentClick(click, tree.tab, self.id)
		end)
		return button
	end)

	local function new_line_pool(layer, path)
		return new_pool(function(parent)
			local texture = make_texture(parent, layer, path)
			texture:SetSize(32, 32)
			return texture
		end)
	end
	local branches = new_line_pool("BORDER", "Interface\\Addons\\Talented\\Textures\\branches-normal")
	local heads = new_line_pool("OVERLAY", "Interface\\Addons\\Talented\\Textures\\arrows-normal")

	-- Layout -------------------------------------------------------------------

	local LAYOUT_BASE_X = 4
	local LAYOUT_BASE_Y = 24

	local LAYOUT_OFFSET_X, LAYOUT_OFFSET_Y, LAYOUT_DELTA_X, LAYOUT_DELTA_Y
	local LAYOUT_SIZE_X

	local function RecalcLayout(offset)
		LAYOUT_OFFSET_X = offset
		LAYOUT_OFFSET_Y = LAYOUT_OFFSET_X

		LAYOUT_DELTA_X = LAYOUT_OFFSET_X / 2
		LAYOUT_DELTA_Y = LAYOUT_OFFSET_Y / 2

		LAYOUT_SIZE_X --[[LAYOUT_MAX_COLUMNS]] = 4 * LAYOUT_OFFSET_X + LAYOUT_DELTA_X
	end

	local function offset(row, column)
		return (column - 1) * LAYOUT_OFFSET_X + LAYOUT_DELTA_X, - ((row - 1) * LAYOUT_OFFSET_Y + LAYOUT_DELTA_Y)
	end

	-- the pieces of a line in the two textures: left, right, top, bottom
	local DOWN, ACROSS = {0.12890625, 0.25390625, 0, 0.96875}, {0.2578125, 0.3828125, 0, 1}
	local CORNER_RIGHT, CORNER_LEFT = {0.640625, 0.515625, 0, 1}, {0.515625, 0.640625, 0, 1}
	local HEAD_DOWN, HEAD_LEFT, HEAD_RIGHT = {0, 0.5, 0, 1}, {0.5, 1, 0, 1}, {1, 0.5, 0, 1}

	-- The line with an arrow from the required talent to the one that requires it:
	-- straight down, straight to the side, or first to the side and then down. Returns
	-- all its pieces.
	local function draw_line(self, frame, from, to)
		local pieces = {}
		local function add(pool, piece, x, y)
			local texture = take(self, pool, pool == heads and frame.overlay or frame)
			texture:SetTexCoord(unpack(piece))
			texture:SetPoint("TOPLEFT", x, y)
			pieces[#pieces + 1] = texture
		end

		-- over the squares between the two columns
		for column = math.min(from.column, to.column) + 1, math.max(from.column, to.column) - 1 do
			local x, y = offset(from.row, column)
			add(branches, ACROSS, x - 32, y - 2)
			add(branches, ACROSS, x, y - 2)
		end

		local to_the_left = to.column < from.column
		if from.row == to.row then
			local x, y = offset(to.row, to.column)
			add(branches, ACROSS, to_the_left and x + 32 or x - 32, y - 2)
			add(heads, to_the_left and HEAD_RIGHT or HEAD_LEFT, to_the_left and x + 20 or x - 15, y - 2)
			return pieces
		end

		if from.column ~= to.column then
			local x, y = offset(from.row, to.column)
			add(branches, to_the_left and CORNER_RIGHT or CORNER_LEFT, x + 2, y - 2)
			add(branches, ACROSS, to_the_left and x + 35 or x - 29, y - 2)
		end
		for row = from.row + 1, to.row - 1 do
			local x, y = offset(row, to.column)
			add(branches, DOWN, x + 2, y + 32)
			add(branches, DOWN, x + 2, y)
		end
		local x, y = offset(to.row, to.column)
		add(branches, DOWN, x + 2, y + 32)
		add(heads, HEAD_DOWN, x + 2, y + 16)
		return pieces
	end

	-- View ---------------------------------------------------------------------

	local COLORS = {
		gray = GRAY_FONT_COLOR,
		gold = NORMAL_FONT_COLOR,
		green = GREEN_FONT_COLOR,
		red = RED_FONT_COLOR,
		blue = {r = 0.3, g = 0.9, b = 1}
	}

	local function show(frame, shown)
		if shown then
			frame:Show()
		else
			frame:Hide()
		end
	end

	local View = {}
	View.__index = View
	Talented.View = View
	local views = {}

	function View.New(frame)
		local view = setmetatable({frame = frame, elements = {}, parts = {}}, View)
		views[#views + 1] = view
		return view
	end

	function View:SetUIElement(element, ...)
		self.elements[strjoin("-", ...)] = element
	end

	function View:GetUIElement(...)
		return self.elements[strjoin("-", ...)]
	end

	-- the frames for all talents of a class
	local function lay_out(self, class)
		give_back(self)
		wipe(self.elements)
		local talents = Trees.Of(class)
		RecalcLayout(Talented.db.profile.offset)
		local top_offset, bottom_offset = LAYOUT_BASE_X, LAYOUT_BASE_X
		if self.frame.SetTabSize then
			local n = #talents
			self.frame:SetTabSize(n)
			top_offset = top_offset + (4 - n) * LAYOUT_BASE_Y
			if Talented.db.profile.add_bottom_offset then
				bottom_offset = bottom_offset + LAYOUT_BASE_Y
			end
		end
		local first_tree = talents[1]
		local size_y = first_tree[#first_tree].row * LAYOUT_OFFSET_Y + LAYOUT_DELTA_Y
		for tab, tree in ipairs(talents) do
			local frame = take(self, tree_frames, self.frame)
			resize_tree(frame, LAYOUT_SIZE_X, size_y)
			frame.tab = tab
			frame.view = self

			local background = tree.background
			frame.topleft:SetTexture("Interface\\TalentFrame\\" .. background .. "-TopLeft")
			frame.topright:SetTexture("Interface\\TalentFrame\\" .. background .. "-TopRight")
			frame.bottomleft:SetTexture("Interface\\TalentFrame\\" .. background .. "-BottomLeft")
			frame.bottomright:SetTexture("Interface\\TalentFrame\\" .. background .. "-BottomRight")

			self:SetUIElement(frame, tab)

			for index, talent in Trees.Each(tree) do
				local button = take(self, talent_buttons, frame)
				button.id = index

				self:SetUIElement(button, tab, index)

				button:SetPoint("TOPLEFT", offset(talent.row, talent.column))
				button.texture:SetTexture(Trees.GetIcon(talent))
			end

			for index, talent in Trees.Each(tree) do
				local req = talent.req
				if req then
					self:SetUIElement(draw_line(self, frame, tree[req], talent), tab, index, req)
				end
			end

			frame:SetPoint("TOPLEFT", (tab - 1) * LAYOUT_SIZE_X + LAYOUT_BASE_X, -top_offset)
		end
		self.frame:SetSize(#talents * LAYOUT_SIZE_X + LAYOUT_BASE_X * 2, size_y + top_offset + bottom_offset)
		self.frame:SetScale(Talented.db.profile.scale)

		self.class = class
	end

	local function paint_talent(self, tab, index, talent)
		local button, color = self:GetUIElement(tab, index), COLORS[talent.color]
		show(button.rank, talent.rank)
		show(button.rank.texture, talent.rank)
		if talent.rank then
			button.rank:SetText(talent.rank)
			button.rank:SetVertexColor(color.r, color.g, color.b)
			button.texture:SetDesaturated(0)
			button.slot:SetVertexColor(color.r, color.g, color.b)
		else
			button.texture:SetDesaturated(1)
			button.slot:SetVertexColor(0.65, 0.65, 0.65)
		end

		if talent.arrow then
			local req = Trees.Of(self.class)[tab][index].req
			local arrow = COLORS[talent.arrow]
			for _, element in ipairs(self:GetUIElement(tab, index, req)) do
				element:SetVertexColor(arrow.r, arrow.g, arrow.b)
			end
		end

		-- only the main window has a place for the name of the target
		if talent.target and self.frame.targetname then
			button.target = button.target or make_rank(button, "TOPRIGHT")
			local target, target_color = button.target, COLORS[talent.target_color]
			target:Show()
			target.texture:Show()
			target:SetText(talent.target)
			target:SetVertexColor(target_color.r, target_color.g, target_color.b)
		elseif button.target then
			button.target:Hide()
			button.target.texture:Hide()
		end
	end

	-- all around the talents, only the main window has that
	local function paint_controls(frame, template, display)
		local color = COLORS[display.points_color]
		frame.points:SetText(display.points)
		frame.points:SetTextColor(color.r, color.g, color.b)

		show(frame.pointsleft, display.left)
		if display.left then
			frame.pointsleft.text:SetFormattedText(L["You have %d talent |4point:points; left"], display.left)
		end

		local editname = frame.editname
		show(editname, display.name)
		-- leaves a name alone that is just being typed
		if display.name and not (editname:HasFocus() and editname.template == template) then
			editname:SetText(display.name)
			editname.template = template
		end
		show(frame.targetname, display.heading)
		frame.targetname:SetText(display.heading or "")

		local checkbox = frame.checkbox
		show(checkbox, display.checkbox)
		if display.checkbox then
			checkbox.label:SetText(display.checkbox.label)
			checkbox.tooltip = display.checkbox.tooltip
		end
		checkbox:SetChecked(display.editing)

		show(frame.bactivate, display.activate)
		frame.bactivate.talentGroup = display.activate
	end

	-- paints the template as it is now
	function View:Update()
		local template = self.template
		if not template then return end
		if self.class ~= template.class then
			lay_out(self, template.class)
		end
		local display = Talented:GetDisplay(template, self.mode)
		for tab, tree in ipairs(display.trees) do
			for index, talent in pairs(tree.talents) do
				paint_talent(self, tab, index, talent)
			end
			local frame = self:GetUIElement(tab)
			frame.name:SetText(tree.title)
			show(frame.clear, tree.clear)
		end
		if self.frame.checkbox then
			paint_controls(self.frame, template, display)
		end
	end

	-- another template starts in the mode "view"
	function View:SetTemplate(template)
		self.template, self.mode = template, "view"
		self:Update()
	end

	function View:SetMode(mode)
		self.mode = mode
		self:Update()
	end

	function View:OnTalentClick(button, tab, index)
		local template = self.template
		if IsModifiedClick "CHATLINK" then
			local link = Trees.GetLink(Trees.Of(template.class)[tab][index], template[tab][index])
			if link then
				ChatEdit_InsertLink(link)
			end
			return
		end
		local left, right = Talented:GetClicks(template, self.mode, tab, index)
		local click = right
		if button == "LeftButton" then
			click = left
		end
		if click == "learn" or click == "try" then
			Talented:LearnTalent(template, tab, index)
		elseif click then
			template[tab][index] = template[tab][index] + (click == "add" and 1 or -1)
			Talented:UpdateViews(template)
		end
	end

	function View:ClearTalentTab(tab)
		local template = self.template
		if not Talented:GetAllowed(template).edit then return end
		for index in ipairs(template[tab]) do
			template[tab][index] = 0
		end
		Talented:UpdateViews(template)
	end

	-- The template has changed: paints it in every window that shows it. Without a
	-- template all windows are painted.
	function Talented:UpdateViews(template)
		for _, view in ipairs(views) do
			if not template or view.template == template then
				view:Update()
			end
		end
		self:UpdateTooltip()
	end

	-- The place or the choice of the talents has changed, for one class or for all.
	function Talented:LayoutViews(class)
		for _, view in ipairs(views) do
			if not class or view.class == class then
				view.class = nil
				view:Update()
			end
		end
	end
end
