// A moving circuit of real towns, not additional factions or contracts.
// A town remembers its own work. World flags only remember the circuit,
// the player's bookmark and the latest story they earned in each district.
::Wuxia.Tides <- {
	Rows = ::Wuxia.Config.WX_Tides, Keys = ["river","hamlet","fort","peak","oasis","city"]
};
local tide = ::Wuxia.Tides;

tide.val <- function( _key, _fallback = 0 )
{
	local f = ::World.Flags, k = "wx_tide_" + _key;
	return f.has(k) ? f.get(k) : _fallback;
};

tide.set <- function( _key, _value )
{
	::World.Flags.set("wx_tide_" + _key,_value);
};

tide.known <- function( _town )
{
	return _town != null && _town.isAlive() && _town.isDiscovered() && _town.isEnterable();
};

tide.phase <- function( _town, _day )
{
	local f = _town.getFlags();
	if (!f.has("wx_tide_start")) return null;
	local k = f.get("wx_tide_kind"), start = f.getAsInt("wx_tide_start"), done = f.getAsInt("wx_tide_done");
	local last = done > 0 ? done + 6 : start + 8;
	if (_day > last || !(k in this.Rows)) return null;
	local d = this.Rows[k], through = start + 5;
	local phase = done > 0 ? (_day == done ? "work" : "open") : (_day > through ? "late" : "ask");
	local closed = phase == "open" || phase == "late";
	return {
		key = k, data = d, start = start, done = done, phase = phase, closed = closed,
		title = closed ? d.Good : (phase == "work" ? d.Work : d.Ask),
		until = phase == "ask" ? through : last, item = closed ? d.Fair : d.Want,
		thanks = phase == "open" && f.getAsInt("wx_tide_feast") == 0
	};
};

tide.mark <- function( _town, _state )
{
	if (!_town.hasSprite("body")) return;
	local key = "wx_tide_signal", show = _state != null && this.known(_town);
	local marker = _town.hasSprite(key) ? _town.getSprite(key) : (show ? _town.addSprite(key) : null);
	if (marker == null) return;
	marker.Visible = show;
	if (show) marker.setBrush(_state.phase == "ask" || _state.phase == "work" ? "wx_tide_call" : "wx_tide_lamp");
};

// Closest known market on the first day. Thereafter favor a different
// district and a place not recently helped, without sending new crews
// across the entire map. A loaded day keeps its towns and its deadline.
tide.update <- function( _day )
{
	local available = [], open = {}, count = 0, pin = this.val("pin"), kept = false;
	local tile = ::World.State.getPlayer().getTile(), next = this.val("next");
	foreach (s in ::World.EntityManager.getSettlements())
	{
		if (s == null || !s.isAlive()) continue;
		local row = this.phase(s,_day);
		if (row != null || s.hasSprite("wx_tide_signal")) this.mark(s,row);
		if (row != null && row.phase == "open" && row.done > this.val("date_" + row.key))
		{
			this.set("date_" + row.key,row.done);
			this.set("name_" + row.key,s.getName());
			this.set("arch_" + row.key,s.WX_ComputeArchProfile().WorldSprite);
			this.set("hand_" + row.key,s.getFlags().get("wx_tide_hand"));
		}
		if (!this.known(s)) continue;
		if (row != null)
		{
			if (s.getID() == pin) kept = true;
			if (row.phase == "ask") ++count;
			open[row.key] <- true;
			continue;
		}
		if (next > _day || !s.hasBuilding("building.marketplace")) continue;
		local f = s.getFlags(), recent = f.has("wx_tide_start") ? f.getAsInt("wx_tide_start") : 0;
		local k = ::Wuxia.Streets.key(s), last = this.val("seen_" + k);
		local weight = tile.getDistanceTo(s.getTile());
		if (last) weight += ::Math.max(0,22 - (_day - last)) * 2;
		if (recent) weight += ::Math.max(0,34 - (_day - recent)) * 2;
		available.push({ town = s, key = k, score = weight, id = s.getID() });
	}
	if (pin && !kept) this.set("pin",0);
	if (count >= 2 || available.len() == 0) return;
	local pick = null;
	foreach (v in available)
	{
		if (v.key in open) continue;
		if (pick == null || v.score < pick.score || (v.score == pick.score && v.id < pick.id)) pick = v;
	}
	if (pick == null) return;
	local f = pick.town.getFlags();
	f.set("wx_tide_kind",pick.key);
	f.set("wx_tide_start",_day);
	f.set("wx_tide_done",0);
	f.set("wx_tide_feast",0);
	f.set("wx_tide_hand","");
	this.set("seen_" + pick.key,_day);
	this.set("next",_day + 3);
	this.mark(pick.town,this.phase(pick.town,_day));
};

// The market pays a temporary premium. The street transaction is a
// different, single parcel handed to the named resident, never a rebuy.
tide.price <- function( _k, _state, _hand = false )
{
	local item = ::Wuxia.Goods.Rows[_k];
	return item.Cost + item.Margin + (_hand ? 30 : (_state.phase == "late" ? 6 : (_state.phase == "ask" ? 12 : 16)));
};

tide.market <- function( _state )
{
	if (_state.phase == "work") return "明日开集，街口留席";
	local k = _state.item, goods = ::Wuxia.Goods.Rows[k];
	return (_state.closed ? _state.data.Party : "集市") + "收" + goods.Name + " " + this.price(k,_state) + " 两";
};

tide.tip <- function( _s )
{
	local v = this.phase(_s,::World.getTime().Days);
	if (v == null) return null;
	local hint = this.market(v) + (v.phase == "work" ? "" : "，至第 " + v.until + " 日");
	if (v.thanks) hint += "，有回礼";
	return { id = 388, type = "text", icon = "ui/wx_tides/" + (v.closed ? "wx_tide_lamp" : "wx_tide_call") + ".png",
		text = "[color=#874219]【" + v.title + "】[/color]" + hint };
};

tide.pinLabel <- function( _town, _v )
{
	if (_v == null) return "各地风信";
	if (_v.thanks) return _v.data.Face + " · 回礼";
	return _v.title;
};

tide.sign <- function( _town )
{
	if (!this.val("next")) this.update(::World.getTime().Days);
	local v = this.phase(_town,::World.getTime().Days);
	local pending = v == null && ::Wuxia.Pledges.letters().len() > 0;
	return { site = _town.getID(), label = pending ? "风信 · 收信" : v == null ? "风信 · 走百工" : this.pinLabel(_town,v), fair = v != null && v.closed, image = v == null ? "post" : (v.closed ? "glow_" : "want_") + v.key,
		night = !::World.getTime().IsDaytime, hot = pending || (v != null && (v.thanks || v.phase == "ask")),
		tip = v == null ? "看各地急事、街坊托付，或带同伴走百工" : (v.data.Face + "　" + this.market(v)) };
};

tide.visits <- function( _tile )
{
	local rows = [], day = ::World.getTime().Days, pin = this.val("pin");
	foreach (s in ::World.EntityManager.getSettlements())
	{
		if (!this.known(s)) continue;
		local v = this.phase(s,day);
		if (v == null) continue;
		local id = s.getID(), tier = id == pin ? 0 : v.thanks ? 1 : v.phase == "ask" ? 2 : 3;
		rows.push({ town = s, id = id, v = v, tier = tier, steps = _tile.getDistanceTo(s.getTile()) });
	}
	rows.sort(@(a,b) a.tier != b.tier ? a.tier <=> b.tier :
		(a.steps != b.steps ? a.steps <=> b.steps : a.id <=> b.id));
	return rows;
};

tide.source <- function( _tile, _key )
{
	local near = null, steps = 0;
	foreach (s in ::World.EntityManager.getSettlements())
	{
		if (!this.known(s) || !s.hasBuilding("building.marketplace") || ::Wuxia.Streets.key(s) != _key) continue;
		local dist = _tile.getDistanceTo(s.getTile());
		if (near != null && steps <= dist) continue;
		near = s;
		steps = dist;
	}
	return near;
};

tide.specialist <- function( _d )
{
	foreach (bro in ::Wuxia.Events.getAliveBros())
	{
		local bg = bro.getBackground();
		if (bg == null) continue;
		foreach (id in _d.Help) if (bg.getID() == "background." + id) return bro;
	}
	return null;
};

tide.labor <- function( _d, _key )
{
	local artisan = ::Wuxia.Trades.master(_key);
	if (artisan != null)
		return { who = artisan, enough = true, fee = artisan.getName() + "学过" + ::Wuxia.Trades.Rows[_key].Name + "，省下工料，心情好转" };
	local bro = this.specialist(_d), a = ::World.Assets;
	if (bro != null) return { who = bro, enough = true, fee = bro.getName() + "懂这门手艺，省下工料，心情好转" };
	local n = _d.Pay, what = _d.Cost, money = what == "money";
	local has = money ? a.getMoney() : (what == "tools" ? a.getArmorParts() : a.getMedicine());
	local fee = money ? "付 " + n + " 两" : ((what == "tools" ? "器械" : "伤药") + " " + n + " 份");
	return { who = null, enough = has >= n, fee = fee + (has < n ? "，现有 " + has : "　" + _d.Hands + "可代劳") };
};

tide.prize <- function( _d )
{
	local grant = _d.Supply;
	return ::Wuxia.Events.supplyQuote(grant[0],grant[1],grant[2]);
};

tide.entry <- function( _here, _p, _held, _pin )
{
	local s = _p.town, k = _p.v.key, v = _p.v, d = v.data, site = s.getID(), day = ::World.getTime().Days;
	local trade = ::Wuxia.Goods, name = s.getName(), localVisit = _here.getID() == site;
	local f = s.getFlags(), detail = v.phase == "late" ? d.Late : (v.closed ? d.Back : d.Opening);
	if (v.phase == "work") detail = f.get("wx_tide_hand") + "天亮再来看一眼，" + d.Face + "说有东西给你。";
	local p = {
		id = site, tag = "s" + site, key = k, start = v.start, phase = v.phase, title = v.title,
		name = name, arch = s.WX_ComputeArchProfile().WorldSprite, person = d.Face, localVisit = localVisit, pin = _pin == site, image = (v.closed ? "glow_" : "want_") + k,
		when = v.phase == "work" ? "第 " + (v.done + 1) + " 日开集" : "至第 " + v.until + " 日",
		bearing = localVisit ? "就在城中" : ::Wuxia.Courier.bearing(_here.getTile(),s.getTile()),
		text = detail, deal = this.market(v), note = "", options = [], thanks = v.thanks
	};
	if (v.phase == "ask")
	{
		local have = d.Want in _held, parcel = trade.Rows[d.Want], pay = this.price(d.Want,v,true);
		local market = have ? null : this.source(_here.getTile(),d.Want);
		local supply = have ? "行囊有 " + _held[d.Want] + " 包" : (market == null ? "可在" + trade.Regions[d.Want] + "买到" :
			(market.getID() == _here.getID() ? "本地集市可进货" : "货源在" + market.getName()));
		local labor = this.labor(d,k), reserve = this.val("guild");
		p.note = d.Trade + " " + supply + "。";
		p.options.push({ id = "give", title = "送" + parcel.Name, info = "交一包，收 " + pay + " 两　" + (have ? "带在身上" : "还缺一包"), enabled = have });
		p.options.push({ id = "hands", title = (labor.who == null ? "帮忙" : "带头") + d.Do,
			info = labor.fee, enabled = labor.enough });
		p.options.push({ id = "guild", title = "请百工相助", info = reserve ? "用一张百工帖，手里有 " + reserve + " 张" :
			"办完普通委托的街坊托付可得百工帖", enabled = reserve > 0 });
	}
	else if (v.thanks)
	{
		local prize = this.prize(d);
		p.note = "“" + d.Gift + "”　挑一样带走。";
		p.options.push({ id = "supply", title = "带上补给", info = prize, enabled = prize.find("+") != null });
		local lesson = ::Wuxia.Lanterns.Rows[k], available = !this.val("oil_" + k);
		p.options.push({ id = "study", title = "领" + lesson.Name, info = available ? lesson.Title + " · " + lesson.Rule : "灯架上还有这一课，练完可再领", enabled = available });
		p.options.push({ id = "rest", title = "约下回歇脚", info = "行记里多一次额外休整", enabled = true });
	}
	else if (v.phase == "work")
	{
		p.note = "明日起连开六日。集市收" + trade.Rows[d.Fair].Name + "，一包 " +
			this.price(d.Fair,v) + " 两。";
	}
	else p.note = v.done ? "这份谢礼已经收下。赶集的日子还在，过路可以买卖。" : "街坊们自己忙过了这一阵。";
	return p;
};

tide.archive <- function()
{
	local list = [];
	foreach (k in this.Keys)
	{
		local day = this.val("date_" + k);
		if (day <= 0) continue;
		local d = this.Rows[k];
		list.push({
			id = 0, tag = "h" + k, key = k, start = day, phase = "past", title = d.Good, name = this.val("name_" + k,""),
			arch = this.val("arch_" + k,""), person = d.Face, localVisit = false, pin = false, image = "glow_" + k, when = "第 " + day + " 日",
			bearing = "旧闻", text = d.Back, then = d.Opening, deal = d.Ask + "　·　" + d.Good,
			note = this.val("hand_" + k,""), options = [], thanks = false
		});
	}
	list.sort(@(a,b) b.start <=> a.start);
	return list;
};

tide.page <- function( _town )
{
	local sign = this.sign(_town), live = [], held = ::Wuxia.Goods.cargo(), pin = this.val("pin");
	foreach (p in this.visits(_town.getTile()))
	{
		local row = this.entry(_town,p,held,pin);
		if (row.localVisit) live.insert(0,row);
		else live.push(row);
	}
	local lamps = ::Wuxia.Lanterns.shelf(), pending = false;
	foreach (l in lamps) if (l.pending) { pending = true; break; }
	return { ok = true, place = _town.getName(), site = _town.getID(), day = ::World.getTime().Days, sign = sign,
		works = ::Wuxia.Trades.page(_town), pupils = ::Wuxia.Trades.people(),
		lamps = lamps, readers = pending ? ::Wuxia.Lanterns.readers() : [],
		live = live, book = this.archive(), stock = this.val("guild"), letters = ::Wuxia.Pledges.mail(_town) };
};

tide.aid <- function( _s, _v, _action )
{
	local d = _v.data, who = null, hand = "", ev = ::Wuxia.Events;
	if (_action == "give")
	{
		local bag = ::World.Assets.getStash(), item = null;
		foreach (it in bag.getItems())
			if (it != null && it.getID() == "misc.wx_goods_" + d.Want) { item = it; break; }
		if (item == null) return "";
		local pay = this.price(d.Want,_v,true);
		bag.remove(item);
		ev.addMoney(pay);
		hand = d.Face + "收下" + ::Wuxia.Goods.Rows[d.Want].Name + "，付了 " + pay + " 两。" + d.Trade;
	}
	else if (_action == "hands")
	{
		local job = this.labor(d,_v.key);
		if (!job.enough) return "";
		who = job.who;
		if (who == null)
		{
			if (d.Cost == "money") ev.addMoney(-d.Pay);
			else ev.addSupplies(d.Cost == "tools" ? -d.Pay : 0,d.Cost == "medicine" ? -d.Pay : 0,0);
			hand = "你们" + d.Solve;
		}
		else
		{
			ev.addMood(who,0.6,"在" + _s.getName() + "用一门老手艺帮了乡亲");
			hand = who.getName() + d.Solve;
		}
	}
	else if (_action == "guild" && this.val("guild") > 0)
	{
		this.set("guild",this.val("guild") - 1);
		hand = "百工帖传到了行里。匠人们" + d.Solve;
	}
	if (hand == "") return "";
	local k = _v.key, f = _s.getFlags(), day = ::World.getTime().Days;
	f.set("wx_tide_done",day);
	f.set("wx_tide_hand",hand);
	this.set("pin",_s.getID());
	this.mark(_s,this.phase(_s,day));
	return hand;
};

tide.action <- function( _town, _args )
{
	local id = _args[1], action = _args[0], day = ::World.getTime().Days;
	if (action == "enrol" || action == "finish" || action == "leave" || action == "invite" || action == "order")
		return ::Wuxia.Trades.action(_town,_args);
	if (action == "teach" || action == "hang") return ::Wuxia.Lanterns.change(_args);
	if (action == "claim") return ::Wuxia.Pledges.claim(_town,id,_args[2],_args[3]);
	if (action == "pin")
	{
		foreach (v in this.visits(_town.getTile()))
		{
			if (v.id != id || v.v.start != _args[2]) continue;
			local on = id != this.val("pin");
			this.set("pin",on ? id : 0);
			return on ? "记下" + v.town.getName() + "，出城可从行记找路。" : "取下书签，风信仍在。";
		}
		return "";
	}
	if (id != _town.getID()) return "";
	local v = this.phase(_town,day);
	if (v == null || v.start != _args[2]) return "";
	if (v.phase == "ask") return this.aid(_town,v,action);
	if (!v.thanks) return "";
	local grant = v.data.Supply, msg = "";
	if (action == "supply" && this.prize(v.data).find("+") != null)
	{
		msg = "收下" + v.data.Face + "的回礼" + this.prize(v.data) + "。";
		::Wuxia.Events.addSupplies(grant[0],grant[1],grant[2]);
	}
	else if (action == "study") msg = ::Wuxia.Lanterns.receive(_town,v.key);
	else if (action == "rest")
	{
		local gaz = ::Wuxia.Gazetteer;
		gaz.save("provision",gaz.num("provision") + 1);
		msg = "行记里多了一次额外休整。";
	}
	if (msg == "") return "";
	_town.getFlags().set("wx_tide_feast",day);
	if (this.val("pin") == id) this.set("pin",0);
	return msg;
};

tide.tracker <- function( _list )
{
	if (!::Wuxia.Events.isWorldReady() || !::Wuxia.hasWorldField("Flags")) return _list;
	local places = [], tile = ::World.State.getPlayer().getTile();
	local held = ::Wuxia.Goods.cargo(), pin = this.val("pin");
	foreach (p in this.visits(tile))
	{
		local v = p.v, d = v.data, aid = v.phase == "ask";
		local item = aid ? d.Want : d.Fair, at = p.town.getName(), have = item in held;
		local source = (v.thanks || have || v.phase == "work") ? null : this.source(tile,item);
		local detail = v.thanks ? d.Face + "留了回礼" : (v.phase == "work" ? "明日开集，记得回访" :
			(aid && have ? "交" + ::Wuxia.Goods.Rows[item].Name + " " + this.price(item,v,true) + " 两" : this.market(v)));
		places.push({ id = p.id, key = v.key, name = at, title = v.title, icon = v.closed ? "lamp" : "call",
			buy = source == null ? 0 : source.getID(), from = source == null ? "" : source.getName(),
			detail = detail, until = v.until, hint = d.Face + "　" + ::Wuxia.Courier.bearing(tile,p.town.getTile()),
			brief = (v.thanks ? "回访" : v.title) + " · " + at });
	}
	local pupil = ::Wuxia.Trades.route(tile);
	if (pupil != null)
	{
		if (pin && places.len()) places.push(pupil);
		else places.insert(0,pupil);
	}
	if (places.len() > 0)
	{
		local row = { wxTide = true, places = places, canComplete = false };
		if (places[0].id == pin) _list.insert(0,row);
		else _list.push(row);
	}
	return ::Wuxia.Pledges.tracker(_list);
};

tide.look <- function( _args )
{
	local id = _args[0];
	if (_args[1] == "yard") return ::Wuxia.Trades.look(id);
	if (!id)
	{
		::World.getCamera().setPos(::World.State.getPlayer().getPos());
		return { ok = true };
	}
	local tile = ::World.State.getPlayer().getTile();
	foreach (p in this.visits(tile))
	{
		if (p.id != id) continue;
		local dest = _args[1] ? this.source(tile,p.v.item) : p.town;
		if (dest == null) break;
		::World.getCamera().setPos(dest.getPos());
		return { ok = true };
	}
	return { ok = false, note = "风信已变，重看行记。" };
};
