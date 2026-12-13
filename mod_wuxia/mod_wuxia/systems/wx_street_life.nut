// One dialect of the same four familiar services per built-up region.
// Resolve from the settlement's existing architecture. No extra world objects.
::Wuxia.Streets <- {
	Shop = { ["building.tavern"] = 0, ["building.marketplace"] = 1, ["building.crowd"] = 2, ["building.temple"] = 3 },
	Signs = {
		hamlet = ["杏花酒肆", "谷场集市", "槐下招贤", "乡里医祠"],
		river = ["听潮酒楼", "鱼梁集市", "渡头招贤", "柳岸医祠"],
		fort = ["卸甲酒肆", "军需集市", "辕门招贤", "营前医馆"],
		peak = ["松风酒舍", "山货集市", "松亭招贤", "云台医祠"],
		oasis = ["葡萄酒坊", "驼铃集市", "毡帐招贤", "绿洲医馆"],
		city = ["醉仙酒楼", "锦绣集市", "茶楼招贤", "济世医祠"]
	},
	Trade = {
		["building.weaponsmith"] = "craft", ["building.armorsmith"] = "craft",
		["building.fletcher"] = "craft", ["building.training_hall"] = "craft",
		["building.taxidermist"] = "guild", ["building.alchemist"] = "guild",
		["building.barber"] = "guild", ["building.kennel"] = "guild", ["building.arena"] = "gate"
	},
	Voice = {
		hamlet = "槐阴底下留着一条空凳，专等过路的生面孔。",
		river = "水牌上记的都是小名，喊大名船家倒不应。",
		fort = "更鼓没响，酒客先把盔摆成了一排。",
		peak = "过午收了药篓，卖药人便在松亭里比划起拳脚。",
		oasis = "商队的人围成一圈，拿葡萄干摆出走过的路。",
		city = "说书人一拍醒木，二楼的酒盅也都放下了。"
	}
};
local street = ::Wuxia.Streets;

street.key <- function( _town, _profile = null )
{
	if (_town.isSouthern()) return "oasis";
	if (_town.isMilitary()) return "fort";
	local prof = _profile != null ? _profile : _town.WX_ComputeArchProfile();
	switch (prof.NamePool)
	{
		case "water_town": return "river";
		case "sect_town": return "peak";
		case "village": return "hamlet";
	}
	return "city";
};

// A painted plate contains the skyline, streets and quay. Native slots,
// contacts, situations and the mood overlay remain in their original order.
street.square <- function( _town, _sheet, _profile = null )
{
	if (_sheet == null || typeof _sheet != "table") return _sheet;
	local prof = _profile != null ? _profile : _town.WX_ComputeArchProfile();
	local k = this.key(_town,prof), night = !::World.getTime().IsDaytime;
	local dock = _town.hasBuilding("building.port");
	local square = dock && (k != "river" || _town.getSize() >= 3) ? "harbor"
		: (prof.IsSnow && !dock && k != "river" ? "snow" : k);
	_sheet.Background = "ui/settlements/wx_square_" + square + (night ? "_night" : "") + ".jpg";
	foreach (field in ["BackgroundCenter","BackgroundLeft","BackgroundRight","Ramp","RampPathway","Water"])
		if (field in _sheet) _sheet[field] = null;
	// The original building scripts do not all use the same dusk cutoff.
	foreach (slot in _sheet.Slots)
	{
		if (slot == null || slot.Image == null || slot.Image.find("ui/settlements/wx_bldg_") != 0) continue;
		if (slot.Image.find("_closed") != null && slot.Image.find("_arena_gate_") == null) continue;
		local path = slot.Image, i = path.find("_night");
		if (i != null) path = path.slice(0,i);
		if (path == "ui/settlements/wx_bldg_crowd") path += "_" + k;
		slot.Image = path + (night ? "_night" : "");
	}
	return _sheet;
};

street.front <- function( _town, _id, _base )
{
	local mark = this.key(_town);
	if (_id in this.Shop)
	{
		local pos = this.Shop[_id];
		return { Image = _base[0] + "_" + mark, Name = this.Signs[mark][pos],
			Words = pos == 2 ? this.Voice[mark] + _base[2] : _base[2] };
	}
	local tail = this.Trade.rawin(_id) ? "_" + this.Trade[_id] : "";
	if (_id == "building.port") tail = _town.getSize() >= 3 || _town.isSouthern() ? "_sea" : "_river";
	return { Image = _base[0] + tail, Name = _base[1], Words = _base[2] };
};

street.plaques <- function( _town )
{
	local labels = {}, names = this.Signs[this.key(_town)];
	foreach (id, pos in this.Shop)
	{
		local path = ::Wuxia.Config.WorldVisuals.BuildingMap[id][0];
		labels[path] <- names[pos];
	}
	return labels;
};
