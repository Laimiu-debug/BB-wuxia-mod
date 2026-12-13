// All five other origins have a place on the road. Trade follows a company
// across towns. A person can join only once, even if later dismissed or lost.
::Wuxia.Wayfarers <- { Rows = [], ByKey = {} };
local road = ::Wuxia.Wayfarers;
road.Rows = [
	{
		Key = "escort", Origin = "wx_jianghu_start", Group = "威远散镖队", Sect = "weiyuan",
		Name = "陆三江", Title = "过河镖客", Bg = "caravan_hand", Look = [4, 21, 10],
		Main = "boar_spear", Shield = "wooden_shield", Book = "liuheqiang", Role = "枪盾接阵", Price = 730,
		Say = "上回过黑水渡，绳子崩了，五个人拽着一辆车。你猜我记着谁？是扔下车，回身拉我那一个。",
		Done = "陆三江把那截断绳系上腕子，转头向伙计们打了个响哨。", Want = "贴身打中正与同伴相邻的敌人", Need = 5,
		Trade = [0, -3, 16], Deal = "替趟子手换些伤药", Result = "车把式从篷下拖出一捆裹着油布的箭囊。"
	},
	{
		Key = "sword", Origin = "wx_origin_lone_sword", Group = "天涯剑客", Sect = "qingfeng",
		Name = "沈照溪", Title = "听松客", Bg = "squire", Look = [1, 12, 0],
		Main = "shortsword", Shield = null, Book = "jichujian", Role = "快剑留隙", Price = 850,
		Say = "我在山口等了三日，来的尽是要跟我比剑的。你若肯一个人守住一翼，咱们倒能并肩走一程。",
		Done = "沈照溪喝完最后一口凉茶，在你的行囊旁搁下了剑匣。", Want = "没有同伴贴住目标时，贴身命中", Need = 5,
		Trade = [4, -4, 0], Deal = "换走他多带的器械", Result = "他只留下一块小磨石，说这一块就够走到关外。"
	},
	{
		Key = "guard", Origin = "wx_origin_frontier_veterans", Group = "九边残部", Sect = "yanmen_jun",
		Name = "贺长关", Title = "旧营把总", Bg = "militia", Look = [15, 18, 8],
		Main = "hand_axe", Shield = "wooden_shield", Book = "kaishan_fu", Role = "斧盾破阵", Price = 820,
		Say = "最后一回换防，点卯点到第四个人就没声了。如今我挑人，只看身旁有人挨打时，他往哪儿站。",
		Done = "贺长关把四只粗瓷碗叠好，请你给他在队列里留个位置。", Want = "身边有同伴时，令敌人贴身攻击落空", Need = 4,
		Trade = [6, 0, -18], Deal = "拿弹药换军中器械", Result = "老卒挨个掂了掂分量，把一包修甲零件推过桌来。"
	},
	{
		Key = "monk", Origin = "wx_origin_shaolin_monks", Group = "少室行者", Sect = "shaolin",
		Name = "行舟", Title = "挑水僧", Bg = "monk", Look = [8, 0, 5],
		Main = "wx_fist_wraps", Shield = null, Book = "luohan", Role = "拳掌护友", Price = 590,
		Say = "师父叫我下山挑水。我走到这里才明白，一副担子总有一头轻。看谁肩上重，替他接一接。",
		Done = "行舟挑起两只空桶，笑说往后全队的水都归他了。", Want = "以换位接阵或揽敌护友替同伴解围", Need = 2,
		Trade = [-3, 5, 0], Deal = "替行者补一补药车", Result = "僧人仔细包好几帖跌打药，嘱咐你留给后生。"
	},
	{
		Key = "herb", Origin = "wx_origin_wudu_healer", Group = "南疆采药行", Sect = "wudu",
		Name = "罗青篓", Title = "穿林客", Bg = "poacher", Look = [31, 15, 12],
		Main = "short_bow", Shield = null, Book = "shanlin_liegong", Role = "弓手传声", Price = 710,
		Say = "采药人怕的不是蛇，是雾。隔一道沟，连人都看不真。要是有人能在后头替我照应，我就敢往深处走。",
		Done = "罗青篓卷起刚晒干的草药，给你指了条穿过山雨的小路。", Want = "用远程攻击打中敌人", Need = 4,
		Trade = [0, 6, -16], Deal = "替药行添些弹药", Result = "药篓揭开，满桌都是新割草木的清苦味。"
	},
	{
		Key = "ember", Origin = "wx_origin_blood_remnant", Group = "血煞残徒", Sect = "heifeng",
		Name = "杜余烬", Title = "火里归人", Bg = "raider", Look = [24, 2, 7],
		Main = "dagger", Shield = null, Book = "anxiang_bici", Role = "短匕抽身", Price = 880,
		Say = "那天夜里，门是我师兄撞开的。我回过头，他早不在了。别跟我赌命，给你留的那一线空当，接住就行。",
		Done = "杜余烬揭去腰牌上的焦布，终于肯把整张脸转向灯火。", Want = "接住同伴留下的破绽造成伤害", Need = 2,
		Trade = [-4, 0, 18], Deal = "拿器械换散落的弹药", Result = "桌下递来一只旧皮袋，他朝你点了一下头。"
	}
];
// After a real fight, one keepsake can be entrusted to a pupil or a trade house.
road.Tales <- {
	escort = {
		Title = "黑水渡的绳结",
		Ask = "“渡船上救我的人，是个刚入行的趟子手。后来他去了上游，沿河的客店都认得这道结。”陆三江把断绳摊在掌心。“这头给谁？”",
		Lesson = "那截绳子拴在了徒弟的腕上。第二日过河，岸上有人伸出手，他头一个去拉。",
		Road = "伙计把绳结挂在门楣下。自此南来北往的镖车，到了客店都替你捎一包货。"
	},
	sword = {
		Title = "松下一盏茶",
		Ask = "沈照溪把茶分给鬓角斑白的来客。“当年约定，谁输了，谁替对方跑二十年腿。今儿最后一天。你瞧，让他替我请个徒弟，还是送一趟拜帖？”",
		Lesson = "老者笑得直咳。“我输他那一招，二十年才想明白，你两杯茶就学走了。”",
		Road = "老者收下拜帖，临走把两杯茶倒在一处。“往后这条路，咱俩轮流跑。”"
	},
	guard = {
		Title = "缺口的碗",
		Ask = "“你瞧，碗沿都磕了一道，合起来恰好是旧营的号记。”贺长关往缺口上一按。“留一个给新兵，还是全托给各处的老伙头？”",
		Lesson = "他挑了个缺口最小的递过去。次日清早，他点到第五个人。有人高声答到。",
		Road = "那几只碗跟着粮车去了远处。从此你们进一家店，柜上就有人先端来一碗热汤。"
	},
	monk = {
		Title = "半瓢水",
		Ask = "行舟让脚夫先喝。脚夫接过瓢，只喝了一半。“水站要添人。这副担子，交给自家兄弟试试肩，还是借给山道上的歇脚铺？”",
		Lesson = "新徒弟挑了半里才发觉，两只桶底都漏水。行舟笑道，“我头回挑，空桶到了山门才晓得。”",
		Road = "竹瓢拴在茶棚的梁下。挑水的行脚僧从此把你们当了自家人，药包也肯带。"
	},
	herb = {
		Title = "雾里一点红",
		Ask = "罗青篓把红花搁在掌柜娘子手里。“山里起雾，抬头瞧见这花，就知道有人走过。你说今年的种子，是带个人上山去种，还是分给沿途各家客栈？”",
		Lesson = "他和徒弟出城时天还黑着。回来时，两人已经能凭一声口哨隔着山雾认出彼此。",
		Road = "次年会有一片红花开到山外。采药人先把几捆干叶子放进了沿途的柜台。"
	},
	ember = {
		Title = "火里那扇门",
		Ask = "杜余烬翻过焦黑的腰牌，背面还留着半枚手印。“我师兄替我留过一扇门。这块牌子，是传给一个靠得住的人，还是拿去重开沿途的暗铺？”",
		Lesson = "天亮了，徒弟从后门溜回来，手里提着两份早饭。杜余烬把凉掉的那一份也吃了。",
		Road = "掌柜收走腰牌，合上前门。后巷有盏红灯亮了起来，门闩轻轻响了一声。"
	}
};

foreach (guest in road.Rows)
{
	guest.Origin = "scenario." + guest.Origin;
	guest.Book = "wx_manual_" + guest.Book;
	guest.Bg += "_background";
	road.ByKey[guest.Key] <- guest;
}

road.flag <- function( _guest, _part )
{
	return "wx_inn_" + _guest.Key + "_" + _part;
};

road.count <- function( _guest, _part )
{
	local key = this.flag(_guest, _part);
	return ::World.Flags.has(key) ? ::World.Flags.getAsInt(key) : 0;
};

// A letter of introduction lets a single traveller meet us on request.
// It never moves their caravan, grants stock, reduces their price or revives them.
road.sponsor <- function( _guest )
{
	local id = this.flag(_guest, "sponsor");
	return ::World.Flags.has(id) ? ::World.Flags.get(id) : "";
};

road.origin <- function()
{
	local start = ::World.Assets.getOrigin();
	return start != null ? start.getID() : "";
};

// Progress comes from play itself. No quest, kill requirement or appointed town.
road.deed <- function( _key, _actor )
{
	if (_actor == null || !_actor.isPlayerControlled() || !::Wuxia.TileField.isLiveTactical()
		|| !::Wuxia.Events.isWorldReady() || !::Wuxia.hasWorldField("Flags") || "WX_Trial" in _actor.m) return;
	local guest = this.ByKey[_key], n = this.count(guest, "trust");
	if (n >= guest.Need || guest.Origin == this.origin() || this.count(guest, "joined")) return;
	::World.Flags.set(this.flag(guest, "trust"), n + 1);
	if (n + 1 == guest.Need && "EventLog" in ::Tactical && ::Tactical.EventLog != null)
		::Tactical.EventLog.log("【江湖闻名】" + guest.Group + "的" + guest.Name + "愿与你同行。可在酒肆打听他的行期。");
};

road.strike <- function( _user, _foe, _ranged )
{
	if (_ranged) { this.deed("herb", _user); return; }
	if (!::Wuxia.isOnMap(_foe) || !::Wuxia.isOnMap(_user) || _user.getTile().getDistanceTo(_foe.getTile()) != 1) return;
	this.deed(::Wuxia.Teamwork.beside(_user, _foe.getTile(), true) ? "escort" : "sword", _user);
};

road.period <- function()
{
	return 1 + ::Math.floor((::Math.max(1, ::World.getTime().Days) - 1) / 4.0).tointeger();
};

road.visitors <- function( _town )
{
	local other = [], here = this.origin();
	foreach (g in this.Rows) if (g.Origin != here) other.push(g);
	local seat = (::Math.abs(_town.getID()) + this.period()) % other.len(), guests = [];
	for (local i = 0; i < other.len(); ++i) guests.push(other[(seat + i) % other.len()]);
	return guests;
};

road.townTip <- function( _town )
{
	local g = this.visitors(_town)[0], joined = this.count(g, "joined") > 0;
	local ready = !joined && this.count(g, "trust") >= g.Need;
	local what = this.count(g, "deal") == this.period() ? "已换货" : this.tradeText(g);
	local label = ready ? g.Name + "愿入队" : g.Group;
	return { id = 386, type = "text", icon = "ui/perks/wx_breath_seal.png",
		text = "【酒肆】[color=#0b4a1e]" + label + "[/color]留到第 " + (this.period() * 4) + " 日。 " + what + "。" };
};

road.tradeBlock <- function( _g )
{
	if (this.count(_g, "deal") == this.period()) return "这批货已经换过";
	local a = ::World.Assets, caps = ::Const.Difficulty.MaxResources[a.getEconomicDifficulty()];
	local now = [a.getArmorParts(), a.getMedicine(), a.getAmmo()];
	local limit = [caps.ArmorParts + a.m.ArmorPartsMaxAdditional, caps.Medicine + a.m.MedicineMaxAdditional, caps.Ammo + a.m.AmmoMaxAdditional];
	local names = ["器械", "伤药", "弹药"];
	foreach (i, change in _g.Trade)
	{
		if (change < 0 && now[i] < -change) return names[i] + "还差 " + (-change - now[i]);
		if (change > 0 && now[i] + change > limit[i]) return names[i] + "还需腾出 " + (now[i] + change - limit[i]) + " 格";
	}
	return "";
};

road.freePlace <- function()
{
	local roster = ::World.getPlayerRoster();
	if (roster.getSize() >= ::World.Assets.getBrothersMax()) return -1;
	local taken = {};
	foreach (man in roster.getAll()) if (man != null) taken[man.getPlaceInFormation()] <- true;
	for (local i = 0; i < 27; ++i) if (!(i in taken)) return i;
	return -1;
};

road.recruitBlock <- function( _g )
{
	if (this.count(_g, "joined")) return "已经结伴过";
	if (this.count(_g, "trust") < _g.Need) return "交情尚浅";
	if (this.freePlace() < 0) return "队伍已满";
	if (::World.Assets.getMoney() < _g.Price) return "银两不足";
	return "";
};

road.tradeText <- function( _g )
{
	local labels = ["器械", "伤药", "弹药"], take = "", give = "";
	foreach (i, n in _g.Trade)
	{
		if (n < 0) give = (-n) + " " + labels[i];
		if (n > 0) take = n + " " + labels[i];
	}
	return give + " 换 " + take;
};

road.hire <- function( _guest )
{
	local blocked = this.recruitBlock(_guest);
	if (blocked != "") return { ok = false, message = blocked };
	local place = this.freePlace(), roster = ::World.getPlayerRoster(), bro = null;
	local saved = ::Wuxia.Backgrounds.SuppressAutoAssign;
	::Wuxia.Backgrounds.SuppressAutoAssign = true;
	try
	{
		bro = roster.create("scripts/entity/tactical/player");
		bro.setStartValuesEx([_guest.Bg]);
		bro.setName(_guest.Name);
		bro.setTitle(_guest.Title);
		bro.setPlaceInFormation(place);
		bro.m.HireTime = ::Time.getVirtualTimeF();
		bro.m.PerkPoints = 0;
		local look = ::Wuxia.Appearance.getOrInitState(bro);
		look.FaceIdx = _guest.Look[0];
		look.HairIdx = _guest.Look[1];
		look.BeardIdx = _guest.Look[2];
		::Wuxia.Backgrounds.fitOriginKit(bro, "weapons/" + _guest.Main,
			_guest.Shield == null ? null : "shields/" + _guest.Shield);
		local op = ::Wuxia.Slots.equipManual(bro, 1, _guest.Book, false);
		if (!op.Ok) throw op.Reason;
		local bg = bro.getBackground();
		if (bg != null && ::Wuxia.hasMember(bg, "WX_RefreshStarterNote"))
			bg.WX_RefreshStarterNote([::Wuxia.Slots.getManualDef(_guest.Book).Name]);
		bro.getFlags().set("wx_inn_from", _guest.Key);
		::Wuxia.Appearance.refreshActorSprites(bro);
		::Wuxia.Armory.syncActorHandheldAndArmor(bro);
		bro.getSkills().update();
	}
	catch (err)
	{
		::Wuxia.Backgrounds.SuppressAutoAssign = saved;
		if (bro != null) roster.remove(bro);
		::logWarning("wx_wayfarers: " + _guest.Key + " " + err);
		return { ok = false, message = "入队未成，安家银仍在。" };
	}
	::Wuxia.Backgrounds.SuppressAutoAssign = saved;
	::World.Assets.addMoney(-_guest.Price);
	::World.Flags.set(this.flag(_guest, "joined"), 1);
	::Wuxia.UI.playShowcaseSound("wx_cross_cups");
	return { ok = true, message = _guest.Name + "入队，付安家银 " + _guest.Price + " 两。" };
};

road.trade <- function( _g )
{
	local blocked = this.tradeBlock(_g);
	if (blocked != "") return { ok = false, message = blocked };
	local prev = this.count(_g, "trust"), first = !this.count(_g, "deal");
	local next = ::Math.min(_g.Need, prev + ((_g.Need + 1) / 2).tointeger());
	::Wuxia.Events.addSupplies(_g.Trade[0], _g.Trade[1], _g.Trade[2]);
	::World.Flags.set(this.flag(_g, "deal"), this.period());
	::World.Flags.set(this.flag(_g, "trust"), next);
	local extra = "";
	if (first)
	{
		local old = ::Wuxia.SectRelations.getRelation(_g.Sect);
		local now = ::Wuxia.SectRelations.addRelation(_g.Sect, 2);
		if (now > old) extra = ::Wuxia.Config.Sects[_g.Sect].Name + "交情 +" + (now - old) + "。";
	}
	if (prev < _g.Need && next == _g.Need) extra += _g.Name + "愿意入队。";
	::Wuxia.UI.playShowcaseSound("wx_way_barter");
	return { ok = true, message = _g.Result + extra };
};

road.companion <- function( _g )
{
	foreach (bro in ::Wuxia.Events.getAliveBros())
	{
		local flags = bro.getFlags();
		if (flags.has("wx_inn_from") && flags.get("wx_inn_from") == _g.Key) return bro;
	}
	return null;
};

road.firstJourney <- function( _bro, _lines )
{
	local f = _bro.getFlags();
	if (!f.has("wx_inn_from") || f.has("wx_inn_fought") || "WX_Trial" in _bro.m) return;
	f.set("wx_inn_fought", 1);
	_lines.push("有一桩旧事想讲给大家听。到酒肆「四海来客」找我。");
};

road.journal <- function( _bro )
{
	local f = _bro.getFlags(), text = "";
	if (f.has("wx_inn_from") && f.get("wx_inn_from") in this.ByKey && ::Wuxia.hasWorldField("Flags"))
	{
		local g = this.ByKey[f.get("wx_inn_from")], choice = this.count(g, "choice");
		local sponsor = this.sponsor(g);
		text = (sponsor == "" ? "" : "承" + sponsor + "引见，随队同行。") + "「" + this.Tales[g.Key].Title + "」";
		if (choice == 1) text += "把《" + ::Wuxia.Slots.getManualDef(g.Book).Name + "》传给了" + ::World.Flags.get(this.flag(g, "pupil")) + "。";
		else if (choice == 2) text += "接通" + g.Group + "的商路，各地酒肆都能换货。";
		else text += f.has("wx_inn_fought") ? "去任一酒肆，在「四海来客」点我的画像，听我讲讲。" : "随队交手一回，再到酒肆听我的旧事。";
	}
	foreach (key in ["wx_received_flame", "wx_passed_flame"])
		if (f.has(key)) text += (text == "" ? "" : "　") + f.get(key);
	foreach (g in this.Rows)
	{
		local key = "wx_pupil_of_" + g.Key;
		if (f.has(key)) text += (text == "" ? "" : "　") + "从" + f.get(key) + "处学得《" + ::Wuxia.Slots.getManualDef(g.Book).Name + "》。";
	}
	return text;
};

road.students <- function( _g, _teacher )
{
	local ready = [], later = [], book = ::Wuxia.Slots.getManualDef(_g.Book);
	foreach (bro in ::Wuxia.Events.getAliveBros())
	{
		if (bro.getID() == _teacher.getID() || bro.isGuest()) continue;
		local row = ::Wuxia.Apprentice.place(bro, book);
		if (row == null) continue;
		if (row.equip || row.fragment) ready.push(row);
		else later.push(row);
	}
	foreach (item in later) ready.push(item);
	return ready;
};

road.promise <- function( _g, _action, _id )
{
	local mentor = this.companion(_g);
	if (mentor == null || !mentor.getFlags().has("wx_inn_fought") || this.count(_g, "choice"))
		return { ok = false, message = "这桩旧事现在不能再定。" };
	local note = "";
	if (_action == "route")
	{
		::World.Flags.set(this.flag(_g, "choice"), 2);
		note = "商路已通。往后可在各地酒肆与" + _g.Group + "换货，仍是四日一批。";
	}
	else
	{
		local pick = null, pupil = null;
		foreach (row in this.students(_g, mentor)) if (row.id == _id) pick = row;
		if (pick != null) foreach (bro in ::Wuxia.Events.getAliveBros()) if (bro.getID() == _id) pupil = bro;
		if (pupil == null) return { ok = false, message = "请重新选一位没学全这门功夫的同伴。" };
		local res = ::Wuxia.Apprentice.receive(pupil, _g.Book, pick);
		if (!res.ok) return res;
		::World.Flags.set(this.flag(_g, "pupil"), pupil.getName());
		::World.Flags.set(this.flag(_g, "choice"), 1);
		pupil.getFlags().set("wx_pupil_of_" + _g.Key, mentor.getName());
		note = res.message;
	}
	::Wuxia.UI.playShowcaseSound("wx_cross_cups");
	return { ok = true, message = note };
};

road.sheet <- function( _town )
{
	local rows = [], when = this.period(), queue = this.visitors(_town);
	foreach (i, g in queue)
	{
		local joined = this.count(g, "joined") > 0;
		local companion = joined ? this.companion(g) : null;
		local tale = this.Tales[g.Key], choice = this.count(g, "choice");
		local pending = choice == 0 && companion != null && companion.getFlags().has("wx_inn_fought");
		local story = choice > 0 || pending, words = g.Say;
		if (joined) words = companion == null ? "曾经同行的人已经离队，旧日相识依然认得你。" : g.Done;
		if (pending) words = tale.Ask;
		else if (choice == 1) words = tale.Lesson;
		else if (choice == 2) words = tale.Road;
		rows.push({
			key = g.Key, name = companion == null ? g.Name : companion.getName(), group = g.Group, title = g.Title, role = g.Role,
			picture = "ui/events/wx_guest_" + g.Key + ".png", book = ::Wuxia.Slots.getManualDef(g.Book).Name,
			scene = story ? "ui/events/wx_oath_" + g.Key + ".png" : "", story = tale.Title, pending = pending,
			choice = choice, together = companion != null, students = pending ? this.students(g, companion) : [],
			student = choice == 1 ? ::World.Flags.get(this.flag(g, "pupil")) : "",
			say = words, want = g.Want, need = g.Need, trust = this.count(g, "trust"),
			joined = joined, sponsor = joined ? "" : this.sponsor(g), price = g.Price, trade = this.tradeText(g), deal = g.Deal,
			friend = !this.count(g, "deal") ? ::Wuxia.Config.Sects[g.Sect].Name : "",
			tradeBlock = this.tradeBlock(g), hireBlock = this.recruitBlock(g),
			arrival = (when + i - 1) * 4 + 1, until = (when + i) * 4
		});
	}
	return { ok = true, town = _town.getName(), day = ::World.getTime().Days,
		friends = ::Wuxia.OldFriends.book(_town), pacts = ::Wuxia.OldFriends.Pacts,
		apprentices = ::Wuxia.Apprentice.offers(), next = when * 4 + 1, token = _town.getID() + "_" + when + "_" + queue[0].Key, seats = rows };
};

road.meet <- function( _town, _action )
{
	local data = this.sheet(_town);
	if (_action == null) return data;
	if (typeof _action != "array" || _action.len() != 4 || _action[0] != data.token)
	{
		data.message <- "客人换了桌，先听听他们怎么说。";
		return data;
	}
	if (_action[1] == "pact")
	{
		local key = "";
		foreach (r in data.friends) if (r.stamp == _action[2]) key = r.key;
		local words = ::Wuxia.OldFriends.focus(data,_action[2],_action[3],_town);
		data = this.sheet(_town);
		data.pair <- key;
		data.message <- words;
		local act = _action[3];
		::Wuxia.UI.playShowcaseSound(act == "wing" || act == "jade" ? "wx_pact_" + act
			: (act == "recall" ? "leaf_turn" : "wx_cross_cups"));
		return data;
	}
	if (_action[1] == "pass")
	{
		local res = ::Wuxia.Apprentice.teach(data.apprentices, _action[2], _town);
		if (res.ok)
		{
			data = this.sheet(_town);
			data.ceremony <- res;
		}
		data.message <- res.message;
		data.error <- !res.ok;
		return data;
	}
	local g = null, result = null;
	foreach (seat in data.seats) if (seat.key == _action[2]) g = this.ByKey[seat.key];
	if (g == null) return data;
	local here = data.seats[0].key == g.Key;
	if (_action[1] == "trade" && (here || this.count(g, "choice") == 2)) result = this.trade(g);
	else if (_action[1] == "hire" && (here || this.sponsor(g) != "")) result = this.hire(g);
	else if (_action[1] == "teach" || _action[1] == "route") result = this.promise(g, _action[1], _action[3]);
	if (result != null)
	{
		data = this.sheet(_town);
		data.focus <- g.Key;
		data.message <- result.message;
		data.error <- !result.ok;
	}
	return data;
};
