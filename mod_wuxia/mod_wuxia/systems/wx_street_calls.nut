// A face in the market only appears after the road encounter. One visit
// per story, shared across towns. Both original decisions lead back here.
::Wuxia.StreetCalls <- {};
local calls = ::Wuxia.StreetCalls;

calls.regions <- function()
{
	local areas = {};
	foreach (s in ::World.EntityManager.getSettlements())
		if (s != null && s.isAlive() && s.hasBuilding("building.marketplace"))
			areas[::Wuxia.Streets.key(s)] <- true;
	return areas;
};

calls.count <- function()
{
	local n = 0;
	foreach (d in ::Wuxia.Crossroads.Rows)
		if (::Wuxia.Crossroads.num("call_" + d.Key)) ++n;
	return n;
};

calls.caller <- function( _town )
{
	local story = ::Wuxia.Crossroads, area = ::Wuxia.Streets.key(_town);
	foreach (d in story.Rows)
	{
		if (area != d.Street) continue;
		local k = d.Key, day = story.num("day_" + k);
		if (day < 1 || day >= ::World.getTime().Days) return null;
		local done = story.num("call_" + k) > 0;
		local awaiting = !story.num("end_" + k) || (k == "caravan" && story.num("bale") > 0);
		local has = !awaiting && !done && d.Want in ::Wuxia.Goods.cargo();
		return { key = k, name = d.Face, ready = has, night = !::World.getTime().IsDaytime,
			title = done ? "叙旧" : (awaiting ? "听回音" : (has ? "交货" : "托付")),
			words = done ? d.Last : (awaiting ? d.Name : "盼你带来一包" + ::Wuxia.Goods.Rows[d.Want].Name) };
	}
	return null;
};

calls.offer <- function( _town, _d, _held, _areas )
{
	local d = _d, k = d.Key, story = ::Wuxia.Crossroads;
	if (!story.num("end_" + k) || (k == "caravan" && story.num("bale") > 0)) return null;
	local trade = ::Wuxia.Goods, incoming = trade.Rows[d.Want], next = trade.Rows[d.Street];
	local payment = trade.bid(d.Want,d.Street), done = story.num("call_" + k) > 0;
	local near = d.Street == ::Wuxia.Streets.key(_town);
	local canSend = near || !(d.Street in _areas), have = d.Want in _held;
	local prepay = !have && !(d.Want in _areas);
	local to = d.Street in _areas ? trade.Regions[d.Street] : "任一城镇的驿站";
	local request = "带一包" + trade.Regions[d.Want] + "的" + incoming.Name + "去" + to + "找" + d.Face + "。";
	local row = { done = done, ready = false, count = this.count(), goods = d.Want, deals = [],
		home = d.Street, localCall = near, night = !::World.getTime().IsDaytime,
		line = done ? d.Last : (story.num("way_" + k) == 2 ? d.Reunion : d.Again),
		target = request, note = "", cost = 0, result = story.text("receipt_" + k) };
	if (done) return row;
	local pinned = story.text("promise") == k;
	if (!canSend || (!have && !prepay))
	{
		row.deals.push({ key = pinned ? "erase" : "mark", name = pinned ? "取下签条" : "记进行记",
			text = pinned ? "只收起指路，托付还在。" : "行记里标出这趟货路，一次标一人。" });
	}
	if (!canSend)
	{
		row.note = have ? "货已在行囊里。" : (prepay ? "当地驿站可代购。" : "沿途集市有售。");
		return row;
	}
	if (!have && !prepay)
	{
		row.note = "这趟不催。记下这件事，出城看看哪儿有货。";
		return row;
	}
	if (prepay)
	{
		// Some maps have no southern markets. Offer a paid, in-kind order
		// at full delivery price instead of creating a new settlement.
		row.cost = payment;
		row.target = "此地没有产地货源。驿人可代购" + incoming.Name + "，需 " + payment + " 两。";
		if (::World.Assets.getMoney() < payment || !::World.Assets.getStash().hasEmptySlot())
		{
			row.note = "请备足银两，并在行囊留一格。";
			return row;
		}
	}
	else
	{
		row.target = "交一包" + incoming.Name + "，这笔买卖只做一回。";
		row.deals.push({ key = "cash", name = "收下货银", text = "收 " + (payment+18) + " 两，比当地集市多 18 两。" });
	}
	row.ready = true;
	row.deals.push({ key = "swap", name = "换份行货", text = "换一包" + next.Name + "，多一次手艺休整，仍需备料。" });
	return row;
};

calls.finish <- function( _town, _d, _choice )
{
	local offer = this.offer(_town,_d,::Wuxia.Goods.cargo(),this.regions());
	if (offer == null || !offer.ready) return "";
	local valid = false;
	foreach (option in offer.deals) if (option.key == _choice) valid = true;
	if (!valid) return "";
	local bag = ::World.Assets.getStash(), trade = ::Wuxia.Goods, story = ::Wuxia.Crossroads;
	local give = null, incoming = _d.Want, outgoing = _d.Street;
	if (!offer.cost)
	{
		foreach (it in bag.getItems())
			if (it != null && it.getID() == "misc.wx_goods_" + incoming) { give = it; break; }
		if (give == null) return "";
	}
	local log = _town.getName() + " · " + _d.Face + "收下" + trade.Rows[incoming].Name + "，";
	if (_choice == "swap")
	{
		if (offer.cost)
		{
			local parcel = ::new("scripts/items/misc/wx_goods_item");
			parcel.WX_setOrigin(outgoing);
			if (bag.add(parcel) == null) return "";
			::Wuxia.Events.addMoney(-offer.cost);
			log += "代购花了 " + offer.cost + " 两，";
		}
		// The parcel script owns both ends of the trade. Repack it in
		// place, so a full stash cannot eat the returning goods.
		else give.WX_setOrigin(outgoing);
		local camp = ::Wuxia.Gazetteer;
		camp.save("provision",camp.num("provision") + 1);
		log += "回赠" + trade.Rows[outgoing].Name + "和一次额外休整。";
	}
	else
	{
		local pay = trade.bid(incoming,outgoing) + 18;
		bag.remove(give);
		::Wuxia.Events.addMoney(pay);
		log += "付了 " + pay + " 两。";
	}
	story.put("call_" + _d.Key,::World.getTime().Days);
	if (story.text("promise") == _d.Key) story.put("promise","");
	if (_choice == "swap")
	{
		foreach (next in story.Rows)
			if (next.Want == outgoing && this.pending(next))
				log += next.Face + "正等着这包货。";
	}
	if (this.count() == story.Rows.len())
	{
		::Wuxia.Events.addCompanyMood(0.7,"和六路故人吃了一席百家饭");
		log += "六路相逢，百家饭开席，全队心情好转。";
	}
	story.put("receipt_" + _d.Key,log);
	return log;
};

// One fold of the existing travel scroll, shared by all carried goods. Remember
// only the optional name in the ledger. Towns and prices are resolved anew.
calls.pending <- function( _d )
{
	local t = ::Wuxia.Crossroads, k = _d.Key;
	return t.num("end_" + k) && !t.num("call_" + k) && (k != "caravan" || !t.num("bale"));
};

calls.reminder <- function( _d, _start )
{
	local t = ::Wuxia.Crossroads;
	if (!this.pending(_d)) return "";
	if (!_start && t.text("promise") != _d.Key) return "";
	t.put("promise",_start ? _d.Key : "");
	return _start ? "行记已记下" + _d.Face + "的托付。出城可查货源和去处。" : "从行记取下签条，托付还在。";
};

calls.routes <- function()
{
	local t = ::Wuxia.Crossroads, trade = ::Wuxia.Goods, list = [];
	if (!::Wuxia.Events.isWorldReady() || !::Wuxia.hasWorldField("Flags")) return list;
	local held = trade.cargo(), pin = t.text("promise");
	if (held.len() == 0 && pin == "") return list;
	local tile = ::World.State.getPlayer().getTile(), markets = {}, known = [];
	foreach (s in ::World.EntityManager.getSettlements())
	{
		if (s == null || !s.isAlive()) continue;
		local market = s.hasBuilding("building.marketplace"), kind = ::Wuxia.Streets.key(s);
		if (market) markets[kind] <- true;
		if (!s.isDiscovered() || !s.isEnterable()) continue;
		known.push({ town = s, area = kind, market = market, steps = tile.getDistanceTo(s.getTile()) });
	}
	foreach (d in t.Rows)
	{
		local k = d.Want, active = this.pending(d), marked = active && pin == d.Key;
		local have = k in held;
		if (!have && !marked) continue;
		local row = trade.Rows[k], order = !have && !(k in markets);
		local buying = !have && !order;
		local candidates = {}, normal = row.Cost + row.Margin;
		foreach (s in known)
		{
			// A missing district can route a parcel through any post office.
			local hand = !buying && active && (s.area == d.Street || !(d.Street in markets));
			local bid = buying || hand ? normal : trade.bid(k,s.area,s.town);
			if (!hand && (!s.market || (buying ? s.area != k : order || bid <= row.Cost))) continue;
			local fair = !buying && !hand && bid > normal;
			local slot = hand ? "friend" : (fair ? "tide" + s.town.getID() : s.area);
			if (slot in candidates && candidates[slot].steps <= s.steps) continue;
			local offer = hand ? (order ? "代购换货 " + normal + " 两" : d.Face + "付 " + (normal+18) + " 两或换货") :
				(buying ? trade.Regions[k] + "集市　进价 " + row.Cost + " 两" : (fair ? "风信加价 " : "集市收 ") + bid + " 两");
			candidates[slot] <- { key = k, name = row.Name, id = s.town.getID(), steps = s.steps,
				town = s.town.getName(), detail = offer, party = hand || buying ? d.Face : "",
				buy = buying, priority = marked && (hand || buying) ? 0 : (hand ? 1 : fair ? 2 : 3), marked = marked && (hand || buying),
				text = (buying ? "进货" : (hand ? "托付" : "卖货")) + " · " + row.Name };
		}
		foreach (slot,p in candidates) list.push(p);
		if (candidates.len() == 0 || (marked && !buying && !("friend" in candidates)))
		{
			local place = buying ? trade.Regions[k] + "的集市" : (marked ? trade.Regions[d.Street] + "的" + d.Face :
				trade.Regions[row.To[0]] + "或" + trade.Regions[row.To[1]] + "的集市");
			list.push({ key = k, name = row.Name, id = 0, steps = 0, town = "打听" + place,
				detail = "尚无已知去处", party = marked ? d.Face : "", buy = buying,
				priority = marked ? 0 : 3, marked = marked, text = "问路 · " + row.Name });
		}
	}
	list.sort(@(a,b) a.priority != b.priority ? a.priority <=> b.priority :
		(a.steps != b.steps ? a.steps <=> b.steps : (a.key != b.key ? a.key <=> b.key : a.id <=> b.id)));
	return list;
};

calls.withTrade <- function( _list )
{
	local places = this.routes();
	if (places.len())
	{
		local row = { wxTrade = true, canComplete = false, places = places };
		if (places[0].marked) _list.insert(0,row);
		else _list.push(row);
	}
	return _list;
};

calls.look <- function( _key, _id, _back )
{
	if (_back)
	{
		::World.getCamera().setPos(::World.State.getPlayer().getPos());
		return { ok = true };
	}
	foreach (p in this.routes())
	{
		if (p.key != _key || p.id != _id || !p.id) continue;
		local town = ::Wuxia.Courier.here(_id);
		if (town == null) break;
		::World.getCamera().setPos(town.getPos());
		return { ok = true };
	}
	return { ok = false, note = "货物或去处有了变化，已重新问路。" };
};
