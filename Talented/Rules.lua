local Talented = _G.Talented

-------------------------------------------------------------------------------
-- Rules.lua
--
-- What the talent rules say about a template. A talent is open once enough
-- points are in the rows above it and the talent it requires is full. How many
-- points a build may have is no rule: that limit is an option of the player.
--

do
	local ipairs = ipairs

	local Rules = {}
	Talented.Rules = Rules

	-- a class of hunter pets has a single tree
	function Rules.IsPet(class)
		return #Talented.Trees.Of(class) == 1
	end

	-- the points a character has at the highest level
	function Rules.GetLimit(class)
		return Rules.IsPet(class) and 20 or Talented.max_talent_points
	end

	-- the points a tree needs before this talent opens
	local function get_tier(class, talent)
		return (talent.row - 1) * (Rules.IsPet(class) and 3 or 5)
	end

	-- the ranks may be of more talents than this client has, those do not count
	local function count(tree, ranks)
		local points = 0
		for index = 1, #tree do
			points = points + ranks[index]
		end
		return points
	end

	local function get_missing(class, tree, ranks, points, index)
		local tier, req = get_tier(class, tree[index]), tree[index].req
		if points >= tier then
			tier = nil
		end
		if req and ranks[req] >= #tree[req].ranks then
			req = nil
		end
		return tier, req
	end

	-- What keeps a talent from being open: the points its tree has to have, and the
	-- index of the talent that has to be full. Nothing for an open talent.
	function Rules.Missing(template, tab, index)
		local tree, ranks = Talented.Trees.Of(template.class)[tab], template[tab]
		return get_missing(template.class, tree, ranks, count(tree, ranks), index)
	end

	-- The number of the tree that is clearly ahead, by the rule the game has for its
	-- own talent window. Nothing if there is none.
	function Rules.MainTree(points)
		if #points < 3 then return end
		local main, total, low, high = 1, 0, points[1], points[1]
		for tab, value in ipairs(points) do
			total = total + value
			if value < low then
				low = value
			end
			if value > high then
				main, high = tab, value
			end
		end
		local middle = total - low - high
		if 3 * (middle - low) < 2 * (high - low) then
			return main
		end
	end

	-- Everything about a template at once:
	--   state[tab][index]  "unavailable", "empty", "available" (has points, but not
	--                      all) or "full"
	--   points[tab]        the points in a tree
	--   total              the points in all trees
	--   main               the number of the main tree, if there is one
	function Rules.Check(template)
		local class = template.class
		local result = {state = {}, points = {}, total = 0}
		for tab, tree in ipairs(Talented.Trees.Of(class)) do
			local ranks, state = template[tab], {}
			local points = count(tree, ranks)
			for index, talent in ipairs(tree) do
				local tier, req = get_missing(class, tree, ranks, points, index)
				if tier or req or talent.absent then
					state[index] = "unavailable"
				elseif ranks[index] >= #talent.ranks then
					state[index] = "full"
				else
					state[index] = ranks[index] == 0 and "empty" or "available"
				end
			end
			result.state[tab], result.points[tab] = state, points
			result.total = result.total + points
		end
		result.main = Rules.MainTree(result.points)
		return result
	end

	-- the first talent, from top to bottom, that should not have the points it has
	local function find_broken(class, tree, ranks)
		local points = 0
		for index, talent in ipairs(tree) do
			local rank = ranks[index]
			if rank ~= 0 then
				local tier, req = get_missing(class, tree, ranks, points, index)
				if tier or req or talent.absent or rank < 0 or rank > #talent.ranks then
					return index
				end
				points = points + rank
			end
		end
	end

	function Rules.IsValid(template)
		for tab, tree in ipairs(Talented.Trees.Of(template.class)) do
			if find_broken(template.class, tree, template[tab]) then
				return false
			end
		end
		return true
	end

	-- takes the points out of every talent that should not have them; whether there was one
	function Rules.Repair(template)
		local repaired = false
		for tab, tree in ipairs(Talented.Trees.Of(template.class)) do
			local broken = find_broken(template.class, tree, template[tab])
			while broken do
				template[tab][broken] = 0
				repaired = true
				broken = find_broken(template.class, tree, template[tab])
			end
		end
		return repaired
	end

	-- whether the template keeps the rules if this talent gets this rank
	function Rules.MayChange(template, tab, index, rank)
		local tree, ranks = Talented.Trees.Of(template.class)[tab], template[tab]
		local original = ranks[index]
		ranks[index] = rank
		local broken = find_broken(template.class, tree, ranks)
		ranks[index] = original
		return not broken
	end
end
