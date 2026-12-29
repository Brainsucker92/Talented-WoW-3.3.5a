local Talented = _G.Talented
local L = LibStub("AceLocale-3.0"):GetLocale("Talented")

-------------------------------------------------------------------------------
-- SavedTemplates.lua
--
-- The templates that outlive the session, by name. The saved variables hold them
-- as text; they are read once at login and written once at logout, and nobody
-- else looks into them.
--

do
	local pairs, type = pairs, type

	local Saved = {}
	Talented.Saved = Saved

	local function read(value)
		local Template = Talented.Template
		if type(value) == "string" then
			return Template.FromText(value)
		elseif type(value) ~= "table" then
			return
		elseif value.code then
			return Template.FromText(value.code)
		end
		local template = Template.Copy(value)
		if template then
			Template.Fit(template)
		end
		return template
	end

	-- texts: the table in the saved variables. Returns the names of those that
	-- cannot be read; they stay in there as they are.
	function Saved:Load(texts)
		self.texts, self.templates, self.damaged = texts, {}, {}
		local names = {}
		for name, value in pairs(texts) do
			local template = read(value)
			if template then
				template.kind, template.name = "saved", name
				self.templates[name] = template
			else
				self.damaged[name] = true
				names[#names + 1] = name
			end
		end
		table.sort(names)
		return names
	end

	function Saved:Save()
		local texts = {}
		for name, template in pairs(self.templates) do
			texts[name] = Talented.Template.ToText(template)
		end
		for name in pairs(self.texts) do
			if not self.damaged[name] then
				self.texts[name] = nil
			end
		end
		for name, text in pairs(texts) do
			self.texts[name] = text
		end
	end

	function Saved:Get(name)
		return self.templates[name]
	end

	-- whether there is one of this name that can't be read
	function Saved:IsDamaged(name)
		return self.damaged[name] == true
	end

	-- for name, template in Saved:Each() do
	function Saved:Each()
		return pairs(self.templates)
	end

	local function is_free(self, name)
		return not self.templates[name] and not self.damaged[name]
	end

	-- saves the template under this name, or with a number behind it
	function Saved:Add(template, name)
		local count = 0
		template.kind, template.name = "saved", name
		while not is_free(self, template.name) do
			count = count + 1
			template.name = L["%s (%d)"]:format(name, count)
		end
		self.templates[template.name] = template
		return template
	end

	-- whether the template got the name
	function Saved:Rename(template, name)
		if type(name) ~= "string" or name == "" or not is_free(self, name) then return end
		self.templates[template.name] = nil
		template.name = name
		self.templates[name] = template
		return true
	end

	function Saved:Remove(template)
		self.templates[template.name] = nil
	end
end
