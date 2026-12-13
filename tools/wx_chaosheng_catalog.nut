// Build-time index of live school assignments for the illustrated guide.
// Run from repository root with a standalone Squirrel 3 interpreter.
::Wuxia <- { Config = {} };
local directory = "mod_wuxia/mod_wuxia/";
foreach (path in ["manuals","wx_m4_manuals","manuals/wx_manuals_neigong","manuals/wx_manuals_qinggong",
	"manuals/wx_manuals_henglian","manuals/wx_manuals_sword_saber","manuals/wx_manuals_pole_fist",
	"manuals/wx_manuals_heavy_odd_ranged","manuals/wx_manuals_shanhai"])
	dofile(directory + "config/" + path + ".nut");
dofile(directory + "systems/wx_regalia.nut");
foreach (id,d in ::Wuxia.Config.Manuals)
{
	local item = ::Wuxia.Regalia.style(d);
	print(id + "\t" + d.Name + "\t" + item + "\t" + d.Levels[1].ExpNeeded + "\t" + d.Levels[2].ExpNeeded + "\n");
}
