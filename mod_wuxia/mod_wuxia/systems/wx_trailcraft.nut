// Local hosts will help for a fee before a company learns a craft. All six
// crafts share the same rest window, including work done in another town.
::Wuxia.Trailcraft <- { RestDays = 3, HostFee = 18 };
local trail = ::Wuxia.Trailcraft;

trail.patient <- function( _key, _p )
{
	local label = "", amount = 0, current = 0, cap = 0, need = 0;
	if (_key == "herbs")
	{
		current = _p.getHitpoints();
		cap = _p.getHitpointsMax();
		if (current >= cap) return null;
		amount = ::Math.min(cap - current, ::Math.max(8, ::Math.floor(cap * 0.20).tointeger()));
		label = "气血";
		need = (current * 2 <= cap ? 92 : 40) + 10.0 * (cap - current) / cap;
	}
	else if (_key == "forge")
	{
		local body = _p.getItems().getItemAtSlot(::Const.ItemSlot.Body);
		if (body == null || !::Wuxia.hasMember(body, "setCondition")) return null;
		current = body.getCondition();
		cap = body.getConditionMax();
		if (current >= cap) return null;
		amount = ::Math.min(36, cap - current);
		label = "身甲";
		need = (current * 5 <= cap * 2 ? 73 : 25) + 10.0 * (cap - current) / cap;
	}
	else if (_key == "well")
	{
		local sk = _p.getSkills(), injury = sk.getSkillByID("effects.wx_internal_injury");
		if (sk.hasSkill("effects.wx_scatter_weakness")) label = "散功可解";
		if (injury != null && injury.m.Severity > 0)
			label += (label == "" ? "" : "、") + (injury.m.Severity > 1 ? "重伤转轻" : "轻伤可解");
		if (label == "") return null;
		need = (injury != null && injury.m.Severity > 1) ? 90 : 64;
	}
	else return null;
	if (amount > 0) label += " " + current + " → " + (current + amount) + " / " + cap;
	return { id = _p.getID(), name = _p.getName(), portrait = _p.getImagePath(), label = label, amount = amount, need = need };
};

trail.cast <- function()
{
	local list = [];
	foreach (p in ::Wuxia.Events.getAliveBros())
	{
		if (p.isGuest()) continue;
		local mood = ::Wuxia.hasMember(p, "getMood") ? p.getMood() : p.getMoodState();
		if (mood < 5.0) list.push({ who = p, mood = mood, id = p.getID() });
	}
	list.sort(@(a,b) a.mood == b.mood ? a.id <=> b.id : a.mood <=> b.mood);
	if (list.len() > 3) list.resize(3);
	return list;
};

trail.quote <- function( _d, _local )
{
	local a = ::World.Assets, k = _d.Key, book = ::Wuxia.Gazetteer;
	local cost = (_local ? this.HostFee : 0) + (k == "ferry" ? 22 : (k == "stage" ? 15 : 0));
	local tools = k == "forge" ? 3 : (k == "tower" ? 2 : 0);
	local meds = k == "well" ? 4 : (k == "herbs" ? 3 : 0);
	local q = { cost = cost, tools = tools, meds = meds, block = "", people = [], preview = "", fee = _local ? this.HostFee : 0 };
	local day = book.num("rest");
	q.spare <- day > ::World.getTime().Days && book.num("provision") > 0;
	if (day > ::World.getTime().Days && !q.spare) q.block = "全队已休整，第 " + day + " 日再用。";
	else if (a.getMoney() < cost) q.block = "还差 " + (cost - a.getMoney()) + " 银。";
	else if (a.getMedicine() < meds) q.block = "还缺 " + (meds - a.getMedicine()) + " 份伤药。";
	else if (a.getArmorParts() < tools) q.block = "还缺 " + (tools - a.getArmorParts()) + " 份器械。";
	if (k == "herbs" || k == "forge" || k == "well")
	{
		foreach (person in ::Wuxia.Events.getAliveBros())
		{
			if (person.isGuest()) continue;
			local row = this.patient(k, person);
			if (row != null) q.people.push(row);
		}
		q.people.sort(@(a,b) a.need == b.need ? a.id <=> b.id : b.need <=> a.need);
		if (q.block == "" && q.people.len() == 0) q.block = k == "forge" ? "没有需要补缀的身甲。" :
			(k == "herbs" ? "同伴都已气血充足。" : "无人有临时内伤或散功虚弱。");
	}
	else if (k == "stage")
	{
		foreach (v in this.cast()) q.preview += (q.preview == "" ? "" : "、") + v.who.getName();
		if (q.block == "" && q.preview == "") q.block = "大家已兴致高昂。";
	}
	else if (k == "tower")
	{
		local cap = ::Const.Difficulty.MaxResources[a.getEconomicDifficulty()].Ammo + a.m.AmmoMaxAdditional;
		if (q.block == "" && a.getAmmo() + 16 > cap) q.block = "还需腾出 " + (a.getAmmo() + 16 - cap) + " 份弹药的地方。";
	}
	else if (k == "ferry" && q.block == "" && !a.getStash().hasEmptySlot()) q.block = "行囊需留出一格。";
	return q;
};

// Compare current needs only when the player asks. The ordinary costed
// preview and its usual confirmation still handle the resulting action.
trail.suggest <- function( _page )
{
	if (!_page.spare && _page.ready > _page.today)
	{
		_page.note = "全队已休整。第 " + _page.ready + " 日可再用手艺。";
		return;
	}
	local best = 0, reason = "", choice = "";
	foreach (r in _page.rows)
	{
		if (!r.knows || !("craft" in r) || r.craft.block != "") continue;
		local q = r.craft, score = 0, text = "";
		if (q.people.len() > 0)
		{
			local first = q.people[0];
			score = first.need;
			text = first.name + " · " + first.label;
		}
		else if (r.key == "ferry")
		{
			local a = ::World.Assets;
			if (!a.isConsumingAssets() || !a.isUsingProvisions()) continue;
			local tile = ::World.State.getPlayer().getTile();
			local cost = a.getDailyFoodCost() * ::Const.World.TerrainFoodConsumption[tile.Type] * a.m.FoodConsumptionMult;
			if (cost <= 0 || a.getFood() >= 2 * cost) continue;
			score = a.getFood() < cost ? 110 : 71;
			text = a.getFood() < cost ? "按脚下地形，存粮不足一天。" : "按脚下地形，存粮不足两天。";
		}
		else if (r.key == "stage")
		{
			local c = this.cast();
			if (!c.len() || c[0].mood >= 3.0) continue;
			score = c[0].mood < 1.5 ? 72 : 41;
			text = c[0].who.getName() + "的兴致有些低。";
		}
		else if (r.key == "tower" && _page.ammo < 24)
		{
			score = _page.ammo < 8 ? 68 : 32;
			text = "行囊里还有 " + _page.ammo + " 份弹药。";
		}
		if (score > best) { reason = text; choice = r.key; best = score; }
	}
	if (choice == "") { _page.note = "眼下没有能用随行手艺应急的缺口。也可翻页自选。"; return; }
	_page.key = choice;
	_page.advice <- true;
	_page.note = "行前一看　" + reason + "　可另选手艺。";
};

trail.use <- function( _d, _local, _id )
{
	local q = this.quote(_d, _local), k = _d.Key, a = ::World.Assets, summary = "";
	if (q.block != "") return q.block;
	local who = null, pick = null;
	if (q.people.len() > 0)
	{
		foreach (r in q.people) if (r.id == _id) pick = r;
		if (pick == null) return "请重新选一名同伴。";
		foreach (v in ::Wuxia.Events.getAliveBros()) if (v.getID() == pick.id) who = v;
		if (who == null) return "这位同伴已经离队。";
		summary = who.getName() + " · " + pick.label + "。";
	}
	switch (k)
	{
		case "ferry":
			local fish = ::new("scripts/items/supplies/dried_fish_item");
			if (!a.getStash().hasEmptySlot() || a.getStash().add(fish) == null) return "行囊里没有空位。";
			a.updateFood();
			break;
		case "herbs":
			who.setHitpoints(who.getHitpoints() + pick.amount);
			break;
		case "forge":
			local armor = who.getItems().getItemAtSlot(::Const.ItemSlot.Body);
			armor.setCondition(::Math.min(armor.getConditionMax(), armor.getCondition() + pick.amount));
			::Wuxia.Armory.syncActorHandheldAndArmor(who);
			break;
		case "tower":
			a.addAmmo(16);
			summary = "弹药 +16。";
			break;
		case "well":
			local sk = who.getSkills(), inj = sk.getSkillByID("effects.wx_internal_injury");
			sk.removeByID("effects.wx_scatter_weakness");
			if (inj != null && inj.m.Severity > 1) { inj.m.Severity = 1; inj.updateLabel(); }
			else if (inj != null && inj.m.Severity == 1) inj.cureTemporary();
			sk.update();
			break;
		case "stage":
			foreach (listener in this.cast()) ::Wuxia.Events.addMood(listener.who, 0.6, "听了一回围火说书");
			summary = q.preview + "听得入了神。";
			break;
		default: return "没有这种手艺。";
	}
	if (q.cost > 0) ::Wuxia.Events.addMoney(-q.cost);
	if (q.tools || q.meds) ::Wuxia.Events.addSupplies(-q.tools, -q.meds, 0);
	if (q.spare)
	{
		::Wuxia.Gazetteer.save("provision", ::Wuxia.Gazetteer.num("provision") - 1);
		summary += "用掉了故人备的那份行装。";
	}
	else ::Wuxia.Gazetteer.save("rest", ::World.getTime().Days + this.RestDays);
	return summary + _d.Done;
};
