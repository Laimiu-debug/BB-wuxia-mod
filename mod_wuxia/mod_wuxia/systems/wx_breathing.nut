// One pattern for the primary inner art, chosen in camp. A pattern is never
// a learned manual, a stat modifier or an action on the tactical bar.
::Wuxia.Breathing <- { Flag = "wx_breath_path", Rows = [], ByID = {} };
local path = ::Wuxia.Breathing;
local add = function( _key, _name, _level, _text )
{
	local row = { id = "wx_breath_" + _key, name = _name, level = _level, text = _text,
		icon = "ui/perks/wx_breath_" + _key + ".png", brush = "wx_breath_fx_" + _key };
	path.Rows.push(row);
	path.ByID[row.id] <- row;
};
add("pair", "雁行", 2, "同伴贴住敌人时，命中可留破绽，使下一击伤害提高 15%。");
add("lone", "独当", 2, "没有同伴贴住目标时，贴身命中使其失衡，招架减 10，身法减 15。");
add("turn", "借力", 4, "敌人贴身出招落空，借势耗其 6 点内息。尸傀与机关人无效。");
add("guard", "守望", 4, "收招时，替身边伤得最重的一人消去破绽或失衡，先解破绽。");
add("rush", "奔袭", 6, "离本回合起步处至少两格后，近战命中回气 8 点，与命中回气取高。");
add("tide", "回澜", 6, "在本回合起步处收招，为身边耗气最多的同伴回气 8 点。");
add("heart", "定心", 8, "收招时自己士气平稳或更高，扶稳身边一名士气动摇的同伴。");
add("cloth", "封脉", 8, "收招时为脱离贴身战的自己或同伴止一层流血。只及邻格，伤重者优先。");

path.primary <- function( _c )
{
	if (_c == null || !_c.m.Slots.len()) return null;
	local book = ::Wuxia.Slots.getPracticedDef(_c, _c.m.Slots[0]);
	return book != null && book.Category == "neigong" ? book : null;
};

path.choice <- function( _actor )
{
	local f = _actor.getFlags();
	local id = f.has(this.Flag) ? f.get(this.Flag) : "";
	return id in this.ByID && this.ByID[id].level <= ::Wuxia.Slots.getActorLevel(_actor) ? id : "";
};

path.sheet <- function( _actor, _c )
{
	local book = this.primary(_c);
	local id = this.choice(_actor), level = ::Wuxia.Slots.getActorLevel(_actor);
	local f = _actor.getFlags(), seen = f.has("wx_breath_known") ? f.get("wx_breath_known") : 0;
	local fresh = false;
	foreach (row in this.Rows) if (row.level > seen && row.level <= level) fresh = true;
	return { rows = this.Rows, chosen = id, fresh = fresh, manual = book == null ? "" : book.Name,
		locked = ::Wuxia.ReadyMoves.inBattle(), level = level, seal = "ui/perks/wx_breath_seal.png" };
};

path.choose <- function( _actor, _id )
{
	if (_actor == null || typeof _id != "string" || !(_id in this.ByID)) return "未找到这门行功法。";
	if (::Wuxia.ReadyMoves.inBattle()) return "交手之际不可改换行功。";
	if (this.primary(::Wuxia.Slots.getContainer(_actor)) == null) return "先在主修位配上一门内功。";
	local level = ::Wuxia.Slots.getActorLevel(_actor);
	if (level < this.ByID[_id].level) return this.ByID[_id].level + " 级才可练此法。";
	_actor.getFlags().set(this.Flag, _id);
	_actor.getFlags().set("wx_breath_known", level);
	return null;
};

// Hostile styles follow the company the fighter serves, gated by campaign
// progression. Early thugs and all authored encounters keep their base kit.
path.opponent <- function( _actor, _key, _era )
{
	if (_key == "bandit_thug" || _era < 1) return "";
	switch (_key)
	{
		case "bandit_raider":
			return _actor.getItems().getItemAtSlot(::Const.ItemSlot.Offhand) != null ? "wx_breath_turn" : "wx_breath_pair";
		case "billman": return "wx_breath_pair";
		case "conscript": return "wx_breath_guard";
		case "nomad_cutthroat": return _era >= 2 ? "wx_breath_lone" : "";
		case "nomad_outlaw": return "wx_breath_lone";
		case "barbarian_marauder": return "wx_breath_rush";
	}
	return "";
};

path.begin <- function( _actor, _c )
{
	if (_actor == null || this.primary(_c) == null) return null;
	local id = ("WX_LineBreath" in _actor.m) ? _actor.m.WX_LineBreath
		: (_actor.isPlayerControlled() ? this.choice(_actor) : "");
	if (!(id in this.ByID)) return null;
	return { Row = this.ByID[id], Left = 2, Spent = false, Start = null };
};

path.visible <- function( _who )
{
	return ::Wuxia.isOnMap(_who) && _who.getTile().IsVisibleForPlayer
		&& !(::Wuxia.hasMember(_who, "isHiddenToPlayer") && _who.isHiddenToPlayer());
};

path.spend <- function( _s, _who, _target, _outcome )
{
	_s.Spent = true;
	_s.Left -= 1;
	if (!::Wuxia.TileField.isLiveTactical() || !this.visible(_who) || !this.visible(_target)) return;
	local same = _who.getID() == _target.getID();
	local fx = ::Wuxia.VFX;
	if (fx.isVfxEnabled())
	{
		local from = _who.getTile(), to = _target.getTile(), dir = fx.getDirVec(from, to, _who);
		local aid = !same && _who.isAlliedWith(_target);
		if (aid || _s.Row.id == "wx_breath_pair")
			fx.spawnDynamicAt(from, "wx_breath_fx_thread", 0, 0.20, 0.42, 94 * dir.X, 56 * dir.Y + 20, 0,
				1, 0, 0, dir.X < 0, 0, -19, 167, 0.05, 0.14);
		local cross = _s.Row.id == "wx_breath_lone" || _s.Row.id == "wx_breath_turn";
		fx.spawnDynamicAt(to, _s.Row.brush, aid ? 90 : 46, cross ? 0.2 : 0.29, cross ? 0.49 : 0.57,
			dir.X * (cross ? 64 : 20), cross ? 27 : 14, 0, 1, 0, 0, dir.X < 0, 0, cross ? -6 : -22,
			cross ? 215 : 198, 0.05, cross ? 0.15 : 0.22);
	}
	if (_s.Row.id != "wx_breath_pair")
		::Wuxia.BattleSound.actor(_target, _s.Row.id == "wx_breath_turn" || _s.Row.id == "wx_breath_lone"
			? "wx_breath_turn" : "wx_breath_flow", 0.4);
	if ("EventLog" in ::Tactical && ::Tactical.EventLog != null && (_s.Row.id != "wx_breath_pair" || !_who.isPlayerControlled()))
		::Tactical.EventLog.log("【" + _s.Row.name + "】" + _who.getName() + (same ? "" : "行功，" + _target.getName()) + _outcome + "。");
};

path.available <- function( _s, _actor )
{
	return _s != null && _s.Left > 0 && !_s.Spent && _actor != null && _actor.isAlive()
		&& ::Wuxia.isOnMap(_actor) && !_actor.getSkills().hasSkill("effects.stunned")
		&& _actor.getMoraleState() != ::Const.MoraleState.Fleeing;
};

// Use the same predicate for the attack cursor, enemy target selection and
// the hit. This checks position only. The attack still has to inflict damage.
path.attackFits <- function( _s, _who, _victim, _move )
{
	if (!this.available(_s, _who) || !::Wuxia.isOnMap(_victim) || _who.isAlliedWith(_victim)) return false;
	local team = ::Wuxia.Teamwork, tile = _victim.getTile(), here = _who.getTile();
	switch (_s.Row.id)
	{
		case "wx_breath_pair":
			if (_move.getID() == "actives.wx_team_press" || (_move.getID() == "actives.wx_sword_combo"
					&& _move.wxGetActiveComboForm().Stage == 0)) return false;
			return !team.hasOpening(_victim) && team.beside(_who, tile, true);
		case "wx_breath_lone":
			return !_move.isRanged() && here.getDistanceTo(tile) == 1 && !team.beside(_who, tile, true)
				&& !_victim.getSkills().hasSkill("effects.wx_status_offbalance");
		case "wx_breath_rush":
			return !_move.isRanged() && _s.Start != null && here.getDistanceTo(_s.Start) >= 2;
	}
	return false;
};

path.strike <- function( _s, _who, _victim, _move, _already )
{
	if (!this.attackFits(_s, _who, _victim, _move)) return;
	switch (_s.Row.id)
	{
		case "wx_breath_pair":
			::Wuxia.Teamwork.leaveOpening(_who, _victim);
			this.spend(_s, _who, _victim, "露出破绽");
			break;
		case "wx_breath_lone":
			_victim.getSkills().add(::new("scripts/skills/effects/wx_status_offbalance"));
			this.spend(_s, _who, _victim, "失去平衡");
			break;
		case "wx_breath_rush":
			local gain = ::Math.min(8 - _already, _who.getFatigue());
			if (gain <= 0) return;
			::Wuxia.CombatRules.restoreQi(_who, gain);
			this.spend(_s, _who, _who, "借势回气 " + gain + " 点");
			break;
	}
};

path.dodge <- function( _s, _who, _foe )
{
	if (_s == null || _s.Row.id != "wx_breath_turn" || !this.available(_s, _who)
		|| _foe == null || !_foe.isAlive() || _who.isAlliedWith(_foe) || !::Wuxia.isOnMap(_foe)
		|| _foe.getTile().getDistanceTo(_who.getTile()) != 1 || ::Wuxia.CombatRules.isUndeadOrConstruct(_foe)) return;
	local cost = ::Math.min(6, _foe.getFatigueMax() - _foe.getFatigue());
	if (cost <= 0) return;
	_foe.setFatigue(_foe.getFatigue() + cost);
	this.spend(_s, _who, _foe, "多耗 " + cost + " 点内息");
};

// A single ally at the end of the turn. Position decides who can be helped,
// then health (or spent qi) breaks ties. No permanent auras on neighbouring tiles.
path.recipient <- function( _s, _who )
{
	if (!this.available(_s, _who) || _s.Start == null) return null;
	local id = _s.Row.id, home = _who.getTile();
	if (id == "wx_breath_tide" && home.ID != _s.Start.ID) return null;
	if (id == "wx_breath_heart" && _who.getMoraleState() < ::Const.MoraleState.Steady) return null;
	if (id != "wx_breath_guard" && id != "wx_breath_heart" && id != "wx_breath_cloth" && id != "wx_breath_tide") return null;
	local best = null, score = -1.0;
	for (local i = id == "wx_breath_cloth" ? -1 : 0; i < ::Const.Direction.COUNT; ++i)
	{
		if (i >= 0 && !home.hasNextTile(i)) continue;
		local tile = i == -1 ? home : home.getNextTile(i);
		if (!tile.IsOccupiedByActor) continue;
		local ally = tile.getEntity();
		if (!ally.isAlive() || !_who.isAlliedWith(ally)) continue;
		local sk = ally.getSkills(), value = 1.0 - ally.getHitpointsPct();
		if (id == "wx_breath_guard")
		{
			if (!::Wuxia.Teamwork.hasOpening(ally) && !sk.hasSkill("effects.wx_status_offbalance")) continue;
		}
		else if (id == "wx_breath_cloth")
		{
			if (!sk.hasSkill("effects.bleeding") || ::Wuxia.Teamwork.beside(ally, tile, false)) continue;
		}
		else if (id == "wx_breath_heart")
		{
			if (ally.getMoraleState() != ::Const.MoraleState.Wavering) continue;
		}
		else
		{
			value = ally.getFatigue();
			if (value <= 0 || ::Wuxia.CombatRules.isUndeadOrConstruct(ally)) continue;
		}
		if (value > score) { best = ally; score = value; }
	}
	return best;
};

path.finish <- function( _s, _who )
{
	local best = this.recipient(_s, _who), id = _s.Row.id;
	if (best == null) return;
	switch (id)
	{
		case "wx_breath_guard":
			local open = ::Wuxia.Teamwork.hasOpening(best);
			best.getSkills().removeByID(open ? "effects.wx_status_opening" : "effects.wx_status_offbalance");
			this.spend(_s, _who, best, open ? "收住破绽" : "稳住身形");
			break;
		case "wx_breath_cloth":
			local wound = best.getSkills().getSkillByID("effects.bleeding");
			if (wound == null) return;
			wound.removeSelf();
			this.spend(_s, _who, best, "止住一层流血");
			break;
		case "wx_breath_heart":
			best.setMoraleState(::Const.MoraleState.Steady);
			this.spend(_s, _who, best, "重拾战意");
			break;
		case "wx_breath_tide":
			local gain = ::Math.min(8, best.getFatigue());
			::Wuxia.CombatRules.restoreQi(best, gain);
			this.spend(_s, _who, best, "回气 " + gain + " 点");
			break;
	}
};

path.peek <- function( _target, _move )
{
	if (!::Wuxia.TileField.isLiveTactical() || !::Wuxia.isOnMap(_target)
		|| !("TurnSequenceBar" in ::Tactical) || ::Tactical.TurnSequenceBar == null) return null;
	local who = ::Tactical.TurnSequenceBar.getActiveEntity();
	if (who == null || !who.isPlayerControlled() || !this.visible(_target)) return null;
	local c = who.getSkills().getSkillByID("special.wx_martial_container");
	local s = c != null ? c.m.WX_Breath : null;
	if (!this.available(s, who)) return null;
	local text = null;
	if (who.isAlliedWith(_target))
	{
		local best = this.recipient(s, who);
		if (best == null || best.getID() != _target.getID() || best.getID() == who.getID()) return null;
		text = "此刻收招，" + who.getName() + "会";
		switch (s.Row.id)
		{
			case "wx_breath_guard": text += ::Wuxia.Teamwork.hasOpening(best) ? "替此人化解破绽。" : "替此人稳住身形。"; break;
			case "wx_breath_tide": text += "为此人回气 " + ::Math.min(8, best.getFatigue()) + " 点。"; break;
			case "wx_breath_heart": text += "扶稳此人的士气。"; break;
			case "wx_breath_cloth": text += "替此人止一层流血。"; break;
		}
	}
	else
	{
		if (_move == null || !::Wuxia.hasMember(_move, "isAttack") || !_move.isAttack()
			|| !this.attackFits(s, who, _target, _move)) return null;
		switch (s.Row.id)
		{
			case "wx_breath_pair": text = "同伴牵制，击伤或伤甲可留破绽。"; break;
			case "wx_breath_lone": text = "独自迎敌，击伤或伤甲可使敌人失衡。"; break;
			case "wx_breath_rush": text = "已越两格，近战命中至多回气 8 点。"; break;
		}
	}
	return text == null ? null : { id = 347, type = "text", icon = s.Row.icon, text = "【" + s.Row.name + "】" + text };
};

path.describe <- function( _state )
{
	local rest = _state.Left == 0 ? "本战已尽" : ("余 " + _state.Left + " 次" + (_state.Spent ? "，下轮可用" : ""));
	return { id = 346, type = "text", icon = _state.Row.icon,
		text = "[color=#094039]【" + _state.Row.name + "】" + rest + "[/color]\n" + _state.Row.text };
};
