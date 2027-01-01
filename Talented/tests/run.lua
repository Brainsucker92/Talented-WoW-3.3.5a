-- Runs all tests outside the game:  lua5.1 tests/run.lua   (from the Talented folder)
-- or only some of them:              lua5.1 tests/run.lua target
package.path = "tests/?.lua;" .. package.path
local check = require("check")
local names = #arg > 0 and arg or { "files", "trees", "template", "learner", "rules", "allowed", "edits", "saved", "standard", "learned", "target", "compare", "windows", "display", "tooltip", "menus", "options", "glyphs", "glyphsets", "learning", "apply", "links", "sharing" }
for _, name in ipairs(names) do require("test_" .. name) end
print(("%d passed, %d failed"):format(check.passed, check.failed))
os.exit(check.failed == 0 and 0 or 1)
