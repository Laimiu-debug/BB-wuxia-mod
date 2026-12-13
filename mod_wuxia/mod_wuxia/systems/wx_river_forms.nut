// Short, directional poses for everyday attacks. All timings are cosmetic.
// Columns: duration, anticipation, reach, rise, follow-through, hand extension, accent scale.
::Wuxia.RiverForms <- {
	Strokes = {
		edge   = [0.32,  8.0, 18.0,  1.0,  11.0,  9.0, 0.82],
		saber  = [0.37, 10.0, 19.0,  9.0,  -9.0, 10.0, 0.84],
		point  = [0.33, 12.0, 28.0, -2.0,   1.0, 16.0, 0.91],
		cross  = [0.25,  3.0, 17.0, -4.0,   7.0,  6.0, 0.65],
		weight = [0.45, 15.0, 22.0, 13.0, -13.0, 10.0, 0.94],
		sweep  = [0.39,  8.0, 14.0,  0.0,   2.0, 15.0, 0.93],
		palm   = [0.28,  7.0, 22.0, -5.0,   3.0, 13.0, 0.72],
		shaft  = [0.27,  3.0, -7.0,  1.0,   2.0,  6.0, 0.63]
	}
};

::Wuxia.RiverForms.choose <- function( _skill, _weapon )
{
	local sid = _skill.getID(), m = _skill.m;
	if (_skill.isRanged()) return "shaft";
	local match = ::Wuxia.CombatRules.matchesWeapon;
	if (match(_weapon, ["Fist"])) return "palm";
	if (("IsAOE" in m && m.IsAOE) || sid.find("swing") != null || sid.find("thresh") != null || sid.find("reap") != null)
		return "sweep";
	if (match(_weapon, ["Dagger"])) return "cross";
	if (match(_weapon, ["Spear", "Polearm"]) || sid.find("lunge") != null || sid.find("thrust") != null) return "point";
	if (match(_weapon, ["Hammer"]) || (("ActionPointCost" in m) && m.ActionPointCost >= 6)
		|| sid.find("smite") != null || sid.find("crush") != null) return "weight";
	if (match(_weapon, ["Cleaver", "Saber", "Axe"])) return "saber";
	if (match(_weapon, ["Staff", "Flail"])) return "sweep";
	return "edge";
};

// Keep a strong reference for the last hit on a shield, even if it leaves the offhand.
::Wuxia.RiverForms.begin <- function( _skill, _user, _target, _tile )
{
	if (_tile == null || !_tile.IsVisibleForPlayer || !::Wuxia.isOnMap(_user) || !_user.getTile().IsVisibleForPlayer) return null;
	if (!("IsWeaponSkill" in _skill.m) || !_skill.m.IsWeaponSkill || !_skill.isAttack()
		|| _skill.getID().find("actives.wx_") == 0 || ("WX_PendingImpactVfx" in _skill.m && _skill.m.WX_PendingImpactVfx != null)
		|| ::Wuxia.VFX.isShanHaiCreature(_user) || !::Wuxia.hasMember(_user, "getItems")) return null;
	local weapon = _user.getItems().getItemAtSlot(::Const.ItemSlot.Mainhand);
	if (weapon == null) return null;
	local off = ::Wuxia.hasMember(_target, "getItems") ? _target.getItems().getItemAtSlot(::Const.ItemSlot.Offhand) : null;
	if (off != null && (!off.isItemType(::Const.Items.ItemType.Shield) || !::Wuxia.hasMember(off, "getCondition"))) off = null;
	local kind = this.choose(_skill, weapon);
	local many = ("WX_InSkillUse" in _skill.m && _skill.m.WX_InSkillUse);
	local first = !many || !("WX_RiverCast" in _skill.m) || !_skill.m.WX_RiverCast;
	if (many) _skill.m.WX_RiverCast <- true;
	return { Kind = kind, First = first, Shield = off, Before = off == null ? 0 : off.getCondition(),
		Dir = ::Wuxia.VFX.getDirVec(_user.getTile(), _tile, _user) };
};

::Wuxia.RiverForms.finish <- function( _action, _user, _target, _tile, _hit )
{
	if (!_tile.IsVisibleForPlayer) return;
	local fx = ::Wuxia.VFX, kind = _action.Kind, dir = _action.Dir, a = this.Strokes[kind];
	local block = !_hit && _action.Shield != null && _action.Shield.getCondition() < _action.Before;
	local ranged = kind == "shaft", motion = fx.isMotionEnabled(), flip = fx.shouldFlipLeft(dir, _user);
	if (motion)
	{
		if (_action.First && ::Wuxia.isOnMap(_user) && _user.isAlive())
		{
			if (!ranged && "getShaker" in ::Tactical && ::Tactical.getShaker() != null && "cancel" in ::Tactical.getShaker())
				::Tactical.getShaker().cancel(_user);
			fx.startActorMotion(_user, "wx_river_" + kind, dir, a[0], 0.0, a);
		}
		if (block)
			fx.startActorMotion(_target, "wx_brace", dir, 0.26, ranged ? 0.16 : 0.08);
		else if (::Wuxia.hasMember(_target, "isAlive"))
			fx.startTargetReaction(_target, "crescent", dir, _hit, ranged);
	}
	if (block) ::Wuxia.BattleSound.at(_tile, "wx_block", 0.44);
	else if (!_hit && _action.First && !ranged) ::Wuxia.BattleSound.at(_tile, "wx_evade", 0.32);
	if (!fx.isVfxEnabled()) return;
	// One broad sweep, then only small individual contacts for secondary targets.
	local mark = !_hit ? (block ? "block" : "miss") : (_action.First ? kind : "shaft");
	local size = !_hit ? (block ? 0.67 : 0.65) : (_action.First ? a[6] : 0.47);
	local lead = ranged ? 152 : (motion ? (a[0] * 330.0).tointeger() : 16);
	local side = block ? 31 : (_hit ? 21 : 14);
	fx.spawnDynamicAt(_tile, "wx_river_" + mark, lead, kind == "weight" ? 0.23 : 0.18, size,
		dir.X * (block ? -25 : 65), dir.Y * 26 + (block ? 31 : 8), mark == "sweep" ? (flip ? -135 : 135) : 0,
		1, 0, 0, flip, -dir.X * side, -dir.Y * 12 - (_hit ? 10 : 19), !block && !_hit ? 143 : 219, 0.035, 0.14);
};

::Wuxia.RiverForms.response <- function( _tile, _kind, _source )
{
	local fx = ::Wuxia.VFX;
	if (!fx.isVfxEnabled() || _tile == null || !_tile.IsVisibleForPlayer) return;
	local origin = ::Wuxia.isOnMap(_source) ? _source.getTile() : null;
	if (origin == null || !origin.IsVisibleForPlayer) return;
	local dir = fx.getDirVec(origin, _tile, _source);
	local split = _kind == "split";
	fx.spawnDynamicAt(_tile, "wx_river_" + _kind, split ? 145 : 225, split ? 0.25 : 0.32, split ? 0.69 : 0.70,
		dir.X * 21, split ? -29 : 24, 0, 1, 0, 0, fx.shouldFlipLeft(dir, _source),
		(split ? 14 : -11) * dir.X, split ? -13 : -33, 227, 0.045, split ? 0.18 : 0.24);
};

// Torso, head, hand and offhand follow separate arcs, using the player's animation speed.
::Wuxia.RiverForms.pose <- function( _actor, _mo, _p )
{
	local fx = ::Wuxia.VFX, dx = _mo.dx, dy = _mo.dy;
	if (_mo.kind == "wx_brace")
	{
		local k = fx.arch01(_p);
		fx.applyActorArticulatedOffset(_actor, dx * 6 * k, dy * 5 * k - 3 * k, dx * 2 * k, 0,
			0, 0, -dx * 11 * k, -dy * 11 * k + 5 * k);
		return;
	}
	local a = _mo.extra;
	local prep = _mo.kind == "wx_river_weight" ? 0.31 : 0.19;
	local end = prep + 0.28;
	local draw = _p < prep ? fx.easeOut(_p / prep) : (_p < end ? 1.0 - fx.easeOut((_p - prep) / (end - prep)) : 0.0);
	local hit = _p <= prep ? 0.0 : (_p < end ? 1.0 - draw : 1.0 - fx.easeOut((_p - end) / (1.0 - end)));
	local drive = a[2] * hit - a[1] * draw;
	local swing = _mo.kind == "wx_river_sweep" ? fx.arch01(_p) * (1.0 - _p * 2.0) * 34.0 : 0.0;
	local lift = a[3] * draw + a[4] * hit, arm = a[5] * (hit - draw * 0.52);
	fx.applyActorArticulatedOffset(_actor, dx * drive + _mo.px * swing, dy * drive + lift * 0.28 + _mo.py * swing,
		dx * drive * 0.11, lift * 0.10, dx * arm + _mo.px * swing, dy * arm + lift + _mo.py * swing, -dx * arm * 0.31, -hit * 3.0);
};
