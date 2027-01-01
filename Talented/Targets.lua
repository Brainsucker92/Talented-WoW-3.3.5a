local Talented = _G.Talented

-------------------------------------------------------------------------------
-- Targets.lua
--
-- Which saved or standard template is the target of a spec or of a pet, for all
-- characters.
-- Here a target is the template itself and not its name: under a new name it stays
-- the target, and once it is deleted it is none any more, without anybody having
-- to say so. The saved variables hold the names, together with the class if the name
-- alone is not enough; they are read once at login and written once at logout, and
-- nobody else looks into them.
--

do
	local pairs, type = pairs, type

	local Targets = {}
	Talented.Targets = Targets

	-- A spec is known by its number, a pet by its class and name. This is the one
	-- that goes with the template: whose talents it shows, or who could learn it now.
	local function find_owner(template)
		local learner = Talented.Learner.Fitting(template)
		if learner then
			return learner.pet and learner.class .. ":" .. learner.name or learner.group
		end
	end

	-- a saved template may have been deleted
	local function exists(template)
		return template.kind == "standard" or Talented.Saved:Get(template.class, template.name) == template
	end

	-- what the saved variables hold of a target
	local function to_name(target)
		if target.kind == "standard" then
			return {class = target.class, standard = target.name}
		elseif #Talented.Saved:Named(target.name) > 1 then
			return {class = target.class, saved = target.name}
		end
		return target.name
	end

	local function from_name(name)
		if type(name) ~= "table" then
			return Talented.Saved:Named(name)[1]
		elseif name.saved then
			return Talented.Saved:Get(name.class, name.saved)
		end
		return name.class and Talented.Standard:Get(name.class, name.standard)
	end

	-- a pet used to be known by its name alone
	local function upgrade_owner(owner, target)
		if type(owner) == "string" and not owner:find(":", 1, true) then
			return target.class .. ":" .. owner
		end
		return owner
	end

	-- chars: the saved variables of all characters, own: those of this one
	function Targets:Load(chars, own)
		self.chars = {}
		for _, char in pairs(chars) do
			if char.targets then
				local targets = {}
				for owner, name in pairs(char.targets) do
					local target = from_name(name)
					if target then
						targets[upgrade_owner(owner, target)] = target
					elseif Talented.Saved:IsDamaged(type(name) == "table" and name.saved or name) then
						targets[owner] = {damaged = name} -- perhaps it can be read again one day
					end
				end
				self.chars[char.targets] = targets
			end
		end
		self.own = self.chars[own.targets]
	end

	function Targets:Save()
		for names, targets in pairs(self.chars) do
			wipe(names)
			for owner, target in pairs(targets) do
				if target.damaged then
					names[owner] = target.damaged
				elseif exists(target) then
					names[owner] = to_name(target)
				end
			end
		end
	end

	-- the target of the spec or the pet that goes with the template, if there is one
	function Targets:Get(template)
		local target = self.own[find_owner(template)]
		if target and not target.damaged and exists(target) and target.class == template.class
			and Talented.Rules.IsValid(target) then
			return target
		end
	end

	-- without an owner nothing happens: the pet may be gone since the menu was opened
	local function set(self, template, target)
		local owner = find_owner(template)
		if owner then
			self.own[owner] = target
		end
	end

	-- makes the template the target of the spec or the pet that could learn it now
	function Targets:Set(template)
		set(self, template, template)
	end

	-- the spec or the pet that goes with the template has no target any more
	function Targets:Clear(template)
		set(self, template, nil)
	end
end
