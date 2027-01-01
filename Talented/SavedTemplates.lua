local Talented = _G.Talented
local L = LibStub("AceLocale-3.0"):GetLocale("Talented")

-------------------------------------------------------------------------------
-- SavedTemplates.lua
--
-- The templates that outlive the session, by class and name: every class can have a
-- template of the same name. The saved variables hold them as text, or if they have
-- glyphs as a table with the text and the glyphs; they are read once at login and
-- written once at logout, and nobody else looks into them.
--

do
	local pairs, ipairs, type = pairs, ipairs, type

	local Saved = {}
	Talented.Saved = Saved

	local function read(value)
		local Template = Talented.Template
		if type(value) == "string" then
			return Template.FromText(value)
		elseif type(value) ~= "table" then
			return
		elseif value.code then
			local template = Template.FromText(value.code)
			if template then
				template.glyphs = Talented.Glyphs.Copy(template.class, value.glyphs)
			end
			return template
		end
		local template = Template.Copy(value)
		if template then
			Template.Fit(template)
		end
		return template
	end

	local function write(template)
		local text = Talented.Template.ToText(template)
		if not next(template.glyphs) then
			return text
		end
		return {code = text, glyphs = Talented.Glyphs.Copy(template.class, template.glyphs)}
	end

	-- Under a name there is usually one template, and only if several classes have one of
	-- that name a list of them.
	local function is_list(value)
		local first = type(value) == "table" and value[1]
		return type(first) == "string" or type(first) == "table" and first.code ~= nil
	end

	local function by_text(a, b)
		return (a.code or a) < (b.code or b)
	end

	local function put(self, template, name)
		local class = template.class
		self.templates[class] = self.templates[class] or {}
		self.templates[class][name] = template
		template.kind, template.name = "saved", name
	end

	-- texts: the table in the saved variables. Returns the names of those that
	-- cannot be read; they stay in there as they are.
	function Saved:Load(texts)
		self.texts, self.templates, self.damaged = texts, {}, {}
		local names = {}
		for name, value in pairs(texts) do
			local damaged = {}
			for _, text in ipairs(is_list(value) and value or {value}) do
				local template = read(text)
				if template and not self:Get(template.class, name) then
					put(self, template, name)
				else
					damaged[#damaged + 1] = text
				end
			end
			if #damaged > 0 then
				self.damaged[name] = damaged
				names[#names + 1] = name
			end
		end
		table.sort(names)
		return names
	end

	function Saved:Save()
		local lists = {}
		for _, templates in pairs(self.templates) do
			for name, template in pairs(templates) do
				lists[name] = lists[name] or {}
				table.insert(lists[name], write(template))
			end
		end
		for _, list in pairs(lists) do
			table.sort(list, by_text)
		end
		for name, damaged in pairs(self.damaged) do
			lists[name] = lists[name] or {}
			for _, text in ipairs(damaged) do
				table.insert(lists[name], text)
			end
		end
		wipe(self.texts)
		for name, list in pairs(lists) do
			self.texts[name] = #list > 1 and list or list[1]
		end
	end

	function Saved:Get(class, name)
		local templates = self.templates[class]
		return templates and templates[name]
	end

	-- the templates of this name, of whatever class, in no particular order
	function Saved:Named(name)
		local list = {}
		for _, templates in pairs(self.templates) do
			list[#list + 1] = templates[name]
		end
		return list
	end

	-- whether there is one of this name that can't be read
	function Saved:IsDamaged(name)
		return self.damaged[name] ~= nil
	end

	-- for name, template in Saved:Each(class) do
	function Saved:Each(class)
		return pairs(self.templates[class] or {})
	end

	-- nobody knows the class of a damaged one, so its name is taken for all of them
	local function is_free(self, class, name)
		return not self:Get(class, name) and not self.damaged[name]
	end

	-- saves the template under this name, or with a number behind it
	function Saved:Add(template, name)
		local count, free = 0, name
		while not is_free(self, template.class, free) do
			count = count + 1
			free = L["%s (%d)"]:format(name, count)
		end
		put(self, template, free)
		return template
	end

	-- whether the template got the name
	function Saved:Rename(template, name)
		if type(name) ~= "string" or name == "" or not is_free(self, template.class, name) then return false end
		self:Remove(template)
		put(self, template, name)
		return true
	end

	function Saved:Remove(template)
		self.templates[template.class][template.name] = nil
	end
end
