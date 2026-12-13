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
		boss_shebishi = { Title = "斩蛇逐尸", Start = "serpent", Follow = "fire", Move = "actives.wx_boss_shebishi_corpse_claw" },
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
		serpent = "斩断一条耳蛇",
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
		if ("BattleSound" in ::Wuxia) ::Wuxia.BattleSound.at(_actor.getTile(), _sound, 0.70, true);
	}
	catch (err)
	{
		if ("VFX" in ::Wuxia && "logOnce" in ::Wuxia.VFX) ::Wuxia.VFX.logOnce("wx_duel_" + _sound, err);
	}
};

// The native skill callback sees final HP damage immediately before the
// actor applies it. Guard only that lethal subtraction. The actor hook restores
// mortality before any other effect, including on exceptions and nested hits.
::Wuxia.BossDuels.foxSealed <- function( _boss )
{
	return (("WX_Duel" in _boss.m) && ("KnotOpen" in _boss.m.WX_Duel) && _boss.m.WX_Duel.KnotOpen)
		|| _boss.getSkills().hasSkill("effects.wx_status_regen_seal");
};

::Wuxia.BossDuels.breakLight <- function( _boss, _trait, _key )
{
	if (!("WX_Duel" in _boss.m) || _boss.m.WX_Duel.ID != "boss_jiuwei") return "";
	switch (_key)
	{
	case "foxlamp_1":
		_trait.m.SwapUsedThisTurn = true;
		return "月灯熄，九尾下次行动前，近击不再换影。";
	case "foxlamp_2":
		local fog = ::Wuxia.TileField.getFieldsByKind("mirage_mist", _boss.getID());
		foreach (mark in fog) ::Wuxia.TileField.removeField(mark.TileRef);
		return "檐灯熄，九尾布下的 " + fog.len() + " 处迷障已散。";
	case "foxlamp_3":
		if (_trait.m.NirvanaUsed) return "结灯熄，九尾已耗去替命。";
		_boss.m.WX_Duel.KnotOpen <- true;
		return "结灯熄，九尾下次行动前无法替命。";
	}
	return "";
};

::Wuxia.BossDuels.guardFox <- function( _actor, _trait, _hpLoss )
{
	if (_actor == null || !("WX_FoxHit" in _actor.m) || _actor.m.WX_FoxHit == null
		|| _hpLoss < _actor.getHitpoints() || _hpLoss <= 0 || _trait.m.NirvanaUsed
		|| !_actor.isAbleToDie() || this.foxSealed(_actor)) return;
	if (!::Wuxia.ShanHaiMultiBody.sacrificeAnchor(_actor)) return;
	_trait.m.NirvanaUsed = true;
	_actor.m.WX_FoxHit.Life = true;
	_actor.setIsAbleToDie(false);
};

::Wuxia.BossDuels.closeFoxHit <- function( _actor, _frame, _success )
{
	if (_frame.Prior == null) delete _actor.m.WX_FoxHit;
	else _actor.m.WX_FoxHit = _frame.Prior;
	if (_frame.Life)
	{
		_actor.setIsAbleToDie(true);
		if (_success && _actor.isAlive())
			_actor.setHitpoints(::Math.min(_actor.getHitpointsMax(), ::Math.max(95, ::Math.floor(_actor.getHitpointsMax() * 0.40))));
		return;
	}
	if (_success && _frame.Swap != null && !_frame.Swap.m.SwapUsedThisTurn
		&& _actor.isAlive() && ::Wuxia.isOnMap(_actor))
		_frame.Swap.m.SwapUsedThisTurn = ::Wuxia.ShanHaiMultiBody.swapWithAnchor(_actor, true);
};

// Telegraph a fixed fan before the water reaches it. The origin and bearing
// stay put even if Gonggong moves. A wave never erases an existing field.
::Wuxia.BossDuels.tideFront <- function( _origin, _dir, _radius )
{
	local front = [];
	if (_origin == null || _dir < 0 || _dir >= 6 || _radius < 2 || _radius > 4) return front;
	for (local lane = -2; lane <= 2; ++lane)
	{
		local t = _origin;
		for (local j = 0; j < _radius; ++j)
		{
			local step = j < _radius - ::Math.abs(lane) ? _dir : (_dir + (lane < 0 ? 5 : 1)) % 6;
			if (!t.hasNextTile(step)) { t = null; break; }
			t = t.getNextTile(step);
			if (t == null || t.Level > _origin.Level) { t = null; break; }
		}
		if (t != null && front.find(t) == null) front.push(t);
	}
	return front;
};

::Wuxia.BossDuels.endTide <- function( _boss )
{
	if (_boss == null || !("WX_Duel" in _boss.m) || _boss.m.WX_Duel.ID != "boss_gonggong") return;
	local d = _boss.m.WX_Duel;
	if ("Tide" in d && d.Tide != null)
	{
		local fields = ::Wuxia.TileField;
		foreach (f in fields.getFieldsByKind("wx_tide_mark", _boss.getID())) fields.removeField(f.TileRef);
	}
	d.Tide <- null;
};

::Wuxia.BossDuels.advanceTide <- function( _boss )
{
	if (!("WX_Duel" in _boss.m) || !::Wuxia.ShanHaiMultiBody.isLiveMap(_boss)) return;
	local d = _boss.m.WX_Duel, fields = ::Wuxia.TileField;
	if (d.ID != "boss_gonggong" || ("Tide" in d && d.Tide == null)) return;
	if (d.Won || ::Wuxia.ShanHaiMultiBody.isSegmentArmorBroken(_boss, "blackwater_body")) return this.endTide(_boss);
	if (!("Tide" in d))
	{
		local from = _boss.getTile(), to = null, best = 999;
		foreach (group in ::Tactical.Entities.getAllInstances()) foreach (a in group)
		{
			if (a == null || !a.isAlive() || _boss.isAlliedWith(a) || !::Wuxia.isOnMap(a)) continue;
			local dist = from.getDistanceTo(a.getTile());
			if (dist > 0 && dist < best) { to = a.getTile(); best = dist; }
		}
		if (to == null) return;
		d.Tide <- { Origin = from, Dir = from.getDirectionTo(to), Next = 0 };
	}
	local t = d.Tide;
	local count = 0;
	foreach (mark in fields.getFieldsByKind("wx_tide_mark", _boss.getID()))
	{
		local tile = mark.TileRef;
		fields.removeField(tile);
		if (tile.Level > t.Origin.Level) continue;
		fields.setField(tile, "abyss_frost", 2, _boss);
		++count;
	}
	if (count > 0) this.cue(_boss, "wx_river", "wx_vfx_07");
	while (t.Next < 3)
	{
		++t.Next;
		local n = 0;
		foreach (tile in this.tideFront(t.Origin, t.Dir, 1 + t.Next))
		{
			if (fields.hasField(tile)) continue;
			if (fields.setField(tile, "wx_tide_mark", 2, _boss).outcome == "placed") ++n;
		}
		if (n > 0)
		{
			this.note("【黑水东倾】第" + t.Next + "道浪，" + n + "处水纹将在共工下次行动时结冰。登高避浪，破躯止水。");
			return;
		}
	}
	this.endTide(_boss);
	this.note("【黑水退去】三道浪头已过，余冰仍在。");
};

::Wuxia.BossDuels.onTurnStart <- function( _boss )
{
	local d = _boss.m.WX_Duel;
	if ("KnotOpen" in d) d.KnotOpen = false;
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
	if (cue == _event || (cue == "sever" && _event == "cautery")
		|| (cue == "serpent" && (_event == "sever" || _event == "cautery")))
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
		|| (_info.DamageRegular <= 0 && _info.DamageArmor <= 0) || !_who.isAlive() || !_boss.isAlive()
		|| !::Wuxia.isOnMap(_boss) || !::Wuxia.isOnMap(_who) || _boss.isAlliedWith(_who)
		|| _who.getID() == d.Lead || (d.Lead != -1 && d.Side != _who.getFaction())) return null;
	local r = this.Rules[d.ID];
	local cue = d.Lead == -1 ? r.Start : r.Follow;
	if (cue == "anchor" || cue == "sever" || cue == "serpent" || cue == "cautery") return null;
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
	// Generated actives inherit the timer from wx_shanhai_bespoke_active_base.
	// Direct table membership misses it on the game's delegated m tables.
	if (move == null || !::Wuxia.hasMember(move.m, "Cooldown")) return;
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
	case "boss_bashe":
		m.LawStacks = 0;
		extra = "巴蛇吐尽腹中藏骨。";
		break;
	case "boss_xingxing":
		m.NamedPreyID = -1;
		m.WX_PreyName <- "";
		extra = "叫名声断，被点名的同伴可以脱身。";
		break;
	case "boss_xingtian":
	case "boss_paoxiaowang":
		m.BellyExposed = true;
		m.WX_KeepExposed <- true;
		extra = d.ID == "boss_xingtian" ? "脐口再露一轮，可用点穴追击。" : "腋下邪瞳再露一轮。";
		break;
	case "boss_zhuyin":
		m.IsInhalingWind = false;
		m.WindCharged <- false;
		m.WindBreakProgress <- 0;
		extra = "朔风未成便已消散。";
		break;
	case "boss_gonggong":
		this.endTide(_boss);
		extra = "两处高地牵制了共工，余浪尽退，已结冰的地面仍要绕行。";
		break;
	case "boss_changyou":
		m.DeafenedTurns = ::Math.max(m.DeafenedTurns, 2);
		extra = "四耳失聪，下一轮仍听不清弓弦。";
		break;
	case "boss_feiyi":
		::Wuxia.TileField.dispelFieldsInRadius(_who.getTile(), 2, ["drought_scorch"]);
		extra = "接招者身边两格旱火熄灭。";
		break;
	case "boss_bifang":
		::Wuxia.TileField.dispelFieldsInRadius(_boss.getTile(), 2, ["drought_scorch"]);
		extra = "毕方身边两格焦土冷却。";
		break;
	case "boss_huodou":
		::Wuxia.TileField.dispelFieldsInRadius(_boss.getTile(), 1, ["drought_scorch"]);
		extra = "脚下及邻格余烬熄灭，无火可食。";
		break;
	case "boss_jiuying":
		::Wuxia.TileField.dispelFieldsInRadius(_boss.getTile(), 2, ["abyss_frost","drought_scorch"]);
		extra = "两格内冰火尽消。";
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
		::Wuxia.TileField.dispelFieldsInRadius(_who.getTile(), 1, ["drought_scorch"]);
		extra = "日炎积蓄归零，接招者脚下和邻格的焦土冷却。";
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
	this.cue(_boss, "wx_answer", "wx_vfx_07");
	this.note("【" + r.Title + "】" + d.Name + "与" + _who.getName() + "合力压住《" + move.getName() + "》，下次行动无法施展。" + extra);
};

::Wuxia.BossDuels.lampTooltip <- function( _lamp, _master, _ret )
{
	if (!::Wuxia.isOnMap(_master) || !("WX_Duel" in _master.m) || _master.m.WX_Duel.ID != "boss_jiuwei") return;
	local tr = _master.getSkills().getSkillByID(::Wuxia.ShanHai.BespokeBossSpecs.boss_jiuwei.TraitID);
	local live = ::Wuxia.ShanHaiMultiBody.getAliveTotems(_master);
	if (tr == null || live.len() == 0) return;
	local glyphs = {
		foxlamp_1 = ["月灯", "moon", "本轮阻断近击换影"],
		foxlamp_2 = ["檐灯", "ridge", "清除九尾布下的迷障"],
		foxlamp_3 = ["结灯", "knot", "九尾下次行动前无法替命"]
	};
	local key = "m" in _lamp && "WX_PartKey" in _lamp.m ? _lamp.m.WX_PartKey : "";
	local glyph = key in glyphs ? glyphs[key] : null;
	local icon = glyph == null ? "ui/icons/special.png" : "ui/icons/wx_fox_" + glyph[1]
		+ (::Wuxia.hasMember(_lamp, "getHitpointsPct") && _lamp.getHitpointsPct() <= 0.55 ? "_injured" : "") + ".png";
	local role = (glyph == null ? "" : glyph[0] + " · 击碎后" + glyph[2] + "。") + "解除一层护身，九尾反噬露隙";
	if (live[0].getID() == _lamp.getID()) role += " · 移形落点";
	if (live.top().getID() == _lamp.getID() && !tr.m.NirvanaUsed)
		role += this.foxSealed(_master) ? " · 替命暂封" : " · 优先替命";
	_ret.push({ id = 335, type = "text", icon = icon, text = role });
};

// Do not roll damage during hover. Conditional damage values are only known
// at impact, and movement/initiative may still change before then.
::Wuxia.BossDuels.preview <- function( _boss, _tr, _skill )
{
	local d = _boss.m.WX_Duel;
	if (d.Won || _skill == null || !::Wuxia.hasMember(_skill, "getContainer")
		|| !::Wuxia.hasMember(_skill, "isAttack") || !_skill.isAttack()) return "";
	local cont = _skill.getContainer();
	local who = cont == null ? null : cont.getActor();
	if (!::Wuxia.isOnMap(who) || !::Wuxia.isOnMap(_boss) || _boss.isAlliedWith(who)) return "";
	if (d.Lead == who.getID()) return "需换人 · ";
	if (d.Lead != -1 && d.Side != who.getFaction()) return "";
	local rule = this.Rules[d.ID];
	local cue = d.Lead == -1 ? rule.Start : rule.Follow;
	if (cue == "light") return "看实战伤害 · ";
	if (!this.matches(cue, _boss, who, _skill, null, _tr)) return "";
	return d.Lead == -1 ? "此招可起手 · " : "此招可接 · ";
};

::Wuxia.BossDuels.tooltip <- function( _boss, _tr, _ret, _skill = null )
{
	local d = _boss.m.WX_Duel, m = _tr.m;
	local r = this.Rules[d.ID];
	local move = _boss.getSkills().getSkillByID(r.Move);
	if (move == null) return;
	local prompt = d.Lead == -1 ? this.Cues[r.Start] + " → 换同伴" + this.Cues[r.Follow]
		: d.Name + "已起手，换同伴" + this.Cues[r.Follow];
	local status = d.Won ? d.Name + "已与同伴破招，本战限一次" : prompt + "（首领下次行动前）";
	_ret.push({ id = 331, type = "text", icon = "ui/icons/special.png", text = "【" + r.Title + "】" + this.preview(_boss, _tr, _skill) + status });
	local effect = d.Won ? (move.m.Cooldown > 0 ? "冷却 " + move.m.Cooldown : "冷却结束") : "可压制一次，伤甲也算命中";
	_ret.push({ id = 332, type = "text", icon = "ui/icons/direct_damage.png", text = "《" + move.getName() + "》" + effect });
	local detail = "";
	switch (d.ID)
	{
	case "boss_jiuwei":
	case "boss_dijiang":
		local t = ::Wuxia.ShanHaiMultiBody.getAliveTotems(_boss);
		detail = "阵眼 " + t.len() + " · 实伤减免 " + ::Math.round(t.len() * _tr.getSpec().TotemShieldPerUnit * 100) + "%";
		if (t.len() > 0) detail += m.SwapUsedThisTurn ? " · 被动换位已用" : " · 近击换至" + t[0].getName();
		local swapID = d.ID == "boss_jiuwei" ? "actives.wx_boss_jiuwei_mirage_swap" : "actives.wx_boss_dijiang_warp_shift";
		local swap = _boss.getSkills().getSkillByID(swapID);
		if (swap != null && t.len() > 0)
			detail += swap.m.Cooldown > 0 ? " · 主动移形冷却 " + swap.m.Cooldown : " · 主动移形已就绪";
		if (d.ID == "boss_jiuwei")
		{
			local seal = this.foxSealed(_boss);
			detail += m.NirvanaUsed ? " · 替命已耗" : (t.len() == 0 ? " · 无灯可献" : (seal ? " · 替命暂封" : " · 可献" + t.top().getName() + "替命"));
		}
		break;
	case "boss_xingxing":
		if (m.NamedPreyID != -1 && "WX_PreyName" in m) detail = "点名追猎 · " + m.WX_PreyName;
		break;
	case "boss_bashe": detail = "腹中蓄骨 " + m.LawStacks + "/3 · 双人截击可清空"; break;
	case "boss_gonggong":
		detail = !("Tide" in d) ? "共工行动后留水纹，高地可避浪" :
			(d.Tide == null ? "水势已止，留意残冰" : "第" + d.Tide.Next + "道水纹下次行动结冰，击破蛇躯或高地合击可阻断");
		break;
	case "boss_xingtian": detail = m.BellyExposed ? "脐口外露，趁机点穴" : "干戚狂舞后露脐，挥空也有破绽"; break;
	case "boss_paoxiaowang": detail = m.BellyExposed ? "腋下邪瞳已露" : "诱其虎齿咬中，待双腋露出"; break;
	case "boss_changyou": detail = m.DeafenedTurns > 0 ? "四耳失聪 · 剩余 " + m.DeafenedTurns : "四耳听风 · 先用震耳招式"; break;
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
