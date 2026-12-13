// Read the same campaign values as the asset manager at hover time. Keep no
// references to a roster, settlement or map across saves.
::Wuxia.TravelSupplies <- {};
local travel = ::Wuxia.TravelSupplies;

travel.amount <- function( value )
{
	local tenths = ::Math.round(value * 10.0).tointeger();
	local whole = (tenths / 10).tointeger();
	return tenths % 10 == 0 ? "" + whole : whole + "." + (tenths % 10);
};

travel.rangeText <- function( low, high )
{
	return low == high ? "" + low : low + " 至 " + high;
};

travel.warning <- function( text )
{
	return "[color=" + ::Const.UI.Color.NegativeValue + "]" + text + "[/color]";
};

travel.nearby <- function( tile, towns )
{
	local nearest = null, distance = 0;
	foreach (town in towns)
	{
		if (town == null || !town.isAlive() || !town.isDiscovered() || !town.isEnterable()) continue;
		local d = tile.getDistanceTo(town.getTile());
		if (nearest == null || d < distance)
		{
			nearest = town;
			distance = d;
		}
	}
	if (nearest == null) return "";
	return "\n最近可进的已知城镇是" + nearest.getName() + "，相距 " + distance + " 格（直线）。";
};

travel.rations <- function( have, daily )
{
	local text = "存粮 " + this.amount(have) + " 份。";
	if (daily <= 0) return text + "眼下无需消耗随身干粮。";
	text += "按当前地形，每天约用 " + this.amount(daily) + " 份。\n";
	// Round endurance down so the last partial day is never promised in full.
	local days = ::Math.floor(10.0 * have / daily) / 10.0;
	if (have <= 0) return text + this.warning("已经断粮，尽快补给。");
	if (days < 1.0) return text + this.warning("口粮不足一天，尽快补给。");
	local line = "约够 " + this.amount(days) + " 天。";
	if (days < 2.0) line = this.warning(line);
	return text + line + "临期的干粮先吃，变质会缩短可用天数。";
};

travel.pay <- function( have, wage )
{
	local text = "现银 " + have + " 两。";
	if (wage <= 0) return text + "眼下无人领饷。";
	text += "全队日饷 " + wage + " 两。\n";
	if (have < wage) return text + this.warning("下次发饷还差 " + (wage - have) + " 两。");
	return text + "只算日饷，可发 " + ::Math.floor(have.tofloat() / wage).tointeger() + " 天。留足下一天的饷银，还可花 " + (have - wage) + " 两。";
};

travel.repairs <- function( have, limit, need )
{
	local text = "修甲资材 " + have + " / " + limit + "。";
	if (need.ArmorParts <= 0) return text + "眼下没有待修装备。";
	text += "修完随身装备和行囊中勾选的物件，约需 " + need.Hours + " 小时、" + need.ArmorParts + " 份资材。";
	if (have < need.ArmorParts) text += "\n" + this.warning("还缺 " + (need.ArmorParts - have) + " 份。");
	return text;
};

travel.medical <- function( have, limit, need )
{
	local text = "行军药材 " + have + " / " + limit + "。";
	if (need.MedicineMax <= 0) return text + "眼下没有需要消耗药材的伤病。";
	text += "现有伤病约需 " + this.rangeText(need.DaysMin, need.DaysMax) + " 天、" + this.rangeText(need.MedicineMin, need.MedicineMax) + " 份药材。";
	if (have < need.MedicineMin) text += "\n" + this.warning("至少还缺 " + (need.MedicineMin - have) + " 份。");
	else if (have < need.MedicineMax) text += "\n" + this.warning("若伤势恢复较慢，最多还需 " + (need.MedicineMax - have) + " 份。");
	return text;
};

// Keep the advice tied to the current fighting line. Never name somebody
// sitting in reserve, holding the wrong weapon or missing a prepared move.
travel.company <- function( roster, limit, fieldLimit )
{
	local fielded = 0, first = null, slot = 18, duties = {};
	foreach (bro in roster)
	{
		if (bro == null || !bro.isAlive()) continue;
		local pos = bro.getPlaceInFormation();
		if (pos < 0 || pos >= 18) continue;
		++fielded;
		local name = bro.getName();
		if (name == null || name == "" || name.find("[") != null || name.find("<") != null) continue;
		local ready = ::Wuxia.ReadyMoves.forActor(bro).Selected;
		foreach (key, form in ::Wuxia.Teamwork.Forms)
			if (form.ID in ready && (!(key in duties) || pos < duties[key].pos))
				duties[key] <- { name = name, pos = pos };
		if (pos >= slot || !("actives.wx_sword_combo" in ready)) continue;
		local skill = bro.getSkills().getSkillByID("actives.wx_sword_combo");
		if (skill == null || !("WX_FormLimit" in skill.m) || skill.m.WX_FormLimit != 1) continue;
		first = name;
		slot = pos;
	}
	local text = "在册 " + roster.len() + " / " + limit + " 人。上阵 " + fielded + " / " + fieldLimit
		+ " 人，候补 " + (roster.len() - fielded) + " 人。\n按 I 或 C 查看名册，调换出战与候补。";
	if (fielded < 2 || fieldLimit < 2) return text;
	if (first != null || "signal" in duties)
	{
		local lead = first != null ? first + "使「起剑」命中" : "";
		if ("signal" in duties) lead += (first == null ? "" : "，或由") + duties.signal.name + "用「望隙传声」点出贴着同伴的敌人";
		text += "\n" + lead + "，可留破绽。趁敌人回合没结束，同伴再打，下一击伤害提高 15%。";
	}
	if ("press" in duties) text += "\n" + duties.press.name + "可用「合势破阵」接招，打乱敌人的架势。";
	if ("cover" in duties) text += "\n" + duties.cover.name + "可用「换位接阵」把身边的同伴换下来。";
	if ("challenge" in duties) text += "\n" + duties.challenge.name + "可用「揽敌护友」叫阵，替同伴分忧。";
	if ("step" in duties) text += "\n" + duties.step.name + "可用「借位抽身」退到同伴身边。";
	return text;
};

travel.describe <- function( id )
{
	if (!("World" in getroottable()) || ::World == null || !("Assets" in ::World) || ::World.Assets == null
		|| !("State" in ::World) || ::World.State == null) return null;
	local a = ::World.Assets;
	if (id == "assets.Money")
		return a.isConsumingAssets() ? this.pay(a.getMoney(), a.getDailyMoneyCost()) : "现银 " + a.getMoney() + " 两。眼下暂停发饷。";
	if (id == "assets.Food")
	{
		local party = ::World.State.getPlayer();
		if (party == null || !party.isAlive()) return null;
		local tile = party.getTile();
		if (tile == null) return null;
		local rate = a.isConsumingAssets() && a.isUsingProvisions()
			? a.getDailyFoodCost() * ::Const.World.TerrainFoodConsumption[tile.Type] * a.m.FoodConsumptionMult : 0.0;
		local text = this.rations(a.getFood(), rate);
		if (rate > 0 && ::World.EntityManager != null)
			text += this.nearby(tile, ::World.EntityManager.getSettlements());
		return text + ::Wuxia.Courier.onRoad(tile);
	}
	if (id == "assets.MoralReputation") return "江湖中人眼下对你的评价是「" + a.getMoralReputationAsText() + "」。行事与取舍会影响奇遇和委托。";
	if (id == "assets.Brothers")
		return this.company(::World.getPlayerRoster().getAll(), a.getBrothersMax(), a.getBrothersMaxInCombat());
	if (id != "assets.Supplies" && id != "assets.Medicine" && id != "assets.Ammo") return null;
	local limit = ::Const.Difficulty.MaxResources[a.getEconomicDifficulty()];
	if (id == "assets.Supplies") return this.repairs(a.getArmorParts(), limit.ArmorParts + a.m.ArmorPartsMaxAdditional, a.getRepairRequired());
	if (id == "assets.Medicine") return this.medical(a.getMedicine(), limit.Medicine + a.m.MedicineMaxAdditional, a.getHealingRequired());
	return "储备 " + a.getAmmo() + " / " + (limit.Ammo + a.m.AmmoMaxAdditional) + "。战后自动补给，出城前可在市集添置。";
};
