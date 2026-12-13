// A short cycle of local commissions. A letter travels in company flags,
// outside the contract slot and inventory. Only a round trip reveals the ending.
::Wuxia.Courier <- {};
local post = ::Wuxia.Courier;

post.Letters <- [
	{
		Aside = "她连哪只脚肿都记得。", ReturnAside = "咱们也该捎个平安了。",
		Farewell = "临走，许婆婆指着门外，叫你们过几日再来。茶铺的幌子挂歪了，她说，留给老头子回来扶正。",
		Key = "ferry", Feeling = "给许婆婆报了一声平安", Title = "渡口的灯", From = "老艄公", To = "茶铺许婆婆", Gift = "tools",
		Ask = "老艄公把信上的红绳又紧了紧。「我那条船翻了，县里送了抚恤钱去。劳你亲口告诉我家老太婆，翻的是船。」",
		Sign = "若她不信，就说他左脚上那只破草鞋，还在河里漂着。",
		Meet = "许婆婆一口咬定你是个骗子。你提起草鞋，她忙掀开灶旁的竹篓。篓里一双新鞋，偏偏左边那只宽了半寸。「他的脚又肿了罢？」",
		Answer = "「信就不写了。替我把鞋捎去，叫他自个儿走回来。」",
		End = "老艄公蹬上新鞋，在岸上走了个来回。那夜渡口的灯灭得早。天还没亮，他就往家走了。"
	},
	{
		Aside = "原来这一桌有他的碗。", ReturnAside = "你听。这回一响都没少。",
		Farewell = "你跨出门槛，蒋师娘才把那包东西收好。她叫最小的徒弟添副碗筷，摆在自己身边。",
		Key = "bell", Feeling = "替老趟子手问到了回家的路", Title = "镖铃少一响", From = "退下来的趟子手", To = "修铃的蒋师娘", Gift = "medicine",
		Ask = "老趟子手在你耳边晃了晃一只哑铃。「十几年前一趟镖，只回来我一个。这回师娘过寿，我想问一句，还许不许我进门？」",
		Sign = "信封上画了一只铃，铃铛底下少了一笔。",
		Meet = "蒋师娘扫了一眼就认出了那笔烂字。「我给他留了十七年饭，他倒好，临到饭口才想起来问。」她从供桌下捧出一小包东西。",
		Answer = "「这一颗是铃舌。当年出门前，我亲手替他摘的。告诉他，娘晓得他没丢下弟兄。」",
		End = "铃舌装回去，老趟子手没敢摇。直到你们出了半条街，身后才有一声清响。又一声。再一声。"
	},
	{
		Aside = "梁上这些，都是等他的？", ReturnAside = "这场赌，怕是年年要输。",
		Farewell = "你们走出城南，身后多了一只没点眼的燕子。风朝哪儿吹，它都一味往陈伯那边去。",
		Key = "kite", Feeling = "又替两个老对手约好一场比试", Title = "燕子往南飞", From = "扎纸鸢的陈伯", To = "城南弓铺方婶", Gift = "ammo",
		Ask = "陈伯年轻时跟师妹打过一个赌，谁扎的燕子飞得高，谁就能给师父题匾。「匾都朽了。你问问她，今春还敢不敢比？」",
		Sign = "薄薄一封，摸得出里头夹了一小截竹篾。",
		Meet = "方婶把信读了两遍，从梁上摘下一只没点眼的燕子。「他可真沉得住气。」柜台后头，一排小燕子齐齐朝着门外。",
		Answer = "「带上这根线。他眼神差，风一大就找不着自己的燕子。红的，他总看得见。」",
		End = "陈伯扯着红线，请你帮着在燕子尾巴上写两个字。他说笔别提太早，那个『输』字要写得大一点。"
	},
	{
		Aside = "她笑起来，倒像老吴。", ReturnAside = "原来那一味，他也认得。",
		Farewell = "吴掌柜把那张酒方晾在窗下。小女儿伸手去够，她便抱起孩子，教她认头一个字。",
		Key = "plum", Feeling = "把家传的酒方送到了女掌柜手里", Title = "一坛青梅", From = "守窖的老吴", To = "小巷酒坊吴掌柜", Gift = "medicine",
		Ask = "老吴背着家里人递来一张酒方。「给我闺女。祖上说方子只传儿子，可这坛酒，当年就是她娘酿出来的。」",
		Sign = "信纸浸过梅汁，得拿一只干油纸袋包好。",
		Meet = "吴掌柜掀开封泥，请你尝了半盅。你刚说出一个『酸』字，她便笑弯了腰。「爹那张方子，果然还是漏了最后一味。」",
		Answer = "「给他捎一小包桂花。十六年前，娘就告诉我了。」",
		End = "老吴捏起一朵桂花，隔着窖门问老伴，咱们这笔糊涂账算是清了罢。门里没人应声，只有酒在瓮里轻轻响。"
	},
	{
		Aside = "这八个名字，他走了多远？", ReturnAside = "教书的也算同窗，妙。",
		Farewell = "孟先生换了块长些的木板。八张纸钉在义塾门前，当中还空了一格。",
		Key = "pupil", Feeling = "带去了八个人亲笔写的名字", Title = "掌心的字", From = "抄书匠冯老六", To = "义塾孟先生", Gift = "tools",
		Ask = "「我跟她学写字那年，已四十有三。」冯老六举起黑乎乎的手指。「替我送篇功课。交得晚些，先生别生气。」",
		Sign = "信里没有文章，只有八张纸，每张一个人名。",
		Meet = "女先生依次念过八个名字，念到末尾停了停。「这八个都是早年渡灾时失散的同窗。他一个个找回来，教会了他们写自己的名字。」",
		Answer = "「回去叫他也签个名。九个人，少一个都不算交齐。」",
		End = "冯老六端端正正地写下大名，把纸传了一圈，又悄悄添了三个字。你瞧见他写的是『孟先生』。"
	},
	{
		Aside = "这锅面，真有人等了二十年。", ReturnAside = "三文钱捂得比面还热。",
		Farewell = "秦大娘扯开嗓子喊收摊。她多留了一团面，湿布一盖，坐在门口等人。",
		Key = "noodle", Feeling = "捎去了街头重逢的消息", Title = "第三碗面", From = "面摊老秦", To = "西街秦大娘", Gift = "medicine",
		Ask = "老秦请你吃碗面，趁你低头的工夫把信推了过来。「跟我姐说，二十年前在路边讨面的那个小叫花，找着了。」",
		Sign = "信背画着三只碗，最小的那只豁了口。",
		Meet = "秦大娘听完，抄起笊篱奔到街口，见只有你，又折了回来。「他那时候烫坏了舌头。我们一人吹一口，吹凉了半锅面。」",
		Answer = "「叫他来吃面。欠下那三文钱，我算他二十年的利。」",
		End = "你把话说完，棚下一个埋头揉面的汉子抬起头，露出一口白牙。「我就知道是她。」他解下围裙，揣了三枚铜钱。"
	},
	{
		Aside = "这旗怕是补得太结实了。", ReturnAside = "徐叔这回得练脚力了。",
		Farewell = "柳三娘给你们量了量马镫。隔壁小学徒打趣她又有新活，她笑道，这回针线得搁在家里。",
		Key = "loom", Feeling = "帮柳三娘等到了学骑马的机会", Title = "旧旗新针脚", From = "护镖的徐叔", To = "绣庄柳三娘", Gift = "tools",
		Ask = "徐叔在桌上铺开一角旧镖旗，破洞里透着一线天光。「再走最后一趟。想求柳三娘补一补，价钱由她开。」",
		Sign = "别把布角抻平。那道老折痕里，夹着半支竹签。",
		Meet = "柳三娘取来另半支竹签。一合，严丝合缝。「他从前说等镖旗磨穿了，便教我骑马。我年年给他补，年年等他教。」",
		Answer = "「布角原样带回去。告诉他，这趟我骑他的马，叫他走着去。」",
		End = "徐叔说了句『这可亏大了』，伸手便把马鞍摘下来，连夜照着竹签上的旧记号，把两边的镫带各收短了两寸。"
	},
	{
		Aside = "咱们赶路，倒没想过这句。", ReturnAside = "这一回，台下有人接了。",
		Farewell = "你在街口听见琴声又续了两拍。卖糖的老汉听得真切，朝巷子深处应了一声。",
		Key = "song", Feeling = "替说书人问到了归家的下文", Title = "半支归舟曲", From = "说书人周伯", To = "茶楼盲眼琴师", Gift = "ammo",
		Ask = "周伯说了一辈子大侠如何仗剑出山，临到封箱，忽然不知该怎么说这一回了。「你问问老搭档，大侠到家，又该当如何？」",
		Sign = "进门报一声「船来」。她听得懂。",
		Meet = "你才说出船字，琴声便住了。琴师按住最后一根弦。「从前唱到这里，我们总要停一停，等台下有人搭腔。你说，回来的人还缺什么？」",
		Answer = "「你就学学他，敲两下桌子，再喊一声，开门哪。」",
		End = "你照做了。周伯一拍醒木，张了张口。这时后院传来一声『来啦』。他把醒木收回匣里，说这一回书算是齐了。"
	}
];

// A household has two particular friends. The letter names one at signing.
// It cannot silently switch to the other if the first joins on the road.
post.Introductions <- {
	ferry = [
		["monk", "许婆婆捻了撮粗盐包好。「那个挑水的行舟，每趟都替我把茶缸挑满，只肯讨这点盐。给他带去，说一路上我放心把水桶交给你们。」"],
		["escort", "许婆婆从门框上解下一段旧缆绳。「认得这道绳结的叫陆三江。那年他下河捞船，我守了一宿炉火。捎上我的话，他肯见你。」"]
	],
	bell = [
		["escort", "蒋师娘把铜铃一扣，闷住半声响。「陆三江一听就知道是我修的。告诉他，又有一队人肯替老趟子手跑腿了。」"],
		["guard", "蒋师娘翻过一本旧账，在末页补了两笔。「贺长关还欠我一顿酒。拿着，这顿请你们替我吃。」"]
	],
	kite = [
		["herb", "方婶拣了支红尾竹箭。「罗青篓小时候，替我从山上捡回过十七只燕子。这回让他替你们认路。」"],
		["sword", "方婶把一管红线塞过来。「沈照溪嫌我的线粗，割不断。他要是肯跟你们走，告诉他，这回甭拿剑，拿剪子。」"]
	],
	plum = [
		["ember", "吴掌柜在酒瓮上画了个炭圈。「杜余烬逃出来那晚，就缩在这只瓮里。他要问我还记不记得，你说，这坛一直没拿来装酒。」"],
		["herb", "吴掌柜从梁上取下一束干桂花。「罗青篓每年秋天都寄一包来。你们见了他，替我约他喝头一盏。」"]
	],
	pupil = [
		["sword", "孟先生用戒尺压住新纸。「沈照溪学写自己的名字，光一个溪字就磨坏了两支笔。把这张字帖递给他，他认得我的手。」"],
		["monk", "孟先生从书箱里取了半截墨。「行舟在义塾挑了三年水，一到上课就蹲在窗下。告诉他，学费早就抵清了。」"]
	],
	noodle = [
		["monk", "秦大娘把一张油纸叠成小碗。「行舟最爱我这口素汤。拿这碗去找他，他就晓得你们是谁家的客人。」"],
		["ember", "秦大娘拿手背抹了抹眼角。「杜余烬总在打烊时来，要两碗，另一碗搁在巷口。你们要是肯等他吃完，一准能谈拢。」"]
	],
	loom = [
		["guard", "柳三娘剪下一枚旧军衣上的布扣。「贺长关那个死心眼儿还管我叫小裁缝呢。把扣子给他看，他就肯听你把话说完。」"],
		["escort", "柳三娘在名帖上缀了一小截红线。「陆三江的第一面镖旗是我绣的。拿这个去，他知道该给谁留座。」"]
	],
	song = [
		["ember", "琴师在你手背上敲出两个拍子。「以前唱归舟，杜余烬总坐最远的那一桌。往后你们给他在近处留个座吧。」"],
		["sword", "琴师解下一根旧弦。「沈照溪年年问我，江上那一声松风怎么弹。你把这根弦给他，叫他随你们出趟远门，自己去听。」"]
	]
};

post.contact <- function( _letter, _pinned = null )
{
	local inn = ::Wuxia.Wayfarers, origin = inn.origin();
	foreach (pair in this.Introductions[_letter.Key])
	{
		local g = inn.ByKey[pair[0]];
		if ((_pinned != null && g.Key != _pinned) || g.Origin == origin ||
			inn.count(g, "joined") || inn.sponsor(g) != "") continue;
		return { key = g.Key, name = g.Name, role = g.Role, price = g.Price,
			portrait = "ui/events/wx_origin_" + g.Key + ".png", words = pair[1] };
	}
	return null;
};

post.namedContact <- function( _packet )
{
	if (_packet.reply || !::World.Flags.has("wx_post_contact")) return null;
	return this.contact(_packet.story, ::World.Flags.get("wx_post_contact"));
};

// Letters never generate rewards by resetting the date. Each household can
// be visited once. Archive the route as text so it survives a change of lord.
post.number <- function( _key )
{
	local key = "wx_post_" + _key;
	return ::World.Flags.has(key) ? ::World.Flags.getAsInt(key) : 0;
};

post.here <- function( _id )
{
	foreach (s in ::World.EntityManager.getSettlements())
		if (s != null && s.isAlive() && s.getID() == _id) return s;
	return null;
};

post.trip <- function()
{
	if (!::Wuxia.hasWorldField("Flags") || !::World.Flags.has("wx_post_story")) return null;
	local key = ::World.Flags.get("wx_post_story");
	if (key == "") return null;
	foreach (story in this.Letters)
		if (story.Key == key)
			return { story = story, dest = this.number("dest"), home = this.number("home"),
				reply = this.number("reply") == 1, fare = this.number("fare") };
	return null;
};

post.bearing <- function( _from, _to )
{
	local d = _from.getDistanceTo(_to);
	if (d == 0) return "已到城下";
	local compass = ["正北", "东北", "东南", "正南", "西南", "西北", "正东", "正西"];
	local dir = _from.getDirection8To(_to);
	return (dir >= 0 && dir < compass.len() ? compass[dir] + "　" : "") + "直线 " + d + " 格";
};

// Reuse the established map journal without registering a second contract.
post.withLetter <- function( _quests )
{
	local packet = this.trip();
	if (packet == null) return _quests;
	local dest = ::World.Flags.get("wx_post_address");
	_quests.insert(0, { wxLetter = true, canComplete = false, label = packet.story.Title,
		subject = packet.reply ? "回信" : "家书", destination = dest,
		recipient = packet.reply ? packet.story.From : packet.story.To,
		detail = (packet.reply ? packet.story.Answer : packet.story.Sign)
			+ " 到" + dest + "后，在城镇下方交信。悬停干粮可见方位。" });
	return _quests;
};

// Move only the camera. Read both positions when the player clicks, so
// walking on or getting a reply never leaves yesterday's map reference.
post.lookAt <- function( _where )
{
	local packet = this.trip();
	if (packet == null) return { ok = false, note = "手里已没有这封信。" };
	local here = _where == "company";
	local focus = here ? ::World.State.getPlayer() : this.here(packet.dest);
	if (focus == null || !focus.isAlive())
		return { ok = false, note = "收信地已失，可在别处转托驿人。" };
	::World.getCamera().setPos(focus.getPos());
	return { ok = true };
};

post.onRoad <- function( _tile )
{
	local packet = this.trip();
	if (packet == null) return "";
	local town = this.here(packet.dest);
	if (town == null) return "\n收信地已失。可在其他城镇转托驿人。";
	return "\n" + (packet.reply ? "回信" : "家书") + "《" + packet.story.Title + "》送至"
		+ town.getName() + "，" + this.bearing(_tile, town.getTile()) + "。进城后在下方交信。";
};

post.supply <- function( _story, _fare )
{
	local extra = _fare >= 70 ? 1 : 0;
	local tools = _story.Gift == "tools" ? 4 + extra : 0;
	local meds = _story.Gift == "medicine" ? 5 + extra : 0;
	local ammo = _story.Gift == "ammo" ? 14 + extra * 4 : 0;
	local text = ::Wuxia.Events.supplyQuote(tools, meds, ammo);
	return { tools = tools, meds = meds, ammo = ammo, text = text, room = text.find("+") != null };
};

post.archive <- function( _packet )
{
	local book = [];
	foreach (l in this.Letters)
	{
		local mark = this.number("done_" + l.Key);
		if (mark == 0) continue;
		local travelling = mark == 2 && _packet != null && _packet.reply && _packet.story.Key == l.Key;
		local ending = "";
		if (mark == 3) ending = l.End;
		else if (travelling) ending = "回信还在行囊里。" + l.From + "在" + ::World.Flags.get("wx_post_address") + "等你。";
		else if (mark == 2) ending = "驿人接过红绳，替你走完了回程。";
		local after = mark == 1 ? l.Farewell : "", seal = "亲手送达";
		if (mark == 1 && ::World.Flags.has("wx_post_friend_" + l.Key))
		{
			local key = ::World.Flags.get("wx_post_friend_" + l.Key);
			foreach (pair in this.Introductions[l.Key])
				if (pair[0] == key) { after = pair[1]; seal = "引见" + ::Wuxia.Wayfarers.ByKey[key].Name; break; }
		}
		book.push({ key = l.Key, title = l.Title, words = l.Ask, note = l.Meet + after, sender = l.From, recipient = l.To,
			who = ::World.Flags.has("wx_post_who_" + l.Key) ? ::World.Flags.get("wx_post_who_" + l.Key) : "",
			route = ::World.Flags.get("wx_post_path_" + l.Key), order = this.number("order_" + l.Key),
			answer = mark >= 2 ? l.Answer : "", ending = ending,
			seal = mark == 3 ? "回音已至" : (travelling ? "回信在途" : (mark == 2 ? "转托驿人" : seal)) });
	}
	book.sort(@(a,b) b.order <=> a.order);
	return book;
};

// The bearer is a real companion, never a mandatory quest actor. The
// company can still deliver if that companion has left the party.
post.bearer <- function( _id = null )
{
	local mark = this.number("mark");
	foreach (bro in ::Wuxia.Events.getAliveBros())
	{
		if (_id != null)
		{
			if (bro.getID() == _id) return bro;
			continue;
		}
		local f = bro.getFlags();
		if (mark && f.has("wx_post_mark") && f.getAsInt("wx_post_mark") == mark) return bro;
	}
	return null;
};

post.remember <- function( _packet, _town )
{
	local who = this.bearer(), l = _packet.story;
	if (who == null) return "";
	local reason = _packet.reply ? "给" + l.From + "带回了回音" : l.Feeling;
	::Wuxia.Events.addMood(who, _packet.reply ? 0.25 : 0.5, reason);
	::World.Flags.set("wx_post_who_" + l.Key, who.getName());
	return who.getName() + reason + "。";
};

// Town entry needs only the sign. Fetch the roster art, folio and
// current supply prices when the player actually visits the counter.
post.signboard <- function( _town )
{
	local packet = this.trip();
	if (packet != null)
	{
		local arrived = _town.getID() == packet.dest;
		return { ok = true, state = arrived ? "arrive" : "road",
			letter = { title = packet.story.Title, address = ::World.Flags.get("wx_post_address"),
				recipient = packet.reply ? packet.story.From : packet.story.To } };
	}
	return { ok = true, state = "idle" };
};

post.open <- function( _town )
{
	local packet = this.trip(), book = this.archive(packet), day = ::World.getTime().Days;
	local sheet = { ok = true, town = _town.getName(), here = _town.getID(), state = "idle",
		day = day, archive = book, total = this.Letters.len() };
	if (packet == null) return sheet;
	local dest = this.here(packet.dest), home = this.here(packet.home);
	local arrived = _town.getID() == packet.dest, l = packet.story;
	local gift = this.supply(l, packet.fare), who = this.bearer();
	sheet.state = arrived ? "arrive" : "road";
	sheet.letter <- {
		key = l.Key, reply = packet.reply, title = l.Title, dest = packet.dest, contact = this.namedContact(packet),
		who = who == null ? "由同伴代送" : who.getName() + "携信",
		speaker = arrived && who != null ? { name = who.getName(), portrait = who.getImagePath(),
			text = packet.reply ? l.ReturnAside : l.Aside } : null,
		address = dest != null ? dest.getName() : ::World.Flags.get("wx_post_address"),
		direction = dest != null ? this.bearing(_town.getTile(), dest.getTile()) : "收信地已失，可转托驿人",
		sender = packet.reply ? l.To : l.From, recipient = packet.reply ? l.From : l.To,
		fare = packet.fare, supply = gift.text, room = gift.room, returnFare = packet.fare * 2 + 12,
		canReply = false,
		home = home != null ? home.getName() : "", days = ::Math.max(0, day - this.number("start")),
		words = arrived ? (packet.reply ? l.End : l.Meet) : (packet.reply ? l.Answer : l.Ask),
		note = packet.reply ? l.Answer : l.Sign
	};
	return sheet;
};

post.handOver <- function( _town, _packet, _action, _friend = null )
{
	local f = ::World.Flags, l = _packet.story, day = ::World.getTime().Days;
	if (_action == "pass" && _town.getID() != _packet.dest)
	{
		f.set("wx_post_story", "");
		if (_packet.reply) f.set("wx_post_rest", day + 3);
		return { title = "转托驿人", words = "驿人把信收进了贴身的油布袋。「我替你走完这一程。」", gain = "未收脚钱，随身已无书信。" };
	}
	if (_town.getID() != _packet.dest) return null;

	local home = this.here(_packet.home);
	if (_action == "reply") return null;
	local gift = this.supply(l, _packet.fare);
	if (_action == "goods" && (!gift.room || _packet.reply)) return null;
	local meeting = _action == "refer" ? this.namedContact(_packet) : null;
	if (_action == "refer" && (meeting == null || meeting.key != _friend)) return null;
	if (_action != "goods" && _action != "silver" && meeting == null) return null;
	if (!_packet.reply)
	{
		local serial = this.number("count") + 1;
		f.set("wx_post_count", serial);
		f.set("wx_post_order_" + l.Key, serial);
		f.set("wx_post_path_" + l.Key, (home == null ? l.From : home.getName()) + "  至  " + _town.getName());
	}
	local memory = this.remember(_packet,_town);
	f.set("wx_post_done_" + l.Key, _packet.reply ? 3 : 1);
	f.set("wx_post_story", "");
	f.set("wx_post_rest", day + 3);
	if (meeting != null)
	{
		local inn = ::Wuxia.Wayfarers, g = inn.ByKey[meeting.key];
		f.set(inn.flag(g, "trust"), g.Need);
		f.set(inn.flag(g, "sponsor"), l.To);
		f.set("wx_post_friend_" + l.Key, meeting.key);
		return { title = "得了一封荐帖", words = memory + meeting.words,
			gain = "各地酒肆「四海来客」都可邀" + g.Name + "入队，安家银 " + g.Price + " 两。荐帖不计时日。" };
	}
	local gain = "脚钱 +" + _packet.fare + " 两";
	if (_action == "goods")
	{
		::Wuxia.Events.addSupplies(gift.tools, gift.meds, gift.ammo);
		gain = "收下谢礼" + gift.text;
	}
	else ::Wuxia.Events.addMoney(_packet.fare);
	return { title = _packet.reply ? "有了回音" : "亲手送到",
		words = memory + (_packet.reply ? "你收起行囊，摸到当初捆信的那根红绳，顺手把它系在了镖旗上。" : l.Farewell),
		gain = gain + "。这段往事已收入信笺簿。" };
};

post.act <- function( _town, _args )
{
	if (_args == null || _args.len() < 4 || _town.getID() != _args[1]) return null;
	local action = _args[0], key = _args[2], dest = _args[3], packet = this.trip();
	if (packet == null || packet.story.Key != key || packet.dest != dest) return null;
	return this.handOver(_town, packet, action, _args.len() > 4 ? _args[4] : null);
};
