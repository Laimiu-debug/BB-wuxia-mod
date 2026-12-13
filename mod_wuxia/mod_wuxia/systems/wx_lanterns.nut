// Each fair can put a lamp on the shelf. Only one travelling pupil at a
// time, independently of the lantern chosen as the party's ornament.
// Serialized identity is the same roster serial used by OldFriends.
// The progress below lives on the participant for a single battle.
::Wuxia.Lanterns <- {
	Rows = {
		river = { Name = "渡船灯", Title = "同舟", Rule = "和同伴完成一次接招。留破绽或接手都算。", Verse = "一人把篙探到底，另一人恰好收缆。", Last = "那天过河的母女捎来一截新缆，线头上打着两个结。" },
		hamlet = { Name = "麦穗灯", Title = "并肩", Rule = "紧挨一名友军时打伤敌人。", Verse = "一茎麦弯到地上，一束麦能扛住风。", Last = "罗老穗又托人送来两只热馒头，掰开来，香气能飘出半里。" },
		fort = { Name = "关城灯", Title = "守关", Rule = "从同一格打伤敌人两次。换回合也算。", Verse = "守夜人说，风雪过后，认的是这一个火点。", Last = "韩老更把你的名字刻在更楼上。每过一更，就有一人看见。" },
		peak = { Name = "莲台灯", Title = "踏云", Rule = "离开回合起点至少两格，再打伤敌人。", Verse = "脚步放轻，两块悬板之间，自有落脚处。", Last = "药婆说，新桥上有两块木板，一脚踩响，下一脚却听不见了。" },
		oasis = { Name = "驼铃灯", Title = "移影", Rule = "在两处不同的格子各打伤敌人一次。", Verse = "驼铃还响在原处，脚印已经过了沙梁。", Last = "胡老驼跟着足迹走了半晌，摇头一笑，把最响的铜铃给了你。" },
		city = { Name = "金鲤灯", Title = "穿花", Rule = "打伤两个不同的敌人。一次波及多人也算。", Verse = "灯队拐弯，鱼尾一甩，过了两道街口。", Last = "灯姑把那一转画到了灯罩上。风一吹，满街都是游鱼。" }
	},
	Base = 20
};
local light = ::Wuxia.Lanterns;

light.receive <- function( _town, _key )
{
	local t = ::Wuxia.Tides;
	if (t.val("oil_" + _key)) return "";
	t.set("oil_" + _key,1);
	t.set("fair_" + _key,_town.getName());
	return "收下" + this.Rows[_key].Name + "。挑一人一门功夫，随队练上一回。";
};

light.brush <- function()
{
	if (!::Wuxia.hasWorldField("Flags")) return "";
	local k = ::Wuxia.Tides.val("hanger","");
	return k in this.Rows ? "wx_wm_lamp_" + k : "";
};

// A student can change books or leave the company. The oil is spent only
// when actual, eligible practice occurs, so it can always go to someone else.
light.readers <- function()
{
	local list = [], t = ::Wuxia.Tides, pals = ::Wuxia.OldFriends;
	local student = t.val("student");
	foreach (bro in ::Wuxia.Events.getAliveBros())
	{
		if (!pals.eligible(bro)) continue;
		local c = bro.getSkills().getSkillByID("special.wx_martial_container");
		if (c == null) continue;
		local books = [], same = student != 0 && pals.tag(bro) == student;
		local hand = bro.getItems().getItemAtSlot(::Const.ItemSlot.Mainhand);
		foreach (idx,s in c.m.Slots)
		{
			local usable = ::Wuxia.Mastery.checkInfusionSlot(bro,c,idx);
			if (!usable.Ok) continue;
			local d = usable.Def;
			if (d.Category == "waigong" && !::Wuxia.CombatRules.matchesWeapon(hand,d.WeaponTypes)) continue;
			books.push({ id = d.ID, name = d.Name, rank = s.Tier, xp = s.Exp, next = ::Wuxia.Mastery.getNextTierExpNeeded(s),
				silk = ::Wuxia.Regalia.style(d), picked = same && d.ID == t.val("lesson","") });
		}
		if (!books.len()) continue;
		local portrait = ::Wuxia.Regalia.figure(bro);
		list.push({ id = bro.getID(), name = bro.getName(), current = same, books = books, layers = portrait.layers, sash = portrait.sash });
	}
	return list;
};

light.shelf <- function()
{
	local rows = [], t = ::Wuxia.Tides;
	foreach (k in t.Keys)
	{
		local d = this.Rows[k], town = t.val("fair_" + k,"");
		if (town == "") continue;
		local taken = t.val("oil_" + k) == 1, active = t.val("studying","") == k;
		local old = t.val("lit_" + k,"");
		local row = { id = k, key = k, tag = "l_" + k, title = d.Name, school = d.Title, rule = d.Rule, verse = d.Verse,
			line = old == "" ? "" : d.Last, past = old, name = town, pending = taken, current = active,
			shown = t.val("hanger","") == k, start = t.val("turn_" + k), gain = this.Base };
		if (active) rows.insert(0,row);
		else rows.push(row);
	}
	return rows;
};

light.change <- function( _args )
{
	local t = ::Wuxia.Tides, k = _args[1], op = _args[0];
	if (!(k in this.Rows) || t.val("fair_" + k,"") == "" || t.val("turn_" + k) != _args[2]) return "";
	local title = this.Rows[k].Name;
	if (op == "hang")
	{
		local show = t.val("hanger","") != k;
		t.set("hanger",show ? k : "");
		::Wuxia.WorldVisuals.syncPlayerLeadAppearance();
		return show ? "出城时，队伍会带着" + title + "。" : "取下" + title + "，留在灯架上。";
	}
	if (!t.val("oil_" + k) || _args.len() < 5 || op != "teach") return "";
	foreach (person in this.readers())
	{
		if (person.id != _args[3]) continue;
		foreach (book in person.books)
		{
			if (book.id != _args[4]) continue;
			foreach (bro in ::Wuxia.Events.getAliveBros())
			{
				if (bro.getID() != person.id) continue;
				t.set("student",::Wuxia.OldFriends.tag(bro,true));
				t.set("lesson",book.id);
				t.set("studying",k);
				t.set("hanger",k);
				::Wuxia.WorldVisuals.syncPlayerLeadAppearance();
				return person.name + "领了" + title + "，修习《" + book.name + "》。";
			}
		}
	}
	return "";
};

light.begin <- function( _who )
{
	if (_who == null || !_who.isPlayerControlled()) return;
	_who.m.WX_Lamp <- null;
	if (!::Wuxia.hasWorldField("Flags") || !::Wuxia.OldFriends.eligible(_who)) return;
	local t = ::Wuxia.Tides, k = t.val("studying","");
	if (!(k in this.Rows) || !t.val("oil_" + k) || ::Wuxia.OldFriends.tag(_who) != t.val("student")) return;
	local book = t.val("lesson","");
	_who.m.WX_Lamp = { Key = k, Book = book, Seen = {}, First = null, Start = null, Ready = false };
};

// Observe normal attack results only. No interception of the hit roll,
// no added effects, target changes, action points or tactical buttons.
light.hit <- function( _who, _target )
{
	local l = _who.m.WX_Lamp;
	if (l == null || l.Ready || l.Key == "river" || _target == null || _who.isAlliedWith(_target) || !::Wuxia.isOnMap(_who)) return;
	local here = _who.getTile(), id = l.Key == "city" ? _target.getID() : here.ID;
	switch (l.Key)
	{
		case "hamlet": l.Ready = ::Wuxia.Teamwork.beside(_who,here,true); break;
		case "peak": l.Ready = l.Start != null && here.getDistanceTo(l.Start) >= 2; break;
		case "fort":
			l.Ready = id in l.Seen;
			l.Seen[id] <- true;
			break;
		case "city":
		case "oasis":
			if (l.First == null) l.First = id;
			else l.Ready = l.First != id;
			break;
	}
	if (l.Ready && "Tactical" in getroottable() && ::Tactical != null && "EventLog" in ::Tactical && ::Tactical.EventLog != null)
		::Tactical.EventLog.log("【" + this.Rows[l.Key].Name + "】" + _who.getName() + "悟到“" + this.Rows[l.Key].Title + "”。");
};

light.passed <- function( _who )
{
	if (!("WX_Lamp" in _who.m) || _who.m.WX_Lamp == null) return false;
	local l = _who.m.WX_Lamp;
	if (l.Key != "river") return l.Ready;
	local log = ::Wuxia.Mastery.openingReport(), id = _who.getID();
	return log != null && ((id in log.Openers) || (id in log.Followers));
};

light.tooltip <- function( _who, _out )
{
	if (!("WX_Lamp" in _who.m) || _who.m.WX_Lamp == null || !::Wuxia.TileField.isLiveTactical()) return;
	local l = _who.m.WX_Lamp, d = this.Rows[l.Key];
	_out.push({ id = 389, type = "text", icon = "ui/wx_tides/wx_tide_light_" + l.Key + ".png",
		text = "[color=#894019]【" + d.Name + " · " + d.Title + "】[/color]" + (this.passed(_who) ? "已悟，战后结算。" : d.Rule) });
};

light.applies <- function( _who, _book )
{
	if (!("WX_Lamp" in _who.m) || _who.m.WX_Lamp == null || _who.m.WX_Lamp.Book != _book || !this.passed(_who)) return false;
	local t = ::Wuxia.Tides, k = _who.m.WX_Lamp.Key;
	return t.val("oil_" + k) == 1 && t.val("studying","") == k && t.val("lesson","") == _book
		&& ::Wuxia.OldFriends.tag(_who) == t.val("student");
};

light.complete <- function( _who, _def )
{
	local k = _who.m.WX_Lamp.Key, d = this.Rows[k], t = ::Wuxia.Tides;
	local line = _who.getName() + " · 《" + _def.Name + "》 · 第 " + ::World.getTime().Days + " 日";
	t.set("lit_" + k,line);
	t.set("turn_" + k,t.val("turn_" + k) + 1);
	t.set("oil_" + k,0);
	t.set("studying","");
	t.set("student",0);
	t.set("lesson","");
	_who.m.WX_LastHandoffs.push("灯下悟招 · " + d.Name + "。你悟到了“" + d.Title + "”，火候归《" + _def.Name + "》。");
	_who.m.WX_Lamp = null;
	return d.Name;
};
