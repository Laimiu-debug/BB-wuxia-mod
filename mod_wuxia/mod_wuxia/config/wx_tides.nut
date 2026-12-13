// Economic needs use existing parcels and camp supplies. Staffed alternatives
// check original background IDs, so ordinary low-wage recruits have a voice.
::Wuxia.Config.WX_Tides <- {
	river = {
		Face = "红巾渡娘", Ask = "洪水断缆", Good = "两岸通渡", Work = "重新绞缆", Party = "夜渡",
		Want = "fort", Fair = "oasis", Cost = "tools", Pay = 4, Help = ["fisherman","daytaler","caravan_hand"],
		Hands = "渔夫、短工、趟子手", Do = "绞缆", Gift = "船钱免了，舱里有个暖座。", Supply = [3,0,0],
		Opening = "“一船人都在岸上。偏有个老太太不走，隔河喊她闺女。”渡娘把手里那截烂麻抖给你看，掌纹里全是血。",
		Trade = "拿厚毡裹住桩头，磨不断新缆。",
		Solve = "用两根长篙挑起旧缆，把藏在水下的半股捻了回来。",
		Back = "老太太刚上船便骂了女儿一句。水声太大，没听清骂什么，只见母女俩抱作一团。渡娘解开缆绳，头一班夜渡留了盏灯给你。",
		Late = "上游的筏子送来了粗麻。渡娘换了根新缆，先送隔岸的母女回家。"
	},
	hamlet = {
		Face = "罗老穗", Ask = "雹穿粮仓", Good = "麦香满垛", Work = "起梁晒麦", Party = "晒秋",
		Want = "city", Fair = "peak", Cost = "tools", Pay = 4, Help = ["farmhand","miller","shepherd","tailor"],
		Hands = "庄稼把式、磨坊工、牧人、裁缝", Do = "晒麦", Gift = "新麦刚出磨，给你们留了一屉。", Supply = [0,3,0],
		Opening = "冰雹在掌心化成水。罗老穗把最后一斗麦种兜在衣襟里，望着破了个大洞的仓顶。“今夜再落雨，明春拿什么下种？”",
		Trade = "把十几床旧被面缝成大篷，抢出麦种。",
		Solve = "叫人把门板卸下来架在高处，底下通风，麦子就捂不坏。",
		Back = "大车过来，罗老穗骑在麦袋顶上发馒头。一个小姑娘咬开自己的，又把白胖胖的另一半塞进你的袖口。",
		Late = "全村借来簸箕，起早贪黑地晒过一遍。少了几袋麦子，来年的种算是保住了。"
	},
	fort = {
		Face = "韩老更", Ask = "雪闭孤关", Good = "烽火引归", Work = "添炭换哨", Party = "接风",
		Want = "peak", Fair = "hamlet", Cost = "medicine", Pay = 3, Help = ["militia","retired_soldier","deserter","lumberjack"],
		Hands = "乡勇、老卒、逃卒、樵夫", Do = "接哨", Gift = "捎几捆干柴，再把火折子带上。", Supply = [0,0,9],
		Opening = "关上只剩一块红炭。换更的几个人冻坏了脚，山口外还有一行赶雪的驮子。韩老更守着风口不肯下城，“他们认得这点火。”",
		Trade = "替冻伤的脚敷药，让换哨的腾手运炭。",
		Solve = "摸黑找出旧更道，把凑来的炭一筐筐接上城头。",
		Back = "雪住了，头一头骡子从垭口探出脑袋。韩老更把红旗抖得山响。驮子里头有炭、有粮，还有他闺女托人捎回的一双棉鞋。",
		Late = "烽火灭了一夜。好在第二天雪停了，驮队循着车辙摸到了关门。"
	},
	peak = {
		Face = "药婆阿青", Ask = "云栈悬断", Good = "药路重开", Work = "架索铺板", Party = "药会",
		Want = "river", Fair = "hamlet", Cost = "tools", Pay = 5, Help = ["lumberjack","mason","hunter","monk"],
		Hands = "樵夫、石匠、猎户、行脚僧", Do = "搭桥", Gift = "拿一小包花，泡脚能走得远。", Supply = [0,4,0],
		Opening = "一阵闷雷过后，脚下只剩两根晃荡的藤索。对岸药庐里有人举起白布，摇了两摇。阿青说，“那是问咱们，今日还能不能来。”",
		Trade = "给山工备足干粮，赶在起雾前运板入山。",
		Solve = "先牵细绳过涧，再引粗索，山工们一块块铺上新板。",
		Back = "阿青背着满篓金菊过桥，故意一脚比一脚踩得响。对岸那块白布又摇了两摇，这回是招呼你们去喝茶。",
		Late = "山工从后岭绕了一整天才把板子运上来。药庐的人给桥桩系上了红绳。"
	},
	oasis = {
		Face = "胡老驼", Ask = "黄沙埋井", Good = "甘泉出沙", Work = "淘去流沙", Party = "饮马",
		Want = "hamlet", Fair = "river", Cost = "money", Pay = 46, Help = ["nomad","miner","caravan_hand","mason"],
		Hands = "大漠客、矿工、趟子手、石匠", Do = "淘井", Gift = "灌满皮囊，余下的路别省着喝。", Supply = [0,3,0],
		Opening = "驼铃响了一阵，没听见汲水的辘轳声。胡老驼把铜壶倒了个底朝天，最后一滴落在井口的沙子上，眨眼就没了。",
		Trade = "给歇在关外的井工送去甜饼，请他们连夜淘井。",
		Solve = "沿着背风处摸到湿沙，顺势清出被堵的暗渠。",
		Back = "一股凉水冲进槽里，骆驼们争着伸过头来。胡老驼舀满了铜壶，先浇在自己脑门上。隔了两条街都听得见他的笑声。",
		Late = "过路商队分来半瓮水。胡老驼连挖几夜，才叫这口老井透了气。"
	},
	city = {
		Face = "程灯姑", Ask = "火过灯坊", Good = "万鲤游街", Work = "扎篾裱灯", Party = "灯市",
		Want = "oasis", Fair = "fort", Cost = "money", Pay = 52, Help = ["apprentice","tailor","minstrel","juggler"],
		Hands = "学徒、裁缝、说书人、杂耍人", Do = "扎灯", Gift = "鱼灯底下有你们常坐的一张桌子。", Supply = [3,0,0],
		Opening = "雨把余火浇透了。程灯姑从灰里拎起一尾焦黑的篾鲤，轻轻拨了拨没烧坏的尾巴。“沿街三十家都等着我起头，怎么开灯呢？”",
		Trade = "携酒登门请回散去的老师傅，合扎头一盏鲤灯。",
		Solve = "从灰里拣出还能弯的篾子，蘸上湿纸，先糊出半面鱼鳞。",
		Back = "头一尾金鲤跃出楼头，整条街都跟着亮起来。程灯姑把那截焦黑的旧鱼尾也系了上去。“走过一回火，才算过了龙门。”",
		Late = "三十家灯坊各出一只小纸灯。程灯姑领着他们走了半条街，把灯市续上了。"
	}
};
