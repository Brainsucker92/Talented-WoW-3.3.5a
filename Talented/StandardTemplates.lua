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

	-- Name, ranks and glyphs, in the order of the menu. The ranks are written like in the
	-- links of the talent calculator of Wowhead: one digit for every talent, a dash between
	-- the trees, and no zeros at the end of a tree. The glyphs are three major and three
	-- minor ones, 0 where the choice is up to the player.
	local BUILDS = {
		DEATHKNIGHT = {
			{"PvE DPS: Frost", "-32002350352203012300033101351-230200305003",
				"58647 58671 63334 60200 59309 58640"},
			{"PvE DPS: Unholy", "-320050500002-2302203350032150000150003133151",
				"58686 63333 58631 60200 59309 58640"},
			{"PvE Tank: Blood", "005512153330030320102013-3050505000023-005",
				"58676 63334 0 60200 59309 58640"},
			{"PvP DPS: Unholy", "-320050510002-2301223350002150230101213103151",
				"63333 58623 58686 58677 59309 60200"}
		},
		DRUID = {
			{"PvE DPS: Balance", "5102203115331303213305311231--205003012",
				"54828 54830 62080 57855 57857 62135"},
			{"PvE DPS: Feral Cat", "-503202132322010053120230310511-205503012",
				"54815 54818 63055 57855 59219 57857"},
			{"PvE Healer: Restoration", "05320001--230023312131502531253313051",
				"62970 54824 62971 57857 57855 59219"},
			{"PvE Tank: Feral Bear", "-503232132322010353120300313511-20350001",
				"54811 54810 65243 57858 57862 57855"},
			{"PvP DPS: Balance", "5532200120331033213034011231--230033312",
				"54832 54828 54830 57862 57855 59219"},
			{"PvP DPS: Feral Cat", "-530202132320212053123033310511-00550101",
				"54815 54818 63055 59219 57862 57855"},
			{"PvP Healer: Restoration", "053200012--230033312031500531353013251",
				"63057 54824 54754 59219 57855 57862"}
		},
		HUNTER = {
			{"PvE DPS: Marksmanship", "502-035335131030013233035031051-5000002",
				"56832 63065 56826 57903 57870 57866"},
			{"PvE DPS: Survival", "-005305101-5000032500033330531135301331",
				"63066 63068 63067 57903 57870 57866"},
			{"PvP DPS: Marksmanship", "-005305131230213233135231051-23003020102",
				"56824 56832 56844 57903 57870 57902"}
		},
		MAGE = {
			{"PvE DPS: Arcane", "230005130100330150323132505321-03-023023001",
				"62210 56363 56382 57924 57925 57926"},
			{"PvE DPS: Fire (FFB)", "-2305032012303331053120311351-023303031",
				"61205 56382 63091 62126 57924 57925"},
			{"PvE DPS: Fire (Fireball)", "23000503110003-0055032012303330053120300351",
				"56368 56382 63091 57926 57924 57925"},
			{"PvP DPS: Frost", "23032022010203--3533203111203100232102231151",
				"63095 56380 56375 57924 57926 57927"}
		},
		PALADIN = {
			{"PvE DPS: Retribution", "050501-05-05232051203331302133231331",
				"54922 54938 56416 57947 57955 57958"},
			{"PvE Healer: Holy", "50350150021013053100515221-50023131203",
				"54937 54940 63218 57955 57947 0"},
			{"PvE Tank: Protection", "-05005135200132311333312321-521022012003",
				"54922 63223 56416 57955 57947 0"},
			{"PvP DPS: Retribution", "-1532013022-05230250203331322133201321",
				"54922 63225 54931 57958 57937 57979"},
			{"PvP Healer: Holy", "50332150300013050133315221-5032013122",
				"63224 54943 54931 57955 57937 57947"}
		},
		PRIEST = {
			{"PvE DPS: Shadow", "05032031--325023051223010223152301351",
				"55689 55687 63229 58228 58009 57987"},
			{"PvE Healer: Discipline", "0503203130300512331313231251-20450103",
				"63235 55672 55680 58228 57987 58009"},
			{"PvE Healer: Holy", "05032031103-234501032002151530000331351",
				"55675 55680 63231 58228 57987 58009"},
			{"PvP DPS: Shadow", "50332031003--005323221223112203102311351",
				"63229 55672 55684 58009 58228 57987"},
			{"PvP Healer: Discipline", "5033003133320512331013211251-20305103",
				"63235 63248 55672 58228 58009 57986"}
		},
		ROGUE = {
			{"PvE DPS: Assassination", "005303104352100520103331051-005005003-502",
				"63268 63249 63256 58032 58038 58033"},
			{"PvE DPS: Combat", "00532000514-0252051000035015223100501251",
				"63256 63252 63254 58033 58038 58032"},
			{"PvP DPS: Assassination", "005023105242102522100331-004-032023203032012",
				"63268 56805 63256 58032 58038 58039"},
			{"PvP DPS: Subtlety", "3022031-3-5320222030322121040135231251",
				"56819 63253 56805 58038 58032 58039"}
		},
		SHAMAN = {
			{"PvE DPS: Elemental", "0533001523213351322301351-005050031",
				"55453 63280 55451 58063 62132 58059"},
			{"PvE DPS: Enhancement", "053030152-30305003105021333031131131051",
				"55446 55450 55451 58057 58059 58055"},
			{"PvE Healer: Restoration", "-0050503-50005331335310501122331251",
				"55437 63279 55439 58063 58059 58057"},
			{"PvP DPS: Elemental", "0533051503213051322331351-023212001",
				"63270 55454 63298 58063 59289 58057"},
			{"PvP DPS: Enhancement", "0503351-02305203105001333211131231251",
				"55442 63298 63271 58063 59289 58057"},
			{"PvP Healer: Restoration", "-023242301-50032331330313501120331251",
				"63298 63279 55440 58063 59289 58057"}
		},
		WARLOCK = {
			{"PvE DPS: Affliction", "2350002030023510253500331151--550000051",
				"63320 70947 63302 58070 58079 58094"},
			{"PvE DPS: Demonology", "-003203301135202530135221351-55000005",
				"63320 70947 56246 58070 58079 58094"},
			{"PvE DPS: Destruction", "-03310030003-05203205220231051335131351",
				"56235 56242 63320 58070 58079 58094"},
			{"PvP DPS: Affliction", "0350002131023411253502301151-2032003011302",
				"70947 56216 63310 58070 58080 0"}
		},
		WARRIOR = {
			{"PvE DPS: Arms", "3022032123335100202012213231251-305033",
				"58385 58368 58367 68164 58098 58096"},
			{"PvE DPS: Fury", "30202300233-325003005500310053120501351",
				"58370 58357 58385 58097 68164 58096"},
			{"PvE Tank: Protection", "3500200023-302-053351225000012521030113321",
				"58375 63326 58388 58097 58098 68164"},
			{"PvE Tank: Protection (Cleave)", "05-320503-053351225200210521030113321",
				"58366 63325 58356 58097 58098 68164"},
			{"PvP DPS: Arms", "3020332023335100232212013231251-3250001",
				"63324 58372 58368 58097 58098 58096"}
		}
	}

	-- what was called differently in a release; targets and macros still have the old name
	local RENAMED = {["PvE DPS: Fire"] = "PvE DPS: Fire (Fireball)"}

	local function read(class, name, digits, glyphs)
		local template = Talented.Template.New(class)
		template.kind, template.name = "standard", name
		for tab, ranks in ipairs{strsplit("-", digits)} do
			for index = 1, #ranks do
				template[tab][index] = tonumber(ranks:sub(index, index))
			end
		end
		for index, spell in ipairs{strsplit(" ", glyphs)} do
			if spell ~= "0" then
				Talented.Glyphs.Set(template, Talented.Glyphs.ORDER[index], tonumber(spell))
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
				templates[class][index] = read(class, unpack(build))
			end
		end
		return templates[class]
	end

	-- nothing if there is none of this name (any more)
	function Standard:Get(class, name)
		name = RENAMED[name] or name
		for _, template in ipairs(self:Of(class)) do
			if template.name == name then
				return template
			end
		end
	end
end
