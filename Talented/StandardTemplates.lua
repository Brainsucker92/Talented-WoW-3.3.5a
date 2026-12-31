local Talented = _G.Talented

-------------------------------------------------------------------------------
-- StandardTemplates.lua
--
-- The templates that come with Talented: the usual builds of every class at level
-- 80, for each of its roles. They are the same for everybody and never change;
-- whoever wants another one takes a copy. Nothing of them is in the saved
-- variables.
--

do
	local ipairs, strsplit, tonumber = ipairs, strsplit, tonumber

	local Standard = {}
	Talented.Standard = Standard

	-- Name and ranks, in the order of the menu. The ranks are written like in the links
	-- of the talent calculator of Wowhead: one digit for every talent, a dash between
	-- the trees, and no zeros at the end of a tree.
	local BUILDS = {
		DEATHKNIGHT = {
			{"PvE DPS: Frost", "-32002350352203012300033101351-230200305003"},
			{"PvE DPS: Unholy", "-320050500002-2302203350032150000150003133151"},
			{"PvE Tank: Blood", "005512153330030320102013-3050505000023-005"},
			{"PvP DPS: Unholy", "-320050510002-2301223350002150230101213103151"}
		},
		DRUID = {
			{"PvE DPS: Balance", "5102203115331303213305311231--205003012"},
			{"PvE DPS: Feral Cat", "-503202132322010053120230310511-205503012"},
			{"PvE Healer: Restoration", "05320001--230023312131502531253313051"},
			{"PvE Tank: Feral Bear", "-503232132322010353120300313511-20350001"},
			{"PvP DPS: Balance", "5532200120331033213034011231--230033312"},
			{"PvP DPS: Feral Cat", "-530202132320212053123033310511-00550101"},
			{"PvP Healer: Restoration", "053200012--230033312031500531353013251"}
		},
		HUNTER = {
			{"PvE DPS: Marksmanship", "502-035335131030013233035031051-5000002"},
			{"PvE DPS: Survival", "-005305101-5000032500033330531135301331"},
			{"PvP DPS: Marksmanship", "-005305131230213233135231051-23003020102"}
		},
		MAGE = {
			{"PvE DPS: Arcane", "230005130100330150323132505321-03-023023001"},
			{"PvE DPS: Fire", "23000503110003-0055032012303330053120300351"},
			{"PvP DPS: Frost", "23032022010203--3533203111203100232102231151"}
		},
		PALADIN = {
			{"PvE DPS: Retribution", "050501-05-05232051203331302133231331"},
			{"PvE Healer: Holy", "50350150021013053100515221-50023131203"},
			{"PvE Tank: Protection", "-05005135200132311333312321-521022012003"},
			{"PvP DPS: Retribution", "-1532013022-05230250203331322133201321"},
			{"PvP Healer: Holy", "50332150300013050133315221-5032013122"}
		},
		PRIEST = {
			{"PvE DPS: Shadow", "05032031--325023051223010223152301351"},
			{"PvE Healer: Discipline", "0503203130300512331313231251-20450103"},
			{"PvE Healer: Holy", "05032031103-234501032002151530000331351"},
			{"PvP DPS: Shadow", "50332031003--005323221223112203102311351"},
			{"PvP Healer: Discipline", "5033003133320512331013211251-20305103"}
		},
		ROGUE = {
			{"PvE DPS: Assassination", "005303104352100520103331051-005005003-502"},
			{"PvE DPS: Combat", "00532000514-0252051000035015223100501251"},
			{"PvP DPS: Assassination", "005023105242102522100331-004-032023203032012"},
			{"PvP DPS: Subtlety", "3022031-3-5320222030322121040135231251"}
		},
		SHAMAN = {
			{"PvE DPS: Elemental", "0533001523213351322301351-005050031"},
			{"PvE DPS: Enhancement", "053030152-30305003105021333031131131051"},
			{"PvE Healer: Restoration", "-0050503-50005331335310501122331251"},
			{"PvP DPS: Elemental", "0533051503213051322331351-023212001"},
			{"PvP DPS: Enhancement", "0503351-02305203105001333211131231251"},
			{"PvP Healer: Restoration", "-023242301-50032331330313501120331251"}
		},
		WARLOCK = {
			{"PvE DPS: Affliction", "2350002030023510253500331151--550000051"},
			{"PvE DPS: Demonology", "-003203301135202530135221351-55000005"},
			{"PvE DPS: Destruction", "-03310030003-05203205220231051335131351"},
			{"PvP DPS: Affliction", "0350002131023411253502301151-2032003011302"}
		},
		WARRIOR = {
			{"PvE DPS: Arms", "3022032123335100202012213231251-305033"},
			{"PvE DPS: Fury", "30202300233-325003005500310053120501351"},
			{"PvE Tank: Protection", "3500200023-302-053351225000012521030113321"},
			{"PvP DPS: Arms", "3020332023335100232212013231251-3250001"}
		}
	}

	local function read(class, name, digits)
		local template = Talented.Template.New(class)
		template.kind, template.name = "standard", name
		for tab, ranks in ipairs{strsplit("-", digits)} do
			for index = 1, #ranks do
				template[tab][index] = tonumber(ranks:sub(index, index))
			end
		end
		return template
	end

	local templates = {}

	-- the templates of a class in the order of the menu; those of pets have none
	function Standard:Of(class)
		if not templates[class] then
			templates[class] = {}
			for index, build in ipairs(BUILDS[class] or {}) do
				templates[class][index] = read(class, build[1], build[2])
			end
		end
		return templates[class]
	end

	-- nothing if there is none of this name (any more)
	function Standard:Get(class, name)
		for _, template in ipairs(self:Of(class)) do
			if template.name == name then
				return template
			end
		end
	end
end
