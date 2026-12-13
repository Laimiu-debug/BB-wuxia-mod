// Old friends are identified by a serial carried by the brother. Never put
// pointers, battle IDs, formation positions or names in the persistent key.
// The inscribed pair can be changed without losing any other friendship.
::Wuxia.OldFriends <- {
	Stages = ["", "初识", "相知", "过命之交"],
	Pacts = {
		wing = { Name = "比翼", Line = "你把人引向左边，我一定从右边来。", Rule = "一人留破绽，另一人接招，各回气至多 4 点。每战共一次。" },
		jade = { Name = "合璧", Line = "人站在一处，断玉也能拼成个整圆。", Rule = "相邻时，回合开始收破绽、解失衡或稳住动摇。只取一项，每战共一次。" }
	}
};
local pals = ::Wuxia.OldFriends;

pals.number <- function( _bag, _key )
{
	return _bag.has(_key) ? _bag.getAsInt(_key) : 0;
};

pals.word <- function( _bag, _key )
{
	return _bag.has(_key) ? _bag.get(_key) : "";
};

pals.tag <- function( _who, _new = false )
{
	local f = _who.getFlags(), id = this.number(f,"wx_pal_no");
	if (!id && _new)
	{
		id = this.number(::World.Flags,"wx_pal_serial") + 1;
		::World.Flags.set("wx_pal_serial",id);
		f.set("wx_pal_no",id);
	}
	return id;
};

pals.key <- function( _a, _b )
{
	return "wx_pals_" + ::Math.min(_a,_b) + "_" + ::Math.max(_a,_b) + "_";
};

pals.stage <- function( _n )
{
	return _n >= 4 ? 3 : (_n >= 2 ? 2 : (_n > 0 ? 1 : 0));
};

pals.eligible <- function( _who )
{
	return _who != null && _who.isAlive() && !_who.isGuest() && !("WX_Trial" in _who.m)
		&& !("WX_Duel" in _who.m);
};

pals.all <- function()
{
	local people = {};
	foreach (bro in ::Wuxia.Events.getAliveBros())
	{
		if (!this.eligible(bro)) continue;
		local id = this.tag(bro);
		if (id) people[id] <- bro;
	}
	return people;
};

pals.partner <- function( _who, _roster )
{
	local id = this.number(_who.getFlags(),"wx_pal_with");
	if (id in _roster && this.number(_roster[id].getFlags(),"wx_pal_with") == this.tag(_who))
		return _roster[id];
	return null;
};

pals.clasp <- function( _who )
{
	if (!::Wuxia.hasMember(_who,"getFlags")) return "";
	local f = _who.getFlags();
	if (f == null || !f.has("wx_pal_pact")) return "";
	local kind = f.get("wx_pal_pact");
	local silk = ::Wuxia.Wishes.badge(f);
	if (silk != "") return silk;
	return kind in this.Pacts ? "wx_friend_" + kind + this.number(f,"wx_pal_rank") : "";
};

// Keep all distinct partners, even when one of them has already earned the
// day's normal lesson with someone else. A pair remembers just one deed per fight.
pals.record <- function( _page, _a, _b, _enemy, _kind )
{
	if (_a == _b || !::Wuxia.Events.isWorldReady() || !::Wuxia.hasWorldField("Flags")
		|| ::Tactical.State.isScenarioMode()) return;
	if (!("WX_OldFriends" in _page)) _page.WX_OldFriends <- {};
	local k = this.key(_a,_b);
	if (!(k in _page.WX_OldFriends))
		_page.WX_OldFriends[k] <- { Lead = _a, Follow = _b, Kind = _kind, Against = _enemy, Kept = false, Rank = 0 };
	if (_kind == "strike") this.follow(_page,_a,_b);
};

pals.remember <- function( _who, _page )
{
	if (_page == null || !("WX_OldFriends" in _page) || !this.eligible(_who)) return;
	local id = _who.getID(), f = ::World.Flags;
	foreach (unused, deed in _page.WX_OldFriends)
	{
		if (deed.Lead != id && deed.Follow != id) continue;
		local mate = null;
		local need = deed.Lead == id ? deed.Follow : deed.Lead;
		foreach (person in ::World.getPlayerRoster().getAll())
			if (person.getID() == need && this.eligible(person)) { mate = person; break; }
		if (mate == null) continue;
		local a = this.tag(_who,true), b = this.tag(mate,true), k = this.key(a,b);
		local n = this.number(f,k+"count");
		if (!deed.Kept)
		{
			deed.Kept = true;
			local lead = deed.Lead == id ? a : b;
			if (n == 0)
			{
				f.set(k+"first",::World.getTime().Days);
				f.set(k+"lead",lead);
				f.set(k+"foe",deed.Against);
				f.set(k+"kind",deed.Kind);
			}
			f.set(k+"count",++n);
			f.set(k+"day",::World.getTime().Days);
			f.set(k+"recent",deed.Against);
			f.set(k+"how",deed.Kind);
			f.set(k+"last",lead);
			f.set(k+deed.Kind,this.number(f,k+deed.Kind)+1);
			deed.Rank = this.stage(n);
			if (this.number(_who.getFlags(),"wx_pal_with") == b && this.number(mate.getFlags(),"wx_pal_with") == a)
			{
				foreach (p in [_who,mate])
				{
					p.getFlags().set("wx_pal_rank",deed.Rank);
					p.getFlags().set("wx_pal_name",p.getID() == id ? mate.getName() : _who.getName());
					if (deed.Rank != this.stage(n-1)) ::Wuxia.Appearance.refreshActorSprites(p);
				}
			}
		}
		if ("WX_LastHandoffs" in _who.m && deed.Rank > this.stage(n-1))
		{
			local msg = n == 1 ? "可去酒肆「四海来客」结伴。" : "已一同接招或解围 " + n + " 战。";
			_who.m.WX_LastHandoffs.push("与" + mate.getName() + " · " + this.Stages[deed.Rank] + "。"+msg);
		}
	}
};

// A previously earned lesson stays available for this pair until either
// rehearsal or teaching spends it. No banking a pile of sessions for a pair.
pals.closeLesson <- function( _a, _b )
{
	local a = this.tag(_a), b = this.tag(_b);
	if (!a || !b) return;
	local k = this.key(a,b), f = ::World.Flags;
	f.set(k+"used",this.number(f,k+"count"));
};

pals.recall <- function( _a, _b, _k )
{
	local f = ::World.Flags, lesson = this.number(f,"wx_lesson_number")+1;
	f.set("wx_lesson_number",lesson);
	foreach (p in [_a,_b])
	{
		local bag = p.getFlags();
		bag.set("wx_lesson_pair",this.tag(p) == this.number(f,_k+"last") ? lesson : -lesson);
		bag.set("wx_lesson_rival",this.word(f,_k+"recent"));
		bag.set("wx_lesson_scene",this.word(f,_k+"how"));
	}
};

pals.callout <- function( _person, _partner, _kind, _result )
{
	local label = this.Pacts[_kind].Name;
	if (::Tactical.EventLog != null)
		::Tactical.EventLog.log("【" + label + "】" + _person.getName() + "和" + _partner.getName() + "彼此照应，" + _result + "。");
	::Wuxia.RiverForms.response(_person.getTile(),"pair",_partner);
};

pals.ready <- function( _person )
{
	return this.eligible(_person) && _person.isPlayerControlled() && ::Wuxia.isOnMap(_person)
		&& _person.getMoraleState() != ::Const.MoraleState.Fleeing && !_person.getSkills().hasSkill("effects.stunned");
};

pals.matches <- function( _a, _b, _kind )
{
	local x = _a.getFlags(), y = _b.getFlags();
	return this.word(x,"wx_pal_pact") == _kind && this.word(y,"wx_pal_pact") == _kind &&
		this.number(x,"wx_pal_with") == this.tag(_b) && this.number(y,"wx_pal_with") == this.tag(_a);
};

// Both directions draw on the same one-use battle record. A full reservoir
// doesn't spend it. Readiness never leaks out of a combat session.
pals.follow <- function( _page, _from, _to )
{
	local a = null, b = null;
	foreach (p in ::World.getPlayerRoster().getAll())
	{
		if (p.getID() == _from) a = p;
		if (p.getID() == _to) b = p;
	}
	if (!this.ready(a) || !this.ready(b) || !this.matches(a,b,"wing")) return;
	local key = this.key(_from,_to);
	if (_page.WX_OldFriends[key].rawin("Spent")) return;
	local x = ::Math.min(a.getFatigue(),4), y = ::Math.min(b.getFatigue(),4);
	if (x+y == 0) return;
	_page.WX_OldFriends[key].Spent <- true;
	::Wuxia.CombatRules.restoreQi(a,x);
	::Wuxia.CombatRules.restoreQi(b,y);
	this.callout(a,b,"wing","分别回气 " + x + "、" + y + " 点");
};

pals.guard <- function( _who )
{
	if (!_who.isPlayerControlled() || this.word(_who.getFlags(),"wx_pal_pact") != "jade"
		|| !::Wuxia.TileField.isLiveTactical() || ::Tactical.State.isScenarioMode() || !this.ready(_who)) return;
	local skills = _who.getSkills();
	local open = ::Wuxia.Teamwork.hasOpening(_who), down = skills.hasSkill("effects.wx_status_offbalance");
	if (!open && !down && _who.getMoraleState() != ::Const.MoraleState.Wavering) return;
	local tile = _who.getTile();
	for (local i = 0; i < ::Const.Direction.COUNT; ++i)
	{
		if (!tile.hasNextTile(i)) continue;
		local near = tile.getNextTile(i);
		if (!near.IsOccupiedByActor) continue;
		local mate = near.getEntity();
		if (!mate.isPlayerControlled() || !this.ready(mate) || !this.matches(_who,mate,"jade") || !_who.isAlliedWith(mate)) continue;
		local page = ::Wuxia.Mastery.openingReport(true);
		if (page == null) return;
		local k = this.key(_who.getID(),mate.getID());
		if (!("WX_Jade" in page)) page.WX_Jade <- {};
		if (k in page.WX_Jade) return;
		page.WX_Jade[k] <- true;
		if (open || down) skills.removeByID(open ? "effects.wx_status_opening" : "effects.wx_status_offbalance");
		else _who.setMoraleState(::Const.MoraleState.Steady);
		this.callout(_who,mate,"jade",_who.getName() + (open ? "收住破绽" : (down ? "稳住身形" : "战意回稳")));
		return;
	}
};

pals.note <- function( _who )
{
	if (!::Wuxia.hasWorldField("Flags") || !::Wuxia.hasMember(_who,"getFlags")) return "";
	local f = _who.getFlags();
	if (f == null || !f.has("wx_pal_no")) return "";
	local me = this.tag(_who), people = this.all(), other = this.partner(_who,people);
	if (other != null)
	{
		local choice = this.word(f,"wx_pal_pact");
		return other.getName() + " · " + this.Stages[this.number(f,"wx_pal_rank")] + "。"
			+ this.Pacts[choice].Name + "之约，" + this.Pacts[choice].Rule;
	}
	if (this.number(f,"wx_pal_with"))
		return "还留着与" + this.word(f,"wx_pal_name") + "的信物。故人不在队中，约定暂歇。可在酒肆另寻搭档。";
	local count = 0;
	foreach (id,bro in people)
		if (id != me && this.number(::World.Flags,this.key(id,me)+"count") > 0) ++count;
	return count > 0 ? "队里有 " + count + " 位并肩过的故交。去酒肆「四海来客」可与一人结伴。" : "";
};

pals.tooltip <- function( _who, _out )
{
	local f = _who.getFlags();
	if (f == null || !this.number(f,"wx_pal_with") || !::Wuxia.TileField.isLiveTactical()) return;
	local partner = this.partner(_who,this.all());
	if (partner == null || !::Wuxia.isOnMap(partner)) return;
	local k = this.key(_who.getID(),partner.getID()), page = ::Wuxia.Mastery.openingReport();
	local code = this.word(f,"wx_pal_pact"), row = this.Pacts[code];
	local spent = page != null && (code == "jade" ? ("WX_Jade" in page && k in page.WX_Jade)
		: ("WX_OldFriends" in page && k in page.WX_OldFriends && page.WX_OldFriends[k].rawin("Spent")));
	local hint = spent ? "本战已应约。" : row.Rule;
	_out.push({ id = 344, type = "text", icon = "ui/wx_fengchen/" + this.clasp(_who) + ".png",
		text = "【" + row.Name + "】" + partner.getName() + "与你结伴。" + hint });
};

pals.account <- function( _lead, _other, _kind, _enemy )
{
	local a = _lead.getName(), b = _other.getName();
	switch (_kind)
	{
		case "step": return a + "绕到" + _enemy + "身后，掩护" + b + "脱了身。";
		case "cover": return "对上" + _enemy + "那一回，" + a + "抢上一步，换下了" + b + "。";
		case "challenge": return "被" + _enemy + "缠住那一回，" + a + "一声叫阵，替" + b + "引开了人。";
	}
	return "对阵" + _enemy + "，" + a + "打出破绽，" + b + "紧跟着接了一招。";
};

pals.listen <- function( _k, _rank )
{
	local f = ::World.Flags, mode = this.word(f,_k+"kind"), last = this.word(f,_k+"how");
	if (_rank == 1)
		return mode == "step" ? "“你明明都脱身了，怎么又绕回来了？”“你还没走。”" : mode == "strike" ? "“你怎么知道我还留着一手？”“你没收脚。”" :
			(mode == "cover" ? "“你敢把后背留给我？”“那一刻我就瞧见了你。”" : "“那人听得懂你骂什么？”“横竖他回了头。”");
	if (_rank == 2)
		return last == "strike" ? "桌上落了两粒棋子，第二粒几乎追上了第一粒。两人相视一笑，谁也没再摆第三粒。" :
			"“还记得头一回么？”说话的把凳子往外让了半寸。另一人已经把脚伸了过去。";
	if (this.number(f,_k+"lead") != this.number(f,_k+"last"))
		return "头回是你先动，这一回换了我。两人争了半天谁欠谁一碗酒，末了各自多摆了一只碗。";
	return last == "strike" ? "“哪天我老得跟不上你这一招了呢？”“我还有慢的那一招。”" :
		"铜扣磨穿了两件衣裳。伙计说该换新的，两个老相识却要了根线，低头给对方又缝了一道。";
};

pals.book <- function( _town = null )
{
	local rows = [], people = this.all(), f = ::World.Flags;
	foreach (a,first in people)
	{
		foreach (b,second in people)
		{
			if (b <= a) continue;
			local k = this.key(a,b), n = this.number(f,k+"count");
			if (!n) continue;
			local p = this.partner(first,people), q = this.partner(second,people);
			local active = p != null && p.getID() == second.getID();
			local pact = active ? this.word(first.getFlags(),"wx_pal_pact") : "";
			local locked = "";
			if (!active && p != null) locked = first.getName() + "已与" + p.getName() + "结伴。";
			else if (!active && q != null) locked = second.getName() + "已与" + q.getName() + "结伴。";
			local turn = this.number(f,k+"lead") == a, lead = turn ? first : second, follow = turn ? second : first;
			local kind = this.word(f,k+"kind"), rank = this.stage(n);
			local mark = ::Wuxia.Mastery.lessonMark(first);
			local paired = mark && ::Wuxia.Mastery.lessonMark(second) == -mark;
			local recall = n > this.number(f,k+"used");
			local caption = active ? this.Pacts[pact].Name + "之约" : (kind == "strike" ? "两子相连" : kind == "step" ? "绕后掩退" : "换我来守");
			local plate = active ? pact : (kind == "strike" ? "stone" : "cover");
			local last = this.number(f,k+"last") == a;
			local history = this.account(lead,follow,kind,this.word(f,k+"foe"));
			local recent = this.account(last ? first : second, last ? second : first, this.word(f,k+"how"),this.word(f,k+"recent"));
			local covered = ::Wuxia.Waycoats.mantleKey(first) != "" || ::Wuxia.Waycoats.mantleKey(second) != "";
			rows.push({
				key = k, stamp = k + n + "/" + pact + "/" + this.number(f,k+"used"),
				a = a, b = b, left = first.getName(), right = second.getName(), count = n, grade = rank,
				leftIcon = first.getImagePath(), rightIcon = second.getImagePath(),
				ready = locked == "" && !active, lock = locked, active = active, pact = pact, stage = this.Stages[rank],
				available = recall && !paired, current = paired, covered = covered, title = caption,
				first = this.number(f,k+"first"), day = this.number(f,k+"day"), start = history, latest = recent,
				quote = this.listen(k,rank), held = active ? this.Pacts[pact].Line : "",
				where = this.word(f,k+"town"), when = this.number(f,k+"pledged"),
				ink = "ui/events/wx_friend_" + plate + ".png",
				summary = "接招 " + this.number(f,k+"strike") + " 战　换位 " + this.number(f,k+"cover") + " 战　叫阵 " + this.number(f,k+"challenge") + " 战"
					+ (this.number(f,k+"step") ? "　掩退 " + this.number(f,k+"step") + " 战" : "")
			});
		}
	}
	rows.sort(@(x,y) x.active != y.active ? (x.active ? -1 : 1) :
		(x.day != y.day ? y.day <=> x.day : (x.count != y.count ? y.count <=> x.count : x.key <=> y.key)));
	return rows;
};

pals.focus <- function( _sheet, _stamp, _choice, _town )
{
	local row = null;
	foreach (r in _sheet.friends) if (r.stamp == _stamp) row = r;
	local people = this.all();
	if (row == null || !(row.a in people) || !(row.b in people)) return "两人的近况变了，请重翻这一页。";
	local a = people[row.a], b = people[row.b];
	if (_choice == "recall")
	{
		if (!row.available) return "这段旧事已经说过了。";
		this.recall(a,b,row.key);
		return "已重提此战。回酒席传艺或去二楼重演，二者择一。";
	}
	local off = _choice == "off";
	if (off ? !row.active : (!(_choice in this.Pacts) || row.lock != "")) return "请先与原来的搭档解约。";
	if (row.pact == _choice) return "已经如此约定。";
	foreach (p in [a,b])
	{
		local other = this.tag(p) == row.a ? b : a, flags = p.getFlags();
		flags.set("wx_pal_with",off ? 0 : this.tag(other));
		flags.set("wx_pal_name",off ? "" : other.getName());
		flags.set("wx_pal_pact",off ? "" : _choice);
		flags.set("wx_pal_rank",off ? 0 : row.grade);
		::Wuxia.Appearance.refreshActorSprites(p);
	}
	if (off) return "各自带人，旧情仍在。来日还可再结伴。";
	::World.Flags.set(row.key + "town", _town.getName());
	::World.Flags.set(row.key + "pledged", ::World.getTime().Days);
	return a.getName() + "与" + b.getName() + "定下了" + this.Pacts[_choice].Name + "之约。";
};
