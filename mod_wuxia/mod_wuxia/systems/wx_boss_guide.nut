// Per-battle readout. Never put boss references into the campaign or a save.
// The tactical screen owns the lifetime. No per-frame tactical or UI polling.
::Wuxia.BossGuide <- {
	Names = {
		boss_jiuwei = "青丘九尾", boss_zhuyin = "烛九阴", boss_xiangliuwang = "相柳",
		boss_xingtian = "刑天", boss_baize = "白泽", boss_gonggong = "共工"
	},
	Advice = {
		boss_jiuwei = ["先击破一灯", "换同伴远程命中九尾"],
		boss_zhuyin = ["夜里吞风时命中", "换人以锤斧或碎甲重击"],
		boss_xiangliuwang = ["用阳功或烈火断首", "换同伴远程命中本体"],
		boss_xingtian = ["斧击本体", "换人趁露脐命中"],
		boss_baize = ["用未记住的招式命中", "换人再出一招新招"],
		boss_gonggong = ["站得比共工高再命中", "换同伴从高处命中"]
	}
};

::Wuxia.BossGuide.visible <- function( _actor )
{
	if (_actor == null || !_actor.isAlive() || !::Wuxia.isOnMap(_actor) || !_actor.getTile().IsVisibleForPlayer) return false;
	return !::Wuxia.hasMember(_actor, "isHiddenToPlayer") || !_actor.isHiddenToPlayer();
};

::Wuxia.BossGuide.fox <- function( _data, _boss, _tr )
{
	local live = ::Wuxia.ShanHaiMultiBody.getAliveTotems(_boss);
	local byKey = {}, short = ["月灯", "檐灯", "结灯"], icons = ["moon", "ridge", "knot"];
	local swap = "", life = "", sealed = ::Wuxia.BossDuels.foxSealed(_boss);
	foreach (t in live) byKey[t.m.WX_PartKey] <- t;
	for (local i = 0; i < 3; ++i)
	{
		local key = "foxlamp_" + (i + 1);
		local active = key in byKey;
		local unit = active ? byKey[key] : null;
		local low = active && this.visible(unit) && unit.getHitpointsPct() <= 0.55;
		local role = !active ? "已熄" : ["破灯断影", "破灯散雾", "破灯封命"][i];
		if (active && unit == live[0] && !_tr.m.SwapUsedThisTurn) { swap = short[i]; }
		if (active && unit == live.top() && !_tr.m.NirvanaUsed && !sealed)
		{
			life = short[i];
			if (live.len() == 1) role = "破灯断护";
		}
		_data.lamps.push({ icon = icons[i] + (low ? "_injured" : ""), label = short[i], role = role,
			lit = active, low = low, health = active && this.visible(unit) ? unit.getHitpoints() : -1 });
	}
	_data.state = "减伤 " + ::Math.round(live.len() * _tr.getSpec().TotemShieldPerUnit * 100) + "%";
	if (live.len() == 0)
	{
		if (_data.mode == "start") { _data.prompt = "阵眼已尽，集中攻击本体。"; _data.time = "幻阵已破"; }
		_data.detail = "灯尽，换影与替命都已断。";
		return;
	}
	local fate = _tr.m.NirvanaUsed ? "替命已耗" : (sealed ? "替命暂封" : "致命时献" + life);
	_data.detail = (swap == "" ? "近击暂不换影" : "近击换至" + swap) + "，" + fate + "。";
};

::Wuxia.BossGuide.describe <- function( _boss, _tr )
{
	local d = _boss.m.WX_Duel, m = _tr.m;
	local rules = ::Wuxia.BossDuels, rule = rules.Rules[d.ID];
	local move = _boss.getSkills().getSkillByID(rule.Move);
	local key = d.ID in this.Names ? d.ID : null;
	local action = d.ID in this.Advice ? this.Advice[d.ID] : [rules.Cues[rule.Start], "换同伴" + rules.Cues[rule.Follow]];
	local cd = move != null && ::Wuxia.hasMember(move.m, "Cooldown") ? move.m.Cooldown : 0;
	local out = {
		id = _boss.getID(), key = key == null ? "" : key.slice(5),
		title = key == null ? _boss.getName() : this.Names[key], state = rule.Title, lamps = [],
		detail = move != null ? "合击可延后《" + move.getName() + "》。" : "",
		mode = d.Won ? "won" : (d.Lead == -1 ? "start" : "follow"),
		prompt = action[0] + "，" + action[1] + "。",
		time = "首领行动前完成", move = move != null ? move.getName() : "", cooldown = cd
	};
	if (d.Won)
	{
		out.prompt = "已破《" + out.move + "》" + (cd > 0 ? "，冷却 " + cd + "。" : "，已恢复。");
		out.time = "合击已用";
	}
	else if (d.Lead != -1)
	{
		out.prompt = d.Name + "起手，" + action[1] + "。";
		out.time = "趁现在接招";
	}
	switch (d.ID)
	{
	case "boss_jiuwei":
		this.fox(out, _boss, _tr);
		break;
	case "boss_zhuyin":
		out.state = m.IsDayPhase ? "赤昼" : "寒夜";
		out.detail = m.IsInhalingWind ? "吞风中 · 断势 " + m.WindBreakProgress + "/3，点穴或阳功更快。"
			: (m.WindCharged ? "朔风已蓄满，分散站位。" : (m.IsDayPhase ? "下轮闭目，留内息打断吞风。" : "吞风已断，下轮转昼。"));
		break;
	case "boss_xiangliuwang":
		local mb = ::Wuxia.ShanHaiMultiBody, rec = mb.getRecord(_boss), raw = 0;
		if (rec != null) foreach (part, _ in rec.SeveredParts) if (!(part in rec.CauterizedParts)) ++raw;
		out.state = "游首 " + mb.getAliveAppendageCount(_boss) + "/4";
		local wet = ::Wuxia.TileField.getFieldsByKind("bitter_mire", _boss.getID()).len();
		out.detail = !_tr.isRegenHeadAlive(_boss) ? "生肌血首已断，无法再生。" :
			(raw == 0 ? "先斩生肌血首，或以阳功封住断口。" :
			"毒泽 " + wet + " · " + (wet == 0 ? "枯泽难生首" : "再生还需 " + ::Math.max(1, 3-m.RegrowTicker) + " 次行动"));
		break;
	case "boss_xingtian":
		out.state = m.InternalBroken ? "巨盾已破" : "破盾 " + m.InternalBreakPts + "/" + m.InternalBreakMax;
		out.detail = m.BellyExposed ? "狂舞收势，趁露脐用点穴或寸劲。" : (m.InternalBroken ? "防备贴身狂舞，别合围。" : "正面减伤 35%，绕后或用斧破盾。");
		break;
	case "boss_baize":
		out.state = "记招 " + m.LastEnemySkills.len() + "/2";
		out.detail = m.WX_MemoryNames.len() == 0 ? "白卷未书，连用同招会被反制。" : "忌重复";
		foreach (n in m.WX_MemoryNames) out.detail += "《" + n + "》";
		break;
	case "boss_gonggong":
		local rec = ::Wuxia.ShanHaiMultiBody.getRecord(_boss);
		local broken = rec != null && "blackwater_body" in rec.BrokenSegments;
		local quiet = "Tide" in d && d.Tide == null;
		out.state = broken ? "蛇躯已碎" : (quiet ? "余浪消退" : "黑水将至");
		out.detail = quiet ? "浪头已过，避开残冰，占住高地。" : "抢占高地，击破蛇躯可止水。";
		if (!broken && "Tide" in d && !quiet)
		{
			out.state = "浪头 " + d.Tide.Next + "/3";
			local n = ::Wuxia.TileField.getFieldsByKind("wx_tide_mark", _boss.getID()).len();
			out.detail = n == 0 ? "这道水纹已散。" : "" + n + " 处水纹下次结冰，破躯止水。";
		}
		break;
	}
	return out;
};

// Prefer the boss a party member last interacted with, then one with a live
// response window. Never send data for an unseen actor to CoherentUI.
::Wuxia.BossGuide.track <- function( _list )
{
	local state = ::Tactical.State;
	if (state == null) return;
	state.m.WX_BossList <- _list;
	this.update();
};

::Wuxia.BossGuide.update <- function( _focus = null )
{
	if (!::Wuxia.TileField.isLiveTactical() || !("State" in ::Tactical) || ::Tactical.State == null) return;
	local m = ::Tactical.State.m;
	if (!("WX_BossList" in m) || ("IsBattleEnded" in m && m.IsBattleEnded)) return;
	if (m.WX_BossList.len() == 0 && !("WX_GuideHash" in m)) return;
	try
	{
		local screen = m.TacticalScreen;
		if (screen == null || !::Wuxia.hasMember(screen.m, "JSHandle") || screen.m.JSHandle == null) return;
		local boss = null, score = -1;
		foreach (a in m.WX_BossList)
		{
			if (!this.visible(a) || !("WX_Duel" in a.m)) continue;
			local d = a.m.WX_Duel;
			local p = (d.Lead >= 0 && !d.Won ? 2 : 0) + (a == _focus ? 4 : 0);
			if (p > score) { score = p; boss = a; }
		}
		if (boss == null)
		{
			if ("WX_GuideHash" in m)
			{
				delete m.WX_GuideHash;
				screen.m.JSHandle.asyncCall("wxBossGuide", { hidden = true });
			}
			return;
		}
		local tr = ::Wuxia.ShanHai.findBossTrait(boss.getSkills());
		if (tr == null) return;
		local data = this.describe(boss, tr);
		local key = "" + data.id + "|" + data.state + "|" + data.prompt + "|" + data.detail + "|" + data.cooldown;
		foreach (lamp in data.lamps) key += "|" + lamp.icon + lamp.role + lamp.health;
		if ("WX_GuideHash" in m && m.WX_GuideHash == key) return;
		screen.m.JSHandle.asyncCall("wxBossGuide", data);
		m.WX_GuideHash <- key;
		if (::Wuxia.Debug) ::logInfo("[WX-GUIDE] " + data.title + " | " + data.state + " | " + data.mode);
	}
	catch (e) { ::Wuxia.VFX.logOnce("wx_boss_guide", e); }
};

::Wuxia.BossGuide.close <- function( _state )
{
	local m = _state.m;
	if ("WX_BossList" in m) delete m.WX_BossList;
	if ("WX_GuideHash" in m)
	{
		delete m.WX_GuideHash;
		if (m.TacticalScreen != null && m.TacticalScreen.m.JSHandle != null)
			m.TacticalScreen.m.JSHandle.asyncCall("wxBossGuide", { hidden = true });
	}
};
