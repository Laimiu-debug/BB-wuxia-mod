// Six travelling apprenticeships. A single introduction travels with the
// company, a completed craft belongs to the individual. No changes to their
// original background, military skills, active abilities or martial slots.
::Wuxia.Trades <- {
	Rows = ::Wuxia.Config.WX_Trades.Rows, BySite = {},
	Fee = ::Wuxia.Config.WX_Trades.Fee, Restock = ::Wuxia.Config.WX_Trades.Restock
};
local guild = ::Wuxia.Trades;
foreach (k,d in guild.Rows)
	foreach (site in d.Shops) guild.BySite["attached_location." + site] <- k;

guild.localShops <- function( _town )
{
	local list = {};
	if (!::Wuxia.hasMember(_town,"getActiveAttachedLocations")) return list;
	foreach (site in _town.getActiveAttachedLocations())
	{
		local id = site.getTypeID();
		if (!(id in this.BySite)) continue;
		local key = this.BySite[id], desc = ::Wuxia.Config.WorldVisuals.AttachedLocationMap[id];
		if (!(key in list)) list[key] <- { title = desc[1], art = desc[0] };
	}
	return list;
};

// Discover the next teacher in already visible villages. A different craft
// of the same guild counts (for instance a wharf followed by a fishing hut).
guild.near <- function( _tile, _except = 0, _key = "", _pupil = null )
{
	local out = {};
	foreach (town in ::World.EntityManager.getSettlements())
	{
		if (!::Wuxia.Tides.known(town) || town.getID() == _except) continue;
		local n = _tile.getDistanceTo(town.getTile());
		foreach (k,shop in this.localShops(town))
		{
			if (_pupil != null && k == _pupil.key && town.getID() == _pupil.first) continue;
			if ((_key != "" && _key != k) || (k in out && out[k].steps <= n)) continue;
			out[k] <- { town = town, shop = shop, steps = n };
		}
	}
	return out;
};

guild.knows <- function( _bro )
{
	return ::Wuxia.OldFriends.word(_bro.getFlags(),"wx_trade_cert");
};

guild.master <- function( _key )
{
	foreach (bro in ::Wuxia.Events.getAliveBros())
		if (::Wuxia.OldFriends.eligible(bro) && this.knows(bro) == _key) return bro;
	return null;
};

guild.student <- function()
{
	local t = ::Wuxia.Tides, k = t.val("trade",""), tag = t.val("pupil");
	if (!tag || !(k in this.Rows)) return null;
	local people = ::Wuxia.OldFriends.all();
	if (!(tag in people)) return null;
	return { bro = people[tag], key = k, first = t.val("yard"), name = t.val("from_yard","") };
};

guild.note <- function( _actor )
{
	if (_actor == null || !::Wuxia.hasMember(_actor,"getFlags")) return "";
	local k = this.knows(_actor), text = "", t = ::Wuxia.Tides;
	if (k in this.Rows)
	{
		local route = ::Wuxia.OldFriends.word(_actor.getFlags(),"wx_trade_route");
		text = this.Rows[k].Name + " · " + route + "。会替乡亲" + t.Rows[k].Do + "，也能向同行进货。";
	}
	if (::Wuxia.hasWorldField("Flags") && t.val("pupil") && t.val("pupil") == ::Wuxia.OldFriends.tag(_actor))
	{
		local pending = t.val("trade","");
		if (pending in this.Rows) text += "跟" + t.val("from_yard","") + "的" + this.Rows[pending].Teacher +
			"学" + this.Rows[pending].Name + "。去另一座城找同行出师。";
	}
	return text;
};

guild.people <- function()
{
	local out = [];
	foreach (bro in ::Wuxia.Events.getAliveBros())
	{
		if (!::Wuxia.OldFriends.eligible(bro)) continue;
		local key = this.knows(bro), image = ::Wuxia.Regalia.figure(bro);
		out.push({ id = bro.getID(), name = bro.getName(), known = key, layers = image.layers, sash = image.sash,
			job = key in this.Rows ? this.Rows[key].Name : "" });
	}
	return out;
};

guild.page <- function( _town )
{
	local t = ::Wuxia.Tides, roads = [], who = this.student(), day = ::World.getTime().Days;
	local tile = _town.getTile(), localWork = this.localShops(_town), routes = this.near(tile,_town.getID(),"",who);
	local a = ::World.Assets, goods = ::Wuxia.Goods, ready = t.val("order"), first = who != null ? who.first : 0;
	foreach (k in t.Keys)
	{
		local d = this.Rows[k], here = k in localWork, learning = who != null && who.key == k;
		local away = k in routes ? routes[k] : null;
		local work = here ? localWork[k] : away != null ? away.shop : null;
		local master = this.master(k), parcel = goods.Rows[k];
		local home = here ? _town : away != null ? away.town : null;
		local name = home == null ? "尚未打听到" : home.getName();
		local next = away != null ? away.town.getName() + "　" + ::Wuxia.Courier.bearing(tile,away.town.getTile()) : "";
		local workName = work != null ? work.title : d.Name + "行";
		local blocked = ready > day ? "第 " + ready + " 日可再进货" : a.getMoney() < parcel.Cost ? "银两不足" :
			(!a.getStash().hasEmptySlot() ? "行囊留一格" : "");
		local r = {
			id = k, key = k, tag = "w_" + k, start = t.val("job_no"), title = d.Name, mentor = d.Teacher,
			lesson = d.Lesson, story = d.First, close = d.Last, work = workName, art = work == null ? "" : work.art,
			place = name, localVisit = here, route = next, active = learning, intro = learning ? who.name : "",
			benefit = t.Rows[k].Do, use = t.Rows[k].Ask, pupil = learning ? who.bro.getID() : 0,
			graduate = learning && here && _town.getID() != first, paid = a.getMoney() >= this.Fee, fee = this.Fee,
			busy = who != null ? who.bro.getName() + "在学" + this.Rows[who.key].Name : "",
			master = master != null ? master.getName() : "", craft = master != null ? master.getID() : 0,
			item = parcel.Name, price = parcel.Cost, blocked = blocked, days = this.Restock,
			order = learning ? 0 : here ? 1 : home != null ? 2 : 3
		};
		roads.push(r);
	}
	roads.sort(@(a,b) a.order != b.order ? a.order <=> b.order : a.title <=> b.title);
	return roads;
};

guild.action <- function( _town, _args )
{
	local t = ::Wuxia.Tides, op = _args[0], k = _args[1], turn = t.val("job_no");
	if (!(k in this.Rows) || _args[2] != turn) return "";
	local present = k in this.localShops(_town), who = this.student(), d = this.Rows[k], a = ::World.Assets;
	local msg = "", day = ::World.getTime().Days;
	if (op == "enrol")
	{
		if (!present || who != null || _args.len() < 4) return "";
		foreach (bro in ::Wuxia.Events.getAliveBros())
		{
			if (bro.getID() != _args[3] || !::Wuxia.OldFriends.eligible(bro) || this.knows(bro) == k) continue;
			t.set("trade",k);
			t.set("pupil",::Wuxia.OldFriends.tag(bro,true));
			t.set("yard",_town.getID());
			t.set("from_yard",_town.getName());
			msg = bro.getName() + "跟" + d.Teacher + "学" + d.Name + "。出城从行记看下一家。";
			break;
		}
	}
	else if (op == "order")
	{
		if (!present || t.val("order") > day || this.master(k) == null) return "";
		local goods = ::Wuxia.Goods.Rows[k], bag = a.getStash();
		if (!bag.hasEmptySlot() || a.getMoney() < goods.Cost) return "";
		local item = ::new("scripts/items/misc/wx_goods_item");
		item.WX_setOrigin(k);
		if (bag.add(item) == null) return "";
		::Wuxia.Events.addMoney(-goods.Cost);
		t.set("order",day + this.Restock);
		msg = "行里收了 " + goods.Cost + " 两，捎上" + goods.Name + "一包。";
	}
	else if (who != null && who.key == k)
	{
		local n = who.bro.getName();
		if (op == "leave") msg = n + "辞别师父，日后可再跟师。";
		else
		{
			local byLetter = op == "invite";
			if (byLetter && t.val("guild") > 0) t.set("guild",t.val("guild") - 1);
			else if (op == "finish" && present && _town.getID() != who.first && a.getMoney() >= this.Fee)
				::Wuxia.Events.addMoney(-this.Fee);
			else return "";
			local f = who.bro.getFlags();
			f.set("wx_trade_cert",k);
			f.set("wx_trade_route",who.name + "跟师，" + (byLetter ? "凭百工帖" : "在" + _town.getName()) + "出师");
			msg = n + "已在" + _town.getName() + "学成" + d.Name + "。以后可以带头" + t.Rows[k].Do + "。";
		}
		t.set("pupil",0);
		t.set("trade","");
	}
	if (msg != "") t.set("job_no",turn+1);
	return msg;
};

guild.route <- function( _tile )
{
	local who = this.student();
	if (who == null) return null;
	local places = this.near(_tile,who.first,who.key), d = this.Rows[who.key];
	if (!(who.key in places))
		return { id = 0, yard = true, key = who.key, icon = "guild", buy = 0, title = d.Name + " · 走百工",
			name = "寻访同行", detail = "去别处打听，或凭百工帖出师", hint = who.bro.getName() + "跟" + d.Teacher + "学艺",
			brief = who.bro.getName() + " · 访" + d.Name + "行" };
	local p = places[who.key];
	return { id = p.town.getID(), yard = true, key = who.key, icon = "guild", buy = 0, title = d.Name + " · 走百工",
		name = p.town.getName(), detail = who.bro.getName() + "　" + ::Wuxia.Courier.bearing(_tile,p.town.getTile()),
		hint = p.shop.title + "　备 " + this.Fee + " 两或一张百工帖出师", brief = "出师 · " + p.town.getName() };
};

guild.look <- function( _id )
{
	local who = this.student();
	if (who != null && _id != who.first)
	{
		foreach (town in ::World.EntityManager.getSettlements())
		{
			if (town.getID() != _id || !::Wuxia.Tides.known(town) || !(who.key in this.localShops(town))) continue;
			::World.getCamera().setPos(town.getPos());
			return { ok = true };
		}
	}
	return { ok = false, note = "师傅已经收工，看看还有哪家同行。" };
};
