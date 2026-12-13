// Small, optional requests attached to ordinary contracts. Never alter
// payment, native choices, factions, contracts or combat difficulty.
::Wuxia.Config.WX_Pledges <- {
	box = {
		Types = ["deliver_item","return_item"], Person = "脚店许伯", Name = "一双草鞋", Plans = ["swift","cargo"], Days = 2,
		Line = "许伯把一双新打的草鞋挂在门边。“差事若办得漂亮，替我捎句话回来。”",
		First = "你推开门时，许伯的那双鞋才编好左脚。老太太从门里笑他手慢，他举起还缠着麻布的手，比了个服气的手势。",
		Other = "许伯问过你们路上的货色，从鞋底夹层抽出一张小纸片。是他年轻时走街串巷，一笔一笔记下来的脚店。",
		Return = "路过脚店，替许伯带上新草鞋。", Supply = [4,0,0]
	},
	cart = {
		Types = ["escort_caravan","escort_envoy","patrol"], Person = "车把头佟姐", Name = "点过人头", Plans = ["crew","cargo"], Days = 4,
		Line = "佟姐在车辕上刻了一排短道。“回来的时候，我认人，也认你们走过的货路。”",
		First = "城门底下，佟姐一边点人，一边用指肚抹掉车上的白道子。抹到最后一道，才听见她快活地吹了声长哨。",
		Other = "佟姐翻看你们带来的货包，给赶车的伙计画了一条新的货路。伙计们争着往第一辆车上插自己的小旗。",
		Return = "车把头从最后那辆车上卸下一捆修车料。", Supply = [5,0,0]
	},
	mill = {
		Types = ["drive_away_bandits","drive_away_nomads","drive_away_barbarians","destroy_goblin_camp","destroy_orc_camp","root_out_undead"],
		Person = "磨坊何二", Name = "磨盘又转", Plans = ["swift","pair"], Days = 3,
		Line = "磨坊何二捏着半截断辐等在门外。“早一日开道，就是早一日吃上热面。”",
		First = "何二还在门前收拾那几根断辐，便见粮车来了。磨坊的水轮一转就是一整夜，第二天街上处处是面香。",
		Other = "你们在磨坊比画两人如何一招接上一招。何二看懂了，喊来弟弟把一人推的磨改成了两人推。面粉扑了一头。",
		Return = "何二包了点散药，让你们擦掉磨出来的水泡。", Supply = [0,3,0]
	},
	trail = {
		Types = ["hunting_webknechts","hunting_unholds","hunting_lindwurms","hunting_schrats","hunting_hexen","hunting_alps",
			"hunting_serpents","hunting_sand_golems","roaming_beasts","roaming_beasts_desert","big_game_hunt"],
		Person = "寻踪人石娘", Name = "解下红布", Plans = ["crew","pair"], Days = 4,
		Line = "石娘在树梢系了红布，告诫山下人别来。“等你们全须全尾回来，教我一手结伴进山的本事。”",
		First = "狗先闻到了你们。等最后一个人转过山坳，石娘才从树上解下红布，随手给狗系了个漂亮的领结。",
		Other = "一个人把敌手引向空处，另一个从侧面接住。石娘听完，勾起两根手指吹了个响哨，狗已从另一边绕过来。",
		Return = "石娘送来一束山里猎户常用的箭。", Supply = [0,0,12]
	},
	rubbing = {
		Types = ["discover_location","obtain_item","find_artifact","investigate_cemetery"],
		Person = "访碑人苏砚", Name = "图上留白", Plans = ["swift","chart"], Days = 4,
		Line = "苏砚把手里的旧图铺开，拇指恰好盖得住一块空白。“路上若还有别的去处，劳你替我留个记号。”",
		First = "图上的朱砂还没干，你们已经回来了。苏砚展纸重描，隔着窗户，一群学徒把山峰的名字念了又念。",
		Other = "你添在空白处的那个小圈，被苏砚描成了山水。宫观、荒垒、旧城，原来一条路能通到这么多地方。",
		Return = "苏砚把余下的跌打药放在图角。", Supply = [0,4,0]
	},
	gate = {
		Types = ["defend_settlement_bandits","defend_settlement_greenskins","marauding_greenskins","break_greenskin_siege",
			"free_greenskin_prisoners","hold_chokepoint","restore_location","intercept_raiding_parties","last_stand"],
		Person = "守门孟叔", Name = "开门第一碗", Plans = ["crew","rescue"], Days = 4,
		Line = "孟叔敲了三下更锣。“明早开门，我请你们吃面。人来齐了，跟我说说怎么护住身边的人。”",
		First = "面摊老板只支了一张桌子。见你们一个没少，赶快又去家里搬来一条长凳。孟叔给每碗面都加了颗蛋。",
		Other = "换个站位，挪开敌人的眼睛，便能让身边人喘口气。孟叔把你们教的法子说给接班的人听，自己的面都凉了。",
		Return = "孟叔卸下门栓时，分给你们几件趁手的家伙。", Supply = [4,0,0]
	}
};
