// First-rank field techniques are part of their books. Equipping, training,
// fragment practice, unlearning and the nine-button bar use normal grants.
::Wuxia.Teamwork <- {};
local team = ::Wuxia.Teamwork;
team.Forms <- {
	cover = {
		Second = "两人都没接敌时，也能提前换位布阵。",
		Name = "换位接阵", AP = 4, Qi = 20,
		Text = "与正被敌人贴身的相邻同伴换位，自己接下阵线。换位成功可消去同伴的破绽。受缚或不能换位时无效。替半血以下或有破绽的同伴成功解围，可让他回护。",
		Books = ["liuheqiang", "luoyang_kuaiqiang", "junying_changmao", "shuyuan_junzijian", "qianfu_bang", "lingnan_duandao"]
	},
	challenge = {
		Second = "隔两格也能向贴住同伴的敌人叫阵。",
		Name = "揽敌护友", AP = 4, Qi = 15,
		Text = "选一个同时贴着你和另一名同伴的敌人。出声叫阵，引他转攻自己。只能对可嘲讽的敌人施展。替半血以下或有破绽的同伴解围，可让他回护。",
		Books = ["luohan", "zhongzhou_changquan", "shilin_yingzhao", "shaolin_qimeigun", "shaozi_gun", "mabei_changbian"]
	},
	press = {
		Second = "敌人流血或失衡时，独自迎敌也能破阵。",
		Name = "合势破阵", AP = 6, Qi = 18,
		Text = "贴身攻击正与同伴交手或已有破绽的敌人，打出八成伤害。命中留破绽，若接住已有破绽，改使敌人失衡至其回合结束。",
		Books = ["wuhudao", "hanshan_chui", "kaishan_fu", "kuanggong_gao", "tiejiang_duanchui", "taihang_luanfu", "fumu_qiaofu",
			"changbai_liecha", "pojia_changbing", "qianjiang_kaibei", "songyang_tiejian_ru", "yanyun_zhandao"]
	},
	step = {
		Second = "起步时贴着同伴可退到安全空地。绕到敌人正背后夹住他，可掩护对面的同伴离开。",
		Name = "借位抽身", AP = 4, Qi = 18,
		Text = "身边有敌人时，借同伴掩护退到相邻空地，不受截击。落脚处必须紧挨另一名同伴。",
		Books = ["fenshui_ci", "shijing_bodao", "anxiang_bici", "qingcheng_kuaijian", "zhongzhou_peijian", "hanhai_wandao_ru", "paoge_kuaidao"]
	},
	signal = {
		Second = "同伴在敌人两格内就可传声，无需先贴身。",
		Name = "望隙传声", AP = 4, Qi = 12,
		Text = "指出二至五格内正与同伴交手的敌人的破绽。无需命中，不耗弹药，不造成伤害。敌人回合结束前，下一次有效攻击伤害提高 15%。已有破绽时不能再用。",
		Books = ["shanlin_liegong", "junzhong_jin_nu", "jianghu_feibiao", "bianzhen_huochong"]
	}
};

// Keep each title distinct from the third-rank move. Two books teaching
// the same technique still grant a single instance with a single use.
foreach (key, form in team.Forms)
{
	form.ID <- "actives.wx_team_" + key;
	foreach (shortID in form.Books)
	{
		local book = ::Wuxia.Config.Manuals["wx_manual_" + shortID];
		book.WX_FieldForm <- key;
		foreach (rank in book.Levels) rank.GrantSkills.push(form.ID);
		book.Levels[0].Summary += " 习得「" + form.Name + "」。";
		book.Levels[1].Summary += " 「" + form.Name + "」" + form.Second;
		book.Description += "\n「" + form.Name + "」" + form.Text;
	}
}

// The five starting places have different jobs, but their equipment,
// compatible books and internal arts can still vary with each campaign.
team.startingBook <- function( _form, _main, _used )
{
	local pool = [];
	if (_form == "sword") pool.push("wx_manual_jichujian");
	else foreach (shortID in this.Forms[_form].Books)
	{
		local id = "wx_manual_" + shortID;
		local book = ::Wuxia.Config.Manuals[id];
		if (!(id in _used) && ::Wuxia.CombatRules.matchesWeapon(_main, book.WeaponTypes)) pool.push(id);
	}
	if (!pool.len()) return ::Wuxia.Backgrounds.pickCatalogManual("waigong", "common", _main, _used);
	local chosen = pool[::Math.rand(0, pool.len() - 1)];
	_used[chosen] <- true;
	return chosen;
};

// Used both when restocking and when the player considers buying a book.
// A fifth or seventh free slot on a veteran does not count as a new pupil.
team.pupils <- function()
{
	local list = [];
	foreach (bro in ::Wuxia.Events.getAliveBros())
	{
		local hand = bro.getItems().getItemAtSlot(::Const.ItemSlot.Mainhand);
		if (hand == null) continue;
		local c = bro.getSkills().getSkillByID("special.wx_martial_container");
		if (c != null && c.m.Slots[1].ManualID != null) continue;
		list.push({ bro = bro, weapon = hand, martial = c });
	}
	return list;
};

team.fitsPupil <- function( _pupil, _book )
{
	return (_pupil.martial == null || !_pupil.martial.hasLearnedManual(_book.ID))
		&& ::Wuxia.CombatRules.matchesWeapon(_pupil.weapon, _book.WeaponTypes);
};

team.configure <- function( _move, _key )
{
	local form = this.Forms[_key], m = _move.m;
	m.ID = form.ID;
	m.Name = form.Name;
	m.Description = form.Text + " 每回合限一次。";
	m.Icon = "skills/wx_team_" + _key + ".png";
	m.IconDisabled = "skills/wx_team_" + _key + "_sw.png";
	m.ActionPointCost = form.AP;
	m.FatigueCost = form.Qi;
	m.IsSerialized = false;
	m.WX_Used <- false;
	if (_key != "press") m.WX_NativeCues <- m.SoundOnUse;
};

// Match the actual book in an active slot, never all the weapons in a
// technique family. Swapping equipment can hide the button mid-fight.
team.tier <- function( _move )
{
	local skills = _move.getContainer();
	if (skills == null || skills.getActor() == null) return 0;
	local martial = skills.getSkillByID("special.wx_martial_container");
	if (martial == null) return 0;
	local main = skills.getActor().getItems().getItemAtSlot(::Const.ItemSlot.Mainhand);
	local rank = 0;
	foreach (slot in martial.m.Slots)
	{
		if (slot.ManualID == null || slot.Tier <= rank) continue;
		local def = ::Wuxia.Slots.getPracticedDef(martial, slot);
		if (def != null && "WX_FieldForm" in def && this.Forms[def.WX_FieldForm].ID == _move.getID()
			&& ::Wuxia.CombatRules.matchesWeapon(main, def.WeaponTypes))
			rank = ::Math.max(rank, slot.IsFragment ? 1 : slot.Tier);
	}
	return rank;
};

// Native rotation, taunt and footwork own their own sounds. Restore those
// when custom sound is disabled so one move never plays two sets of cues.
team.ready <- function( _move )
{
	local m = _move.m;
	m.SoundOnUse = ::Wuxia.VFX.isSfxEnabled() ? [] : m.WX_NativeCues;
	return !m.WX_Used && this.matches(_move);
};

// Two beats on the actual hexes. No projectiles, extra actions or movement
// locks. The engine is still responsible for all pathing and taunt rules.
team.motion <- function( _key, _from, _to, _rescued = false )
{
	::Wuxia.BattleSound.at(_from, "wx_team_" + _key, _key == "signal" ? 0.44 : 0.54);
	local fx = ::Wuxia.VFX;
	if (!fx.isVfxEnabled() || !::Wuxia.TileField.isLiveTactical()) return;
	local dir = fx.getDirVec(_from, _to);
	local flip = dir.X < 0;
	if (_key == "cover")
	{
		fx.spawnDynamicAt(_from, "wx_vfx_15", 5, 0.26, 0.54, dir.X * 80, dir.Y * 80, 3, 1, 0, 0, flip, 0, -23, 160, 0.04, 0.21);
		fx.spawnDynamicAt(_to, "wx_vfx_15", 55, 0.26, 0.54, -dir.X * 80, -dir.Y * 80, -3, 1, 0, 0, !flip, 0, -23, 160, 0.04, 0.21);
		if (_rescued) fx.spawnDynamicAt(_from, "wx_breath_fx_guard", 190, 0.28, 0.60, 0, 16, 0, 1, 0, 0, !flip, 0, -20, 191, 0.06, 0.21);
	}
	else if (_key == "step")
	{
		fx.spawnDynamicAt(_from, "wx_breath_fx_rush", 0, 0.25, 0.6, -dir.X * 65, 18 - dir.Y * 65, 0, 1, 0, 0, flip, 0, -21, 164, 0.04, 0.18);
		fx.spawnDynamicAt(_to, "wx_vfx_26", 135, 0.21, 0.39, 0, 12, 0, 1, 0, 0, flip, 0, -31, 119, 0.05, 0.16);
	}
	else if (_key == "challenge")
	{
		fx.spawnDynamicAt(_from, "wx_vfx_23", 0, 0.28, 0.68, dir.X * 52, dir.Y * 52, 0, 1, 0, 0, flip, 0, 9, 189, 0.07, 0.19);
		fx.spawnDynamicAt(_to, "wx_breath_fx_heart", 135, 0.23, 0.52, 0, 16, 0, 1, 0, 0, flip, 0, -12, 181, 0.05, 0.17);
	}
	else if (_key == "signal")
	{
		fx.spawnDynamicAt(_from, "wx_breath_fx_pair", 0, 0.22, 0.49, dir.X * 77, dir.Y * 45 + 10, 0, 1, 0, 0, flip, 0, -8, 177, 0.05, 0.17);
		fx.spawnDynamicAt(_to, "wx_vfx_16", 114, 0.30, 0.76, 0, 9, 1, 1, 0, 0, false, 0, -2, 205, 0.06, 0.20);
	}
};

team.matches <- function( _move )
{
	return this.tier(_move) > 0;
};

team.describe <- function( _move, _key )
{
	local form = this.Forms[_key];
	if (this.tier(_move) < 2) return _move.m.Description;
	if (_key == "challenge") return "向一至两格内正与同伴交手的敌人叫阵，引他转攻自己。替半血以下或有破绽的同伴解围，可让他回护。每回合限一次，须能嘲讽。";
	if (_key == "signal") return "指出二至五格内敌人的破绽。同伴须在他两格内。无需命中，不耗弹药，无伤害。敌人回合结束前，下一次有效攻击伤害提高 15%。每回合限一次，已有破绽时不能再用。";
	if (_key == "step") return "脱离接敌格，不受截击。落脚须紧挨同伴，起步贴着同伴时也可退到安全空地。\n【掩退】绕到相邻敌人另一侧，和同伴排成三格直线。同伴行动结束前，保持夹击可挡此敌一次离身截击。多人时先护气血比例最低者。每回合限一次。";
	return _move.m.Description + " " + form.Second;
};

team.breakthrough <- function( _bookID, _tier )
{
	if (_tier != 2 || _bookID == null) return "";
	if (_bookID == "wx_manual_jichujian") return " 起剑命中后可接流云。";
	local def = ::Wuxia.Slots.getManualDef(_bookID);
	if (def == null || !("WX_FieldForm" in def)) return "";
	local form = this.Forms[def.WX_FieldForm];
	return " 「" + form.Name + "」" + form.Second;
};

team.beside <- function( _actor, _tile, _allied )
{
	for (local i = 0; i < ::Const.Direction.COUNT; ++i)
	{
		if (!_tile.hasNextTile(i)) continue;
		local cell = _tile.getNextTile(i);
		if (!cell.IsOccupiedByActor) continue;
		local who = cell.getEntity();
		if (who.getID() != _actor.getID() && who.isAlive() && _actor.isAlliedWith(who) == _allied) return true;
	}
	return false;
};

// Training records only a real rescue. A free shuffle before contact is
// useful but earns no story. Never read an unseen opponent's name.
team.distressed <- function( _ally )
{
	return _ally.isPlayerControlled() && _ally.isAlive()
		&& (this.hasOpening(_ally) || _ally.getHitpointsPct() <= 0.5);
};

team.rescueNeighbour <- function( _user, _tile, _chooseAlly )
{
	if (!_user.isPlayerControlled()) return null;
	local best = null;
	for (local i = 0; i < ::Const.Direction.COUNT; ++i)
	{
		if (!_tile.hasNextTile(i)) continue;
		local cell = _tile.getNextTile(i);
		if (!cell.IsOccupiedByActor || !cell.IsVisibleForPlayer) continue;
		local who = cell.getEntity();
		if (!who.isAlive() || who.getID() == _user.getID() || _user.isAlliedWith(who) != _chooseAlly
			|| (::Wuxia.hasMember(who, "isHiddenToPlayer") && who.isHiddenToPlayer())) continue;
		if (!_chooseAlly) return who;
		if (this.distressed(who) && (best == null || who.getHitpointsPct() < best.getHitpointsPct())) best = who;
	}
	return best;
};

team.engaged <- function( _move, _tile )
{
	if (_tile == null || !_tile.IsOccupiedByActor) return false;
	local actor = _move.getContainer().getActor(), foe = _tile.getEntity();
	return foe.isAlive() && !actor.isAlliedWith(foe) && this.beside(actor, _tile, true);
};

// The second rank changes where a move is useful. It never contributes
// a second action or a second copy of the same passive.
team.canSetUp <- function( _move, _tile )
{
	if (_tile == null || !_tile.IsOccupiedByActor) return false;
	local actor = _move.getContainer().getActor(), foe = _tile.getEntity();
	if (!foe.isAlive() || actor.isAlliedWith(foe)) return false;
	if (this.beside(actor, _tile, true)) return true;
	if (this.tier(_move) < 2) return false;
	if (_move.getID() == this.Forms.press.ID)
		return foe.getSkills().hasSkill("effects.bleeding") || foe.getSkills().hasSkill("effects.wx_status_offbalance");
	if (_move.getID() == this.Forms.signal.ID)
	{
		for (local i = 0; i < ::Const.Direction.COUNT; ++i)
			if (_tile.hasNextTile(i) && this.beside(actor, _tile.getNextTile(i), true)) return true;
	}
	return false;
};

// Read the ray from the landing hex. Rank II footwork can trade the
// safety of retreat for a position opposite an ally. No free movement.
team.flank <- function( _guard, _from, _landing )
{
	if (!_guard.isPlayerControlled() || !_landing.IsVisibleForPlayer || !_landing.IsEmpty
		|| _from.getDistanceTo(_landing) != 1) return null;
	local best = null;
	for (local d = 0; d < ::Const.Direction.COUNT; ++d)
	{
		if (!_landing.hasNextTile(d)) continue;
		local middle = _landing.getNextTile(d);
		if (!middle.IsVisibleForPlayer || !middle.IsOccupiedByActor || !middle.hasNextTile(d)
			|| _from.getDistanceTo(middle) != 1 || ::Math.abs(middle.Level - _landing.Level) > 1) continue;
		local far = middle.getNextTile(d);
		if (!far.IsVisibleForPlayer || !far.IsOccupiedByActor || ::Math.abs(middle.Level - far.Level) > 1) continue;
		local foe = middle.getEntity(), mate = far.getEntity();
		if (!foe.isAlive() || !mate.isAlive() || _guard.isAlliedWith(foe) || !_guard.isAlliedWith(mate)
			|| !mate.isPlayerControlled() || mate.getID() == _guard.getID()
			|| (::Wuxia.hasMember(foe,"isHiddenToPlayer") && foe.isHiddenToPlayer())
			|| mate.getSkills().getSkillByID("special.wx_martial_container") == null) continue;
		// One short step screens one withdrawal. In a crowded line prefer
		// the most badly hurt teammate. Preview and actual choice agree.
		if (best != null && best.Mate.getHitpointsPct() <= mate.getHitpointsPct()) continue;
		best = { Guard = _guard, Foe = foe, Mate = mate, Direction = d };
	}
	return best;
};

team.offerExit <- function( _line )
{
	local ally = _line.Mate, c = ally.getSkills().getSkillByID("special.wx_martial_container");
	// No actor or tile references live past the activation.
	c.m.WX_Exit = { Guard = _line.Guard.getID(), Foe = _line.Foe.getID(),
		Start = ally.getTile().ID, Direction = (_line.Direction + 3) % 6 };
	local fx = ::Wuxia.VFX;
	if (fx.isVfxEnabled())
		fx.spawnDynamicAt(ally.getTile(), "wx_breath_fx_guard", 145, 0.29, 0.56, 0, 13, 0, 1, 0, 0, false, 0, -17, 192, 0.05, 0.21);
	if (::Tactical.EventLog != null) ::Tactical.EventLog.log("【掩退】" + _line.Guard.getName() + "绕到" + _line.Foe.getName()
		+ "身后，" + ally.getName() + "可避开此人一次截击。");
};

// Only the enemy between the two partners is occupied. A changed line,
// unconscious guard, or end of the protected actor's turn ends the benefit.
team.exitLine <- function( _ally, _enemy = null )
{
	if (_ally == null || !_ally.isPlayerControlled() || !::Wuxia.isOnMap(_ally)) return null;
	local c = _ally.getSkills().getSkillByID("special.wx_martial_container");
	if (c == null || c.m.WX_Exit == null) return null;
	local link = c.m.WX_Exit, tile = _ally.getTile(), d = link.Direction;
	if ((_enemy != null && _enemy.getID() != link.Foe) || tile.ID != link.Start || !tile.hasNextTile(d)) return null;
	local middle = tile.getNextTile(d);
	if (!middle.IsOccupiedByActor || !middle.hasNextTile(d) || !middle.IsVisibleForPlayer) return null;
	local far = middle.getNextTile(d);
	if (!far.IsOccupiedByActor || !far.IsVisibleForPlayer) return null;
	local foe = middle.getEntity(), guard = far.getEntity();
	if (foe.getID() != link.Foe || guard.getID() != link.Guard || !foe.isAlive() || !guard.isAlive()
		|| _ally.isAlliedWith(foe) || !_ally.isAlliedWith(guard) || !guard.isPlayerControlled()
		|| guard.getMoraleState() == ::Const.MoraleState.Fleeing || guard.getSkills().hasSkill("effects.stunned")) return null;
	return { Guard = guard, Foe = foe, Container = c };
};

team.screenExit <- function( _ally, _enemy )
{
	local line = this.exitLine(_ally, _enemy);
	if (line == null) return false;
	line.Container.m.WX_Exit = null;
	::Wuxia.Mastery.recordRescue(line.Guard, _ally, _enemy.getName(), "step");
	if (::Tactical.EventLog != null) ::Tactical.EventLog.log("【掩退】" + line.Guard.getName() + "缠住" + _enemy.getName()
		+ "，替" + _ally.getName() + "挡下一次截击。");
	return true;
};

team.stepHint <- function( _actor, _tile )
{
	if (_tile == null || !_tile.IsDiscovered || !_tile.IsVisibleForPlayer || !_tile.IsEmpty
		|| _actor.getTile().getDistanceTo(_tile) != 1) return null;
	local skill = _actor.getSkills().getSkillByID(this.Forms.step.ID);
	if (skill == null || skill.m.WX_Used || this.tier(skill) < 2) return null;
	local line = this.flank(_actor, _actor.getTile(), _tile);
	if (line == null || !skill.isUsable() || !skill.onVerifyTarget(_actor.getTile(),_tile)) return null;
	return "【借位抽身】落在这里，可替" + line.Mate.getName() + "牵住" + line.Foe.getName() + "，挡一次离身截击。";
};

// Rescue is awarded by the completed rotation or confirmed taunt, never by a preview.
team.offerReturn <- function( _guard, _friend )
{
	if (!_guard.isPlayerControlled() || !_friend.isPlayerControlled() || !_friend.isAlive()
		|| _friend.getID() == _guard.getID() || !::Wuxia.TileField.isLiveTactical()) return;
	local skills = _friend.getSkills(), mark = skills.getSkillByID("effects.wx_guard_return");
	if (mark == null)
	{
		mark = ::new("scripts/skills/effects/wx_guard_return");
		mark.WX_Link(_guard);
		skills.add(mark);
	}
	else mark.WX_Link(_guard);
	if ("BattleSound" in ::Wuxia) ::Wuxia.BattleSound.actor(_friend, "wx_guard_return", 0.47);
	if (::Tactical.EventLog != null)
		::Tactical.EventLog.log("【回护】" + _friend.getName() + "可以回护" + _guard.getName() + "。单体普攻打伤贴着他的敌人，留下破绽。");
	if (::Wuxia.isOnMap(_friend) && "RiverForms" in ::Wuxia) ::Wuxia.RiverForms.response(_friend.getTile(), "pair", _guard);
};

team.returnTarget <- function( _user, _skill, _target )
{
	if (_skill == null || _user == null || !("m" in _skill) || !("IsWeaponSkill" in _skill.m) || !_skill.m.IsWeaponSkill
		|| ("IsAOE" in _skill.m && _skill.m.IsAOE) || !_skill.isAttack() || _skill.getID().find("actives.wx_") == 0
		|| !_user.isPlayerControlled() || !_user.isAlive() || !::Wuxia.isOnMap(_user)) return null;
	local link = _user.getSkills().getSkillByID("effects.wx_guard_return");
	if (link == null || !::Wuxia.isOnMap(_target) || _user.isAlliedWith(_target) || this.hasOpening(_target)) return null;
	local tile = _target.getTile();
	if (!tile.IsVisibleForPlayer) return null;
	for (local i = 0; i < ::Const.Direction.COUNT; ++i)
	{
		if (!tile.hasNextTile(i)) continue;
		local adj = tile.getNextTile(i);
		if (!adj.IsOccupiedByActor || !adj.IsVisibleForPlayer) continue;
		local ally = adj.getEntity();
		if (ally.getID() == link.m.WX_Guard && ally.isAlive() && _user.isAlliedWith(ally)) return link;
	}
	return null;
};

team.returnStrike <- function( _link, _user, _target )
{
	if (!_target.isAlive() || !::Wuxia.isOnMap(_target) || this.hasOpening(_target)
		|| _user.getSkills().getSkillByID("effects.wx_guard_return") != _link) return;
	_link.removeSelf();
	this.leaveOpening(_user, _target);
	if ("RiverForms" in ::Wuxia) ::Wuxia.RiverForms.response(_target.getTile(), "pair", _user);
};

team.hasOpening <- function( _foe )
{
	local open = _foe.getSkills().getSkillByID("effects.wx_status_opening");
	return open != null && !open.m.WX_Window.Spent;
};

// One unspent opening per target. A passive and the move that triggered it
// can both call this for a single strike. Keep the first opener and sound.
team.leaveOpening <- function( _user, _foe )
{
	if (_foe == null || !_foe.isAlive() || this.hasOpening(_foe)) return;
	local open = ::new("scripts/skills/effects/wx_status_opening");
	_foe.getSkills().add(open);
	open.WX_credit(_user, _foe);
};

// The ready list includes delayed actors. Never predict a new round, a hit,
// or a future path. Show only a visible neighbour still ahead of the target.
team.nextBeside <- function( _target, _side, _defending = false )
{
	local order = { Next = null, TargetDue = false };
	local tile = _target.getTile();
	foreach (who in ::Tactical.TurnSequenceBar.m.CurrentEntities)
	{
		if (who == null || !who.isAlive()) continue;
		if (who.getID() == _target.getID()) { order.TargetDue = true; break; }
		if (who.getID() == _side.getID() || !::Wuxia.isOnMap(who)) continue;
		if (_defending ? _target.isAlliedWith(who) : (!_side.isAlliedWith(who) || _target.isAlliedWith(who))) continue;
		if (who.getTile().getDistanceTo(tile) != 1 || who.getMoraleState() == ::Const.MoraleState.Fleeing
			|| who.getSkills().hasSkill("effects.stunned")) continue;
		if (_side.isPlayerControlled() && (!who.getTile().IsVisibleForPlayer
			|| (::Wuxia.hasMember(who, "isHiddenToPlayer") && who.isHiddenToPlayer()))) continue;
		order.Next = who;
		break;
	}
	return order;
};

team.preview <- function( _target, _move, _open )
{
	local sid = _move != null && ::Wuxia.hasMember(_move, "getID") ? _move.getID() : "";
	local signal = sid == this.Forms.signal.ID, press = sid == this.Forms.press.ID;
	local lead = sid == "actives.wx_sword_combo" && _move.wxGetActiveComboForm().Stage == 0;
	if (!_open && !signal && !press && !lead && (_move == null || !("m" in _move) || !("IsWeaponSkill" in _move.m) || !_move.m.IsWeaponSkill)) return null;
	if (!::Wuxia.TileField.isLiveTactical() || !::Wuxia.isOnMap(_target) || !_target.getTile().IsVisibleForPlayer) return null;
	local actor = ::Tactical.TurnSequenceBar.getActiveEntity();
	if (actor == null || !actor.isPlayerControlled() || !::Wuxia.isOnMap(actor)) return null;
	if (!_open && !signal && !press && !lead)
	{
		local link = this.returnTarget(actor, _move, _target);
		return link != null ? "【回护】此人贴着" + link.m.WX_Name + "。普通攻击伤及气血或护甲，若他未倒，可留破绽。" : null;
	}
	local ours = actor.isAlliedWith(_target);
	if (ours && !_open) return null;
	if (ours && actor.getID() != _target.getID() && sid == this.Forms.cover.ID)
		return "【换位接阵】换位成功，可替" + _target.getName() + "化解破绽。";
	if (ours && actor.getID() == _target.getID()) return "【收势】结束回合可化解破绽，等待会留下破绽。";
	if (signal && _open) return "【望隙传声】已有破绽，无需再指。";
	local order = this.nextBeside(_target, actor, ours);
	if (ours)
		return order.Next == null ? null : "【当心】" + order.Next.getName() + "贴身，先于此人行动。换位接阵可解围。";
	local detail = "";
	if (press && _open) detail = "接招使敌人失衡，招架 −10、身法 −15。";
	else if (signal || press || lead)
	{
		if ((press || signal) && !_open && !this.canSetUp(_move, _target.getTile()))
		{
			if (this.tier(_move) < 2) return "【合击】须有另一名同伴贴住此人。";
			return signal ? "【传声】须有另一名同伴在此人两格内。" : "【破阵】此人未流血、未失衡，须有同伴贴身。";
		}
		detail = signal ? "传声即留破绽。" : "命中后留下破绽。";
	}
	if (order.Next != null) return "【接招】" + detail + order.Next.getName() + "贴身，先于此人行动。";
	if (order.TargetDue) return "【先后手】" + detail + "此人行动前，暂无贴身同伴待动。";
	return "【先后手】" + detail + "此人本轮已动，下次回合结束才收势。";
};
