local Talented = _G.Talented
local L = LibStub("AceLocale-3.0"):GetLocale("Talented")

-------------------------------------------------------------------------------
-- Window.lua
--
-- What all windows of Talented have in common: they can be dragged and locked, the
-- profile remembers both, and they close with Escape or with the button in the
-- corner, whose right click has the lock. What a window shows is up to the others.
--

do
	local ipairs = ipairs

	local Window = {}
	Talented.Window = Window
	local windows = {}

	-- anchor, anchorTo, x, y: the place, nothing if it was never dragged; locked
	local function get_settings(frame)
		local settings, name = Talented.db.profile.framepos, frame:GetName()
		settings[name] = settings[name] or {}
		return settings[name]
	end

	-- a window that has more to do while it is dragged has methods of these names
	local function start_dragging(frame)
		if frame.OnMouseDown then
			frame:OnMouseDown()
		end
		frame:StartMoving()
	end

	local function stop_dragging(frame)
		frame:StopMovingOrSizing()
		local settings, _ = get_settings(frame)
		settings.anchor, _, settings.anchorTo, settings.x, settings.y = frame:GetPoint(1)
		if frame.OnMouseUp then
			frame:OnMouseUp()
		end
	end

	local function apply_lock(frame)
		local movable = not get_settings(frame).locked
		frame:SetMovable(movable)
		frame:SetScript("OnMouseDown", movable and start_dragging or nil)
		frame:SetScript("OnMouseUp", movable and stop_dragging or nil)
	end

	local function apply_settings(frame)
		local settings = get_settings(frame)
		frame:ClearAllPoints()
		if settings.anchor then
			frame:SetPoint(settings.anchor, UIParent, settings.anchorTo, settings.x, settings.y)
		else
			frame:SetPoint "CENTER"
		end
		apply_lock(frame)
	end

	local function make_texture(button, path, blend)
		local texture = button:CreateTexture()
		texture:SetTexture(path)
		texture:SetAllPoints(button)
		if blend then
			texture:SetBlendMode(blend)
		end
		return texture
	end

	local function close_clicked(self, button)
		local frame = self:GetParent()
		if button == "LeftButton" then
			HideUIPanel(frame)
			return
		end
		local locked = get_settings(frame).locked
		Talented.Menus.Open({{
			text = L["Lock frame"],
			checked = locked,
			func = function()
				get_settings(frame).locked = not locked or nil
				apply_lock(frame)
			end
		}}, self)
	end

	function Window.SetShown(widget, shown)
		if shown then
			widget:Show()
		else
			widget:Hide()
		end
	end

	local function add_close_button(frame)
		local close = CreateFrame("Button", nil, frame)
		close:SetNormalTexture(make_texture(close, "Interface\\Buttons\\UI-Panel-MinimizeButton-Up"))
		close:SetPushedTexture(make_texture(close, "Interface\\Buttons\\UI-Panel-MinimizeButton-Down"))
		close:SetHighlightTexture(make_texture(close, "Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD"))
		close:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		close:SetScript("OnClick", close_clicked)
		close:SetSize(32, 32)
		close:SetPoint("TOPRIGHT", 1, 0)
		frame.close = close
	end

	-- A new window, hidden and empty, at the place where the player left it. The
	-- profile knows it by its name.
	function Window.New(name)
		local frame = CreateFrame("Frame", name, UIParent)
		frame:Hide()
		frame:SetFrameStrata("DIALOG")
		frame:EnableMouse(true)
		frame:SetToplevel(true)
		frame:SetClampedToScreen(true)
		add_close_button(frame)
		apply_settings(frame)
		windows[#windows + 1] = frame
		UISpecialFrames[#UISpecialFrames + 1] = name
		return frame
	end

	-- a check box with a label to its right
	function Window.NewCheckBox(frame)
		local box = CreateFrame("Checkbutton", nil, frame)
		box:SetSize(20, 20)
		local label = box:CreateFontString(nil, "BACKGROUND", "GameFontNormal")
		label:SetJustifyH("LEFT")
		label:SetSize(400, 20)
		label:SetPoint("LEFT", box, "RIGHT", 1, 1)
		box.label = label
		box:SetNormalTexture(make_texture(box, "Interface\\Buttons\\UI-CheckBox-Up"))
		box:SetPushedTexture(make_texture(box, "Interface\\Buttons\\UI-CheckBox-Down"))
		box:SetDisabledTexture(make_texture(box, "Interface\\Buttons\\UI-CheckBox-Check-Disabled"))
		box:SetCheckedTexture(make_texture(box, "Interface\\Buttons\\UI-CheckBox-Check"))
		box:SetHighlightTexture(make_texture(box, "Interface\\Buttons\\UI-CheckBox-Highlight", "ADD"))
		box:SetFrameLevel(frame:GetFrameLevel() + 2)
		return box
	end

	-- what the mouse shows over the button or field; another text goes into its field
	-- "tooltip", without one there is nothing to show
	function Window.AddTooltip(widget, text)
		widget.tooltip = text
		widget:SetScript("OnEnter", function(self)
			if self.tooltip then
				GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
				GameTooltip:SetText(self.tooltip, nil, nil, nil, nil, 1)
			end
		end)
		widget:SetScript("OnLeave", function(self)
			if GameTooltip:IsOwned(self) then
				GameTooltip:Hide()
			end
		end)
	end

	-- another profile has other places and locks
	function Window.ProfileChanged()
		for _, frame in ipairs(windows) do
			apply_settings(frame)
		end
	end
end
