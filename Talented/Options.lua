local Talented = _G.Talented
local L = LibStub("AceLocale-3.0"):GetLocale("Talented")

Talented.max_talent_points = 71

Talented.defaults = {
	profile = {
		confirmlearn = true,
		level_cap = true,
		show_level_req = true,
		offset = 48,
		scale = 1,
		add_bottom_offset = true,
		framepos = {},
		glyph_on_talent_swap = "active"
	},
	global = {templates = {}},
	char = {targets = {}}
}

function Talented:SetOption(info, value)
	local name = info[#info]
	self.db.profile[name] = value
	local arg = info.arg
	if arg then self[arg](self) end
end

function Talented:GetOption(info)
	local name = info[#info]
	return self.db.profile[name]
end

function Talented:MustNotConfirmLearn()
	return not Talented.db.profile.confirmlearn
end

-- For a name that several classes have, the template that can be applied. One of
-- another class is refused later, with the reason.
local function find_template(name)
	local Saved, class, pet = Talented.Saved, select(2, UnitClass "player"), Talented.Learner.OfPet()
	return Saved:Get(class, name) or Talented.Standard:Get(class, name)
		or pet and Saved:Get(pet.class, name) or Saved:Named(name)[1]
end

Talented.options = {
	desc = L["Talented - Talent Editor"],
	type = "group",
	childGroups = "tab",
	handler = Talented,
	get = "GetOption",
	set = "SetOption",
	args = {
		options = {
			name = L["Options"],
			desc = L["General Options for Talented."],
			type = "group",
			order = 1,
			args = {
				header1 = {
					type = "header",
					name = L["General options"],
					order = 1
				},
				always_edit = {
					type = "toggle",
					name = L["Always edit"],
					desc = L["Always allow templates and the current build to be modified, instead of having to Unlock them first."],
					arg = "ResetMode",
					order = 2
				},
				confirmlearn = {
					type = "toggle",
					name = L["Confirm Learning"],
					desc = L["Ask for user confirmation before learning any talent."],
					order = 3
				},
				always_call_learn_talents = {
					type = "toggle",
					name = L["Always try to learn talent"],
					desc = L["Always call the underlying API when a user input is made, even when no talent should be learned from it."],
					disabled = "MustNotConfirmLearn",
					order = 4
				},
				level_cap = {
					type = "toggle",
					name = L["Talent cap"],
					desc = L["Restrict templates to a maximum of %d points."]:format(Talented.max_talent_points),
					arg = "UpdateViews",
					order = 5
				},
				show_level_req = {
					type = "toggle",
					name = L["Level restriction"],
					desc = L["Show the required level for the template, instead of the number of points."],
					arg = "UpdateViews",
					order = 6
				},
				hook_inspect_ui = {
					type = "toggle",
					name = L["Hook Inspect UI"],
					desc = L["Hook the Talent Inspection UI."],
					arg = "CheckHookInspectUI",
					order = 7
				},
				show_url_in_chat = {
					type = "toggle",
					name = L["Output URL in Chat"],
					desc = L["Directly outputs the URL in Chat instead of using a Dialog."],
					order = 8
				},
				header2 = {
					type = "header",
					name = L["Glyph frame options"],
					order = 10
				},
				glyph_on_talent_swap = {
					name = L["Glyph frame policy on spec swap"],
					desc = L["Select the way the glyph frame handle spec swaps."],
					type = "select",
					order = 11,
					width = "double",
					values = {
						keep = L["Keep the shown spec"],
						swap = L["Swap the shown spec"],
						active = L["Always show the active spec after a change"]
					}
				},
				header3 = {
					type = "header",
					name = L["Display options"],
					order = 12
				},
				offset = {
					type = "range",
					name = L["Icon offset"],
					desc = L["Distance between icons."],
					arg = "LayoutViews",
					order = 13,
					min = 42,
					max = 64,
					step = 1
				},
				scale = {
					type = "range",
					name = L["Frame scale"],
					desc = L["Overall scale of the Talented frame."],
					arg = "LayoutViews",
					order = 14,
					min = 0.5,
					max = 1.0,
					step = 0.01
				},
				add_bottom_offset = {
					type = "toggle",
					name = L["Add bottom offset"],
					desc = L["Add some space below the talents to show the bottom information."],
					arg = "LayoutViews",
					order = 15
				}
			}
		},
		apply = {
			name = "Apply",
			desc = "Apply the specified template",
			type = "input",
			dialogHidden = true,
			order = 99,
			set = function(_, name)
				local template = find_template(name)
				if not template then
					Talented:Print(L['Can not apply, unknown template "%s"'], name)
					return
				end
				Talented.MainWindow:SetTemplate(template)
				Talented:ApplyTemplate(template)
			end
		}
	}
}

function Talented:OpenOptionsFrame()
	LibStub("AceConfigDialog-3.0"):Open("Talented")
end

-- a profile from the time when only the main window had a place
function Talented:UpgradeProfile()
	local p = self.db.profile
	if p.point or p.offsetx or p.offsety then
		p.framepos.TalentedFrame = {
			anchor = p.point or "CENTER",
			anchorTo = p.point or "CENTER",
			x = p.offsetx or 0,
			y = p.offsety or 0
		}
		p.point, p.offsetx, p.offsety = nil, nil, nil
	end
end

-- everything that is open follows the new profile
function Talented:ProfileChanged()
	self:UpgradeProfile()
	self.Window.ProfileChanged()
	self:LayoutViews()
	self:ResetMode()
	self:CheckHookInspectUI()
end
