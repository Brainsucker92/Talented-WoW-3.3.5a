local Talented = _G.Talented

-------------------------------------------------------------------------------
-- Edits.lua
--
-- Changes the ranks of a template the way the player wants it, and takes that back
-- step by step. The steps are known until the end of the session, for every template
-- on its own; nothing of them is saved. Whether a change is allowed is decided in
-- Display.lua.
--

do
	local ipairs, unpack, remove = ipairs, unpack, table.remove

	local Edits = {}
	Talented.Edits = Edits

	-- The steps of each template, the last one at the end: the number of the tree and
	-- its ranks before and after. They go with the template.
	local steps = setmetatable({}, {__mode = "k"})

	local function add_step(template, tab, before)
		steps[template] = steps[template] or {}
		table.insert(steps[template], {tab = tab, before = before, after = {unpack(template[tab])}})
	end

	function Edits.SetRank(template, tab, index, rank)
		local before = {unpack(template[tab])}
		template[tab][index] = rank
		add_step(template, tab, before)
	end

	-- takes all points out of a tree
	function Edits.ClearTree(template, tab)
		local before = {unpack(template[tab])}
		for index in ipairs(before) do
			template[tab][index] = 0
		end
		add_step(template, tab, before)
	end

	-- Whether there is a step that can be taken back. Other things change a template
	-- too: it is repaired, the pet has other twins, the player is inspected again. What
	-- was done before that stays.
	function Edits.CanUndo(template)
		local list = steps[template]
		local step = list and list[#list]
		if not step then return false end
		for index, rank in ipairs(step.after) do
			if template[step.tab][index] ~= rank then
				return false
			end
		end
		return true
	end

	-- takes the last step back, if that is possible
	function Edits.Undo(template)
		if not Edits.CanUndo(template) then return end
		local step = remove(steps[template])
		for index, rank in ipairs(step.before) do
			template[step.tab][index] = rank
		end
		Talented.Template.Fit(template) -- the pet may have another twin now
	end
end
