// Six roads, one ordinary event draw and a page in the existing post house.
// World flags hold scalars only. Payment happens on choosing, never on reading.
::Wuxia.Crossroads <- { Rows = ::Wuxia.Config.WX_Meetings, ByKey = {}, Pause = 5 };
local tales = ::Wuxia.Crossroads;
foreach (d in tales.Rows) tales.ByKey[d.Key] <- d;

tales.num <- function( _part )
{
	local key = "wx_cross_" + _part;
	return ::World.Flags.has(key) ? ::World.Flags.getAsInt(key) : 0;
};

tales.text <- function( _part )
{
	local key = "wx_cross_" + _part;
	return ::World.Flags.has(key) ? ::World.Flags.get(key) : "";
};

tales.put <- function( _part, _value )
{
	::World.Flags.set("wx_cross_" + _part, _value);
};

tales.unseen <- function( _id )
{
	return _id in this.ByKey && !this.num("day_" + _id);
};

tales.score <- function()
{
	if (!::Wuxia.Events.isWorldReady() || !::Wuxia.hasWorldField("Flags")) return 0;
	local day = ::World.getTime().Days, tile = ::World.State.getPlayer().getTile();
	if (day < 2 || day < this.num("again") || tile == null || !tile.HasRoad) return 0;
	if (this.unseen(this.text("wish"))) return 65;
	foreach (d in this.Rows) if (this.unseen(d.Key)) return 27;
	return 0;
};

// A question at any post house reserves the next draw. No extra interrupt
// is forced into a contract, seal event or the player's camp.
tales.draw <- function()
{
	local wish = this.text("wish");
	if (this.unseen(wish)) return this.ByKey[wish];
	local where = ::Wuxia.Events.getRegion(), picks = [];
	foreach (d in this.Rows)
	{
		if (!this.unseen(d.Key)) continue;
		picks.push(d);
		foreach (p in d.Places)
			if (where == p) { picks.push(d); picks.push(d); }
		if (d.Key == "paper" && ::Wuxia.Events.isNight()) picks.push(d);
	}
	return picks.len() ? picks[::Math.rand(0, picks.len()-1)] : null;
};

tales.who <- function( _d )
{
	foreach (p in ::Wuxia.Events.getAliveBros())
	{
		if (p.isGuest()) continue;
		local bg = p.getBackground();
		if (bg == null) continue;
		foreach (role in _d.Past) if (bg.getID() == "background." + role) return p;
	}
	return null;
};

tales.cost <- function( _d )
{
	local v = _d.Cost;
	if (v[0] > 0) return v[0] + " 两";
	if (v[1] > 0) return v[1] + " 份器械";
	return v[2] + " 份伤药";
};

tales.canHelp <- function( _d )
{
	local v = _d.Cost, a = ::World.Assets;
	return a.getMoney() >= v[0] && a.getArmorParts() >= v[1] && a.getMedicine() >= v[2];
};

tales.begin <- function( _ev, _screen )
{
	local d = this.ByKey[_ev.m.WX_Case], expert = this.who(d);
	::Wuxia.UI.playShowcaseSound("wx_tales_" + d.Key);
	_screen.List = [];
	_screen.Options = [];
	_screen.Characters = [];
	_screen.Text = "[img]gfx/ui/events/wx_tale_" + d.Key + "_road.png[/img]" + d.Intro;
	if (expert != null)
	{
		_screen.Characters.push(expert.getImagePath());
		_screen.Options.push({ Text = expert.getName() + "有法子，" + d.Clever + "。不花钱物。",
			function getResult( _event ) { return ::Wuxia.Crossroads.decide(_event, 2); } });
	}
	else if (this.canHelp(d))
		_screen.Options.push({ Text = d.Help + "（" + this.cost(d) + "）。",
			function getResult( _event ) { return ::Wuxia.Crossroads.decide(_event, 2); } });
	else
		_screen.Text += "\n\n" + d.Help + "还需" + this.cost(d) + "。若有" + d.Skill + "同行，也能帮忙。";
	_screen.Options.push({ Text = d.Work + "（得 " + d.Pay + " 两）。",
		function getResult( _event ) { return ::Wuxia.Crossroads.decide(_event, 1); } });
	_screen.Options.push({ Text = "今日赶路，改日有缘再见。", function getResult( _event ) { return 0; } });
};

tales.decide <- function( _ev, _choice )
{
	local k = _ev.m.WX_Case;
	if (!this.unseen(k)) return 0;
	local d = this.ByKey[k], helper = _choice == 2 ? this.who(d) : null;
	if (_choice == 2 && helper == null && !this.canHelp(d)) return "A";
	local day = ::World.getTime().Days, ev = ::Wuxia.Events;
	_ev.m.WX_Changes = [];
	local list = _ev.m.WX_Changes;
	if (_choice == 1)
		ev.addMoney(d.Pay, list);
	else if (helper != null)
	{
		this.put("who_" + k, helper.getName());
		ev.addMood(helper, 0.45, "替" + d.Face + "解了难处", list);
	}
	else
	{
		ev.addMoney(-d.Cost[0], list);
		ev.addSupplies(-d.Cost[1], -d.Cost[2], 0, list);
	}
	this.put("day_" + k, day);
	this.put("way_" + k, _choice);
	this.put("again", day + this.Pause);
	if (this.text("wish") == k) this.put("wish", "");
	return "B";
};

tales.finish <- function( _ev, _screen )
{
	local k = _ev.m.WX_Case, d = this.ByKey[k], helped = this.num("way_" + k) == 2;
	_screen.List = _ev.m.WX_Changes;
	_screen.Characters = [];
	_screen.Text = "[img]gfx/ui/events/wx_tale_" + k + "_road.png[/img]" + (helped ? d.Good : d.Wage)
		+ "\n\n明日起，去任何城镇的驿站翻看「萍水相逢」，便知此事的下文。" + (helped ? "有一份谢礼等你来挑。" : "");
};

tales.roadGift <- function( _d )
{
	local ev = ::Wuxia.Events;
	switch (_d.Key)
	{
		case "boats": return "风干鱼一份，行囊满则折银 45 两。" + ev.supplyQuote(4,0,0);
		case "screen": return "全队心情好转，已装配的功法各得 8 点火候。";
		case "drum": return "营中余粮已分完，还剩这些。" + ev.supplyQuote(8,0,20);
		case "orchid": return "每名伤员恢复约两成气血。" + ev.supplyQuote(0,6,0);
		case "caravan": return "寄卖一匹锦，在另一座城镇的驿站收 136 两。不占行囊。";
		case "paper": return "风评 +2，山河图志的手艺可额外休整一次，仍要备料。";
	}
	return "";
};

tales.present <- function( _d, _town )
{
	local ev = ::Wuxia.Events, walk = ::Wuxia.Gazetteer;
	local quote = this.roadGift(_d);
	switch (_d.Key)
	{
		case "boats":
			local tools = ev.supplyQuote(4,0,0);
			local packed = ev.giveFood("scripts/items/supplies/dried_fish_item", "风干鱼");
			ev.addSupplies(4,0,0);
			return (packed ? "收了风干鱼一份。" : "风干鱼折银 45 两。") + tools;
		case "screen":
			ev.addCompanyMood(0.6, "合看了一场皮影戏");
			ev.addCompanyMastery(8);
			break;
		case "drum": ev.addSupplies(8,0,20); break;
		case "orchid":
			foreach (p in ev.getAliveBros())
				if (!p.isGuest() && p.getHitpoints() < p.getHitpointsMax()) ev.healBro(p, 0.2);
			ev.addSupplies(0,6,0);
			break;
		case "caravan":
			this.put("bale", _town.getID());
			this.put("shop", _town.getName());
			break;
		case "paper":
			ev.addReputation(0,2);
			walk.save("provision", walk.num("provision")+1);
			break;
	}
	return quote;
};

// The introduction opens an audience, not free recruitment or an extra
// merchant rotation. A guest already present, lost or sponsored isn't replaced.
tales.friend <- function( _d )
{
	local inn = ::Wuxia.Wayfarers, g = inn.ByKey[_d.Guest], sect = g.Sect;
	local available = inn.origin() != g.Origin && !inn.count(g,"joined") && inn.sponsor(g) == "";
	local text = ::Wuxia.Config.Sects[sect].Name + "交情 +3";
	if (available) text += "。另得荐帖，酒肆可随时邀" + g.Name + "，安家银 " + g.Price + " 两";
	return { have = available, text = text + "。", guest = g };
};

tales.atPost <- function( _town, _d )
{
	local k = _d.Key, day = this.num("day_" + k);
	if (!day || day >= ::World.getTime().Days) return false;
	if (this.num("end_" + k) == 0) return true;
	return k == "caravan" && this.num("bale") != 0 && this.num("bale") != _town.getID();
};

tales.newMail <- function( _town )
{
	foreach (d in this.Rows) if (this.atPost(_town,d)) return true;
	return false;
};

tales.page <- function( _town, _d, _street )
{
	local d = _d, k = d.Key, today = ::World.getTime().Days;
	local day = this.num("day_" + k), way = this.num("way_" + k), stop = this.num("end_" + k);
	local helped = way == 2, who = this.text("who_" + k), heard = this.text("wish") == k;
	local hot = this.atPost(_town, d);
	local row = { key = k, name = d.Name, person = d.Face, day = day, state = "rumor",
		line = d.Say, note = "", extra = "", seal = "", hot = hot, choices = [],
		locality = _street == d.Street, heard = heard, image = "", before = "", first = "" };
	if (!day)
	{
		row.label <- heard ? "已经打听" : (row.locality ? "本地传闻" : "道听途说");
		row.note = "若有" + d.Skill + "同行，能省下" + this.cost(d) + "。";
		local when = ::Math.max(2,this.num("again"));
		row.extra = (today < when ? "第 " + when + " 日起，" : "眼下") + "沿官道行走有机会遇见。";
		if (heard) row.extra += "下回抽到这组奇遇，先见此人。";
		else row.choices.push({ key = "ask", name = "打听这桩事", text = "优先留意这条线索，可随时改问别处。" });
		return row;
	}
	row.image = "ui/wx_fengchen/wx_tale_" + k + "_road.png";
	row.before = helped ? d.Good : d.Wage;
	row.first = "第 " + day + " 日 · " + (who != "" ? who + "出手" : (helped ? d.Help : d.Work));
	row.line = row.before;
	row.note = row.first;
	if (day >= today)
	{
		row.label <- "回音在途";
		row.state = "wait";
		row.extra = "第 " + (day+1) + " 日起，任意城镇的驿站都能打听到下文。";
		return row;
	}
	row.image = "ui/wx_fengchen/wx_tale_" + k + "_home.png";
	row.line = helped ? d.Next : d.After;
	row.label <- stop ? "旧闻" : (helped ? "待领人情" : "有了回音");
	row.state = stop ? "done" : "open";
	if (!stop)
	{
		if (helped)
		{
			row.choices.push({ key = "gift", name = d.Take, text = this.roadGift(d) });
			row.choices.push({ key = "name", name = "托人引见", text = this.friend(d).text });
		}
		else row.choices.push({ key = "read", name = "记在册上", text = "当日已收 " + d.Pay + " 两脚钱。" });
	}
	else
	{
		row.seal = stop == 1 ? "道旁旧事" : (stop == 2 ? d.Seal : "引为同道");
		row.note = this.text("ending_" + k);
		row.extra = this.text("gain_" + k);
		if (k == "caravan" && this.num("bale") != 0)
		{
			row.label = hot ? "可收货银" : "锦缎在途";
			row.extra = "货从" + this.text("shop") + "发出。换一座城镇收货银。";
			if (hot) row.choices.push({ key = "sell", name = "收回货银", text = "驼队结账，实收 136 两。" });
		}
	}
	return row;
};

tales.atDesk <- function( _town, _sheet )
{
	local pages = [], n = 0, street = ::Wuxia.Streets.key(_town);
	local calls = ::Wuxia.StreetCalls, held = ::Wuxia.Goods.cargo(), areas = calls.regions();
	_sheet.caller <- calls.caller(_town);
	foreach (d in this.Rows)
	{
		local row = this.page(_town,d,street);
		if (row.day > 0) ++n;
		row.visit <- calls.offer(_town,d,held,areas);
		if (row.visit != null)
		{
			if (row.visit.done) row.label = "再会过";
			else if (row.visit.ready) { row.label = "可交货"; row.hot = true; }
			else row.label = row.locality ? "街头故人" : "有托付";
		}
		row.order <- row.hot ? 0 : (row.heard ? 1 : (row.state == "wait" ? 2 : (row.locality && !row.day ? 3 : (row.day ? 4 : 5))));
		pages.push(row);
	}
	pages.sort(@(a,b) a.order != b.order ? a.order <=> b.order : (a.day != b.day ? b.day <=> a.day : a.key <=> b.key));
	_sheet.reunions <- pages;
	_sheet.met <- n;
	_sheet.echo <- pages[0].hot;
	return _sheet;
};

tales.act <- function( _town, _args )
{
	if (_args.len() != 4 || _args[1] != _town.getID() || !(_args[2] in this.ByKey)) return "";
	local d = this.ByKey[_args[2]], k = d.Key, action = _args[3];
	if (action == "mark" || action == "erase") return ::Wuxia.StreetCalls.reminder(d,action == "mark");
	if (action == "swap" || action == "cash") return ::Wuxia.StreetCalls.finish(_town,d,action);
	local row = this.page(_town, d, ::Wuxia.Streets.key(_town)), ok = false;
	foreach (c in row.choices) if (c.key == action) ok = true;
	if (!ok) return "";
	if (action == "ask")
	{
		this.put("wish", k);
		return "驿人替你打听着。以后走官道，记得留意" + d.Face + "。";
	}
	if (action == "sell")
	{
		this.put("bale", 0);
		::Wuxia.Events.addMoney(136);
		this.put("gain_" + k, "在" + _town.getName() + "收到锦缎货银 136 两。");
		return "货银已入账。";
	}
	local id = 1, memo = row.first, gain = "此番收了 " + d.Pay + " 两脚钱。";
	if (action == "gift")
	{
		id = 2;
		memo = d.End;
		gain = this.present(d,_town);
	}
	else if (action == "name")
	{
		local offer = this.friend(d), guest = offer.guest, inn = ::Wuxia.Wayfarers;
		id = 3;
		memo = d.Face + "把这段往事讲给了" + guest.Group + "的人听。";
		local old = ::Wuxia.SectRelations.getRelation(guest.Sect);
		local change = ::Wuxia.SectRelations.addRelation(guest.Sect,3) - old;
		gain = ::Wuxia.Config.Sects[guest.Sect].Name + "交情 " + ::Wuxia.Events.signedChange(change) + "。";
		if (offer.have)
		{
			::World.Flags.set(inn.flag(guest,"trust"),guest.Need);
			::World.Flags.set(inn.flag(guest,"sponsor"),d.Face);
			gain += "荐帖在手，酒肆「四海来客」可邀" + guest.Name + "，安家银 " + guest.Price + " 两。";
		}
	}
	this.put("end_" + k,id);
	this.put("ending_" + k,memo);
	this.put("gain_" + k,gain);
	return action == "read" ? "驿人替你夹好了这一页。" : gain;
};
