local Talented = _G.Talented

-------------------------------------------------------------------------------
-- Allowed.lua
--
-- What the player may do with a template. That depends on its kind:
--   "spec"       what the character has learned in one of the two specs
--   "pet"        what the pet has learned
--   "saved"      a template of the player (see SavedTemplates.lua)
--   "standard"   a template that comes with Talented (see StandardTemplates.lua)
--   "inspected"  what another player had learned
--

do
	-- All that is allowed, as fields that are true:
	--   edit          change the ranks as one likes
	--   learn         spend real points on its talents
	--   activate      switch to this spec
	--   apply         learn all its talents at once
	--   rename, delete
	--   set_target    make it the target, clear_target: take the target away
	function Talented:GetAllowed(template)
		local kind, learner = template.kind, self.Learner.Fitting(template)
		if kind == "spec" or kind == "pet" then
			local active = learner ~= nil and learner:IsActive()
			return {
				learn = active,
				activate = kind == "spec" and not active,
				clear_target = self.Targets:Get(template) ~= nil
			}
		end
		local saved, standard = kind == "saved", kind == "standard"
		return {
			edit = not standard,
			rename = not standard,
			delete = saved,
			apply = learner ~= nil,
			set_target = (saved or standard) and learner ~= nil
		}
	end
end
