// One world flag per decision. The local travel book and the map share these records.
::Wuxia.Gazetteer <- {
	Rows = ::Wuxia.Config.WX_Scenery,
	ByKey = {},
	Nearby = { ferry = "stage", herbs = "forge", forge = "tower", tower = "herbs", well = "tower", stage = "herbs" }
};
local book = ::Wuxia.Gazetteer;
foreach (d in book.Rows) book.ByKey[d.Key] <- d;

book.num <- function( _name )
{
	local f = ::World.Flags, id = "wx_walk_" + _name;
	return f.has(id) ? f.getAsInt(id) : 0;
};

book.text <- function( _name )
{
	local f = ::World.Flags, id = "wx_walk_" + _name;
	return f.has(id) ? f.get(id) : "";
};

book.save <- function( _name, _value )
{
	::World.Flags.set("wx_walk_" + _name, _value);
};

book.knows <- function( _key )
{
	return this.num("learn_" + _key) > 0;
};

book.progress <- function()
{
	local marks = 0, learned = 0;
	foreach (d in this.Rows)
	{
		if (this.num("choice_" + d.Key) > 0) ++marks;
		if (this.knows(d.Key)) ++learned;
	}
	return { marks = marks, learned = learned };
};

book.localKey <- function( _town )
{
	if (_town.isSouthern()) return "well";
	if (_town.isMilitary()) return "tower";
	if (_town.isCoastal()) return "ferry";
	local region = ::Wuxia.SectRelations.getSettlementRegion(_town);
	switch (region)
	{
		case "swamp": return "ferry";
		case "forest": return "herbs";
		case "mountains": return "forge";
		case "snow": return "tower";
		case "desert": return "well";
	}
	return "stage";
};

book.sign <- function( _town )
{
	local d = this.ByKey[this.localKey(_town)];
	return { key = d.Key, label = d.Region + "风物", text = d.Place + " · " + d.Skill + "　" + d.Clue };
};

book.site <- function( _key )
{
	if (!(_key in this.ByKey)) return null;
	local id = this.num("id_" + _key);
	if (id <= 0) return null;
	local site = ::World.getEntityByID(id);
	if (site == null || !site.isAlive() || !::Wuxia.hasMember(site, "WX_PlaceKey") || site.WX_PlaceKey() != _key) return null;
	return site;
};

book.hearsay <- function( _town, _key, _marks )
{
	local near = this.localKey(_town);
	if (_key == near) return _town;
	local start = _town.getTile(), home = null, distance = 9999;
	local fallback = null, best = 9999;
	local towns = ::World.EntityManager.getSettlements();
	foreach (town in towns)
	{
		if (town == null || !town.isAlive() || !town.isDiscovered() || !town.isEnterable()) continue;
		local d = start.getDistanceTo(town.getTile()), region = this.localKey(town);
		if (region == _key)
		{
			if (d < distance) { home = town; distance = d; }
			continue;
		}
		if (_marks < 2 || (d == 0 && towns.len() > 1)) continue;
		// A merchant can vouch for a visiting host. Spread the remaining
		// stops across towns the player has actually found on this map.
		local score = d + (this.Nearby[region] == _key ? 0 : 32);
		foreach (row in this.Rows) if (this.text("near_" + row.Key) == town.getName()) score += 160;
		if (score < best) { best = score; fallback = town; }
	}
	if (home != null) return home;
	return _key == this.Nearby[near] ? _town : fallback;
};

book.ground <- function( _tile, _key )
{
	local t = ::Const.World.TerrainType, n = _tile.Type;
	if (_key == "herbs" && (n == t.Forest || n == t.LeaveForest || ("AutumnForest" in t && n == t.AutumnForest))) return 24;
	if (_key == "well" && (("Desert" in t && n == t.Desert) || ("Steppe" in t && n == t.Steppe))) return 24;
	if (_key == "forge" && n == t.Hills) return 18;
	if (_key == "tower" && (n == t.Hills || n == t.Snow)) return 18;
	local best = 0;
	for (local i = 0; i < 6; ++i)
	{
		if (!_tile.hasNextTile(i)) continue;
		local adj = _tile.getNextTile(i);
		if (_key == "ferry" && (adj.Type == t.Shore || adj.Type == t.Ocean || adj.Type == t.Swamp)) return 28;
		if (_key == "forge" && adj.Type == t.Mountains) return 23;
		if (adj.HasRoad) best = _key == "stage" ? 20 : 7;
	}
	return best;
};

// Bounded flood fill from the settlement. Prefer a short walk on passable terrain,
// leave roads, other locations and every settlement unobstructed.
book.findTile <- function( _town, _key )
{
	local t = ::Const.World.TerrainType, start = _town.getTile(), queue = [{ tile = start, steps = 0 }];
	local seen = {}, best = null, bestScore = -10000, keep = [];
	local stamp = @(tile) tile.SquareCoords.X + "_" + tile.SquareCoords.Y;
	seen[stamp(start)] <- true;
	foreach (group in [::World.EntityManager.getLocations(), ::World.EntityManager.getSettlements()])
		foreach (s in group)
			if (s != null && s.isAlive() && s.getTile() != null && s.getTile().getDistanceTo(start) < 13) keep.push(s.getTile());
	for (local i = 0; i < queue.len(); ++i)
	{
		local step = queue[i], tile = step.tile;
		if (step.steps < 9)
		{
			for (local d = 0; d < 6; ++d)
			{
				if (!tile.hasNextTile(d)) continue;
				local n = tile.getNextTile(d), tag = stamp(n);
				if (tag in seen) continue;
				seen[tag] <- true;
				if (n.Type == t.Ocean || n.Type == t.Shore || n.Type == t.Mountains || n.Type == t.Impassable) continue;
				queue.push({ tile = n, steps = step.steps + 1 });
			}
		}
		local dist = start.getDistanceTo(tile);
		if (dist < 3 || tile.HasRoad || tile.IsOccupied || tile.Type == t.Urban) continue;
		local close = false;
		foreach (stop in keep) if (stop.getDistanceTo(tile) < 3) { close = true; break; }
		if (close) continue;
		local score = this.ground(tile, _key) - 5 * ::Math.abs(step.steps - 5) - 2 * (step.steps - dist);
		if (score > bestScore) { bestScore = score; best = tile; }
	}
	return best;
};

book.mark <- function( _town, _key )
{
	local spot = this.site(_key);
	if (spot == null)
	{
		if (_town == null) return "去城镇里问问当地人。";
		local near = this.hearsay(_town, _key, this.progress().marks);
		if (near == null) return "本地无人识路。带着两件信物到另一座城镇打听，或去对应地域问路。";
		local tile = this.findTile(near, _key);
		if (tile == null) return "这一带没有合适的落脚处，换座城镇再问问。";
		spot = ::World.spawnLocation("scripts/entity/world/locations/wx_wayside", tile.Coords);
		if (spot == null) return "尚未问明路径。";
		spot.getFlags().set("wx_walk_here", _key);
		spot.onSpawned();
		spot.WX_DressSite();
		spot.setDiscovered(true);
		this.save("id_" + _key, spot.getID());
		this.save("near_" + _key, near.getName());
	}
	this.save("pin", _key);
	return "记下了" + this.ByKey[_key].Place + "。在江湖行记里点「看去处」可找路。";
};

book.look <- function( _key, _back )
{
	local place = _back ? ::World.State.getPlayer() : this.site(_key);
	if (place == null || !place.isAlive()) return { ok = false, note = "路标已失，进城再问一次即可。" };
	::World.getCamera().setPos(place.getPos());
	return { ok = true };
};

book.onRoad <- function( _tile )
{
	if (!::Wuxia.hasWorldField("Flags")) return "";
	local k = this.text("pin"), site = this.site(k);
	return site == null ? "" : "\n风物 · " + this.ByKey[k].Place + "，" + ::Wuxia.Courier.bearing(_tile, site.getTile())
		+ "。走到图标处拜访" + this.ByKey[k].Trade + "。";
};

book.withRoad <- function( _list )
{
	if (!::Wuxia.hasWorldField("Flags")) return _list;
	local key = this.text("pin"), has = key in this.ByKey;
	if (!has && !this.num("opened")) return _list;
	local p = this.progress();
	local row = { wxScenery = true, key = key, canComplete = false,
		label = has ? this.ByKey[key].Place : "山河图志", near = has ? this.text("near_" + key) : "",
		count = p.marks, learned = p.learned, feast = p.marks == this.Rows.len() && this.text("ending") == "" };
	if (has) _list.insert(0, row);
	else _list.push(row);
	return _list;
};

// An origin is optional. Even the cheapest hired hand can know a local trade.
book.helper <- function( _d )
{
	foreach (p in ::Wuxia.Events.getAliveBros())
	{
		if (p.isGuest()) continue;
		local job = p.getBackground();
		if (job == null) continue;
		foreach (wanted in _d.Guests)
			if (job.getID() == "background." + wanted) return p;
	}
	return null;
};

book.enter <- function( _spot, _key )
{
	this.save("opened", 1);
	this.save("here", _spot.getID());
	if (!this.num("arrive_" + _key)) this.save("arrive_" + _key, ::World.getTime().Days);
	return this.sheet(null, _key, _spot, "");
};

book.terms <- function( _d )
{
	local bro = this.helper(_d);
	return { bro = bro, pay = _d.Pay + (bro == null ? 0 : 12), fee = bro == null ? 126 : 102 };
};

book.story <- function( _d, _op )
{
	local key = _d.Key, today = ::World.getTime().Days, paid = _op == "work";
	local decision = this.num("choice_" + key), terms = this.terms(_d);
	if (this.knows(key) || (paid && decision > 0)) return "这桩事已记在册上。";
	local returning = decision == 1;
	if (returning)
	{
		if (today < this.num("stamp_" + key) + 1) return "今日已收工，明日再来求教。";
		if (::World.Assets.getMoney() < terms.fee) return "拜师还差 " + (terms.fee - ::World.Assets.getMoney()) + " 银。";
		::Wuxia.Events.addMoney(-terms.fee);
	}
	else
	{
		this.save("choice_" + key, paid ? 1 : 2);
		this.save("stamp_" + key, today);
		if (terms.bro != null)
		{
			this.save("hand_" + key, terms.bro.getName());
			::Wuxia.Events.addMood(terms.bro, 0.5, "在" + _d.Place + "帮上了忙");
		}
	}
	if (this.text("pin") == key) this.save("pin", "");
	if (paid)
	{
		::Wuxia.Events.addMoney(terms.pay);
		this.save("wage_" + key, terms.pay);
		return "收下 " + terms.pay + " 银。点「" + _d.Mark + "」可佩披肩，明日起可回访求教。";
	}
	this.save("learn_" + key, 1);
	return (returning ? "交了 " + terms.fee + " 银。" : "点「" + _d.Mark + "」可佩披肩。") + "全队学会「" + _d.Skill + "」，行路时也能用。";
};

// Only the cosmetic assignment is on the character. The company owns the
// keepsake even if the bearer leaves the roster. No gear or stats are changed.
book.bearers <- function()
{
	local out = [];
	foreach (b in ::Wuxia.Events.getAliveBros())
	{
		if (b.isGuest() || !::Wuxia.hasMember(b, "getFlags") || !::Wuxia.hasMember(b, "hasSprite")
			|| !b.hasSprite("tattoo_body") || !::Wuxia.Appearance.isEligibleHumanActor(b)) continue;
		local key = ::Wuxia.Waycoats.mantleKey(b);
		out.push({ id = b.getID(), name = b.getName(), portrait = b.getImagePath(), wears = key,
			cloth = key in this.ByKey ? this.ByKey[key].Mantle : "" });
	}
	return out;
};

book.wear <- function( _key, _id )
{
	if (!this.num("choice_" + _key)) return "尚未带回这件信物。";
	local nextBro = null, prior = null;
	foreach (bro in ::Wuxia.Events.getAliveBros())
	{
		if (bro.isGuest()) continue;
		if (bro.getID() == _id) nextBro = bro;
		if (::Wuxia.Waycoats.mantleKey(bro) == _key) prior = bro;
	}
	if (_id != 0 && (nextBro == null || !::Wuxia.hasMember(nextBro, "getFlags") || !nextBro.hasSprite("tattoo_body")
		|| !::Wuxia.Appearance.isEligibleHumanActor(nextBro))) return "请先选一位能佩戴的同伴。";
	local name = this.ByKey[_key].Mantle;
	if (prior != null && prior == nextBro) return prior.getName() + "已佩着「" + name + "」。";
	if (prior != null)
	{
		prior.getFlags().set("WX_TravelMantle", "");
		::Wuxia.Appearance.refreshActorSprites(prior);
	}
	if (nextBro == null) return "已收回「" + name + "」。";
	local previous = ::Wuxia.Waycoats.mantleKey(nextBro);
	nextBro.getFlags().set("WX_TravelMantle", _key);
	::Wuxia.Appearance.refreshActorSprites(nextBro);
	return nextBro.getName() + "佩上「" + name + "」。" + (previous in this.ByKey ? "「" + this.ByKey[previous].Mantle + "」已收回。" : "");
};

// The last page opens in a town at the player's request. No scheduled event,
// no new contract and no permanent bonus to a fighter.
book.gather <- function( _town, _choice )
{
	if (_town == null || this.progress().marks != this.Rows.len()) return "收齐六件信物，再进城邀人赴席。";
	if (this.text("ending") != "") return "席已散，卷尾还记着那一夜。";
	local feast = _choice == "cups";
	if (!feast && (!(_choice in this.ByKey) || this.knows(_choice))) return "请挑一门尚未学会的手艺。";
	this.save("ending", _choice);
	this.save("banquet", _town.getName());
	this.save("lastday", ::World.getTime().Days);
	if (feast)
	{
		::Wuxia.Events.addCompanyMood(0.7, "六地故人齐聚一席");
		this.save("provision", this.num("provision") + 1);
		return "全队心情改善，故人备了一份行装。休整未到日子时，能额外使一次手艺。";
	}
	this.save("learn_" + _choice, 1);
	return "席间学会了「" + this.ByKey[_choice].Skill + "」。师傅不肯收钱，只让你添一壶热茶。";
};

book.sheet <- function( _town, _key, _spot = null, _note = "" )
{
	local p = this.progress(), pin = this.text("pin"), home = _town == null ? "" : this.localKey(_town);
	local today = ::World.getTime().Days, party = ::World.State.getPlayer(), here = _spot != null ? _spot.WX_PlaceKey() : "";
	local from = _town == null ? party.getTile() : _town.getTile();
	if (!(_key in this.ByKey))
	{
		_key = home != "" ? home : (pin != "" ? pin : "stage");
		if (home == "" && pin == "")
			foreach (d in this.Rows) if (this.knows(d.Key)) { _key = d.Key; break; }
	}
	local a = ::World.Assets;
	local page = { ok = true, key = _key, note = _note, pin = pin, localKey = home, here = here,
		town = _town != null ? _town.getName() : "", today = today, ready = this.num("rest"),
		count = p.marks, learned = p.learned, rows = [], money = a.getMoney(), tools = a.getArmorParts(),
		ending = this.text("ending"), banquet = this.text("banquet"), lastday = this.num("lastday"), spare = this.num("provision") > 0,
		meds = a.getMedicine(), ammo = a.getAmmo(), food = a.getFood() };
	local wearers = {};
	if (p.marks > 0)
	{
		foreach (bro in ::Wuxia.Events.getAliveBros())
		{
			local w = ::Wuxia.Waycoats.mantleKey(bro);
			if (w != "" && !bro.isGuest()) wearers[w] <- bro.getName();
		}
	}
	foreach (d in this.Rows)
	{
		local k = d.Key, site = this.site(k), knows = this.knows(k), past = this.num("choice_" + k);
		local lead = site == null && _town != null ? this.hearsay(_town, k, p.marks) : null;
		local neighbor = lead != null && lead == _town && home != k;
		local offer = this.terms(d), assist = offer.bro;
		local remembered = this.text("hand_" + k), stamp = this.num("stamp_" + k);
		local tip = assist == null ? d.Help + "懂这一行。" : assist.getName() + "懂行，做工多得 12 银，回访求教少花 24 银。";
		local state = knows ? "已学" : past ? "已访" : site != null ? "已问" : home == k ? "本地" : neighbor ? "近郊" : "";
		local row = { key = k, name = d.Place, region = d.Region, trade = d.Trade, status = state,
			clue = d.Clue, skill = d.Skill, use = d.Use, mark = d.Mark, date = stamp, hand = remembered,
			mantle = d.Mantle, bearer = k in wearers ? wearers[k] : "",
			found = site != null, asked = lead != null ? lead.getName() : "", near = site != null ? this.text("near_" + k) : "",
			bearing = site == null ? "" : ::Wuxia.Courier.bearing(from, site.getTile()),
			knows = knows, choice = past, help = tip, pay = offer.pay, wage = this.num("wage_" + k), fee = offer.fee,
			work = d.Work, teach = d.Teach, first = here == k && !past, localTrade = home == k && !knows,
			words = here == k && !past ? d.Meet : d.Clue, after = "", aside = "" };
		if (past)
		{
			row.words = past == 1 ? d.Paid : d.Lesson;
			if (past == 1 && knows) row.after = d.Lesson;
			if (remembered != "") row.aside = remembered + "同行。" + d.Perk;
		}
		else if (here == k && assist != null) row.aside = d.Perk;
		if (knows || home == k) row.craft <- ::Wuxia.Trailcraft.quote(d, !knows);
		page.rows.push(row);
	}
	return page;
};

book.handle <- function( _town, _args )
{
	local op = _args[0], k = _args.len() > 1 ? _args[1] : "";
	local spot = null, note = "";
	if (op == "rest")
	{
		local page = this.sheet(_town, k);
		::Wuxia.Trailcraft.suggest(page);
		return page;
	}
	if (op == "open" || !(k in this.ByKey)) return this.sheet(_town, k);
	local d = this.ByKey[k];
	if (_town == null && _args.len() >= 4 && typeof _args[3] == "string" && _args[3] in this.ByKey)
	{
		local candidate = this.site(_args[3]);
		if (candidate != null && this.num("here") == candidate.getID()
			&& ::World.State.getPlayer().getTile().getDistanceTo(candidate.getTile()) <= 1) spot = candidate;
	}
	if (op == "pin")
	{
		note = this.mark(_town, k);
		if (this.text("pin") == k) this.save("opened", 1);
	}
	else if (op == "unpin" && this.text("pin") == k)
	{
		this.save("pin", "");
		note = "收起路标。去处仍在图志里。";
	}
	else if (op == "work" || op == "study")
	{
		if (spot == null || spot.WX_PlaceKey() != k) note = "须亲自走到" + d.Place + "。";
		else note = this.story(d, op);
	}
	else if (op == "wrap" || op == "wear")
	{
		if (!this.num("choice_" + k)) return this.sheet(_town, k, spot, "先带回信物，才能佩上披肩。");
		if (op == "wear" && _args.len() > 2) note = this.wear(k, _args[2]);
		local dressed = this.sheet(_town, k, spot, note);
		dressed.bearers <- this.bearers();
		return dressed;
	}
	else if (op == "gather" && _args.len() >= 3)
	{
		local previous = this.text("ending");
		note = this.gather(_town, _args[2]);
		local after = this.sheet(_town, k, spot, note);
		if (previous == "" && after.ending != "") after.toast <- true;
		return after;
	}
	else if (op == "use" && _args.len() >= 3)
	{
		local known = this.knows(k);
		if (!known && (_town == null || this.localKey(_town) != k)) note = "此处无人代劳，先去" + d.Place + "学艺。";
		else note = ::Wuxia.Trailcraft.use(d, !known, _args[2]);
	}
	return this.sheet(_town, k, spot, note);
};
