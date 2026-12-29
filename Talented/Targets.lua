local Talented = _G.Talented

-------------------------------------------------------------------------------
-- Targets.lua
--
-- Which saved template is the target of a spec or of a pet, for all characters.
-- Here a target is the template itself and not its name: under a new name it stays
-- the target, and once it is deleted it is none any more, without anybody having
-- to say so. The saved variables hold the names; they are read once at login and
-- written once at logout, and nobody else looks into them.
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

	local function is_saved(template)
		return Talented.Saved:Get(template.name) == template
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
					local target = Talented.Saved:Get(name)
					if target then
						targets[upgrade_owner(owner, target)] = target
					elseif Talented.Saved:IsDamaged(name) then
						targets[owner] = name -- perhaps it can be read again one day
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
				if type(target) == "string" then
					names[owner] = target
				elseif is_saved(target) then
					names[owner] = target.name
				end
			end
		end
	end

	-- the target of the spec or the pet that goes with the template, if there is one
	function Targets:Get(template)
		local target = self.own[find_owner(template)]
		if type(target) == "table" and is_saved(target) and target.class == template.class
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

	-- makes the saved template the target of the spec or the pet that could learn it now
	function Targets:Set(template)
		set(self, template, template)
	end

	-- the spec or the pet that goes with the template has no target any more
	function Targets:Clear(template)
		set(self, template, nil)
	end
end
