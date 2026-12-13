// A company can pursue one student's request. Actors carry only a serial,
// so renaming a brother, reloading a save or changing the order of the line
// never hands his request to another recruit.
::Wuxia.StudyRoad <- {};
local road = ::Wuxia.StudyRoad;

road.current <- function()
{
	if (!::Wuxia.hasWorldField("Flags") || !::World.Flags.has("wx_study_sect")) return null;
	local f = ::World.Flags, sid = f.get("wx_study_sect");
	if (!(sid in ::Wuxia.Config.Sects)) return null;
	local def = ::Wuxia.Slots.getManualDef(f.get("wx_study_book"));
	if (def == null || ::World.getPlayerRoster() == null) return null;
	local offer = null;
	foreach (row in ::Wuxia.Config.Sects[sid].ShopManuals)
		if (row.ManualID == def.ID) { offer = row; break; }
	if (offer == null) return null;
	local mark = f.getAsInt("wx_study_number");
	foreach (bro in ::World.getPlayerRoster().getAll())
	{
		if (bro == null || !bro.isAlive() || !bro.getFlags().has("wx_study_student")
			|| bro.getFlags().getAsInt("wx_study_student") != mark) continue;
		local c = bro.getSkills().getSkillByID("special.wx_martial_container");
		local known = c != null ? c.getLearnedEntry(def.ID) : null;
		if (known != null && !known.IsFragment) return null;
		return { sid = sid, def = def, offer = offer, student = bro, mark = mark };
	}
	return null;
};

// Only return the location of an already discovered gate. A clue is not a
// map reveal. Consult existing entities once per visit, outside item loops.
road.gates <- function()
{
	local out = {};
	if (!::Wuxia.hasWorldField("EntityManager")) return out;
	foreach (gate in ::World.EntityManager.getLocations())
		if (gate != null && gate.isAlive() && gate.getTypeID() == "location.wx_sect_sanctum")
			out[gate.getSectID()] <- gate;
	return out;
};

road.inPacks <- function()
{
	local map = {}, stash = ::Wuxia.getCampaignStash();
	if (stash != null)
		foreach (it in stash.getItems())
			if (it != null && it.getID() == "misc.wx_manual_item") map[it.getManualID()] <- true;
	return map;
};

road.have <- function( _def, _packs = null )
{
	local books = ::Wuxia.Library.getManualCount(_def.ID);
	if (books > 0) return "已入藏经阁";
	if (_packs == null) _packs = this.inPacks();
	if (_def.ID in _packs) return "行囊已有整本";
	local pages = ::Wuxia.Library.getPageCount(_def.ID);
	if (_def.FragmentsNeeded > 0 && pages >= _def.FragmentsNeeded) return "残页已齐，可合卷";
	return "";
};

road.describe <- function( _sid, _offer, _def, _gate, _here = false, _met = false, _packs = null )
{
	local sect = ::Wuxia.Config.Sects[_sid], rels = ::Wuxia.SectRelations;
	local region = rels.getRegionLabel(sect.Region), rel = rels.getRelation(_sid);
	local need = rels.askingRelation(sect, _offer), pages = ::Wuxia.Library.getPageCount(_def.ID);
	local stock = this.have(_def, _packs);
	local found = _gate != null && _gate.isDiscovered();
	local known = _here || _met || found || rels.isSectKnown(_sid) || stock != "" || pages > 0;
	local shown = stock != "" || pages > 0 || (known && (rel >= need || (_here && _offer.MinRel <= 25)));
	local onlyGate = _gate != null && _offer.MinRel >= 45 && rel < 65;
	local canMeet = _here || (_met && !onlyGate);
	local dest = known ? sect.Name : region + "传人";
	local route = "去酒肆请人引见";
	local distance = 9999;
	if (canMeet) { route = _here ? "已在山门" : "就在本地茶座"; distance = 0; }
	else if (found)
	{
		local player = ::World.State.getPlayer();
		route = _gate.getName();
		if (player != null)
		{
			distance = player.getTile().getDistanceTo(_gate.getTile());
			route = ::Wuxia.ShanHai.getCompassDirection(player.getTile(), _gate.getTile()) + "约 " + distance + " 格";
		}
	}
	else if (_gate != null) route = region + "，可在酒肆问路";
	else if (rel >= 30) route = "任一酒肆可赴约";
	local school = _def.Category == "waigong" ? ::Wuxia.UI.formatWeaponLabel(_def) : ::Wuxia.Text.Categories[_def.Category];
	local title = shown ? "《" + _def.Name + "》" : school + (_offer.MinRel >= 45 ? "真传" : (_offer.MinRel >= 20 ? "上乘" : "入门"));
	local detail = shown ? _def.Levels[0].Summary : "尚未探明卷名。先去拜会，向门人讨教。";
	if (onlyGate && !_here) detail += " 交情不足 65 须亲赴山门。";
	if (_gate != null && stock == "") detail += " 交情达标，山门法帖所赏的同品残页会换成所求功法。";
	if (pages > 0) detail += " 阁藏残页 " + pages + "/" + _def.FragmentsNeeded + "。";
	local bill = "交情 " + rel + "/" + need + (shown ? "　" + _offer.Price + " 两" : "");
	return { sect = _sid, id = _def.ID, school = dest, title = title,
		category = _def.Category, icon = shown ? _def.Icon : "ui/skills/wx_team_study_sw.png",
		route = route, price = bill, detail = detail, stock = stock, visible = shown, found = found,
		source = stock == "" ? "" : (::Wuxia.Library.getManualCount(_def.ID) > 0 ? "book" : ((_packs != null && (_def.ID in _packs)) ? "bag" : "pages")),
		near = distance, meet = canMeet, known = known, ready = rel >= need };
};

road.choices <- function( _student, _index )
{
	local rels = ::Wuxia.SectRelations, rows = [], existing = this.current();
	local hand = _student.getItems().getItemAtSlot(::Const.ItemSlot.Mainhand);
	local c = ::Wuxia.Slots.getContainer(_student);
	rels.ensureWorldSectSanctums();
	local gates = this.gates(), town = rels.getCurrentTown(), gate = rels.getCurrentSanctum();
	local seats = town != null ? rels.getTownTeaHouseSeats(town) : {};
	local currentSlot = c.m.Slots[_index];
	local equipped = ::Wuxia.Slots.getManualDef(currentSlot.ManualID);
	local prefer = equipped == null ? "common" : (equipped.Quality == "common" ? "sect" : "secret");
	local seen = {}, packs = this.inPacks(), counts = { neigong = 0, qinggong = 0 };
	foreach (other in c.m.Slots)
	{
		local book = ::Wuxia.Slots.getManualDef(other.ManualID);
		if (other.SlotIndex != _index && book != null && (book.Category in counts)) ++counts[book.Category];
	}
	foreach (sid, sect in ::Wuxia.Config.Sects)
	{
		local place = sid in gates ? gates[sid] : null;
		local here = gate != null && gate.getSectID() == sid;
		foreach (offer in sect.ShopManuals)
		{
			local def = ::Wuxia.Slots.getManualDef(offer.ManualID);
			if (def == null || !::Wuxia.Slots.isCategoryAllowedInSlot(_index, def.Category)) continue;
			if (def.Category in counts && counts[def.Category] >= 2) continue;
			if (def.Category == "waigong" && (hand == null || !::Wuxia.CombatRules.matchesWeapon(hand, def.WeaponTypes))) continue;
			local entry = c.getLearnedEntry(def.ID);
			if (entry != null && !entry.IsFragment) continue;
			local row = this.describe(sid, offer, def, place, here, (sid in seats), packs);
			row.active <- existing != null && existing.student.getID() == _student.getID()
				&& existing.sid == sid && existing.def.ID == def.ID;
			row.priority <- (row.active ? 1000 : 0) + (row.stock != "" ? 500 : 0)
				+ (entry != null ? 150 : 0) + (row.meet ? 70 : 0) + (row.ready ? 36 : 0)
				+ (row.found ? 30 : (row.known ? 12 : 0)) + (def.Quality == prefer ? 52 : 0)
				+ (equipped != null && equipped.Category == def.Category ? 18 : 0);
			if (entry != null) row.detail = "补全残本后可继续升重。" + row.detail;
			// Unnamed books from one region should not fill a whole sheet with
			// identical rumour lines. Always keep the current request visible.
			local key = row.school + "|" + row.title + "|" + row.route;
			if (key in seen && !row.active) continue;
			seen[key] <- true;
			rows.push(row);
		}
	}
	rows.sort(function(a, b) {
		if (a.priority != b.priority) return b.priority <=> a.priority;
		if (a.near != b.near) return a.near <=> b.near;
		if (a.school != b.school) return a.school <=> b.school;
		return a.id <=> b.id;
	});
	local old = this.journal(existing, gates);
	return { ok = true, rows = rows, current = old, mark = existing != null ? existing.mark : 0,
		name = _student.getName(), weapon = hand == null ? "未持兵器" : hand.getName() };
};

road.choose <- function( _student, _index, _args )
{
	local sheet = this.choices(_student, _index);
	if (_args.len() == 2) return sheet;
	if (_args.len() != 5 || sheet.mark != _args[2]) return { ok = false, reason = "行记已换，请重新寻艺。" };
	local f = ::World.Flags;
	if (_args[3] == "" && _args[4] == "")
	{
		f.set("wx_study_sect", "");
		return { ok = true, note = "已收起这条寻艺线索。" };
	}
	foreach (row in sheet.rows)
	{
		if (row.sect != _args[3] || row.id != _args[4] || row.stock != "") continue;
		local serial = f.has("wx_study_number") ? f.getAsInt("wx_study_number") + 1 : 1;
		f.set("wx_study_number", serial);
		f.set("wx_study_sect", row.sect);
		f.set("wx_study_book", row.id);
		_student.getFlags().set("wx_study_student", serial);
		return { ok = true, note = "已为" + _student.getName() + "记下" + row.title + "的下落。" + row.route + "。" };
	}
	return { ok = false, reason = "可学的功法已有变化，请重新寻艺。" };
};

road.journal <- function( _goal, _gates = null )
{
	if (_goal == null) return null;
	if (_gates == null) _gates = this.gates();
	local sid = _goal.sid, gate = sid in _gates ? _gates[sid] : null;
	local row = this.describe(sid, _goal.offer, _goal.def, gate);
	local where = row.stock != "" ? row.stock : row.school + "　" + row.price;
	local town = ::Wuxia.SectRelations.getCurrentTown();
	if (town != null && (sid in ::Wuxia.SectRelations.getTownTeaHouseSeats(town)) && (gate == null || _goal.offer.MinRel < 45 || ::Wuxia.SectRelations.getRelation(sid) >= 65))
		row.route = "传人就在此地茶座";
	return { wxStudy = true, subject = _goal.student.getName(), title = row.title,
		destination = where, detail = row.detail, route = row.route, found = row.found && row.stock == "",
		sect = sid, mark = _goal.mark, stocked = row.stock != "", canComplete = false };
};

road.tracker <- function()
{
	local quests = ::Wuxia.Courier.withLetter(::Wuxia.SectRelations.getAllActiveSanctumQuests());
	local hint = this.journal(this.current());
	if (hint != null) quests.insert(0, hint);
	return quests;
};

road.look <- function( _mark, _back )
{
	local goal = this.current();
	if (goal == null || goal.mark != _mark) return { ok = false, note = "这段求学之路已告一段落。" };
	local place = _back ? ::World.State.getPlayer() : ::Wuxia.SectRelations.getSectSanctumEntity(goal.sid);
	if (place == null || !place.isAlive() || (!_back && !place.isDiscovered()))
		return { ok = false, note = "还未探到山门，请先去酒肆问路。" };
	::World.getCamera().setPos(place.getPos());
	return { ok = true };
};

// These two services compete with the regular rumour for the same tavern
// cooldown. A sect without a map location can send a visitor instead.
road.tavern <- function( _goal, _town, _seats )
{
	if (_goal == null || _town == null || this.have(_goal.def) != "") return null;
	local gates = this.gates(), sid = _goal.sid;
	local gate = sid in gates ? gates[sid] : null;
	if (gate != null && gate.isDiscovered()) return null;
	if (sid in _seats && (gate == null || _goal.offer.MinRel < 45 || ::Wuxia.SectRelations.getRelation(sid) >= 65)) return null;
	local what = gate == null ? "引见" : "问路", sect = ::Wuxia.Config.Sects[sid];
	local place = ::Wuxia.SectRelations.isSectKnown(sid) ? sect.Name : ::Wuxia.SectRelations.getRegionLabel(sect.Region) + "的传人";
	return { mark = _goal.mark, sid = sid, invite = gate == null, label = "寻艺" + what + " · 160 两",
		detail = "替" + _goal.student.getName() + (gate == null ? "请来" + place + "，留席三日。" : "打听" + place + "的山门。") + "与打探秘闻共用间隔，通常为两日。" };
};

road.invite <- function( _town, _sid, _cost )
{
	local f = ::World.Flags, today = ::World.getTime().Days, sect = ::Wuxia.Config.Sects[_sid];
	f.set("wx_study_guest", _sid);
	f.set("wx_study_at", _town.getID());
	f.set("wx_study_until", today + 2);
	f.set("wx_tea_rumor_global", today);
	::World.Assets.addMoney(-_cost);
	::Wuxia.SectRelations.discoverSect(_sid);
	local msg = "酒保将一只粗瓷杯倒扣在桌角。不多时，" + sect.Name + "的门人已经坐在了对面。"
		+ _town.getName() + "茶座留席至第 " + (today + 2) + " 日。已付酒资 " + _cost + " 两。";
	return { ok = true, message = msg, studySect = _sid };
};
