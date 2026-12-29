-- The glyph window.
local check = require("check")
local wow = require("wow")

local MAJOR, MINOR = 1, 2

local function open(options)
	local game = wow.new(options)
	game.talented:ToggleGlyphFrame()
	return game, game.env.TalentedGlyphs
end

-- how bright the slots are over that time, frame by frame: result[slot] = {alpha, ...}
local function watch(window, seconds)
	local result = {}
	for id, slot in ipairs(window.glyphs) do
		result[id] = {}
		for frame = 1, seconds * 50 do
			slot._scripts.OnUpdate(slot, 1 / 50)
			result[id][frame] = slot.background:GetAlpha()
		end
	end
	return result
end

local function range(alphas)
	local low, high, jump = 1, 0, 0
	for i, alpha in ipairs(alphas) do
		low, high = math.min(low, alpha), math.max(high, alpha)
		if i > 1 then jump = math.max(jump, math.abs(alpha - alphas[i - 1])) end
	end
	return low, high, jump
end

local function pulses(window)
	local result = {}
	for id, alphas in ipairs(watch(window, 5)) do
		local low, high, jump = range(alphas)
		result[id] = low < 0.45 and high > 0.95
		check.eq(jump < 0.1, true, "slot " .. id .. " flickers")
	end
	return result
end

check.test("an empty slot that takes the glyph pulses, the others do not", function()
	local game, window = open()
	game.glyphs[1] = {[4] = 100}
	window:Update()
	check.eq(pulses(window), {false, false, false, false, false, false})
	game.glyphInHand = MAJOR
	check.eq(pulses(window), {true, false, false, false, false, true})
	game.glyphInHand = MINOR
	check.eq(pulses(window), {false, true, true, false, true, false})
end)

check.test("a slot is calm again once the glyph is put away", function()
	local game, window = open()
	game.glyphInHand = MAJOR
	watch(window, 0.5)
	check.eq(window.glyphs[1].highlight:IsShown(), true)
	game.glyphInHand = nil
	local low = range(watch(window, 0.5)[1])
	check.eq({low, window.glyphs[1].highlight:IsShown()}, {1, false})
end)

check.test("slots of the inactive spec do not pulse, a click does nothing there", function()
	local game, window = open{free = {5, 5}}
	game:press(window.checkbox)
	check.eq(window.group, 2)
	game.glyphInHand = MAJOR
	check.eq(pulses(window), {false, false, false, false, false, false})
end)

check.test("the check box tells whether the other spec is shown, whatever the option for a change of spec", function()
	for policy, expected in pairs{
		-- the shown spec and the mark after a change from spec 1 to 2, and back again
		keep = {{1, 1}, {1, nil}},
		swap = {{2, nil}, {1, nil}},
		active = {{2, nil}, {1, nil}},
	} do
		local game, window = open{free = {5, 5}, profile = {glyph_on_talent_swap = policy}}
		check.eq({window.group, window.checkbox:GetChecked()}, {1, nil})
		for change, group in ipairs{2, 1} do
			game.env.SetActiveTalentGroup(group)
			check.eq({window.group, window.checkbox:GetChecked()}, expected[change], policy .. " " .. change)
		end
	end
end)

check.test("a glyph that changes while the window is closed is there when it opens again", function()
	local game, window = open()
	check.eq(window.glyphs[1].glyph:IsShown(), false)
	game.talented:ToggleGlyphFrame()
	check.eq(window:IsShown(), false)
	game.glyphs[1] = {100}
	game:fire("GLYPH_ADDED", 1)
	game.talented:ToggleGlyphFrame()
	check.eq({window:IsShown(), window.glyphs[1].glyph:IsShown()}, {true, true})
end)

check.test("a glyph that is used brings up the active spec", function()
	local game, window = open{free = {5, 5}}
	game:press(window.checkbox)
	check.eq(window.group, 2)
	game:fire("USE_GLYPH")
	check.eq({window.group, window.checkbox:GetChecked(), window:IsShown()}, {1, nil, true})
	game.talented:ToggleGlyphFrame()
	game:fire("USE_GLYPH")
	check.eq({window.group, window:IsShown()}, {1, true})
end)
