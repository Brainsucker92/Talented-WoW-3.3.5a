local Talented = _G.Talented
local L = LibStub("AceLocale-3.0"):GetLocale("Talented")

-------------------------------------------------------------------------------
-- Menus.lua
--
-- The two menus of the main window and that of the glyph window. A menu is a list of lines, as the client wants
-- it; it is made anew whenever it opens, from what is there at that moment, and
-- nobody keeps or changes it afterwards.
--

do
	local pairs, ipairs = pairs, ipairs

	local Menus = {}
	Talented.Menus = Menus

	local GOLD, WHITE, PET_COLOR = "|cffffd200", "|cffffffff", "|cffe0a040"

	-- all classes in the order of the menus, with those of the pets behind
	local CLASSES, class_names = {}, {}
	FillLocalizedClassList(class_names, false)
	for index, class in ipairs(CLASS_SORT_ORDER) do
		CLASSES[index] = class
	end
	for _, class in ipairs{"Ferocity", "Tenacity", "Cunning"} do
		CLASSES[#CLASSES + 1] = class
		class_names[class] = Talented.Trees.Of(class)[1].name
	end

	-- other addons may change the colors at any time
	local function get_color(class)
		local color = CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[class] or RAID_CLASS_COLORS[class]
		return color and ("|cff%02x%02x%02x"):format(color.r * 255, color.g * 255, color.b * 255) or PET_COLOR
	end

	local function separator()
		return {text = "", disabled = true, separator = true}
	end

	-- the main tree of the template and its points
	local function get_points(template)
		local build = Talented.Rules.Check(template)
		local texts, name = {}, ""
		for tab, points in ipairs(build.points) do
			texts[tab] = tostring(points)
		end
		if build.main then
			name = Talented.Trees.Of(template.class)[build.main].name .. " "
			texts[build.main] = WHITE .. texts[build.main] .. GOLD
		end
		return " - " .. GOLD .. name .. table.concat(texts, "/") .. "|r"
	end

	local function open(_, template)
		Talented:OpenTemplate(template, IsShiftKeyDown())
		Menus.Close()
	end

	local function describe(template, name, color)
		return {
			text = name .. get_points(template),
			colorCode = color,
			func = open,
			arg1 = template,
			checked = template == Talented.MainWindow:GetTemplate()
		}
	end

	local function by_text(a, b)
		return a.text < b.text
	end

	-- The saved templates of a class and below them the standard ones. make gets a
	-- template, its name and its color and returns the line for it, or nothing to leave
	-- it out.
	local function list_class(class, make)
		local list, color = {}, get_color(class)
		for name, template in Talented.Saved:Each(class) do
			list[#list + 1] = make(template, name, color)
		end
		table.sort(list, by_text)
		local standard = Talented.Standard:Of(class)
		if #standard > 0 then
			if #list > 0 then
				list[#list + 1] = separator()
			end
			list[#list + 1] = {text = L["Standard templates (preliminary)"], isTitle = true, notCheckable = true}
			for _, template in ipairs(standard) do
				list[#list + 1] = make(template, template.name, color)
			end
		end
		return list
	end

	-- the inspected players, of one class or of all
	local function list_inspected(class, make)
		local list = {}
		for name, template in Talented.Learned:EachInspected() do
			if not class or template.class == class then
				list[#list + 1] = make(template, name, get_color(template.class))
			end
		end
		table.sort(list, by_text)
		return list
	end

	-- all templates that can be shown
	function Menus.Templates()
		local Learned, menu = Talented.Learned, {}
		menu[1] = describe(Learned:Spec(1), TALENT_SPEC_PRIMARY)
		local second = Learned:Spec(2)
		menu[2] = second and describe(second, TALENT_SPEC_SECONDARY) or {text = TALENT_SPEC_SECONDARY, disabled = true}
		if select(2, UnitClass "player") == "HUNTER" then
			local pet = Learned:Pet()
			menu[3] = {
				text = L["View Pet Spec"],
				disabled = not pet,
				checked = pet ~= nil and pet == Talented.MainWindow:GetTemplate(),
				func = open,
				arg1 = pet
			}
		end
		menu[#menu + 1] = separator()

		for _, class in ipairs(CLASSES) do
			local list = list_class(class, describe)
			menu[#menu + 1] = {
				text = class_names[class],
				colorCode = #list > 0 and get_color(class) or nil,
				disabled = #list == 0,
				hasArrow = true,
				menuList = list
			}
		end
		menu[#menu + 1] = separator()

		local list = list_inspected(nil, describe)
		menu[#menu + 1] = {
			text = L["Inspected Characters"],
			disabled = #list == 0,
			hasArrow = true,
			menuList = list
		}
		return menu
	end

	-- a second click on the compared template ends the comparison
	local function compare(_, template)
		local MainWindow = Talented.MainWindow
		MainWindow:Compare(template ~= MainWindow:GetCompared() and template or nil)
		Menus.Close()
	end

	-- all templates that the shown one can be compared with: the others of its class
	local function list_comparable(shown)
		local Learned, class, compared = Talented.Learned, shown.class, Talented.MainWindow:GetCompared()
		local function make(template, name, color)
			if template ~= shown then
				local line = describe(template, name, color)
				line.func, line.checked = compare, template == compared
				return line
			end
		end

		local menu = {}
		local function add(list, title)
			if #list == 0 then return end
			if #menu > 0 then
				menu[#menu + 1] = separator()
			end
			if title then
				menu[#menu + 1] = {text = title, isTitle = true, notCheckable = true}
			end
			for _, line in ipairs(list) do
				menu[#menu + 1] = line
			end
		end

		local learned = {}
		for _, template in pairs{Learned:Spec(1), Learned:Spec(2), Learned:Pet()} do
			if template.class == class then
				learned[#learned + 1] = make(template, template.name)
			end
		end
		add(learned)
		add(list_class(class, make))
		add(list_inspected(class, make), L["Inspected Characters"])
		return menu
	end

	StaticPopupDialogs["TALENTED_IMPORT_URL"] = {
		text = L["Enter the complete URL of a template from Blizzard talent calculator or wowhead."],
		button1 = ACCEPT,
		button2 = CANCEL,
		hasEditBox = 1,
		hasWideEditBox = 1,
		maxLetters = 256,
		whileDead = 1,
		OnShow = function(self)
			self.wideEditBox:SetText""
		end,
		OnAccept = function(self)
			local url = self.wideEditBox:GetText()
			self:Hide()
			local template = Talented:ImportTemplate(url)
			if template then Talented:OpenTemplate(template) end
		end,
		timeout = 0,
		EditBoxOnEnterPressed = function(self)
			local parent = self:GetParent()
			StaticPopupDialogs[parent.which].OnAccept(parent)
		end,
		EditBoxOnEscapePressed = function(self)
			self:GetParent():Hide();
		end,
		hideOnEscape = 1
	}

	StaticPopupDialogs["TALENTED_EXPORT_TO"] = {
		text = L["Enter the name of the character you want to send the template to."],
		button1 = ACCEPT,
		button2 = CANCEL,
		hasEditBox = 1,
		maxLetters = 256,
		whileDead = 1,
		autoCompleteParams = AUTOCOMPLETE_LIST.WHISPER,
		OnAccept = function(self)
			local name = self.editBox:GetText()
			self:Hide()
			Talented:ExportTemplateToUser(self.template, name)
		end,
		timeout = 0,
		EditBoxOnEnterPressed = StaticPopupDialogs.TALENTED_IMPORT_URL.EditBoxOnEnterPressed,
		EditBoxOnEscapePressed = StaticPopupDialogs.TALENTED_IMPORT_URL.EditBoxOnEscapePressed,
		hideOnEscape = 1
	}

	local function create(_, class)
		Talented:OpenTemplate(Talented:CreateEmptyTemplate(class))
		Menus.Close()
	end

	-- everything that can be done with the shown template, and what brings a new one
	function Menus.Actions()
		local template = Talented.MainWindow:GetTemplate()
		local allowed, Targets = Talented:GetAllowed(template), Talented.Targets

		local classes = {}
		for index, class in ipairs(CLASSES) do
			classes[index] = {text = class_names[class], colorCode = get_color(class), func = create, arg1 = class}
		end

		-- a spec or a pet can only lose its target, any other template can be one or not
		local own = template.kind == "spec" or template.kind == "pet"
		local is_target = allowed.set_target and Targets:Get(template) == template
		local target = {
			text = own and L["Clear target"] or L["Set as target"],
			disabled = not (allowed.set_target or allowed.clear_target),
			checked = is_target,
			func = function()
				if allowed.set_target and not is_target then
					Targets:Set(template)
				else
					Targets:Clear(template)
				end
				Talented:UpdateViews()
			end
		}

		local comparable = list_comparable(template)

		local sites = {}
		for index, site in ipairs(Talented.Links.SITES) do
			sites[index] = {
				text = site,
				func = function()
					local url = Talented.Links.Write(template, site)
					if Talented.db.profile.show_url_in_chat then
						Talented:WriteToChat(url)
					else
						Talented:ShowInDialog(url)
					end
				end
			}
		end

		return {
			{text = L["New Template"], hasArrow = true, menuList = classes},
			separator(),
			{
				text = L["Apply template"],
				disabled = not allowed.apply,
				func = function() Talented:ApplyTemplate(template) end
			},
			{
				text = L["Switch to this Spec"],
				disabled = not allowed.activate,
				func = function() SetActiveTalentGroup(template.talentGroup) end
			},
			{
				text = L["Delete template"],
				disabled = not allowed.delete,
				func = function() Talented:DeleteTemplate(template) end
			},
			{
				text = L["Copy template"],
				func = function() Talented:OpenTemplate(Talented:CopyTemplate(template)) end
			},
			target,
			{text = L["Compare with"], disabled = #comparable == 0, hasArrow = true, menuList = comparable},
			separator(),
			{
				text = L["Import template ..."],
				func = function() StaticPopup_Show "TALENTED_IMPORT_URL" end
			},
			{text = L["Export template"], hasArrow = true, menuList = sites},
			{
				text = L["Send to ..."],
				func = function()
					local dialog = StaticPopup_Show "TALENTED_EXPORT_TO"
					if dialog then
						dialog.template = template
					end
				end
			},
			{
				text = L["Options ..."],
				func = function() Talented:OpenOptionsFrame() end
			}
		}
	end

	-- The menu makes no line breaks in the text the mouse shows over a line. Characters
	-- can have several bytes.
	local function wrap(text)
		local lines, count = {}, 0
		for word in text:gmatch("%S+") do
			local length = #word:gsub("[\128-\191]", "")
			if #lines == 0 or count + length >= 50 then
				lines[#lines + 1], count = word, length
			else
				lines[#lines], count = lines[#lines] .. " " .. word, count + 1 + length
			end
		end
		return table.concat(lines, "\n")
	end

	-- all glyphs that fit into this slot of the template; one that is in another slot
	-- already can't be chosen
	function Menus.Glyphs(template, slot)
		local Glyphs = Talented.Glyphs
		local glyphs, kind, list = template.glyphs, Glyphs.SLOTS[slot], {}
		local function choose(_, spell)
			Glyphs.Set(template, slot, spell)
			Talented:UpdateViews(template)
		end
		for _, spell in ipairs(Glyphs.Of(template.class, kind)) do
			local name, used = Glyphs.GetName(spell), Glyphs.Find(glyphs, spell)
			list[#list + 1] = {
				text = name,
				checked = used == slot,
				disabled = used ~= nil and used ~= slot,
				func = choose,
				arg1 = spell,
				tooltipTitle = name,
				tooltipText = wrap(Talented.Tooltip:GetText(spell)),
				tooltipOnButton = true,
				tooltipWhileDisabled = true
			}
		end
		table.sort(list, by_text)
		table.insert(list, 1, {text = kind == Glyphs.MAJOR and MAJOR_GLYPH or MINOR_GLYPH, isTitle = true, notCheckable = true})
		table.insert(list, 2, {text = GLYPH_EMPTY, checked = not glyphs[slot], func = choose})
		return list
	end

	local dropdown

	-- shows the menu below the button, or hides it if it is there already
	function Menus.Open(menu, button)
		if not dropdown then
			dropdown = CreateFrame("Frame", "TalentedDropDown", nil, "UIDropDownMenuTemplate")
			dropdown.point = "TOPLEFT"
			dropdown.relativePoint = "BOTTOMLEFT"
			dropdown.displayMode = "MENU"
			dropdown.xOffset = 2
			dropdown.yOffset = 2
		end
		dropdown.relativeTo = button
		EasyMenu(menu, dropdown)
		DropDownList1:SetClampedToScreen(true) -- a long one would leave it at the top
	end

	function Menus.Close()
		HideDropDownMenu(1)
	end
end
