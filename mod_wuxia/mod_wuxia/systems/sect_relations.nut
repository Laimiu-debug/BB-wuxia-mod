// Independent Wuxia Sect Mountain Gates / Manors (`location.wx_sect_sanctum`), Fog-of-War Discovery & Tavern Tea-House System
// Zero Faction ID cost (strictly preserves < 64 Faction ID engine guardrail!).

::Wuxia.SectRelations.SanctumSpecs <- {
	shaolin  = { Prefix = "少室山门", Brush = "wx_set_sect_monastery", Banner = "banner_53" },
	taihe    = { Prefix = "太和云顶", Brush = "wx_set_sect_mountain",  Banner = "banner_54" },
	qingfeng = { Prefix = "翠屏试剑峰", Brush = "wx_set_sect_mountain", Banner = "banner_52" },
	tangmen  = { Prefix = "巴蜀幽篁堡", Brush = "wx_att_sect_dojo",    Banner = "banner_59" },
	wudu     = { Prefix = "南疆万蛊坛", Brush = "wx_set_outpost_01",   Banner = "wx_fbanner_outlaw_01" },
	gaibang  = { Prefix = "君山聚义总舵", Brush = "wx_set_water_market", Banner = "banner_60" },
	weiyuan  = { Prefix = "顺天总镖号", Brush = "wx_att_sect_dojo",    Banner = "banner_51" },
	heifeng  = { Prefix = "黑风绝岭总寨", Brush = "wx_set_outpost_01", Banner = "wx_fbanner_outlaw_01" },
	shenji   = { Prefix = "西塞神机堡", Brush = "wx_set_garrison_02",  Banner = "wx_fbanner_south_01" },
	pishan   = { Prefix = "长白聚义山庄", Brush = "wx_att_sect_dojo",  Banner = "banner_58" },
	zhenyue  = { Prefix = "太行铸锤崖", Brush = "wx_set_sect_mountain", Banner = "banner_55" },
	jiujie   = { Prefix = "云梦烟波坞", Brush = "wx_set_water_market", Banner = "banner_57" },
	yinsha   = { Prefix = "流沙暗影分坛", Brush = "wx_set_outpost_01", Banner = "banner_61" },
	xuanbing = { Prefix = "昆仑琼瑶宫", Brush = "wx_set_sect_mountain", Banner = "banner_56" }
};

::Wuxia.SectRelations.MajorSectPriority <- [
	"shaolin", "taihe", "qingfeng", "tangmen", "gaibang", "weiyuan", "xuanbing",
	"pishan", "zhenyue", "jiujie", "shenji", "wudu", "heifeng", "yinsha"
];

::Wuxia.SectRelations.AnchorCache <- {
	MapKey          = "",
	TownToSects     = {},
	SectToSanctumID = {}
};

::Wuxia.SectRelations.getExchangeSects <- function()
{
	local ids = [];
	foreach (id, sect in ::Wuxia.Config.Sects)
		if (sect.ShopManuals.len() > 0) ids.push(id);
	ids.sort();
	return ids;
};

::Wuxia.SectRelations.getRegionLabel <- function( _region )
{
	if (_region != null && (_region in ::Wuxia.Config.SectRegions))
		return ::Wuxia.Config.SectRegions[_region];
	return "四方江湖";
};

::Wuxia.SectRelations.getSanctumVisualSpec <- function( _sectID )
{
	local sDef = (_sectID in ::Wuxia.Config.Sects) ? ::Wuxia.Config.Sects[_sectID] : null;
	local sName = (sDef != null) ? sDef.Name : "隐世山门";
	local desc = (sDef != null && "Description" in sDef) ? sDef.Description : "名动一方的江湖宗门山门所在。";
	local reg = (sDef != null && "Region" in sDef) ? sDef.Region : "mountains";
	local align = (sDef != null && "Alignment" in sDef) ? sDef.Alignment : "neutral";

	if (_sectID in ::Wuxia.SectRelations.SanctumSpecs)
	{
		local sp = ::Wuxia.SectRelations.SanctumSpecs[_sectID];
		return {
			FullName    = sp.Prefix + " · " + sName,
			WorldBrush  = sp.Brush,
			BannerBrush = sp.Banner,
			Description = desc
		};
	}

	local brush = "wx_att_sect_dojo";
	local prefix = "隐世山庄";
	local banner = "banner_52";

	if (align == "outlaw")
	{
		brush = "wx_set_outpost_01";
		prefix = "险谷总寨";
		banner = "wx_fbanner_outlaw_01";
	}
	else if (reg == "mountains" || reg == "snow")
	{
		brush = (_sectID.find("si") != null || _sectID.find("chan") != null) ? "wx_set_sect_monastery" : "wx_set_sect_mountain";
		prefix = (reg == "snow") ? "寒山剑庐" : "幽岳山门";
		banner = (reg == "snow") ? "banner_56" : "banner_54";
	}
	else if (reg == "swamp")
	{
		brush = "wx_set_water_market";
		prefix = "烟波水寨";
		banner = "wx_fbanner_civ_04";
	}
	else if (reg == "desert")
	{
		brush = "wx_att_sect_dojo";
		prefix = "瀚海别院";
		banner = "wx_fbanner_south_02";
	}
	else if (reg == "forest")
	{
		brush = "wx_att_sect_dojo";
		prefix = "幽林山庄";
		banner = "banner_59";
	}
	else
	{
		brush = "wx_att_sect_dojo";
		prefix = "名门山庄";
		banner = "banner_51";
	}

	return {
		FullName    = prefix + " · " + sName,
		WorldBrush  = brush,
		BannerBrush = banner,
		Description = desc
	};
};

// Map every Sect ID to its dedicated Town-Style Mountain Gate panoramic backdrop (`gfx/ui/sanctums/wx_sanctum_bg_<key>[_night].jpg`)
::Wuxia.SectRelations.getSanctumSceneKey <- function( _sectID )
{
	if (_sectID != null && (_sectID in ::Wuxia.SectRelations.SanctumSpecs))
		return _sectID;
	local sDef = (_sectID != null && (_sectID in ::Wuxia.Config.Sects)) ? ::Wuxia.Config.Sects[_sectID] : null;
	if (sDef == null) return "reg_mountains";
	local reg = ("Region" in sDef) ? sDef.Region : "mountains";
	local align = ("Alignment" in sDef) ? sDef.Alignment : "neutral";
	if (align == "outlaw" && reg != "swamp" && reg != "snow" && reg != "desert")
		return "reg_outlaw";
	if (reg == "plains" || reg == "mountains" || reg == "forest" || reg == "swamp" || reg == "snow" || reg == "desert")
		return "reg_" + reg;
	return "reg_mountains";
};

::Wuxia.SectRelations.getSanctumBannerUIPath <- function( _sectID )
{
	local spec = ::Wuxia.SectRelations.getSanctumVisualSpec(_sectID);
	if (spec != null && ("BannerBrush" in spec) && spec.BannerBrush != "")
		return "ui/banners/" + spec.BannerBrush + ".png";
	return "ui/banners/banner_52.png";
};

::Wuxia.SectRelations.getSanctumDisciplePreview <- function( _sectID )
{
	local sDef = (_sectID != null && (_sectID in ::Wuxia.Config.Sects)) ? ::Wuxia.Config.Sects[_sectID] : null;
	local sName = (sDef != null) ? sDef.Name : "本门";
	local reg = (sDef != null && "Region" in sDef) ? sDef.Region : "mountains";
	local align = (sDef != null && "Alignment" in sDef) ? sDef.Alignment : "neutral";

	if (_sectID == "shaolin")
		return { title = "少室护法行者", style = "行脚武僧根骨 · 精铁指虎或齐眉短棍 · 2 级入队并预装本门内外功" };
	if (_sectID == "taihe")
		return { title = "太和入室剑客", style = "退隐剑客根骨 · 长剑冲和守御 · 2 级入队并预装本门内外功" };
	if (_sectID == "qingfeng")
		return { title = "清风试剑传人", style = "退隐剑客根骨 · 快剑拆招轻灵 · 2 级入队并预装本门内外功" };
	if (_sectID == "xuanbing")
		return { title = "昆仑寒霜剑侍", style = "女侠剑侍根骨 · 寒剑飞雪身法 · 2 级入队并预装本门内外功" };
	if (_sectID == "tangmen")
		return { title = "唐门机括暗手", style = "神射猎户根骨 · 踏张劲弩与暗器 · 2 级入队并预装本门内外功" };
	if (_sectID == "yinsha")
		return { title = "幽冥执匕影卫", style = "刺客猎手根骨 · 短匕透甲夜行 · 2 级入队并预装本门内外功" };
	if (_sectID == "gaibang")
		return { title = "丐帮六袋弟子", style = "走镖好手根骨 · 齐眉长棍护阵 · 2 级入队并预装本门内外功" };
	if (_sectID == "weiyuan")
		return { title = "威远八方镖师", style = "老练镖师根骨 · 长枪守线硬功 · 2 级入队并预装本门内外功" };
	if (_sectID == "wudu")
		return { title = "五毒驭蛊门人", style = "密林猎手根骨 · 淬毒短刃奇门 · 2 级入队并预装本门内外功" };
	if (_sectID == "pishan" || reg == "snow")
		return { title = sName + "锐士", style = "关外悍客根骨 · 开山重斧破盾 · 2 级入队并预装本门内外功" };
	if (_sectID == "zhenyue")
		return { title = sName + "悍徒", style = "力士拳师根骨 · 重锤碎甲硬功 · 2 级入队并预装本门内外功" };
	if (align == "outlaw")
		return { title = sName + "悍徒", style = "绿林好汉根骨 · 弯刀猛劈狂攻 · 2 级入队并预装本门内外功" };
	return { title = sName + "真传", style = "成名游侠根骨 · 趁手兵刃战甲 · 2 级入队并预装本门内外功" };
};

::Wuxia.SectRelations.getLocalRegion <- function()
{
	if (!("World" in getroottable()) || ::World == null || !("State" in ::World) || ::World.State == null || ::World.State.getPlayer() == null)
		return "plains";

	local tile = ::World.State.getPlayer().getTile();
	if (tile == null) return "plains";

	local t = tile.Type;
	local tt = ::Const.World.TerrainType;
	if (("Snow" in tt && t == tt.Snow) || ("Tundra" in tt && t == tt.Tundra))
		return "snow";
	if (("Desert" in tt && t == tt.Desert) || ("Oasis" in tt && t == tt.Oasis))
		return "desert";
	if (("Mountains" in tt && t == tt.Mountains) || ("Hills" in tt && t == tt.Hills))
		return "mountains";
	if (("Swamp" in tt && t == tt.Swamp))
		return "swamp";
	if (("Forest" in tt && t == tt.Forest) || ("LeaveForest" in tt && t == tt.LeaveForest) || ("AutumnForest" in tt && t == tt.AutumnForest))
		return "forest";
	return "plains";
};

::Wuxia.SectRelations.pickRegionalTrio <- function( _region )
{
	local localPool = [];
	local otherPool = [];

	foreach (id, sect in ::Wuxia.Config.Sects)
	{
		if (sect.ShopManuals.len() == 0) continue;
		if (("Region" in sect) && sect.Region == _region)
			localPool.push(id);
		else
			otherPool.push(id);
	}

	local chosen = [];
	local pickUniqueFrom = function( _arr )
	{
		if (_arr.len() == 0) return null;
		local idx = ::Math.rand(0, _arr.len() - 1);
		local val = _arr[idx];
		_arr.remove(idx);
		return val;
	};

	while (chosen.len() < 2 && localPool.len() > 0)
		chosen.push(pickUniqueFrom(localPool));
	while (chosen.len() < 3 && otherPool.len() > 0)
		chosen.push(pickUniqueFrom(otherPool));
	while (chosen.len() < 3 && localPool.len() > 0)
		chosen.push(pickUniqueFrom(localPool));
	return chosen;
};

::Wuxia.SectRelations.getFlagKey <- function( _sectID )
{
	return "wx_sect_rel_" + _sectID;
};

::Wuxia.SectRelations.getRelation <- function( _sectID )
{
	if (!(_sectID in ::Wuxia.Config.Sects)) return 0;
	local def = ::Wuxia.Config.Sects[_sectID];
	if (!("World" in getroottable()) || ::World == null || !("Flags" in ::World) || ::World.Flags == null)
		return def.DefaultRel;

	local key = ::Wuxia.SectRelations.getFlagKey(_sectID);
	if (!::World.Flags.has(key))
		::World.Flags.set(key, def.DefaultRel);
	return ::World.Flags.getAsInt(key);
};

::Wuxia.SectRelations.discoverSect <- function( _sectID )
{
	if (_sectID == null || _sectID == "" || !(_sectID in ::Wuxia.Config.Sects)) return;
	if ("World" in getroottable() && ::World != null && ("Flags" in ::World) && ::World.Flags != null)
		::World.Flags.set("wx_sect_known_" + _sectID, true);
};

::Wuxia.SectRelations.isSectKnown <- function( _sectID )
{
	if (_sectID == null || _sectID == "" || !(_sectID in ::Wuxia.Config.Sects)) return false;
	if (!("World" in getroottable()) || ::World == null || !("Flags" in ::World) || ::World.Flags == null)
		return true;

	if (::World.Flags.get("wx_sect_known_" + _sectID))
		return true;

	local def = ::Wuxia.Config.Sects[_sectID];
	local curRel = ::Wuxia.SectRelations.getRelation(_sectID);
	if (curRel != def.DefaultRel || ::Wuxia.SectRelations.isVendettaActive(_sectID))
	{
		::World.Flags.set("wx_sect_known_" + _sectID, true);
		return true;
	}

	// Famous household Three-Pillars (`少室禅院`, `太和玄门`, `天下丐帮`) are known by reputation even before finding their mountain gate
	if (_sectID == "shaolin" || _sectID == "taihe" || _sectID == "gaibang")
		return true;

	return false;
};

::Wuxia.SectRelations.isDiscovered <- function( _sectID )
{
	return ::Wuxia.SectRelations.isSectKnown(_sectID);
};

::Wuxia.SectRelations.relationOutcome <- function( _sectID, _delta, _fromRipple = false )
{
	local adjDelta = _delta;
	// Retinue Negotiator (`茶楼折冲客`) grants +20% positive sect standing gain!
	if (!_fromRipple && adjDelta > 0 && "World" in getroottable() && ::World != null && ("Retinue" in ::World) && ::World.Retinue != null && ::World.Retinue.hasFollower("follower.negotiator"))
	{
		adjDelta = ::Math.max(adjDelta + 1, ::Math.round(adjDelta * 1.20).tointeger());
	}
	// Origin rule: `初走江湖` (`scenario.wx_jianghu_start`) grants +10% positive sect standing gain!
	if (!_fromRipple && adjDelta > 0 && "World" in getroottable() && ::World != null && ("Assets" in ::World) && ::Wuxia.hasMember(::World.Assets, "getOrigin") && ::World.Assets.getOrigin() != null && ::World.Assets.getOrigin().getID() == "scenario.wx_jianghu_start")
	{
		adjDelta = ::Math.max(adjDelta + 1, ::Math.round(adjDelta * 1.10).tointeger());
	}
	local cur = ::Wuxia.SectRelations.getRelation(_sectID);
	local next = ::Math.max(-100, ::Math.min(100, cur + adjDelta));
	return { Next = next, Gain = next - cur, Adjusted = adjDelta };
};

::Wuxia.SectRelations.addRelation <- function( _sectID, _delta, _fromRipple = false )
{
	if (!(_sectID in ::Wuxia.Config.Sects)) return 0;
	this.discoverSect(_sectID);
	local result = this.relationOutcome(_sectID, _delta, _fromRipple);
	local next = result.Next, adjDelta = result.Adjusted;
	if ("World" in getroottable() && ::World != null && ("Flags" in ::World) && ::World.Flags != null)
		::World.Flags.set(::Wuxia.SectRelations.getFlagKey(_sectID), next);

	// Righteous vs Outlaw Jianghu alignment coupling: currying heavy favor with one camp cools rival camp sects slightly
	if (!_fromRipple && adjDelta >= 8 && "World" in getroottable() && ::World != null && ("Flags" in ::World) && ::World.Flags != null)
	{
		local myAlign = ("Alignment" in ::Wuxia.Config.Sects[_sectID]) ? ::Wuxia.Config.Sects[_sectID].Alignment : "neutral";
		local oppAlign = (myAlign == "righteous") ? "outlaw" : (myAlign == "outlaw" ? "righteous" : null);
		if (oppAlign != null)
		{
			local nudged = 0;
			foreach (otherID, otherDef in ::Wuxia.Config.Sects)
			{
				if (otherID == _sectID || otherDef.Alignment != oppAlign) continue;
				if (!::Wuxia.SectRelations.isSectKnown(otherID)) continue;
				local oRel = ::Wuxia.SectRelations.getRelation(otherID);
				if (oRel > -25)
				{
					::Wuxia.SectRelations.addRelation(otherID, -2, true);
					nudged += 1;
					if (nudged >= 2) break;
				}
			}
		}
	}
	return next;
};

::Wuxia.SectRelations.isVendettaActive <- function( _sectID )
{
	if (!(_sectID in ::Wuxia.Config.Sects)) return false;
	return ::Wuxia.SectRelations.getRelation(_sectID) <= ::Wuxia.Config.Sects[_sectID].VendettaRel;
};

::Wuxia.SectRelations.getSettlementRegion <- function( _s )
{
	if (_s == null) return "plains";
	if (::Wuxia.hasMember(_s, "isSouthern") && _s.isSouthern()) return "desert";

	local tile = (::Wuxia.hasMember(_s, "getTile")) ? _s.getTile() : null;
	if (tile != null && ("TerrainType" in ::Const.World))
	{
		local tt = ::Const.World.TerrainType;
		local hasMtn = false;
		local hasForest = false;
		local hasSwamp = false;
		local hasSnow = false;

		if (tile.Type == tt.Snow || ("Tundra" in tt && tile.Type == tt.Tundra)) hasSnow = true;
		if (tile.Type == tt.Swamp) hasSwamp = true;
		if (tile.Type == tt.Mountains || tile.Type == tt.Hills) hasMtn = true;
		if (tile.Type == tt.Forest || tile.Type == tt.LeaveForest || ("AutumnForest" in tt && tile.Type == tt.AutumnForest)) hasForest = true;

		for (local d = 0; d < 6; ++d)
		{
			if (!tile.hasNextTile(d)) continue;
			local nt = tile.getNextTile(d).Type;
			if (nt == tt.Snow || ("SnowyForest" in tt && nt == tt.SnowyForest)) hasSnow = true;
			if (nt == tt.Mountains || nt == tt.Hills) hasMtn = true;
			if (nt == tt.Forest || nt == tt.LeaveForest || ("AutumnForest" in tt && nt == tt.AutumnForest)) hasForest = true;
			if (nt == tt.Swamp) hasSwamp = true;
		}

		if (hasSnow) return "snow";
		if (hasMtn) return "mountains";
		if (hasForest) return "forest";
		if (hasSwamp || (::Wuxia.hasMember(_s, "isCoastal") && _s.isCoastal())) return "swamp";
	}
	return "plains";
};

::Wuxia.SectRelations.findSanctumSpawnTile <- function( _region, _seed )
{
	if (!("World" in getroottable()) || ::World == null || ::World.EntityManager == null) return null;
	local size = ::World.getMapSize();
	local tt = ::Const.World.TerrainType;
	local towns = ::World.EntityManager.getSettlements();
	local locs = ::World.EntityManager.getLocations();

	local totalTiles = (size.X - 6) * (size.Y - 6);
	if (totalTiles <= 0) return null;
	local w = size.X - 6;
	local isExpandedMap = (size.X >= 145);
	local minTownSep = isExpandedMap ? 7 : 5;
	local minSiteSep = isExpandedMap ? 6 : 5;

	local sanctumTiles = [];
	foreach (lc0 in locs)
	{
		if (lc0 != null && lc0.isAlive() && lc0.getTile() != null && lc0.getTypeID() == "location.wx_sect_sanctum")
			sanctumTiles.push(lc0.getTile());
	}

	local samples = ::Math.min(1400, totalTiles);
	local stepOffset = ::Math.abs(_seed * 193 + 37) % totalTiles;

	// Pass 0 enforces wide inter-sanctum dispersion (`>= 14` hexes apart) across the map; Pass 1 relaxes only if a biome is tiny
	for (local pass = 0; pass < 2; ++pass)
	{
		local minSanctumSep = (pass == 0) ? 14 : 8;
		local maxTownSep = (pass == 0) ? (isExpandedMap ? 32 : 26) : (isExpandedMap ? 40 : 34);
		local bestTile = null;
		local bestScore = -999999;

		for (local i = 0; i < samples; i = ++i)
		{
			local idx = (stepOffset + (i * totalTiles) / samples) % totalTiles;
			local tx = 3 + (idx % w);
			local ty = 3 + (idx / w);
			local tile = ::World.getTileSquare(tx, ty);
			if (tile == null || tile.IsOccupied || tile.HasRoad) continue;
			if (tile.Type == tt.Ocean || tile.Type == tt.Shore || tile.Type == tt.Mountains || tile.Type == tt.Impassable || tile.Type == tt.Urban)
				continue;

			local minTownD = 9999;
			local tooClose = false;
			foreach (tw in towns)
			{
				if (tw == null || !tw.isAlive() || tw.getTile() == null) continue;
				local d = tile.getDistanceTo(tw.getTile());
				if (d < minTownSep) { tooClose = true; break; }
				if (d < minTownD) minTownD = d;
			}
			if (tooClose || minTownD > maxTownSep) continue;

			local minSanctumD = 40;
			foreach (stTile in sanctumTiles)
			{
				local sd = tile.getDistanceTo(stTile);
				if (sd < minSanctumSep) { tooClose = true; break; }
				if (sd < minSanctumD) minSanctumD = sd;
			}
			if (tooClose) continue;

			foreach (lc in locs)
			{
				if (lc != null && lc.isAlive() && lc.getTile() != null && tile.getDistanceTo(lc.getTile()) < minSiteSep)
				{
					tooClose = true;
					break;
				}
			}
			if (tooClose) continue;

			local adjMtn = false;
			local adjWater = false;
			local adjRoad = false;
			for (local d = 0; d < 6; ++d)
			{
				if (!tile.hasNextTile(d)) continue;
				local nt = tile.getNextTile(d);
				if (nt.Type == tt.Mountains || nt.Type == tt.Hills) adjMtn = true;
				if (nt.Type == tt.Ocean || nt.Type == tt.Shore || nt.Type == tt.Swamp) adjWater = true;
				if (nt.HasRoad) adjRoad = true;
			}

			local score = 0;
			if (_region == "mountains")
			{
				if (tile.Type == tt.Hills) score += 260;
				if (adjMtn) score += 220;
				if (tile.Type == tt.Forest || tile.Type == tt.LeaveForest) score += 80;
			}
			else if (_region == "snow")
			{
				if (tile.Type == tt.Snow || ("SnowyForest" in tt && tile.Type == tt.SnowyForest)) score += 320;
				else if ("Tundra" in tt && tile.Type == tt.Tundra) score += 220;
				if (adjMtn) score += 80;
			}
			else if (_region == "desert")
			{
				if ("Oasis" in tt && tile.Type == tt.Oasis) score += 320;
				else if ("Desert" in tt && tile.Type == tt.Desert) score += 260;
				else if ("Steppe" in tt && tile.Type == tt.Steppe) score += 150;
			}
			else if (_region == "forest")
			{
				if (tile.Type == tt.Forest || tile.Type == tt.LeaveForest || ("AutumnForest" in tt && tile.Type == tt.AutumnForest)) score += 300;
				if (adjMtn) score += 60;
			}
			else if (_region == "swamp")
			{
				if (tile.Type == tt.Swamp) score += 300;
				if (adjWater) score += 180;
			}
			else // plains
			{
				if (tile.Type == tt.Plains || ("Steppe" in tt && tile.Type == tt.Steppe)) score += 240;
				if (adjRoad) score += 110;
			}

			// Prefer convenient 6..15 tile ring around settlements AND reward spreading far from other Sect Mountain Gates!
			if (minTownD >= 6 && minTownD <= 15) score += 65;
			score += ::Math.min(32, minSanctumD) * 7;
			score += ::Math.abs(tx * 73 + ty * 137 + _seed * 31) % 45;

			if (score > bestScore)
			{
				bestScore = score;
				bestTile = tile;
			}
		}

		if (bestTile != null)
			return bestTile;
	}
	return null;
};

// Spawn & index 18 Independent Sect Mountain Gates / Manors / Strongholds (`location.wx_sect_sanctum`) on the World Map!
// Zero Settlements polluted (`TownToSects` stays empty), Zero Faction IDs consumed!
::Wuxia.SectRelations.ensureWorldSectSanctums <- function()
{
	if (!("World" in getroottable()) || ::World == null || !("EntityManager" in ::World) || ::World.EntityManager == null || !("Flags" in ::World) || ::World.Flags == null)
		return;

	local rawTowns = ::World.EntityManager.getSettlements();
	if (rawTowns == null || rawTowns.len() == 0) return;

	local firstT = rawTowns[0].getTile();
	local mapSeed = (firstT != null) ? ::Math.abs(firstT.SquareCoords.X * 131 + firstT.SquareCoords.Y * 71 + rawTowns.len() * 19) : 97;
	local key = rawTowns.len() + ":" + rawTowns[0].getID() + ":" + mapSeed;

	local sectToSanctum = {};
	foreach (loc in ::World.EntityManager.getLocations())
	{
		if (loc != null && loc.isAlive() && loc.getTypeID() == "location.wx_sect_sanctum")
		{
			local lsid = ("getSectID" in loc) ? loc.getSectID() : loc.getFlags().get("wx_sect_id");
			if (lsid != null && lsid != "")
				sectToSanctum[lsid] <- loc.getID();
		}
	}

	if (!::World.Flags.get("wx_sanctums_spawned_v1"))
	{
		// Select 18 Sects for independent World-Map Sanctums: 14 Major Sects + 4 deterministic Regional Manors
		local chosen = [];
		local seen = {};
		foreach (ms in ::Wuxia.SectRelations.MajorSectPriority)
		{
			if (ms in ::Wuxia.Config.Sects)
			{
				chosen.push(ms);
				seen[ms] <- true;
			}
		}

		local minorPool = [];
		foreach (sid, sDef in ::Wuxia.Config.Sects)
		{
			if (!(sid in seen) && sDef.ShopManuals.len() > 0)
				minorPool.push(sid);
		}
		minorPool.sort();
		local mSize = ::World.getMapSize();
		local extraMinorCount = (mSize != null && mSize.X >= 145) ? 8 : 4;
		for (local k = 0; k < extraMinorCount && minorPool.len() > 0; k = ++k)
		{
			local pickIdx = (mapSeed + k * 7) % minorPool.len();
			local picked = minorPool[pickIdx];
			minorPool.remove(pickIdx);
			chosen.push(picked);
			seen[picked] <- true;
		}

		local p = ::Wuxia.hasWorldField("State") ? ::World.State.getPlayer() : null;
		local pTile = (p != null) ? p.getTile() : null;

		for (local idx = 0; idx < chosen.len(); idx = ++idx)
		{
			local sid = chosen[idx];
			if (sid in sectToSanctum) continue;

			local sDef = ::Wuxia.Config.Sects[sid];
			local reg = ("Region" in sDef) ? sDef.Region : "mountains";
			local sTile = ::Wuxia.SectRelations.findSanctumSpawnTile(reg, mapSeed + idx * 41);
			if (sTile == null) continue;

			local site = ::World.spawnLocation("scripts/entity/world/locations/wx_sect_sanctum", sTile.Coords);
			if (site == null) continue;
			site.setSectID(sid);
			site.onSpawned();

			// Reveal only if player has high starting standing (e.g. Origin Sect >= 20) or it's a nearby Escort/Righteous hall within 16 tiles!
			local startRel = ::Wuxia.SectRelations.getRelation(sid);
			local nearStart = (pTile != null && sDef.Alignment == "righteous" && pTile.getDistanceTo(sTile) <= 16);
			if (startRel >= 20 || nearStart)
			{
				site.setDiscovered(true);
				::Wuxia.SectRelations.discoverSect(sid);
			}
			else
			{
				site.setDiscovered(false);
			}

			sectToSanctum[sid] <- site.getID();
			::World.Flags.set("wx_sanctum_id_" + sid, site.getID());
		}

		::World.Flags.set("wx_sanctums_spawned_v1", true);
	}

	::Wuxia.SectRelations.AnchorCache.MapKey = key;
	::Wuxia.SectRelations.AnchorCache.TownToSects = {};
	::Wuxia.SectRelations.AnchorCache.SectToSanctumID = sectToSanctum;
};

// Keep backwards-compatible alias
::Wuxia.SectRelations.ensureWorldSectAnchors <- function()
{
	::Wuxia.SectRelations.ensureWorldSectSanctums();
};

// Sects are NEVER bound onto towns anymore — returns empty array!
::Wuxia.SectRelations.getSettlementSects <- function( _settlement )
{
	return [];
};

::Wuxia.SectRelations.getSectSanctumEntity <- function( _sectID )
{
	if (_sectID == null || _sectID == "" || !::Wuxia.hasWorldField("EntityManager"))
		return null;
	::Wuxia.SectRelations.ensureWorldSectSanctums();
	if (_sectID in ::Wuxia.SectRelations.AnchorCache.SectToSanctumID)
	{
		local eid = ::Wuxia.SectRelations.AnchorCache.SectToSanctumID[_sectID];
		local ent = ::World.getEntityByID(eid);
		if (ent != null && ent.isAlive()) return ent;
	}
	return null;
};

::Wuxia.SectRelations.getSectAnchorInfo <- function( _sectID )
{
	local empty = { townName = "", dir = "", dist = -1, townObj = null, sanctumObj = null, hasSanctum = false, isDiscovered = false };
	if (!(_sectID in ::Wuxia.Config.Sects) || !::Wuxia.hasWorldField("EntityManager"))
		return empty;

	local sanctum = ::Wuxia.SectRelations.getSectSanctumEntity(_sectID);
	local sDef = ::Wuxia.Config.Sects[_sectID];
	local regLbl = ::Wuxia.SectRelations.getRegionLabel(("Region" in sDef) ? sDef.Region : "plains");

	if (sanctum == null)
	{
		return {
			townName     = "四方游历 · " + regLbl + "酒肆茶座可遇传人",
			dir          = "",
			dist         = -1,
			townObj      = null,
			sanctumObj   = null,
			hasSanctum   = false,
			isDiscovered = false
		};
	}

	local disc = sanctum.isDiscovered();
	if (!disc)
	{
		return {
			townName     = "山门隐于【" + regLbl + "】迷雾（可探图或赴酒肆打探方位）",
			dir          = "",
			dist         = -1,
			townObj      = sanctum,
			sanctumObj   = sanctum,
			hasSanctum   = true,
			isDiscovered = false
		};
	}

	local p = ::Wuxia.hasWorldField("State") ? ::World.State.getPlayer() : null;
	local pTile = (p != null) ? p.getTile() : null;
	local tTile = sanctum.getTile();
	local dir = (pTile != null && tTile != null && ("ShanHai" in ::Wuxia)) ? ::Wuxia.ShanHai.getCompassDirection(pTile, tTile) : "";
	local dist = (pTile != null && tTile != null) ? pTile.getDistanceTo(tTile) : -1;

	return {
		townName     = sanctum.getName(),
		dir          = dir,
		dist         = dist,
		townObj      = sanctum,
		sanctumObj   = sanctum,
		hasSanctum   = true,
		isDiscovered = true
	};
};

// Detect if the player is currently visiting a Sect Mountain Gate (`location.wx_sect_sanctum`)
::Wuxia.SectRelations.getCurrentSanctum <- function()
{
	if (!::Wuxia.hasWorldField("State") || !::Wuxia.hasWorldField("Flags") || !::Wuxia.hasWorldField("EntityManager"))
		return null;
	local p = ::World.State.getPlayer();
	if (p == null || p.getTile() == null) return null;
	local pTile = p.getTile();

	local activeSid = ::World.Flags.get("wx_active_sanctum_sect");
	if (activeSid != null && typeof activeSid == "string" && activeSid != "")
	{
		local ent = ::Wuxia.SectRelations.getSectSanctumEntity(activeSid);
		if (ent != null && ent.getTile() != null && pTile.getDistanceTo(ent.getTile()) <= 1)
			return ent;
	}

	foreach (loc in ::World.EntityManager.getLocations())
	{
		if (loc != null && loc.isAlive() && loc.getTypeID() == "location.wx_sect_sanctum" && loc.getTile() != null && pTile.getDistanceTo(loc.getTile()) == 0)
			return loc;
	}
	return null;
};

::Wuxia.SectRelations.getCurrentTown <- function()
{
	if (!::Wuxia.hasWorldField("State"))
		return null;
	local ws = ::World.State;
	if (::Wuxia.hasMember(ws, "getCurrentTown"))
	{
		local ct = ws.getCurrentTown();
		if (ct != null && (!::Wuxia.hasMember(ct, "isAlive") || ct.isAlive()))
			return ct;
	}
	if ("m" in ws && ("CurrentTown" in ws.m) && ws.m.CurrentTown != null)
		return ws.m.CurrentTown;

	local p = ws.getPlayer();
	if (p == null || p.getTile() == null || !::Wuxia.hasWorldField("EntityManager"))
		return null;
	local pTile = p.getTile();
	foreach (s in ::World.EntityManager.getSettlements())
	{
		if (s != null && s.isAlive() && s.getTile() != null && pTile.getDistanceTo(s.getTile()) == 0)
			return s;
	}
	return null;
};

// Resolve Roaming Disciples seated in `_town`'s Tavern Tea-House (`迎客酒肆 · 二楼茶座`):
//   1. 2 Weekly-rotating Regional Visiting Sects (`酒肆行客`)
//   2. 1 Cross-region Wandering Sect (`云游散客`)
//   3. Friendly Sects with Relation >= 30 (`飞鸽赴约`)
::Wuxia.SectRelations.getTownTeaHouseSeats <- function( _town )
{
	local result = {};
	if (_town == null) return result;

	local reg = ::Wuxia.SectRelations.getSettlementRegion(_town);
	if (::Wuxia.hasWorldField("Flags") && ::World.Flags.has("wx_study_guest")
		&& ::World.Flags.getAsInt("wx_study_at") == _town.getID()
		&& ::World.getTime().Days <= ::World.Flags.getAsInt("wx_study_until"))
	{
		local guest = ::World.Flags.get("wx_study_guest");
		if (guest in ::Wuxia.Config.Sects) result[guest] <- "酒保引见";
	}
	local regPool = [];
	local roamPool = [];
	foreach (sid, sDef in ::Wuxia.Config.Sects)
	{
		if (sDef.ShopManuals.len() == 0) continue;
		if ((("Region" in sDef) ? sDef.Region : "plains") == reg)
			regPool.push(sid);
		else
			roamPool.push(sid);
	}
	regPool.sort();
	roamPool.sort();

	local week = ("getTime" in ::World && ::World.getTime() != null) ? (::World.getTime().Days / 4) : 0;
	local seed = ::Math.abs(_town.getID() * 19 + week * 13);

	if (regPool.len() > 0)
	{
		local idx1 = seed % regPool.len();
		result[regPool[idx1]] <- "酒肆行客";
		if (regPool.len() > 1)
		{
			local idx2 = (idx1 + 1 + (seed / 7) % (regPool.len() - 1)) % regPool.len();
			result[regPool[idx2]] <- "酒肆行客";
		}
	}
	if (roamPool.len() > 0)
	{
		local rIdx = (seed * 3 + 5) % roamPool.len();
		if (!(roamPool[rIdx] in result))
			result[roamPool[rIdx]] <- "云游门人";
	}

	foreach (sid, sDef in ::Wuxia.Config.Sects)
	{
		if (sDef.ShopManuals.len() == 0 || (sid in result)) continue;
		if (::Wuxia.SectRelations.getRelation(sid) >= 30)
			result[sid] <- "飞鸽赴约";
	}

	return result;
};

::Wuxia.SectRelations.getTeaCooldownLeft <- function( _kind, _sectID, _cooldownDays )
{
	if (!::Wuxia.hasWorldField("Flags") || ::World.getTime() == null)
		return 0;
	local flag = "wx_tea_" + _kind + "_" + _sectID;
	if (!::World.Flags.has(flag)) return 0;
	local effCd = _cooldownDays;
	if (effCd > 1 && (_kind == "banq" || _kind == "spar" || _kind == "rumor" || _kind == "recruit"))
	{
		if (("Retinue" in ::World) && ::World.Retinue != null && ::World.Retinue.hasFollower("follower.negotiator"))
			effCd -= 1;
	}
	local lastDay = ::World.Flags.getAsInt(flag);
	local curDay = ::World.getTime().Days;
	local rem = effCd - (curDay - lastDay);
	return rem > 0 ? rem : 0;
};

::Wuxia.SectRelations.getSanctumSealLeft <- function( _sectID )
{
	if (!::Wuxia.hasWorldField("Flags") || ::World.getTime() == null)
		return 0;
	local flag = "wx_sanctum_sealed_" + _sectID;
	if (!::World.Flags.has(flag)) return 0;
	local lastDay = ::World.Flags.getAsInt(flag);
	local curDay = ::World.getTime().Days;
	local rem = 15 - (curDay - lastDay);
	return rem > 0 ? rem : 0;
};

// Resolve whether the player can currently interact face-to-face with `_sectID` (either at its Mountain Gate OR in a Town Tavern!)
::Wuxia.SectRelations.resolveActiveMeeting <- function( _sectID )
{
	local sanctum = ::Wuxia.SectRelations.getCurrentSanctum();
	if (sanctum != null)
	{
		local ssid = ("getSectID" in sanctum) ? sanctum.getSectID() : sanctum.getFlags().get("wx_sect_id");
		if (ssid == _sectID)
		{
			local sealDays = ::Wuxia.SectRelations.getSanctumSealLeft(_sectID);
			if (sealDays > 0)
			{
				local sNm = (_sectID in ::Wuxia.Config.Sects) ? ::Wuxia.Config.Sects[_sectID].Name : "本门";
				return { Ok = false, AtSanctum = true, Sealed = true, Reason = "【" + sNm + "】山门前番遭强敌踢馆重创，全山戒严闭关疗伤（尚余 " + sealDays + " 日方重开知客堂）！" };
			}
			return { Ok = true, AtSanctum = true, PlaceName = sanctum.getName() };
		}
	}

	local town = ::Wuxia.SectRelations.getCurrentTown();
	if (town != null)
	{
		local seats = ::Wuxia.SectRelations.getTownTeaHouseSeats(town);
		if (_sectID in seats)
			return { Ok = true, AtSanctum = false, PlaceName = town.getName() + "酒肆茶座" };
		return { Ok = false, Reason = "该宗门传人今日未在【" + town.getName() + "】酒肆歇脚，可亲赴其独立山门拜访或改日再遇。" };
	}

	return { Ok = false, Reason = "须亲临该派大地图【独立山门/山庄】，或在城池【迎客酒肆 · 二楼茶座】偶遇传人方能当面请教。" };
};

// Preview and purchase must use the same moral reputation threshold.
::Wuxia.SectRelations.askingRelation <- function( _sect, _offer )
{
	if (_offer.MinRel >= 45 && ::Wuxia.hasWorldField("Assets"))
	{
		local rep = ::World.Assets.getMoralReputation();
		if (_sect.Alignment == "righteous" && rep < 25) return _offer.MinRel + 12;
		if (_sect.Alignment == "outlaw" && rep > 75) return _offer.MinRel + 8;
	}
	return _offer.MinRel;
};

::Wuxia.SectRelations.teaHouseBuyManual <- function( _sectID, _manualID )
{
	if (!(_sectID in ::Wuxia.Config.Sects))
		return { ok = false, reason = "未找到该江湖宗门。" };

	local meet = ::Wuxia.SectRelations.resolveActiveMeeting(_sectID);
	if (!meet.Ok)
		return { ok = false, reason = meet.Reason };

	local sect = ::Wuxia.Config.Sects[_sectID];
	local offer = null;
	foreach (sm in sect.ShopManuals)
	{
		if (sm.ManualID == _manualID) { offer = sm; break; }
	}
	if (offer == null)
		return { ok = false, reason = "该宗门未传授此部秘籍。" };

	local rel = ::Wuxia.SectRelations.getRelation(_sectID);
	local reqRel = this.askingRelation(sect, offer);
	local moralNote = reqRel == offer.MinRel ? "" : (sect.Alignment == "righteous" ? "（义社凶名在外，门槛 +12）" : "（侠名过盛，绿林戒备，门槛 +8）");
	if (rel < reqRel)
		return { ok = false, reason = "与【" + sect.Name + "】交情不足（需 ≥" + reqRel + "，当前 " + rel + "）" + moralNote + "，可先奉茗论交或演武拆招。" };

	// Supreme manuals (`MinRel >= 45`) of sects that own an independent Mountain Gate require visiting the Mountain Gate (unless莫逆之交 rel >= 65)!
	local hasSanctum = (::Wuxia.SectRelations.getSectSanctumEntity(_sectID) != null);
	if (!meet.AtSanctum && hasSanctum && offer.MinRel >= 45 && rel < 65)
	{
		return { ok = false, reason = "镇派真传秘籍不在酒肆外传！请亲自前往【" + sect.Name + "】山门藏经阁拜求（或交情臻至 65 莫逆之交）。" };
	}

	if (::World.Assets.getMoney() < offer.Price)
		return { ok = false, reason = "行囊纹银不足（需 " + offer.Price + " 两）。" };

	local mdef = ::Wuxia.Slots.getManualDef(offer.ManualID);
	if (mdef == null)
		return { ok = false, reason = "秘籍数据异常。" };

	local mItem = ::new("scripts/items/misc/wx_manual_item");
	mItem.initManual(offer.ManualID);
	local payRes = ::Wuxia.Loot.purchaseEventItem(mItem, offer.Price, "OK");
	if (payRes == "NoMoney")
		return { ok = false, reason = "行囊纹银不足。" };
	if (payRes == "NoRoom")
		return { ok = false, reason = "行囊空间已满，请先整理仓库或开启藏经阁自动收纳。" };

	local newRel = ::Wuxia.SectRelations.addRelation(_sectID, 2);
	local destNote = ::Wuxia.Library.isAutoStoreEnabled() ? "已直接收录入【藏经阁】" : "已放入战团行囊";
	local venueStr = meet.AtSanctum ? ("于【" + meet.PlaceName + "】奉上香火束脩 ") : ("于【" + meet.PlaceName + "】奉上束脩 ");
	local msg = venueStr + offer.Price + " 两，请得【" + sect.Name + "】秘传《" + mdef.Name + "》（" + destNote + "，交情 +2 → " + newRel + "）！";
	return {
		ok       = true,
		message  = msg,
		showcase = {
			kind     = "learn_manual",
			outcome  = (mdef.Quality == "unique" || mdef.Quality == "secret") ? "crit" : "success",
			title    = "藏经奉脩 · 获授秘传",
			subtitle = sect.Name + " · " + destNote + "（交情 +2 → " + newRel + "）",
			items    = [::Wuxia.UI.buildManualShowcaseCard(offer.ManualID, destNote)],
			message  = msg
		}
	};
};

::Wuxia.SectRelations.teaHouseBanquet <- function( _sectID )
{
	if (!(_sectID in ::Wuxia.Config.Sects))
		return { ok = false, reason = "未找到该江湖宗门。" };

	local meet = ::Wuxia.SectRelations.resolveActiveMeeting(_sectID);
	if (!meet.Ok)
		return { ok = false, reason = meet.Reason };

	local cd = ::Wuxia.SectRelations.getTeaCooldownLeft("banq", _sectID, 3);
	if (cd > 0)
		return { ok = false, reason = "近日已拜会款待过该派，尚需相隔 " + cd + " 日再行登门。" };

	local cost = 350;
	if (::World.Assets.getMoney() < cost)
		return { ok = false, reason = "备办礼敬茗酒需纹银 " + cost + " 两，当前盘缠不足。" };

	::World.Assets.addMoney(-cost);
	::World.Flags.set("wx_tea_banq_" + _sectID, ::World.getTime().Days);
	local sect = ::Wuxia.Config.Sects[_sectID];
	local oldRel = ::Wuxia.SectRelations.getRelation(_sectID);
	local newRel = ::Wuxia.SectRelations.addRelation(_sectID, meet.AtSanctum ? 18 : 14);
	local gain = newRel - oldRel;
	local msg = meet.AtSanctum
		? ("亲登【" + meet.PlaceName + "】递帖奉礼、与执事长老品茗论道，【" + sect.Name + "】交情 +" + gain + "（当前：" + newRel + "）！")
		: ("于【" + meet.PlaceName + "】设上等酒席款待【" + sect.Name + "】游历门人，宗门交情 +" + gain + "（当前：" + newRel + "）！");
	return {
		ok       = true,
		message  = msg,
		showcase = {
			kind          = "sect_relation",
			outcome       = newRel >= 45 ? "great" : "success",
			title         = meet.AtSanctum ? "递帖奉茗 · 宾主尽欢" : "茶肆摆宴 · 把酒论交",
			subtitle      = meet.PlaceName + " · 奉礼 " + cost + " 两纹银",
			ritualCaption = meet.AtSanctum ? "递帖奉茗 · 礼敬宗门……" : "摆宴候客 · 把酒论交……",
			bannerImg     = ::Wuxia.SectRelations.getSanctumBannerUIPath(_sectID),
			sectName      = sect.Name,
			oldRel        = oldRel,
			newRel        = newRel,
			delta         = gain,
			stampText     = "交情 +" + gain,
			message       = msg
		}
	};
};

// Quotes contain no engine objects. On confirmation resolve the same actor,
// slot, manual, progress and venue again before rolling, charging or starting a cooldown.
::Wuxia.SectRelations.lessonChoices <- function( _sectID, _mode, _meet, _ticket = null )
{
	local spar = _mode == "spar", gate = _meet.AtSanctum;
	local manuals = {};
	foreach (m in ::Wuxia.Config.Sects[_sectID].ShopManuals) manuals[m.ManualID] <- true;
	local out = [], skipped = 0;
	local winExp = !spar ? 160 : (gate ? 60 : 40), studyExp = gate ? 85 : 65;
	local winStanding = spar ? this.relationOutcome(_sectID, gate ? 15 : 12).Gain : 0;
	local studyStanding = spar ? this.relationOutcome(_sectID, gate ? 10 : 7).Gain : 0;
	local tuition = gate ? 75 : 55;
	local askStanding = spar ? this.relationOutcome(_sectID, gate ? 6 : 3).Gain : 0;
	local pairStanding = spar ? this.relationOutcome(_sectID, gate ? 7 : 4).Gain : 0;
	local roster = ::World.getPlayerRoster();
	if (roster != null) foreach (bro in roster.getAll())
	{
		if (bro == null || !bro.isAlive()) continue;
		local c = ::Wuxia.Slots.getContainer(bro);
		if (c == null) continue;
		local props = bro.getCurrentProperties();
		local score = ::Math.floor(props.getMeleeSkill()) + ::Math.floor(props.getBravery() * 0.5);
		local chance = ::Math.max(0, ::Math.min(100, (score - 69) * 5));
		local entries = [];
		local mark = spar ? ::Wuxia.Mastery.lessonMark(bro) : 0;
		foreach (index, slot in c.m.Slots)
		{
			if (slot == null || slot.ManualID == null) continue;
			local check = ::Wuxia.Mastery.checkInfusionSlot(bro, c, index);
			if (!check.Ok) { ++skipped; continue; }
			local def = check.Def;
			local bonus = "Traits" in ::Wuxia ? ::Wuxia.Traits.getMasteryBonusMult(bro, def) : 0.0;
			local room = ::Wuxia.Mastery.remainingLessonExp(slot, def);
			if (room <= 0) { ++skipped; continue; }
			local req = ::Wuxia.Mastery.checkRequirements(bro, def);
			local key = _sectID + "/" + _mode + "/" + gate + "/" + ::World.getTime().Days + "/"
				+ winStanding + "/" + studyStanding + "/" + askStanding + "/" + pairStanding + "/" + mark + "/"
				+ room + "/" + req.Met + "/"
				+ bro.getID() + "/" + index + "/" + slot.ManualID + "/" + slot.Tier + "/" + slot.Exp + "/" + bonus + "/" + chance;
			if (_ticket != null)
			{
				if (key != _ticket) continue;
				return { ok = true, Actor = bro, Slot = index, Def = def, Score = score,
					WinExp = winExp, StudyExp = studyExp, Tuition = tuition, Room = room, Bonus = bonus, Mark = mark };
			}
			local next = def.Levels[slot.Tier].ExpNeeded;
			local win = ::Wuxia.Mastery.applyMasteryBonus(winExp, bonus);
			local study = ::Wuxia.Mastery.applyMasteryBonus(studyExp, bonus);
			local card = ::Wuxia.UI.buildManualShowcaseCard(def.ID);
			entries.push({
				ticket = key, name = def.Name, localStyle = slot.ManualID in manuals,
				icon = card != null ? card.icon : "", art = card != null ? card.overlayIcon : "",
				askExp = ::Math.min(room, ::Wuxia.Mastery.applyMasteryBonus(tuition, bonus)),
				room = room, category = def.Category, finalGate = !req.Met,
				tier = slot.Tier, exp = slot.Exp, need = next,
				gateHint = slot.Tier >= 2 && !req.Met && req.Missing.len() ? req.Missing[0] : "",
				winExp = ::Math.min(room, win), studyExp = ::Math.min(room, study),
				limited = (spar ? (chance > 0 && room < win) || (chance < 100 && room < study) : room < win)
			});
		}
		if (entries.len()) out.push({
			name = bro.getName(), chance = chance, books = entries, pair = mark,
			portrait = ::Wuxia.hasMember(bro,"getImagePath") ? bro.getImagePath() : "",
			level = ::Wuxia.hasMember(bro,"getLevel") ? bro.getLevel() : 1
		});
	}
	if (_ticket != null) return { ok = false, reason = "人选、功法或火候已经变化，请重新挑选。未扣银两与次数。" };
	if (!out.len()) return { ok = false, reason = "无人可受教。须装入尚能提升的完整功法，大成、封存、残本或已卡在三重门槛的功法均不可选。" };
	local verse = (::World.getTime().Days + _sectID.len() + _meet.PlaceName.len()) % 3;
	return { ok = true, students = out, skipped = skipped, winRelation = winStanding, studyRelation = studyStanding,
		askRelation = askStanding, pairRelation = pairStanding, venue = _meet.PlaceName, atGate = gate,
		school = ::Wuxia.Config.Sects[_sectID].Name, banner = this.getSanctumBannerUIPath(_sectID), verse = verse };
};

// Share one finite lesson. Transfer only unused BASE points, then apply each
// student's own talent once. A small remaining cap cannot eat the other seat.
::Wuxia.SectRelations.lessonShare <- function( _student, _half )
{
	local used = ::Math.min(_half, _student.Room);
	while (used > 1 && ::Wuxia.Mastery.applyMasteryBonus(used - 1, _student.Bonus) >= _student.Room)
		--used;
	return used;
};

::Wuxia.SectRelations.pairLesson <- function( _sectID, _meet, _first, _second )
{
	local half = _meet.AtSanctum ? 40 : 30;
	local left = this.lessonShare(_first, half), right = this.lessonShare(_second, half);
	local a = left + (half - right), b = right + (half - left);
	local match = _first.Mark != 0 && _first.Mark == -_second.Mark;
	local delta = (match ? 7 : 4) + (_meet.AtSanctum ? 3 : 0);
	local enemy = "", scene = "strike";
	if (match)
	{
		local memory = _first.Actor.getFlags();
		if (memory.has("wx_lesson_scene")) scene = memory.get("wx_lesson_scene");
		if (memory.has("wx_lesson_rival")) enemy = memory.get("wx_lesson_rival");
	}
	return {
		ok = true, retell = match, firstOpened = _first.Mark > 0, opponent = enemy, scene = scene,
		firstBase = a, secondBase = b, pool = 2 * half, delta = delta,
		relation = this.relationOutcome(_sectID, delta).Gain,
		firstExp = ::Math.min(_first.Room, ::Wuxia.Mastery.applyMasteryBonus(a, _first.Bonus)),
		secondExp = ::Math.min(_second.Room, ::Wuxia.Mastery.applyMasteryBonus(b, _second.Bonus))
	};
};

::Wuxia.SectRelations.pairPreview <- function( _sectID, _meet, _first, _second )
{
	if (typeof _first != "string" || typeof _second != "string") return { ok = false, reason = "请各择一门功法。" };
	local a = this.lessonChoices(_sectID, "spar", _meet, _first);
	if (!a.ok) return a;
	local b = this.lessonChoices(_sectID, "spar", _meet, _second);
	if (!b.ok) return b;
	if (a.Actor.getID() == b.Actor.getID()) return { ok = false, reason = "合练需两名不同的同伴。" };
	return this.pairLesson(_sectID, _meet, a, b);
};

::Wuxia.SectRelations.teaHouseSpar <- function( _sectID, _mode, _ticket = null, _partner = null )
{
	if (!(_sectID in ::Wuxia.Config.Sects))
		return { ok = false, reason = "未找到该江湖宗门。" };

	local meet = ::Wuxia.SectRelations.resolveActiveMeeting(_sectID);
	if (!meet.Ok)
		return { ok = false, reason = meet.Reason };

	local sect = ::Wuxia.Config.Sects[_sectID];
	if (_mode == "offend")
	{
		local oldRelOff = ::Wuxia.SectRelations.getRelation(_sectID);
		local nextRel = ::Wuxia.SectRelations.addRelation(_sectID, -35);
		local hasVend = ::Wuxia.SectRelations.isVendettaActive(_sectID);
		local vWarn = hasVend ? "该派已传下江湖追杀令，小心道上寻仇高手（可赴城镇易容阁敛息消解）！" : "双方梁子已结！";
		local actTxt = meet.AtSanctum ? ("于【" + meet.PlaceName + "】当众剑劈知客牌匾") : ("于【" + meet.PlaceName + "】当众拂袖撕碎门帖");
		local offMsg = actTxt + "，【" + sect.Name + "】交情 " + (nextRel - oldRelOff) + "（当前：" + nextRel + "）！" + vWarn;
		return {
			ok       = true,
			message  = offMsg,
			showcase = {
				kind          = "sect_relation",
				outcome       = "fail",
				title         = meet.AtSanctum ? "剑劈牌匾 · 当众断交" : "拂袖撕帖 · 结下梁子",
				subtitle      = sect.Name + (hasVend ? "已向江湖传下追杀令！" : "与义社彻底交恶"),
				ritualCaption = "拂袖断交 · 剑气裂匾……",
				sectName      = sect.Name,
				oldRel        = oldRelOff,
				newRel        = nextRel,
				delta         = nextRel - oldRelOff,
				stampText     = hasVend ? "江湖追杀令！" : "势同水火",
				message       = offMsg
			}
		};
	}

	local cd = ::Wuxia.SectRelations.getTeaCooldownLeft("spar", _sectID, 5);
	if (cd > 0)
		return { ok = false, reason = "近日已与该派切磋印证，需潜心体悟 " + cd + " 日后再行拆招。" };

	local paired = _mode == "duo", ask = _mode == "ask", gate = meet.AtSanctum;
	if ((!paired && !ask && _mode != "spar") || typeof _ticket != "string")
		return { ok = false, reason = "请选择登台者与拆招功法。" };
	local lesson = this.lessonChoices(_sectID, "spar", meet, _ticket);
	if (!lesson.ok) return lesson;
	local student = lesson.Actor, second = null, offer = null;
	if (paired)
	{
		if (typeof _partner != "string") return { ok = false, reason = "请邀一位同伴合练。" };
		second = this.lessonChoices(_sectID, "spar", meet, _partner);
		if (!second.ok) return second;
		if (second.Actor.getID() == student.getID()) return { ok = false, reason = "请换一位同伴合练。" };
		offer = this.pairLesson(_sectID, meet, lesson, second);
	}
	local strongWin = !paired && !ask && lesson.Score + ::Math.rand(1, 20) >= 90;
	local points = paired ? offer.firstBase : (ask ? lesson.Tuition : (strongWin ? lesson.WinExp : lesson.StudyExp));
	local gain = ::Wuxia.Mastery.addExpToSlot(student, lesson.Slot, points, true);
	if (!("ExpGained" in gain) || gain.ExpGained <= 0)
		return { ok = false, reason = "该门功法无法继续受教，未消耗拆招机会。" };
	local gainB = null;
	if (paired)
	{
		gainB = ::Wuxia.Mastery.addExpToSlot(second.Actor, second.Slot, offer.secondBase, true);
		if (offer.retell)
		{
			::Wuxia.OldFriends.closeLesson(student,second.Actor);
			student.getFlags().set("wx_lesson_pair", 0);
			second.Actor.getFlags().set("wx_lesson_pair", 0);
		}
	}
	::World.Flags.set("wx_tea_spar_" + _sectID, ::World.getTime().Days);
	local delta = paired ? offer.delta : ((ask ? 3 : (strongWin ? 12 : 7)) + (gate ? 3 : 0));
	local oldRel = this.getRelation(_sectID), newRel = this.addRelation(_sectID, delta);
	local relGain = newRel - oldRel;
	local name = student.getName(), friend = paired ? second.Actor.getName() : "";
	local title = strongWin ? "先得一手" : "一招之外";
	local story = "";
	if (paired && offer.retell)
	{
		title = "说回那一仗";
		local lead = offer.firstOpened ? name : friend, follow = offer.firstOpened ? friend : name;
		local enemy = offer.opponent != "" ? offer.opponent : "对手";
		if (offer.scene == "step")
		{
			title = "退路";
			story = gate ? lead + "在校场上划出三步。" + follow + "这回没有往后退，反倒绕到对面。「这一回，我掩你。」"
				: lead + "把一颗花生推到杯后。" + follow + "伸手移开杯前的另一颗。「那天要是再晚一步，我就走不了了。」";
		}
		else if (offer.scene == "cover")
		{
			title = "背后有人";
			story = gate ? follow + "在沙地上画了两双脚印。「让开那半步，我才看见你站在哪儿。」"
				+ lead + "笑着把脚印踩平。「再来。下回换你在后头接我。」"
				: "拿两只茶盏比划那天的阵势。" + follow + "刚把空盏撤下，" + lead
				+ "就把满的推了过去，分毫不差。「那天你也是这么快。」";
		}
		else if (offer.scene == "challenge")
		{
			title = "那一嗓子";
			story = gate ? "校场上，" + lead + "刚喊出半声，" + follow
				+ "已经到了安全地方。教头点了点头。「这回，听见了。」"
				: follow + "学着" + lead + "当时叫阵的腔调，才开口半桌人都回了头。"
				+ "两人相视大笑。「难怪连那" + enemy + "也撇下我，直盯着你。」";
		}
		else story = "「" + lead + "一出手，那" + enemy + "便露了破绽。" + follow + "，当时你看见了什么？」"
			+ (gate ? "两人换了位置，又将那一合走了一遍。" : "两双筷子在桌上换了个位置。掌柜忘了收碗，站着听完了这一仗。");
	}
	else if (paired)
	{
		title = gate ? "两人一势" : "隔桌递招";
		story = gate ? "两人脚下各有一片落叶。起初各练各的，直到一人退下，另一人恰好补上，风才卷走了两片叶。"
			: "「方才你快了半拍。」一双筷子轻敲碗沿，另一双刚好接住。等茶凉了，两人已经用不着数拍子了。";
	}
	else if (ask)
	{
		title = gate ? "松下授意" : "一盏茶的工夫";
		story = gate ? "前辈指着石阶上两道深浅不同的脚印。「心里越急，脚下越重。」再走一遍，松针只动了两根。"
			: "前辈把茶斟到杯沿，让" + name + "端着走了三趟。头一趟洒了半盏，末一趟，水面上的灯影都没碎。";
	}
	else if (strongWin)
		story = gate ? "两人同时收势。一片银杏叶从前辈肩头滑落，场边才响起一阵喝彩。" :
			"筷尖停在茶盏上方。对座的门人先笑起来，把最后一碟花生推到了" + name + "跟前。「这回我请。」";
	else
		story = gate ? "连退三步，鞋跟已经挨着石栏。前辈却让众人都来看那第三步。「前两步是慌，末一步才是功夫。」" :
			"只听一声脆响，筷子落在地上。" + name + "弯腰去捡，忽然看见了桌下那半步。这一招倒没白输。";
	local line = function(who, def, earned)
	{
		return who + "《" + def.Name + "》火候 +" + earned.ExpGained
			+ (earned.Advanced ? "，升至第 " + earned.NewTier + " 重" : (earned.BlockedByReq ? "，尚缺突破条件" : ""));
	};
	local sparMsg = line(name, lesson.Def, gain) + "。";
	if (paired) sparMsg += line(friend, second.Def, gainB) + "。";
	sparMsg += sect.Name + "交情 +" + relGain + "。";
	return {
		ok = true, message = sparMsg,
		showcase = {
			kind = "spar", outcome = (strongWin || gain.Advanced || (paired && gainB.Advanced)) ? "crit" : "success",
			title = title, subtitle = meet.PlaceName + " · " + sect.Name, atGate = gate, practiceMode = _mode,
			manualName = lesson.Def.Name, broName = name, story = story,
			rescued = paired && offer.retell && (offer.scene == "cover" || offer.scene == "challenge" || offer.scene == "step"),
			newForm = gain.Advanced ? ::Wuxia.Teamwork.breakthrough(lesson.Def.ID, gain.NewTier) : "",
			mateForm = paired && gainB.Advanced ? ::Wuxia.Teamwork.breakthrough(second.Def.ID, gainB.NewTier) : "",
			broImagePath = ::Wuxia.hasMember(student, "getImagePath") ? student.getImagePath() : "",
			strongWin = strongWin, verdict = paired ? (offer.retell ? "故招重演" : "同袍合练") :
				(ask ? "静心请教" : (strongWin ? "胜出" : "得了指点")),
			ritualCaption = paired ? (offer.retell && offer.scene != "strike" ? "你让半步，我接一程" : "一人递招，一人应声") : (ask ? "放慢一式，静听指点" : "来，请出招"),
			relGain = relGain, newRel = newRel, expGain = gain.ExpGained, message = sparMsg,
			nextTier = gain.Advanced ? gain.NewTier : 0, blocked = gain.BlockedByReq,
			mateName = friend, mateManual = paired ? second.Def.Name : "",
			mateImage = paired && ::Wuxia.hasMember(second.Actor, "getImagePath") ? second.Actor.getImagePath() : "",
			mateExp = paired ? gainB.ExpGained : 0, mateTier = paired && gainB.Advanced ? gainB.NewTier : 0,
			mateBlocked = paired && gainB.BlockedByReq,
			remainingDays = this.getTeaCooldownLeft("spar", _sectID, 5)
		}
	};
};

::Wuxia.SectRelations.tavernInquireRumor <- function( _request = null )
{
	local town = ::Wuxia.SectRelations.getCurrentTown();
	if (town == null)
		return { ok = false, reason = "须在城池【迎客酒肆】中方能向酒保与四方茶客打探秘闻。" };

	local cd = ::Wuxia.SectRelations.getTeaCooldownLeft("rumor", "global", 2);
	if (cd > 0)
		return { ok = false, reason = "近日刚在此间打探过风声，尚需隔 " + cd + " 日再有新消息传来。" };

	local cost = 160;
	if (::World.Assets.getMoney() < cost)
		return { ok = false, reason = "请酒保与行脚客饮酒打探需纹银 " + cost + " 两。" };

	::Wuxia.SectRelations.ensureWorldSectSanctums();
	local sought = null;
	if (_request != null)
	{
		local aim = ::Wuxia.StudyRoad.current();
		sought = ::Wuxia.StudyRoad.tavern(aim, town, this.getTownTeaHouseSeats(town));
		if (sought == null || sought.mark != _request)
			return { ok = false, reason = "线索已有变化，未花酒资。请重看行记。" };
		if (sought.invite) return ::Wuxia.StudyRoad.invite(town, sought.sid, cost);
	}
	local hiddenSanctums = [];
	foreach (sid, eid in ::Wuxia.SectRelations.AnchorCache.SectToSanctumID)
	{
		local ent = ::World.getEntityByID(eid);
		if (ent != null && ent.isAlive() && !ent.isDiscovered() && (sought == null || sid == sought.sid))
			hiddenSanctums.push({ sid = sid, ent = ent });
	}

	if (sought != null && hiddenSanctums.len() == 0)
		return { ok = false, reason = "打听不到这座山门，酒钱原数奉还。" };
	if (hiddenSanctums.len() > 0)
	{
		::World.Assets.addMoney(-cost);
		::World.Flags.set("wx_tea_rumor_global", ::World.getTime().Days);
		local picked = hiddenSanctums[::Math.rand(0, hiddenSanctums.len() - 1)];
		picked.ent.setDiscovered(true);
		::Wuxia.SectRelations.discoverSect(picked.sid);
		local info = ::Wuxia.SectRelations.getSectAnchorInfo(picked.sid);
		local dirNote = (info.dir != "" && info.dist >= 0) ? ("位于此处" + info.dir + "约 " + info.dist + " 格") : "已标明于九州舆图";
		local sectCfg = (picked.sid in ::Wuxia.Config.Sects) ? ::Wuxia.Config.Sects[picked.sid] : null;
		local regLbl = ::Wuxia.SectRelations.getRegionLabel(sectCfg != null ? sectCfg.Region : null);
		local rMsg = "奉上酒资 " + cost + " 两，老镖客低声指点迷津：已在世界舆图上标明独立山门【" + picked.ent.getName() + "】（" + dirNote + "），并录入《江湖名刺》！";
		return {
			ok       = true,
			message  = rMsg,
			showcase = {
				kind        = "rumor_sect",
				outcome     = "great",
				title       = "江湖秘闻 · 山门显迹",
				subtitle    = "酒肆老镖客暗传方位，已落印九州舆图与《江湖名刺》",
				bannerImg   = ::Wuxia.SectRelations.getSanctumBannerUIPath(picked.sid),
				sanctumName = picked.ent.getName(),
				sectName    = sectCfg != null ? sectCfg.Name : picked.ent.getName(),
				regionName  = regLbl,
				dirNote     = dirNote,
				message     = rMsg
			}
		};
	}

	// All Mountain Gates already discovered -> impart an undiscovered Alchemy Formula rumor!
	if ("Alchemy" in ::Wuxia && "unlockRandomUndiscoveredFormula" in ::Wuxia.Alchemy)
	{
		local unlockedPill = ::Wuxia.Alchemy.unlockRandomUndiscoveredFormula(3);
		if (unlockedPill != "")
		{
			::World.Assets.addMoney(-cost);
			::World.Flags.set("wx_tea_rumor_global", ::World.getTime().Days);
			local pIco = "ui/wx_icons/wx_glyph_cauldron.png";
			local pDesc = "游方老药师酒后吐露古方秘要，此后可在城镇【百工丹坊 · 八卦丹炉】按方炼制。";
			foreach (_pid, pdef in ::Wuxia.Config.Pills)
			{
				if (pdef.Name == unlockedPill)
				{
					if ("Icon" in pdef && pdef.Icon != "")
						pIco = (pdef.Icon.find("ui/") == 0) ? pdef.Icon : ("ui/items/" + pdef.Icon);
					if ("Description" in pdef && pdef.Description != "")
						pDesc = pdef.Description;
					break;
				}
			}
			local fMsg = "奉上酒资 " + cost + " 两，偶遇游方老药师酒后吐露古方秘要：已将《" + unlockedPill + "》配伍法度载入《丹经手札》！";
			return {
				ok       = true,
				message  = fMsg,
				showcase = {
					kind     = "formula_unlock",
					outcome  = "crit",
					title    = "酒肆奇闻 · 偶得古丹方",
					subtitle = "游方老药师吐露秘诀 · 已载入《丹经手札》",
					items    = [{
						isPill      = true,
						name        = "《" + unlockedPill + "》古丹方",
						icon        = pIco,
						grade       = 3,
						gradeTitle  = "酒肆秘方",
						gradeColor  = "#f0bc42",
						description = pDesc
					}],
					message  = fMsg
				}
			};
		}
	}

	return { ok = false, reason = "九州各派山门方位与市井丹方传闻皆已尽入掌中，暂无未明风声。" };
};

// Sanctum Pill-Elder Guidance (`求教宗门丹经`): at a Sect Mountain Gate with Relation >= 35, learn 1 undiscovered Alchemy Formula!
::Wuxia.SectRelations.sanctumAskAlchemy <- function( _sectID )
{
	if (!(_sectID in ::Wuxia.Config.Sects))
		return { ok = false, reason = "未找到该江湖宗门。" };

	local meet = ::Wuxia.SectRelations.resolveActiveMeeting(_sectID);
	if (!meet.Ok || !meet.AtSanctum)
		return { ok = false, reason = "唯有亲自登临宗门山门，方能入丹房求教秘传丹经。" };

	local rel = ::Wuxia.SectRelations.getRelation(_sectID);
	if (rel < 35)
		return { ok = false, reason = "需与本门交情达 35 以上，丹房长老方肯指点不传丹方（当前：" + rel + "）。" };

	local cd = ::Wuxia.SectRelations.getTeaCooldownLeft("alc", _sectID, 6);
	if (cd > 0)
		return { ok = false, reason = "丹房长老近日已指点过一卷丹诀，请隔 " + cd + " 日再来请益。" };

	local cost = 480;
	if (::World.Assets.getMoney() < cost)
		return { ok = false, reason = "奉上丹房香火资需纹银 " + cost + " 两。" };

	if (!("Alchemy" in ::Wuxia) || !("unlockRandomUndiscoveredFormula" in ::Wuxia.Alchemy))
		return { ok = false, reason = "丹经系统尚未就绪。" };

	local pillName = ::Wuxia.Alchemy.unlockRandomUndiscoveredFormula(5);
	if (pillName == "")
		return { ok = false, reason = "《丹经手札》全部 " + ::Wuxia.Config.Alchemy.Formulas.len() + " 道古方已尽数参透，再无未录之方！" };

	::World.Assets.addMoney(-cost);
	::World.Flags.set("wx_tea_alc_" + _sectID, ::World.getTime().Days);
	local sect = ::Wuxia.Config.Sects[_sectID];
	local fIcon = "ui/wx_icons/wx_glyph_cauldron.png";
	local fDesc = "长老亲授君臣药变之法，此后可在城镇【百工丹坊 · 八卦丹炉】按方开炉炼制。";
	foreach (pid, pdef in ::Wuxia.Config.Pills)
	{
		if (pdef.Name == pillName)
		{
			if ("Icon" in pdef && pdef.Icon != "")
				fIcon = (pdef.Icon.find("ui/") == 0) ? pdef.Icon : ("ui/items/" + pdef.Icon);
			if ("Description" in pdef && pdef.Description != "")
				fDesc = pdef.Description;
			break;
		}
	}
	local msg = "于【" + sect.Name + "】丹房奉上香火 " + cost + " 两，长老展卷亲授君臣火候——《" + pillName + "》古方已永久载入《丹经手札》！";
	return {
		ok       = true,
		message  = msg,
		showcase = {
			kind     = "formula_unlock",
			outcome  = "crit",
			title    = "丹房授诀 · 参悟古方",
			subtitle = sect.Name + " · 古方已永久载入《丹经手札》",
			items    = [{
				isPill      = true,
				name        = "《" + pillName + "》古丹方",
				icon        = fIcon,
				grade       = 3,
				gradeTitle  = "秘传古方",
				gradeColor  = "#f0bc42",
				description = fDesc
			}],
			message  = msg
		}
	};
};

// Award or deduct Sect Relations organically when slaying Outlaw Bosses or fighting Sect Patrols
::Wuxia.SectRelations.onCombatActorSlain <- function( _party, _isBoss )
{
	if (_party == null || ("isNull" in _party && _party.isNull()) || !::Wuxia.hasWorldField("State")) return;

	local flags = _party.getFlags();
	local patrol = (flags != null && flags.has("wx_sect_patrol")) ? flags.get("wx_sect_patrol") : "";
	if (typeof patrol != "string") patrol = "";
	local sid = patrol;
	if (sid == "" && flags != null && flags.has("wx_vendetta"))
	{
		local vd = flags.get("wx_vendetta");
		if (typeof vd == "string") sid = vd;
	}
	if (::Wuxia.hasMember(_party, "WX_GetBattleMode"))
	{
		if (_party.WX_GetBattleMode() == "trial") return;
		sid = _party.getSectID();
	}

	local isOutlaw = false;
	if (sid != null && typeof sid == "string" && sid != "" && (sid in ::Wuxia.Config.Sects))
	{
		isOutlaw = ::Wuxia.Config.Sects[sid].Alignment == "outlaw";
		if (patrol == sid)
		{
			this.discoverSect(sid);
			this.addRelation(sid, isOutlaw ? -6 : -12);
		}
		if (!isOutlaw) return;
	}
	else if (::Wuxia.hasWorldField("FactionManager"))
	{
		local faction = ::World.FactionManager.getFaction(_party.getFaction());
		isOutlaw = faction != null && (faction.getType() == ::Const.FactionType.Bandits ||
			("OrientalBandits" in ::Const.FactionType && faction.getType() == ::Const.FactionType.OrientalBandits));
	}
	if (isOutlaw && ::Wuxia.hasWorldField("Flags"))
	{
		local prevSlain = ::World.Flags.getAsInt("wx_sq_enemies_slain");
		::World.Flags.set("wx_sq_enemies_slain", prevSlain + 1);
	}

	if (!_isBoss) return;

	// Slaying a Boss boosts standing (+4) with the nearest Righteous/Neutral Sect Sanctum!
	local p = ::World.State.getPlayer();
	if (p == null || p.getTile() == null || ::World.EntityManager == null) return;
	local pTile = p.getTile();
	::Wuxia.SectRelations.ensureWorldSectSanctums();

	local bestSid = "";
	local minD = 9999;
	foreach (sid, eid in ::Wuxia.SectRelations.AnchorCache.SectToSanctumID)
	{
		if (!(sid in ::Wuxia.Config.Sects) || ::Wuxia.Config.Sects[sid].Alignment == "outlaw") continue;
		local ent = ::World.getEntityByID(eid);
		if (ent == null || !ent.isAlive() || ent.getTile() == null) continue;
		local d = pTile.getDistanceTo(ent.getTile());
		if (d < minD) { minD = d; bestSid = sid; }
	}
	if (bestSid != "")
	{
		local afterR = ::Wuxia.SectRelations.addRelation(bestSid, 4);
		if ("Tactical" in getroottable() && ::Tactical != null && ("EventLog" in ::Tactical) && ::Tactical.EventLog != null)
		{
			::Tactical.EventLog.logEx("斩除一方凶顽，【" + ::Wuxia.Config.Sects[bestSid].Name + "】闻讯嘉许（宗门交情 +4 → " + afterR + "）");
		}
	}
};
