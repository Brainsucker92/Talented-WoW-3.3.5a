-- A make-believe 3.3.5a client, just big enough to log in with Talented outside the game.
-- Talented's own files and its Ace libraries are the real ones; only the options window is left out.
--
--   local game = wow.new{class = "WARRIOR", free = {5, 60}}   -- a client with globals of its own
--   local game = wow.new{class = "HUNTER", pet = {class = "Cunning", free = 16}, saved = {...}}
--   game:openTalents()                                        -- like a player: open, choose, click
--   local game = wow.new{change = function(trees) trees[1][2].ranks = 1 end}   -- another client
--
-- What the character has learned:  game.specs[1].ranks[tab][index], game.pet.ranks[1][index]
-- Its glyphs:  game.glyphs[1][slot] = spell; the type a glyph on the cursor has: game.glyphInHand
-- The fields the client keeps on a frame start with _ so that they stay apart from Talented's own.
local client_trees = require("client_trees")
local wow = {}

local function noop() end

-- the client gives every text this method
function string.trim(text) return (text:gsub("^%s+", ""):gsub("%s+$", "")) end

-- Frames ------------------------------------------------------------------------------------------

local Frame = {}
-- a frame has far more methods than matter here: any other name with a capital does nothing
local FrameMT = {__index = function(_, key)
	return Frame[key] or (type(key) == "string" and key:match("^%u%l") and noop) or nil
end}

local function run(frame, script, ...)
	local func = frame._scripts[script]
	if func then func(frame, ...) end
end

function Frame:Show()
	if self._shown then return end
	self._shown = true
	run(self, "OnShow")
end
function Frame:Hide()
	if not self._shown then return end
	self._shown = false
	self._owner = nil
	self:ClearFocus()
	run(self, "OnHide")
end
function Frame:IsShown() return self._shown end
function Frame:IsVisible() return self._shown and (not self._parent or self._parent:IsVisible()) end
function Frame:GetName() return self._name end
function Frame:GetParent() return self._parent end
function Frame:SetParent(parent) self._parent = parent end
function Frame:GetFrameLevel() return 1 end
function Frame:GetTextWidth() return 50 end
-- only the last point is kept: anchor, relativeTo, anchorTo, x, y, or fewer of them
function Frame:SetPoint(anchor, ...)
	local relativeTo, anchorTo, x, y = ...
	if type(relativeTo) == "number" then relativeTo, anchorTo, x, y = nil, nil, ... end
	if type(anchorTo) == "number" then anchorTo, x, y = nil, anchorTo, x end
	self._point = {anchor, relativeTo, anchorTo or anchor, x or 0, y or 0}
end
function Frame:ClearAllPoints() self._point = nil end
function Frame:GetPoint() return unpack(self._point, 1, 5) end
function Frame:SetScale(scale) self._scale = scale end
function Frame:GetScale() return self._scale or 1 end
function Frame:GetScript(name) return self._scripts[name] end
function Frame:SetScript(name, func) self._scripts[name] = func end
function Frame:SetText(text) self._text = text end
function Frame:SetFormattedText(format, ...) self._text = format:gsub("|4(%a+):(%a+);", "%2"):format(...) end
function Frame:GetText() return self._text end
-- only an edit box can have it, and only one at a time; one that is hidden loses it
function Frame:SetFocus() self._focus = true end
function Frame:HasFocus() return self._focus and 1 or nil end
function Frame:ClearFocus()
	if not self._focus then return end
	self._focus = nil
	run(self, "OnEditFocusLost")
end
function Frame:SetChecked(checked) self._checked = checked and 1 or nil end
function Frame:GetChecked() return self._checked end
function Frame:Enable() self._enabled = 1 end
function Frame:Disable() self._enabled = 0 end
function Frame:IsEnabled() return self._enabled end
function Frame:GetButtonState() return "NORMAL" end
function Frame:SetAlpha(alpha) self._alpha = alpha end
function Frame:GetAlpha() return self._alpha or 1 end
function Frame:SetDesaturated(gray) self._gray = gray == 1 end
function Frame:IsOwned(owner) return self._owner == owner end
function Frame:ClearLines() self._lines = {} end
function Frame:SetOwner(owner) self._owner, self._lines = owner, {} end
function Frame:AddLine(text) self._lines[#self._lines + 1] = text end
function Frame:AddDoubleLine(left, right) self._lines[#self._lines + 1] = left .. " | " .. right end

-- The game ----------------------------------------------------------------------------------------

local CLASSES = {"WARRIOR", "DEATHKNIGHT", "PALADIN", "PRIEST", "SHAMAN", "DRUID", "ROGUE", "MAGE", "WARLOCK", "HUNTER"}

local Game = {}
Game.__index = Game

function Game:frame(name, parent)
	local frame = setmetatable({_name = name, _parent = parent, _shown = true, _enabled = 1,
		_scripts = {}, _events = {}, _lines = {}}, FrameMT)
	frame.RegisterEvent = function(f, event) f._events[event] = true end
	frame.UnregisterEvent = function(f, event) f._events[event] = nil end
	frame.UnregisterAllEvents = function(f) f._events = {} end
	frame.CreateTexture = function(f) return self:frame(nil, f) end
	frame.CreateFontString = frame.CreateTexture
	frame.CreateAnimationGroup, frame.CreateAnimation = frame.CreateTexture, frame.CreateTexture
	frame.GetRegionParent = function(f) return f._parent._parent end
	self.frames[#self.frames + 1] = frame
	if name then self.env[name] = frame end
	return frame
end

-- a tooltip that can be asked for the text of a spell: its name and what game.describe says, by
-- default nothing; false is a spell the client has no lines for
function Game:canDescribe(tooltip)
	local texts, count = {}, 0
	tooltip.AddFontStrings = function(_, left) texts[#texts + 1] = left end
	tooltip.SetHyperlink = function(_, link)
		local spell = tonumber(link:match("spell:(%d+)"))
		local text = ""
		if self.describe then text = self.describe(spell) end
		count = text and 2 or 0
		texts[1]:SetText("Spell " .. spell)
		texts[2]:SetText(text or nil)
	end
	tooltip.NumLines = function() return count end
end

function Game:fire(event, ...)
	for index = 1, #self.frames do
		local frame = self.frames[index]
		if frame._events[event] then run(frame, "OnEvent", event, ...) end
	end
	-- the libraries catch errors and only report them
	local err = table.remove(self.errors, 1)
	if err then error(err, 0) end
end

function Game:load(path)
	local file = assert(io.open(path, "rb"))
	local text = file:read("*a"):gsub("^\239\187\191", "")
	file:close()
	setfenv(assert(loadstring(text, "@" .. path)), self.env)()
end

-- Talents: the client has trees of its own, so that wrong data in Talented can't go unnoticed.

local function read_talent(text)
	local row, column, ranks, square = text:match("^(%w)(%d)(%d)<?(%w*)$")
	return {row = tonumber(row, 16), column = tonumber(column), ranks = tonumber(ranks), requires = square}
end

local function read_tree(name, background, text)
	local tree, squares = {name = name, background = background}, {}
	for word in text:gmatch("%S+") do
		local talent, index = read_talent(word), #tree + 1
		local square = word:sub(1, 2)
		tree[index] = talent
		if squares[square] then
			talent.twin, tree[squares[square]].twin = squares[square], index
		else
			squares[square] = index
		end
	end
	for index, talent in ipairs(tree) do
		talent.req = squares[talent.requires]
		-- the second twin requires the second one above it
		if talent.req and talent.twin and talent.twin < index then talent.req = tree[talent.req].twin or talent.req end
	end
	return tree
end

-- the trees of a class; of a talent there are row, column, ranks (how many), req and twin (numbers of
-- talents), and for a changed client also name, and missing if the client says nothing about it
function Game:trees(class)
	if not self.trees_of[class] then
		local trees = {}
		for tab, tree in ipairs(client_trees[class]) do trees[tab] = read_tree(unpack(tree)) end
		self.trees_of[class] = trees
	end
	return self.trees_of[class]
end

-- only the numbers of the spells come from Talented
function Game:talentName(class, tab, index)
	local tree = self.env.Talented.Trees.Of(class)[tab]
	return self:trees(class)[tab][index].name or "Spell " .. (tree[index] and tree[index].ranks[1] or "unknown")
end

function Game:empty(class)
	local ranks = {}
	for tab, tree in ipairs(self:trees(class)) do
		ranks[tab] = {}
		for index in ipairs(tree) do ranks[tab][index] = 0 end
	end
	return ranks
end

-- whose talents a question is about: their class, spec, and (while a preview runs) added points;
-- the pets of other classes than hunters have no talents
function Game:owner(inspect, pet, group)
	if pet then return self.pet and self.pet.class and self.pet end
	if inspect then return self.inspected end
	return self.specs[group or self.active]
end

local function points(ranks)
	local sum = 0
	for _, rank in ipairs(ranks) do sum = sum + rank end
	return sum
end

function Game:rank(owner, tab, index)
	owner.ranks = owner.ranks or self:empty(owner.class)
	return owner.ranks[tab][index] or 0
end

-- the server's rules: a point must be left, the tier open and the required talent full
function Game:mayLearn(owner, tab, index)
	local tree = self:trees(owner.class)[tab]
	local talent, tier = tree[index], #self:trees(owner.class) == 1 and 3 or 5
	local rank = self:rank(owner, tab, index)
	return owner.free > 0 and rank < talent.ranks and points(owner.ranks[tab]) >= (talent.row - 1) * tier
		and (not talent.req or owner.ranks[tab][talent.req] == tree[talent.req].ranks)
end

function Game:learn(owner, tab, index)
	if not self:mayLearn(owner, tab, index) then return false end
	owner.ranks[tab][index] = owner.ranks[tab][index] + 1
	owner.free = owner.free - 1
	return true
end

-- the pet has either a talent or its twin on the same square; the client knows no name for the other
function Game:petLacks(tab, index)
	local twin = self:trees(self.pet.class)[tab][index].twin
	return twin and (twin > index) == (self.pet.twins == true)
end

local function globals(game)
	local env = {}
	game.env = env
	for _, name in ipairs{"assert", "error", "getmetatable", "ipairs", "next", "pairs", "pcall", "rawequal", "rawget",
		"rawset", "select", "setmetatable", "tonumber", "tostring", "type", "unpack", "xpcall", "loadstring", "setfenv",
		"math", "table", "print"} do env[name] = _G[name] end
	env._G = env
	-- the client adds functions of its own to these
	env.string = setmetatable({}, {__index = string})
	env.format, env.strmatch, env.gsub = string.format, string.match, string.gsub
	env.tinsert, env.tremove, env.tconcat = table.insert, table.remove, table.concat
	env.date, env.time = os.date, os.time
	env.debugstack = function() return "" end
	env.geterrorhandler = function() return function(err) game.errors[#game.errors + 1] = err end end
	env.wipe = function(t) for key in pairs(t) do t[key] = nil end return t end
	env.strjoin = function(glue, ...)
		local parts = {...}
		for i = 1, #parts do parts[i] = tostring(parts[i]) end
		return table.concat(parts, glue)
	end
	env.strsplit = function(glue, text)
		assert(type(text) == "string", "bad argument to 'strsplit'")
		local parts, from = {}, 1
		while true do
			local at = text:find(glue, from, true)
			parts[#parts + 1] = text:sub(from, (at or 0) - 1)
			if not at then return unpack(parts) end
			from = at + 1
		end
	end
	env.issecurevariable = noop
	env.hooksecurefunc = function(object, name, hook)
		if type(object) == "string" then object, name, hook = env, object, name end
		local original = object[name]
		object[name] = function(...)
			local result = original(...)
			hook(...)
			return result
		end
	end

	for _, name in ipairs{"PlaySound", "SetButtonPulse", "MoneyFrame_Update", "ToggleTalentFrame", "ToggleGlyphFrame",
		"UpdateMicroButtons", "SetPortraitTexture", "SetDesaturation", "ResetCursor", "SetCursor", "HideDropDownMenu",
		"ChatFrame_AddMessageEventFilter"} do env[name] = noop end
	for name, text in pairs{TALENT_SPEC_PRIMARY = "Primary", TALENT_SPEC_SECONDARY = "Secondary",
		TALENT_SPEC_PRIMARY_GLYPH = "Primary Glyphs", TALENT_SPEC_SECONDARY_GLYPH = "Secondary Glyphs",
		TALENT_SPEC_PET_PRIMARY = "Pet", TALENT_SPEC_ACTIVATE = "Activate", GLYPHS = "Glyphs", YES = "Yes", NO = "No",
		OKAY = "Okay", ACCEPT = "Accept", CANCEL = "Cancel", TOOLTIP_TALENT_RANK = "Rank %d/%d",
		TOOLTIP_TALENT_PREREQ = "Requires %d points in %s", TOOLTIP_TALENT_TIER_POINTS = "Requires %d points in %s",
		TOOLTIP_TALENT_NEXT_RANK = "Next rank:", TOOLTIP_TALENT_LEARN = "Click to learn",
		GLYPH_EMPTY = "Empty", MAJOR_GLYPH = "Major Glyph", MINOR_GLYPH = "Minor Glyph",
		TALENT_TOOLTIP_ADDPREVIEWPOINT = "Add a point", TALENT_TOOLTIP_REMOVEPREVIEWPOINT = "Remove a point"} do
		env[name] = text
	end
	for name, color in pairs{GRAY_FONT_COLOR = {.5, .5, .5}, NORMAL_FONT_COLOR = {1, .82, 0},
		GREEN_FONT_COLOR = {.1, 1, .1}, RED_FONT_COLOR = {1, .1, .1}, HIGHLIGHT_FONT_COLOR = {1, 1, 1}} do
		env[name] = {r = color[1], g = color[2], b = color[3]}
	end
	env.CLASS_SORT_ORDER = CLASSES
	env.RAID_CLASS_COLORS = {}
	for _, class in ipairs(CLASSES) do env.RAID_CLASS_COLORS[class] = {r = .5, g = .5, b = .5} end
	env.FillLocalizedClassList = function(list) for _, class in ipairs(CLASSES) do list[class] = class end end
	env.StaticPopupDialogs = {CONFIRM_REMOVE_GLYPH = {}, CONFIRM_GLYPH_PLACEMENT = {}}
	env.AUTOCOMPLETE_LIST = {WHISPER = {}}
	env.UISpecialFrames, env.SlashCmdList, env.hash_SlashCmdList = {}, {}, {}

	env.CreateFrame = function(kind, name, parent)
		local frame = game:frame(name, parent)
		frame._mark = kind:lower() == "checkbutton"
		if kind == "GameTooltip" then game:canDescribe(frame) end
		return frame
	end
	for _, name in ipairs{"UIParent", "GameTooltip", "TalentMicroButton", "GameMenuButtonOptions", "DropDownList1"} do game:frame(name) end
	env.TalentMicroButton.minLevel = 10
	-- Talented borrows the methods of this button
	for _, name in ipairs{"Enable", "Disable"} do env.GameMenuButtonOptions[name] = Frame[name] end
	env.GameMenuButtonOptions.SetButtonState = noop
	env.DEFAULT_CHAT_FRAME = game:frame("ChatFrame1")
	env.DEFAULT_CHAT_FRAME.AddMessage = function(_, text) game.chat[#game.chat + 1] = text end
	env.ShowUIPanel = function(frame) frame:Show() end
	env.HideUIPanel = function(frame) frame:Hide() end
	env.EasyMenu = function(menu) game.menu = menu end
	env.StaticPopup_Show = function(which, ...)
		local dialog = game:frame()
		dialog.question = (env.StaticPopupDialogs[which].text or ""):format(...)
		dialog.which, dialog.editBox, dialog.wideEditBox = which, game:frame(nil, dialog), game:frame(nil, dialog)
		game.dialog = dialog
		local onShow = env.StaticPopupDialogs[which].OnShow
		if onShow then
			dialog.button1 = game:frame(nil, dialog)
			onShow(dialog)
		end
		return dialog
	end

	env.IsShiftKeyDown = function() return game.shift end
	env.IsAltKeyDown = function() return game.alt end
	env.IsModifiedClick = noop
	env.InCombatLockdown = noop
	env.IsAddOnLoaded = noop
	env.IsLoggedIn = function() return true end
	env.GetLocale = function() return "enUS" end
	env.GetTime = function() return 0 end
	env.GetFramerate = function() return 60 end
	env.GetRealmName = function() return "Icecrown" end
	env.GetCVar = function(name) return game.cvars[name] end
	env.SetCVar = function(name, value) game.cvars[name] = value end
	env.GetSpellInfo = function(spell) return "Spell " .. spell, "", "Icon" .. spell end

	env.UnitName = function(unit)
		if unit:lower() == "player" then return "Tester" end
		if unit:lower() == "pet" then return game.pet and game.pet.name end
		return game.inspected and game.inspected.name
	end
	env.UnitClass = function(unit)
		local class = unit:lower() == "player" and game.class or game.inspected.class
		return class, class
	end
	env.UnitExists = function(unit) return unit == "pet" and game.pet and 1 or nil end
	env.UnitLevel = function() return 80 end
	env.UnitRace = function() return "Orc", "Orc" end
	env.UnitFactionGroup = function() return "Horde", "Horde" end

	env.GetNumTalentGroups = function(inspect) return inspect and 1 or #game.specs end
	env.GetActiveTalentGroup = function(inspect, pet) return (inspect or pet) and 1 or game.active end
	env.GetNumTalentTabs = function(_, pet) return pet and (game.pet and game.pet.class and 1 or 0) or game.late and 0 or 3 end
	env.GetNumTalents = function(tab) return #game:trees(game.class)[tab] end
	env.GetUnspentTalentPoints = function(inspect, pet, group)
		local owner = game:owner(inspect, pet, group)
		return owner and owner.free or 0
	end
	env.GetTalentTabInfo = function(tab, inspect, pet, group)
		local owner = game:owner(inspect, pet, group)
		if not owner then return end
		game:rank(owner, tab, 1)
		local info = game:trees(owner.class)[tab]
		return info.name, "Icon", points(owner.ranks[tab]), pet and "HunterPet" .. owner.class or info.background, 0
	end
	env.GetTalentInfo = function(tab, index, inspect, pet, group)
		local owner = game:owner(inspect, pet, group)
		local talent = owner and game:trees(owner.class)[tab][index]
		if not talent or talent.missing then return end
		if pet and game:petLacks(tab, index) then return nil, nil, talent.row, talent.column, 0, 0, nil, nil, 0 end
		local rank = game:rank(owner, tab, index)
		local preview = owner.preview and owner.preview.ranks[tab][index] or rank
		return game:talentName(owner.class, tab, index), "Icon", talent.row, talent.column, rank, talent.ranks, nil, 1,
			preview, 1
	end
	env.GetTalentPrereqs = function(tab, index)
		local tree = game:trees(game.class)[tab]
		local req = tree[tree[index].req]
		if req then return req.row, req.column, 1, 1 end
	end

	-- a learned talent always goes to the active spec
	env.LearnTalent = function(tab, index, pet)
		if game:learn(pet and game.pet or game.specs[game.active], tab, index) then game:talentsChanged(pet) end
	end
	env.ResetGroupPreviewTalentPoints = function(pet, group) game:owner(nil, pet, group).preview = nil end
	env.AddPreviewTalentPoints = function(tab, index, count, pet, group)
		local owner = game:owner(nil, pet, group)
		if not owner.preview then
			local ranks = {}
			for t, tree in ipairs(owner.ranks) do ranks[t] = {unpack(tree)} end
			owner.preview = {class = owner.class, free = owner.free, ranks = ranks}
		end
		for _ = 1, count do game:learn(owner.preview, tab, index) end
	end
	-- the server answers later: game:answer()
	env.LearnPreviewTalents = function(pet)
		local owner = game:owner(nil, pet)
		game.sent = function(refused)
			if not refused then owner.ranks, owner.free = owner.preview.ranks, owner.preview.free end
			owner.preview = nil
			game:talentsChanged(pet)
		end
	end
	env.SetActiveTalentGroup = function(group)
		game.active = group
		game:fire("PLAYER_TALENT_UPDATE")
		game:fire("ACTIVE_TALENT_GROUP_CHANGED", group)
	end

	-- a slot takes either major glyphs (type 1) or minor ones (type 2)
	local SLOTS = {1, 2, 2, 1, 2, 1}
	env.GetGlyphSocketInfo = function(id, group)
		local spell = (game.glyphs[group or game.active] or {})[id]
		return 1, SLOTS[id], spell, spell and "Icon" .. spell
	end
	env.GlyphMatchesSocket = function(id) return game.glyphInHand == SLOTS[id] and 1 or nil end
	env.SpellIsTargeting = function() return game.glyphInHand and 1 or nil end
end

function Game:talentsChanged(pet)
	if pet then
		self:fire("PET_TALENT_UPDATE")
	else
		self:fire("PLAYER_TALENT_UPDATE")
		self:fire("CHARACTER_POINTS_CHANGED", -1)
	end
end

-- the server answers to what was sent: the talents are learned, or refused
function Game:answer(refused)
	local sent = assert(self.sent, "nothing was sent to the server")
	self.sent = nil
	sent(refused)
end

-- options: change = function(trees), what this client has other than usual in the trees of the character;
-- late, if the client does not know the talents yet; class, free = {points left per spec}, active, pet = {class, name, free}, saved = TalentedDB,
-- profile = {option = value}
function wow.new(options)
	options = options or {}
	local game = setmetatable({class = options.class or "WARRIOR", active = options.active or 1, specs = {}, trees_of = {},
		frames = {}, glyphs = {}, chat = {}, errors = {}, cvars = {previewTalents = "0"}}, Game)
	for _, free in ipairs(options.free or {71}) do
		game.specs[#game.specs + 1] = {class = game.class, free = free}
	end
	game.late = options.late
	if options.change then options.change(game:trees(game.class)) end
	globals(game)
	game.env.TalentedDB = options.saved

	for _, lib in ipairs{"LibStub/LibStub", "CallbackHandler-1.0/CallbackHandler-1.0", "AceAddon-3.0/AceAddon-3.0",
		"AceEvent-3.0/AceEvent-3.0", "AceHook-3.0/AceHook-3.0", "AceDB-3.0/AceDB-3.0", "AceLocale-3.0/AceLocale-3.0",
		"AceConsole-3.0/AceConsole-3.0", "AceComm-3.0/ChatThrottleLib", "AceComm-3.0/AceComm-3.0",
		"AceSerializer-3.0/AceSerializer-3.0"} do game:load("Libs/" .. lib .. ".lua") end
	game.env.LibStub:NewLibrary("AceConfig-3.0", 1).RegisterOptionsTable = noop
	game.env.LibStub:NewLibrary("AceConfigDialog-3.0", 1).AddToBlizOptions = noop
	game:load("Locales/enUS.lua")
	for line in io.lines("Talented.toc") do
		local file = line:match("^(%a+%.lua)%s*$")
		if file then game:load(file) end
	end

	game.talented = game.env.Talented
	if options.pet then game:callPet(options.pet) end
	game:fire("ADDON_LOADED", "Talented")
	for option, value in pairs(options.profile or {}) do game.talented.db.profile[option] = value end
	game:fire("PLAYER_LOGIN")
	return game
end

-- changes an option in the options window
function Game:setOption(name, value)
	for _, group in pairs(self.talented.options.args) do
		local option = group.args and group.args[name]
		if option then return self.talented:SetOption({name, arg = option.arg}, value) end
	end
	error("no option " .. name, 2)
end

-- what the client writes to the disk
function Game:logout()
	self:fire("PLAYER_LOGOUT")
	return self.env.TalentedDB
end

-- The player --------------------------------------------------------------------------------------

function Game:callPet(pet)
	pet.name = pet.name or "Rex"
	self.pet = pet
	self:fire("UNIT_PET", "player")
end

function Game:openTalents() self.env.Talented:ToggleTalentFrame() end

local function plain(text) return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

function Game:find(menu, text)
	for _, entry in ipairs(menu) do
		if entry.text and entry.text ~= "" and (plain(entry.text) == text or plain(entry.text):sub(1, #text + 3) == text .. " - ") then
			return entry
		end
	end
	error("no menu entry " .. text, 3)
end

-- choose("Templates", "WARRIOR", "Fury"): opens the menu of that button and picks a line in it
function Game:choose(button, ...)
	local frame = self.env.TalentedFrame
	self:press(button == "Actions" and frame.bactions or frame.bmode)
	local menu, path = self.menu, {...}
	for i = 1, #path - 1 do menu = self:find(menu, path[i]).menuList end
	local entry = self:find(menu, path[#path])
	assert(not entry.disabled, path[#path] .. " is disabled")
	entry.func({checked = entry.checked}, entry.arg1, entry.arg2)
end

function Game:chooseShift(...)
	self.shift = true
	self:choose(...)
	self.shift = nil
end

-- a click on a button; that of a check box or of a tab changes its mark before the addon hears of it
function Game:press(frame, button)
	assert(frame:IsEnabled() == 1, "the button is disabled")
	if frame._mark then frame:SetChecked(not frame:GetChecked()) end
	run(frame, "OnClick", button or "LeftButton")
end

function Game:view(second) return (second and self.env.TalentedAltFrame or self.env.TalentedFrame).view end
function Game:edit() self:press(self.env.TalentedFrame.checkbox) end
function Game:editing() return self.env.TalentedFrame.checkbox:GetChecked() == 1 end

function Game:click(tab, index, button) self:press(self:view():GetUIElement(tab, index), button) end

-- the button that takes the last change back: whether it is there, and a click on it
function Game:mayUndo() return self.env.TalentedFrame.bundo:IsShown() end
function Game:undo()
	assert(self:mayUndo(), "there is nothing to take back")
	self:press(self.env.TalentedFrame.bundo)
end

-- drags a window there; whether it could be dragged
function Game:drag(frame, anchor, x, y)
	if not frame:GetScript("OnMouseDown") then return false end
	run(frame, "OnMouseDown")
	frame._point = {anchor, self.env.UIParent, anchor, x, y}
	run(frame, "OnMouseUp")
	return true
end

-- what Escape closes
function Game:escape()
	for _, name in ipairs(self.env.UISpecialFrames) do self.env[name]:Hide() end
end

-- the last line of what the mouse shows over a talent
function Game:tooltip(tab, index, second)
	run(self:view(second):GetUIElement(tab, index), "OnEnter")
	local lines = self.env.GameTooltip._lines
	return lines[#lines]
end

function Game:pressAlt(down)
	self.alt = down
	self:fire("MODIFIER_STATE_CHANGED", "LALT", down and 1 or 0)
end

-- the numbers the window shows: the points in a tree, or the rank of the target
-- or of the compared template beside a talent
function Game:shown(tab) return tonumber(self:view():GetUIElement(tab).name:GetText():match("%((%d+)%)")) end
function Game:shownBeside(tab, index)
	local beside = self:view():GetUIElement(tab, index).beside
	return beside and beside:IsShown() and beside:GetText() or nil
end
-- what the line above the talents says about the comparison, nothing if there is none
function Game:comparison()
	local line = self.env.TalentedFrame.compared
	return line:IsShown() and line.text:GetText() or nil
end
-- the warning at the bottom, nothing if there is none
function Game:note()
	local line = self.env.TalentedFrame.note
	return line:IsShown() and line.text:GetText() or nil
end
function Game:heading() return self.env.TalentedFrame.targetname:GetText() end

function Game:accept(text)
	local dialog = assert(self.dialog, "no question is open")
	self.dialog = nil
	dialog.wideEditBox:SetText(text)
	dialog.editBox:SetText(text)
	self.env.StaticPopupDialogs[dialog.which].OnAccept(dialog)
end

-- "Apply template" and yes to the question, if there is one; command is for /talented apply
function Game:apply(command)
	self.dialog = nil
	if command then
		self.talented.options.args.apply.set(nil, command)
	else
		self:choose("Actions", "Apply template")
	end
	if self.dialog then self:accept() end
end

function Game:import(url)
	self:choose("Actions", "Import template ...")
	self:accept(url)
end

-- a saved template; the class matters only if several have one of that name
function Game:template(name, class)
	local Saved = self.talented.Saved
	return class and Saved:Get(class, name) or not class and Saved:Named(name)[1] or nil
end

function Game:templates()
	local names = {}
	for _, templates in pairs(self.talented.Saved.templates) do
		for name in pairs(templates) do names[#names + 1] = name end
	end
	table.sort(names)
	return names
end

-- a click on a slot of the glyph window, and the choice in its menu
function Game:slot(id) return self.env.TalentedGlyphs.glyphs[id] end
function Game:chooseGlyph(id, name)
	self.menu = nil
	self:press(self:slot(id))
	if not self.menu then return false end
	local entry = self:find(self.menu, name)
	assert(not entry.disabled, name .. " is disabled")
	entry.func({checked = entry.checked}, entry.arg1, entry.arg2)
	return true
end

-- the names in the glyph window, slot by slot
function Game:glyphNames()
	local names = {}
	for id, slot in ipairs(self.env.TalentedGlyphs.glyphs) do names[id] = slot.name:GetText() end
	return names
end

-- what the mouse shows over a slot, line by line
function Game:glyphTooltip(id)
	run(self:slot(id), "OnEnter")
	return self.env.GameTooltip._lines
end

-- puts a glyph into a slot of the active spec, or takes it out
function Game:inscribe(id, spell)
	self.glyphs[self.active] = self.glyphs[self.active] or {}
	self.glyphs[self.active][id] = spell
	self:fire(spell and "GLYPH_ADDED" or "GLYPH_REMOVED", id)
end

-- whether a line in the menu can be chosen
function Game:offers(button, ...)
	local frame = self.env.TalentedFrame
	self:press(button == "Actions" and frame.bactions or frame.bmode)
	return not self:find(self.menu, (...)).disabled
end

-- the text beside a template in the menu
function Game:menuText(...)
	self:press(self.env.TalentedFrame.bmode)
	local menu, path = self.menu, {...}
	for i = 1, #path - 1 do menu = self:find(menu, path[i]).menuList end
	return plain(self:find(menu, path[#path]).text)
end

-- a new template of the class with that name, opened and filled by clicks: build{{1, 3, 5}} puts
-- 5 points into the third talent of the first tree
function Game:build(name, clicks, class)
	self:choose("Actions", "New Template", class or self.class)
	self:rename(name)
	if not self:editing() then self:edit() end
	for _, click in ipairs(clicks or {}) do
		for _ = 1, click[3] do self:click(click[1], click[2]) end
	end
end

-- types a name into the field above the shown template, but does not press Enter yet
function Game:type(name)
	local edit = self.env.TalentedFrame.editname
	edit:SetFocus()
	edit:SetText(name)
	return edit
end

function Game:rename(name) run(self:type(name), "OnEnterPressed") end

-- inspects a player: {name = "Bob", class = "MAGE", ranks = ...}
function Game:inspect(player)
	self.inspected, self.env.InspectFrame = player, {unit = "target"}
	player.free = 0
	self:fire("INSPECT_TALENT_READY")
end

-- a random build that keeps the rules, as ranks[tab][index]
function Game:random(class, count)
	local owner = {class = class, free = count, ranks = self:empty(class)}
	local trees = self:trees(class)
	for _ = 1, count * 20 do
		local tab = math.random(#trees)
		local index = math.random(#trees[tab])
		local twin = trees[tab][index].twin
		if not twin or twin > index then self:learn(owner, tab, index) end
	end
	return owner.ranks
end

-- random glyphs, glyphs[slot] = spell; some slots are empty
function Game:randomGlyphs(class)
	local Glyphs, glyphs = self.talented.Glyphs, {}
	for slot, kind in ipairs(Glyphs.SLOTS) do
		local list = Glyphs.Of(class, kind)
		if math.random(4) > 1 then glyphs[slot] = list[math.random(#list)] end
	end
	return Glyphs.Copy(class, glyphs)
end

-- ends a call that would never end, as an error
function wow.limit(func)
	local count = 0
	debug.sethook(function()
		count = count + 1
		if count > 3000 then
			debug.sethook()
			error("the game hangs", 0)
		end
	end, "", 1000)
	local ok, err = pcall(func)
	debug.sethook()
	if not ok then error(err, 0) end
end

return wow
