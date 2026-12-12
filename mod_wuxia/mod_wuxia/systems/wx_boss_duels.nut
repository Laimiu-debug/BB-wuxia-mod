// Cooperative counters. State lives on one tactical actor, never in world flags or saves.
// Match the entry before native damage (e.g. Baize learns this move during the hit).
::Wuxia.BossDuels <- {
	Rules = {
		boss_zhuyan = { Title = "血尽兵息", Start = "dry", Follow = "shield", Move = "actives.wx_boss_zhuyan_blood_boil" },
		boss_feiyi = { Title = "折翼断旱", Start = "heavy", Follow = "frost", Move = "actives.wx_boss_feiyi_drought_wing" },
		boss_qiongqi = { Title = "市井护忠", Start = "lowspirit", Follow = "blunt", Move = "actives.wx_boss_qiongqi_evil_gale" },
		boss_taotie = { Title = "吞声锁喉", Start = "sated", Follow = "point", Move = "actives.wx_boss_taotie_vortex_gorge" },
		boss_jiuwei = { Title = "照影破扇", Start = "anchor", Follow = "ranged", Move = "actives.wx_boss_jiuwei_foxfire_fan" },
		boss_bashe = { Title = "藏骨封喉", Start = "bones", Follow = "reach", Move = "actives.wx_boss_bashe_bone_spit" },
		boss_jumang = { Title = "斫木断春", Start = "anchor", Follow = "axe", Move = "actives.wx_boss_jumang_spring_surge" },
		boss_wuzhiqi = { Title = "伏江锁猿", Start = "fresh", Follow = "point", Move = "actives.wx_boss_wuzhiqi_nine_elephant_slam" },
		boss_xingtian = { Title = "破干夺戚", Start = "axe", Follow = "belly", Move = "actives.wx_boss_xingtian_ganqi_whirl" },
		boss_bifang = { Title = "寒鸦逐火", Start = "frost", Follow = "ranged", Move = "actives.wx_boss_bifang_city_conflagration" },
		boss_gudiaowang = { Title = "定心折角", Start = "brave", Follow = "heavy", Move = "actives.wx_boss_gudiaowang_infant_wail" },
		boss_xingxing = { Title = "冒名换阵", Start = "named", Follow = "other", Move = "actives.wx_boss_xingxing_call_name" },
		boss_zhujian = { Title = "引虎断啸", Start = "moved", Follow = "blade", Move = "actives.wx_boss_zhujian_roar_gale" },
		boss_xuangui = { Title = "开甲止鸣", Start = "blunt", Follow = "point", Move = "actives.wx_boss_xuangui_split_wood_roar" },
		boss_yuanchu = { Title = "离焰折翎", Start = "cool", Follow = "ranged", Move = "actives.wx_boss_yuanchu_ash_rebirth" },
		boss_yingzhao = { Title = "合围缚翼", Start = "crowd", Follow = "reach", Move = "actives.wx_boss_yingzhao_four_seas_charge" },
		boss_luwu = { Title = "四时逆令", Start = "season", Follow = "fresh", Move = "actives.wx_boss_luwu_nine_tail_judgment" },
		boss_qinyuan = { Title = "断翅收针", Start = "ranged", Follow = "point", Move = "actives.wx_boss_qinyuan_venom_swarm" },
		boss_tiangouwang = { Title = "同袍拒星", Start = "paired", Follow = "paired", Move = "actives.wx_boss_tiangouwang_meteor_drop" },
		boss_zheng = { Title = "止磬藏锋", Start = "heavy", Follow = "blunt", Move = "actives.wx_boss_zheng_stone_chime" },
		boss_hundun = { Title = "六窍截音", Start = "holes", Follow = "point", Move = "actives.wx_boss_hundun_vortex_pull" },
		boss_yayu = { Title = "死药成灰", Start = "sealed", Follow = "fire", Move = "actives.wx_boss_yayu_undying_pulse" },
		boss_zhuyin = { Title = "吞风闭目", Start = "wind", Follow = "heavy", Move = "actives.wx_boss_zhuyin_primordial_wind" },
		boss_dijiang = { Title = "止歌踏隙", Start = "anchor", Follow = "close", Move = "actives.wx_boss_dijiang_song_ripple" },
		boss_paoxiaowang = { Title = "腋下惊弦", Start = "belly", Follow = "ranged", Move = "actives.wx_boss_paoxiaowang_tiger_fang" },
		boss_changyou = { Title = "震耳追弦", Start = "deaf", Follow = "ranged", Move = "actives.wx_boss_changyou_four_ear_echo" },
		boss_mengji = { Title = "逐雾现形", Start = "clear", Follow = "close", Move = "actives.wx_boss_mengji_self_call_mist" },
		boss_kui = { Title = "孤峰分雷", Start = "alone", Follow = "alone", Move = "actives.wx_boss_kui_storm_drum" },
		boss_fei = { Title = "辟瘴行阳", Start = "fire", Follow = "fresh", Move = "actives.wx_boss_fei_wither_plague" },
		boss_yinglong = { Title = "绝水困龙", Start = "thaw", Follow = "heavy", Move = "actives.wx_boss_yinglong_draw_river" },
		boss_taowu = { Title = "折傲回锋", Start = "wounded", Follow = "shield", Move = "actives.wx_boss_taowu_unruly_frenzy" },
		boss_hujiao = { Title = "登岸避瘴", Start = "healthy", Follow = "reach", Move = "actives.wx_boss_hujiao_venom_fang" },
		boss_zhuhuai = { Title = "不见血腥", Start = "clean", Follow = "clean", Move = "actives.wx_boss_zhuhuai_man_eater" },
		boss_shebishi = { Title = "斩蛇逐尸", Start = "sever", Follow = "fire", Move = "actives.wx_boss_shebishi_corpse_claw" },
		boss_jingwei = { Title = "衔石归潮", Start = "anchor", Follow = "fire", Move = "actives.wx_boss_jingwei_drowned_wail" },
		boss_jiuying = { Title = "水火易位", Start = "frost", Follow = "fire", Move = "actives.wx_boss_jiuying_nine_neck_bite" },
		boss_feilian = { Title = "逆风掩进", Start = "close", Follow = "paired", Move = "actives.wx_boss_feilian_cyclone_blade" },
		boss_baize = { Title = "无字新招", Start = "unseen", Follow = "unseen", Move = "actives.wx_boss_baize_expose_flaw" },
		boss_shanhui = { Title = "贴山封石", Start = "close", Follow = "crowd", Move = "actives.wx_boss_shanhui_boulder_hurl" },
		boss_bo = { Title = "止鼓裂齿", Start = "blunt", Follow = "blunt", Move = "actives.wx_boss_bo_saw_fang" },
		boss_huodou = { Title = "冷灶埋炭", Start = "frost", Follow = "reach", Move = "actives.wx_boss_huodou_flame_spit" },
		boss_xiangliuwang = { Title = "截首焚根", Start = "cautery", Follow = "ranged", Move = "actives.wx_boss_xiangliu_nine_devour" },
		boss_kuafu = { Title = "借桃还渴", Start = "anchor", Follow = "fresh", Move = "actives.wx_boss_kuafu_thirst_drain" },
		boss_chiyou = { Title = "拨云夺旗", Start = "anchor", Follow = "brave", Move = "actives.wx_boss_chiyou_wind_rain_fog" },
		boss_zaochi = { Title = "羿射凿齿", Start = "axe", Follow = "ranged", Move = "actives.wx_boss_zaochi_chisel_fang" },
		boss_erfu = { Title = "断链镇魂", Start = "heavy", Follow = "fire", Move = "actives.wx_boss_erfu_serpent_drag" },
		boss_nvchou = { Title = "逐日掀袂", Start = "anchor", Follow = "rear", Move = "actives.wx_boss_nvchou_ten_suns_ray" },
		boss_fangfeng = { Title = "双锤撼岳", Start = "heavy", Follow = "heavy", Move = "actives.wx_boss_fangfeng_cart_bone_slam" },
		boss_kaiming = { Title = "分首叩门", Start = "sever", Follow = "point", Move = "actives.wx_boss_kaiming_abyss_roar" },
		boss_jinwu = { Title = "落日熄炉", Start = "anchor", Follow = "frost", Move = "actives.wx_boss_jinwu_bath_of_fire" },
		boss_zouyu = { Title = "长兵留客", Start = "reach", Follow = "paired", Move = "actives.wx_boss_zouyu_thousand_li_leap" },
		boss_gonggong = { Title = "登高破浪", Start = "high", Follow = "high", Move = "actives.wx_boss_gonggong_pillar_shatter" },
		boss_wuluo = { Title = "玉息无垢", Start = "fresh", Follow = "fresh", Move = "actives.wx_boss_wuluo_secret_capital_shift" },
		boss_siwang = { Title = "抵角抄背", Start = "front", Follow = "rear", Move = "actives.wx_boss_siwang_iron_hide_quake" },
		boss_jiufeng = { Title = "断颈定魂", Start = "cautery", Follow = "brave", Move = "actives.wx_boss_jiufeng_crimson_swoop" },
		boss_mingshe = { Title = "暗哑金鳞", Start = "blunt", Follow = "blade", Move = "actives.wx_boss_mingshe_chime_wave" },
		boss_huashe = { Title = "落羽沉溪", Start = "ranged", Follow = "heavy", Move = "actives.wx_boss_huashe_rebuke_roar" },
		boss_fuzhu = { Title = "细雨无洪", Start = "light", Follow = "light", Move = "actives.wx_boss_fuzhu_frost_mirror" },
		boss_chenghuang = { Title = "两丈截寿", Start = "reach", Follow = "ranged", Move = "actives.wx_boss_chenghuang_longevity_pulse" },
		boss_dangkang = { Title = "犁铧折阵", Start = "axe", Follow = "blunt", Move = "actives.wx_boss_dangkang_boar_slam" },
		boss_boshi = { Title = "破目合围", Start = "point", Follow = "crowd", Move = "actives.wx_boss_boshi_nine_tail_whip" },
		boss_jiao = { Title = "拦穰散瑞", Start = "harvest", Follow = "dispel", Move = "actives.wx_boss_jiao_harvest_bark" },
		boss_bingyi = { Title = "双柱消寒", Start = "anchor", Follow = "warm", Move = "actives.wx_boss_bingyi_glacier_shatter" },
		boss_qiangliang = { Title = "近剪蛇缰", Start = "blade", Follow = "close", Move = "actives.wx_boss_qiangliang_long_elbow_cleave" }
	},
	Cues = {
		dry = "引离血池后命中",
		shield = "持盾近击",
		heavy = "锤斧或碎甲重击",
		frost = "阴功或寒招",
		lowspirit = "定力不足50者命中",
		blunt = "锤杖或震甲劲",
		sated = "饱食满两层后命中",
		point = "点穴或枪匕穿刺",
		anchor = "击碎一处阵眼",
		ranged = "远程命中",
		bones = "蓄骨时命中",
		reach = "隔两格近战命中",
		axe = "斧击",
		fresh = "疲劳低于40者命中",
		belly = "露出要害时命中",
		brave = "定力至少65者命中",
		named = "被点名者命中",
		other = "未被点名者命中",
		moved = "移过位的回合命中",
		blade = "刀剑或长柄斩击",
		cool = "引离焦土后命中",
		crowd = "至少两人贴身时命中",
		season = "夏以阴寒或冬以纯阳命中",
		paired = "身旁有同袍时命中",
		holes = "已凿五窍或六窍时命中",
		sealed = "封生期间命中",
		fire = "阳功或火招",
		wind = "吸风蓄势时命中",
		close = "贴身近击",
		deaf = "震聋后命中",
		clear = "驱散本体脚下迷障后命中",
		alone = "身旁无同袍时命中",
		thaw = "本体离开冻土后命中",
		wounded = "本体半血以下时命中",
		healthy = "自身未中毒时命中",
		clean = "自身未流血时命中",
		sever = "斩落一首",
		unseen = "以白泽未记住的招式命中",
		cautery = "用阳功或烈火断首",
		rear = "侧后贴身命中",
		high = "站在更高地势命中",
		front = "正面贴身命中",
		light = "常规伤低于35的一击",
		harvest = "有瑞气时命中",
		dispel = "破气招命中",
		warm = "站在冻土外命中"
	}
};

::Wuxia.BossDuels.begin <- function( _boss, _id )
{
	if (!(_id in this.Rules)) return;
	_boss.m.WX_Duel <- { ID = _id, Lead = -1, Side = -1, Name = "", Won = false };
};

::Wuxia.BossDuels.note <- function( _message )
{
	if (::Wuxia.TileField.isLiveTactical() && "EventLog" in ::Tactical && ::Tactical.EventLog != null)
		::Tactical.EventLog.log("[color=#166b2f]" + _message + "[/color]");
};

::Wuxia.BossDuels.cue <- function( _actor, _sound, _brush )
{
	if (!::Wuxia.TileField.isLiveTactical() || !::Wuxia.isOnMap(_actor)) return;
	if (!_actor.getTile().IsVisibleForPlayer) return;
	try
	{
		if ("VFX" in ::Wuxia) ::Wuxia.VFX.playTriggerVfx(_actor, _brush, null, 0, 0, 0.82);
		if ("Sound" in getroottable() && "VFX" in ::Wuxia && ::Wuxia.VFX.Config.EnableWuxiaSfx)
			::Sound.play("sounds/wx_combat/" + _sound + ".wav", 0.55);
	}
	catch (err)
	{
		if ("VFX" in ::Wuxia && "logOnce" in ::Wuxia.VFX) ::Wuxia.VFX.logOnce("wx_duel_" + _sound, err);
	}
};

::Wuxia.BossDuels.onTurnStart <- function( _boss )
{
	local d = _boss.m.WX_Duel;
	if (d.Won || d.Lead == -1) return;
	d.Lead = -1;
	d.Side = -1;
	d.Name = "";
	this.note("【" + this.Rules[d.ID].Title + "】" + _boss.getName() + "已重整架势，可重新起手。");
};

::Wuxia.BossDuels.arm <- function( _boss, _who )
{
	local d = _boss.m.WX_Duel;
	if (d.Won || d.Lead != -1) return;
	local r = this.Rules[d.ID];
	d.Lead = _who.getID();
	d.Side = _who.getFaction();
	d.Name = _who.getName();
	this.note("【" + r.Title + "】" + d.Name + "起手，趁" + _boss.getName() + "行动前，换同伴" + this.Cues[r.Follow] + "。");
};

// Only an actual kill by a hostile actor can open a part-based window. Never count
// clearing the board, sacrificing a lantern or a regenerated part's stale callback.
::Wuxia.BossDuels.part <- function( _boss, _who, _event )
{
	if (!("WX_Duel" in _boss.m) || _who == null || !::Wuxia.hasMember(_who, "getID") || _boss.isAlliedWith(_who)) return;
	local cue = this.Rules[_boss.m.WX_Duel.ID].Start;
	if (cue == _event || (cue == "sever" && _event == "cautery"))
		this.arm(_boss, _who);
};

::Wuxia.BossDuels.hasPartner <- function( _who )
{
	local tile = _who.getTile();
	for (local n = 0; n < 6; ++n)
	{
		if (!tile.hasNextTile(n)) continue;
		local next = tile.getNextTile(n);
		if (!::Wuxia.isTileOccupiedByActor(next)) continue;
		local other = next.getEntity();
		if (other != null && other.isAlive() && _who.isAlliedWith(other)) return true;
	}
	return false;
};

::Wuxia.BossDuels.matches <- function( _cue, _boss, _who, _sk, _info, _trait )
{
	local laws = ::Wuxia.ShanHaiBossLaws;
	local fields = ::Wuxia.TileField;
	local here = _boss.getTile(), there = _who.getTile();
	local near = ! _sk.isRanged() && here.getDistanceTo(there) == 1;
	local m = _trait.m;
	switch (_cue)
	{
	case "dry": return !fields.hasField(here, "blood_pool");
	case "shield":
		local off = _who.getItems().getItemAtSlot(::Const.ItemSlot.Offhand);
		return near && off != null && off.isItemType(::Const.Items.ItemType.Shield);
	case "heavy": return laws.isShellCrackerStrike(_who, _sk) || laws.isAxeWoodCutter(_who, _sk);
	case "frost": return laws.isYinOrFrostStrike(_who, _sk);
	case "lowspirit": return _who.getCurrentProperties().Bravery < 50;
	case "blunt": return laws.isShellCrackerStrike(_who, _sk);
	case "sated": return m.LawStacks >= 2;
	case "point": return laws.isOrificeChiselStrike(_who, _sk);
	case "ranged": return _sk.isRanged();
	case "bones": return m.LawStacks > 0;
	case "reach": return !_sk.isRanged() && here.getDistanceTo(there) == 2;
	case "axe": return laws.isAxeWoodCutter(_who, _sk);
	case "fresh": return _who.getFatigue() < 40;
	case "belly": return m.BellyExposed;
	case "brave": return _who.getCurrentProperties().Bravery >= 65;
	case "named": return m.NamedPreyID == _who.getID();
	case "other": return m.NamedPreyID != _who.getID();
	case "moved": return m.MovedLastTurn;
	case "blade": return laws.isBladeSeverStrike(_who, _sk);
	case "cool": return !fields.hasField(here, "drought_scorch");
	case "crowd": return laws.countAdjacentEnemies(_boss) >= 2;
	case "season": return (m.SeasonIdx == 1 && laws.isYinOrFrostStrike(_who, _sk))
		|| (m.SeasonIdx == 3 && ::Wuxia.ShanHaiMultiBody.isFireOrYangAttack(_who, _sk));
	case "paired": return this.hasPartner(_who);
	case "holes": return m.OrificeStacks == 5 || m.OrificeStacks == 6;
	case "sealed": return _boss.getSkills().hasSkill("effects.wx_status_regen_seal");
	case "fire": return ::Wuxia.ShanHaiMultiBody.isFireOrYangAttack(_who, _sk);
	case "wind": return m.IsInhalingWind;
	case "close": return near;
	case "deaf": return m.DeafenedTurns > 0;
	case "clear": return !fields.hasField(here, "mirage_mist");
	case "alone": return !this.hasPartner(_who);
	case "thaw": return !fields.hasField(here, "abyss_frost");
	case "wounded": return _boss.getHitpointsPct() <= 0.5;
	case "healthy": return !_who.getSkills().hasSkill("effects.wx_status_poison_dart") && !_who.getSkills().hasSkill("effects.spider_poison");
	case "clean": return !_who.getSkills().hasSkill("effects.bleeding");
	case "unseen": return m.LastEnemySkills.find(_sk.getID()) == null;
	case "rear": return near && !laws.isFrontalArc(_boss, _who);
	case "high": return there.Level > here.Level;
	case "front": return near && laws.isFrontalArc(_boss, _who);
	case "light": return _info.DamageRegular < 35;
	case "harvest": return m.LawStacks > 0;
	case "dispel": return laws.isQiDispelStrike(_sk);
	case "warm": return !fields.hasField(there, "abyss_frost");
	}
	return false;
};

::Wuxia.BossDuels.prepare <- function( _boss, _who, _sk, _info )
{
	local d = _boss.m.WX_Duel;
	if (d.Won || _who == null || _info == null || _sk == null || !::Wuxia.hasMember(_sk, "isAttack") || !_sk.isAttack()
		|| !::Wuxia.isOnMap(_boss) || !::Wuxia.isOnMap(_who) || _boss.isAlliedWith(_who)
		|| _who.getID() == d.Lead || (d.Lead != -1 && d.Side != _who.getFaction())) return null;
	local r = this.Rules[d.ID];
	local cue = d.Lead == -1 ? r.Start : r.Follow;
	if (cue == "anchor" || cue == "sever" || cue == "cautery") return null;
	local tr = _boss.getSkills().getSkillByID(::Wuxia.ShanHai.BespokeBossSpecs[d.ID].TraitID);
	if (tr == null || !this.matches(cue, _boss, _who, _sk, _info, tr)) return null;
	return { Lead = d.Lead, HP = _boss.getHitpoints(), Body = _boss.getArmor(::Const.BodyPart.Body), Head = _boss.getArmor(::Const.BodyPart.Head), Trait = tr };
};

::Wuxia.BossDuels.resolve <- function( _boss, _who, _shot )
{
	if (_shot == null || !_boss.isAlive() || !("WX_Duel" in _boss.m)) return;
	local d = _boss.m.WX_Duel;
	if (d.Won || d.Lead != _shot.Lead) return;
	if (_boss.getHitpoints() >= _shot.HP && _boss.getArmor(::Const.BodyPart.Body) >= _shot.Body
		&& _boss.getArmor(::Const.BodyPart.Head) >= _shot.Head) return;
	if (d.Lead == -1) return this.arm(_boss, _who);

	local r = this.Rules[d.ID];
	local move = _boss.getSkills().getSkillByID(r.Move);
	if (move == null || !("Cooldown" in move.m)) return;
	// Skills tick down at the beginning of the boss turn. Never shorten an existing CD.
	move.m.Cooldown = ::Math.max(2, move.m.Cooldown + 1);
	d.Won = true;
	local m = _shot.Trait.m;
	local extra = "";
	switch (d.ID)
	{
	case "boss_jiuwei":
		m.SwapUsedThisTurn = true;
		::Wuxia.TileField.dispelFieldsInRadius(_boss.getTile(), 2, ["mirage_mist"]);
		extra = "两格内迷障消散，本次被动换影已断。";
		break;
	case "boss_zhuyan":
		m.LawStacks = 0;
		extra = "猿王血煞散尽。";
		break;
	case "boss_baize":
		m.LastEnemySkills.clear();
		m.WX_MemoryNames.clear();
		extra = "白泽忘却刚才两招。";
		break;
	case "boss_taotie":
		m.LawStacks = 3;
		extra = "饕餮已近饱腹，再吞一次便反噬。";
		break;
	case "boss_kuafu":
		::Wuxia.CombatRules.restoreQi(_who, 12);
		extra = "桃露为接招者回复至多12内息。";
		break;
	case "boss_jinwu":
		m.LawStacks = 0;
		extra = "日炎积蓄归零。";
		break;
	case "boss_chiyou":
		::Wuxia.TileField.dispelFieldsInRadius(_boss.getTile(), 3, ["mirage_mist"]);
		extra = "三格内迷障消散。";
		break;
	case "boss_bingyi":
		::Wuxia.TileField.dispelFieldsInRadius(_boss.getTile(), 3, ["abyss_frost"]);
		extra = "三格内冻土消融。";
		break;
	}
	this.note("【" + r.Title + "】" + d.Name + "与" + _who.getName() + "合力压住《" + move.getName() + "》，下次行动无法施展。" + extra);
};

::Wuxia.BossDuels.tooltip <- function( _boss, _tr, _ret )
{
	local d = _boss.m.WX_Duel, m = _tr.m;
	local r = this.Rules[d.ID];
	local move = _boss.getSkills().getSkillByID(r.Move);
	if (move == null) return;
	local prompt = d.Lead == -1 ? this.Cues[r.Start] + " → 换同伴" + this.Cues[r.Follow]
		: d.Name + "已起手，换同伴" + this.Cues[r.Follow];
	local status = d.Won ? d.Name + "已与同伴破招，本战限一次" : prompt + "（首领下次行动前）";
	_ret.push({ id = 331, type = "text", icon = "ui/icons/special.png", text = "【" + r.Title + "】" + status });
	local effect = d.Won ? (move.m.Cooldown > 0 ? "冷却 " + move.m.Cooldown : "冷却结束") : "合击后压住一轮";
	_ret.push({ id = 332, type = "text", icon = "ui/icons/direct_damage.png", text = "《" + move.getName() + "》" + effect });
	local detail = "";
	switch (d.ID)
	{
	case "boss_jiuwei":
	case "boss_dijiang":
		local t = ::Wuxia.ShanHaiMultiBody.getAliveTotems(_boss);
		detail = "阵眼 " + t.len() + " · 实伤减免 " + ::Math.round(t.len() * _tr.getSpec().TotemShieldPerUnit * 100) + "%";
		if (t.len() > 0) detail += m.SwapUsedThisTurn ? " · 被动换位已用" : " · 近击换至" + t[0].getName();
		if (d.ID == "boss_jiuwei")
		{
			local seal = _boss.getSkills().getSkillByID("effects.wx_status_regen_seal");
			detail += m.NirvanaUsed ? " · 替命已耗" : (t.len() == 0 ? " · 无灯可献" : (seal != null ? " · 替命暂封" : " · 可献" + t.top().getName() + "替命"));
		}
		break;
	case "boss_baize":
		detail = "白泽记得";
		if (m.WX_MemoryNames.len() == 0) detail = "白泽尚未记招";
		foreach (name in m.WX_MemoryNames) detail += "《" + name + "》";
		break;
	case "boss_luwu":
		local season = ["春 · 回春", "夏 · 畏寒", "秋 · 守阵", "冬 · 畏阳"];
		detail = "当前" + season[m.SeasonIdx] + "，下次" + season[m.RoundCount % 4];
		break;
	case "boss_zhuyan": detail = "血煞 " + m.LawStacks + "/5 · 引离血池断回血"; break;
	case "boss_hundun": detail = "已开 " + m.OrificeStacks + "/7 窍"; break;
	case "boss_taotie": detail = "饱食 " + m.LawStacks + "/4 · 四层反噬"; break;
	case "boss_jiao": detail = "瑞气 " + m.LawStacks + "/3 · 三层回春"; break;
	}
	if (detail != "") _ret.push({ id = 333, type = "text", icon = "ui/icons/warning.png", text = detail });
};
