// A call, not a projectile. It can help an adjacent ally without a shot roll.
this.wx_team_signal <- this.inherit("scripts/skills/skill", {
	m = {},

	function create()
	{
		::Wuxia.Teamwork.configure(this, "signal");
		this.m.Type = this.Const.SkillType.Active;
		this.m.Order = this.Const.SkillOrder.UtilityTargeted;
		this.m.IsActive = true;
		this.m.IsAttack = false;
		this.m.IsTargeted = true;
		this.m.IsTargetingActor = true;
		this.m.IsVisibleTileNeeded = true;
		this.m.IsIgnoredAsAOO = true;
		this.m.MinRange = 2;
		this.m.MaxRange = 5;
		this.m.MaxLevelDifference = 4;
	}

	function getDescription() { return ::Wuxia.Teamwork.describe(this, "signal"); }
	function wxHasRequiredWeapon() { return ::Wuxia.Teamwork.matches(this); }
	function wxFormatWeaponList() { return "须与传授此招的外功相合"; }
	function isHidden() { return this.skill.isHidden() || !this.wxHasRequiredWeapon(); }
	function isUsable() { return ::Wuxia.Teamwork.ready(this) && this.skill.isUsable(); }
	function onTurnStart() { this.m.WX_Used = false; }
	function onCombatStarted() { this.m.WX_Used = false; }
	function onCombatFinished() { this.m.WX_Used = false; }
	function getTooltip() { return this.getDefaultUtilityTooltip(); }

	function onVerifyTarget( _originTile, _targetTile )
	{
		return this.skill.onVerifyTarget(_originTile, _targetTile)
			&& ::Wuxia.Teamwork.canSetUp(this, _targetTile)
			&& !::Wuxia.Teamwork.hasOpening(_targetTile.getEntity());
	}

	function onUse( _user, _targetTile )
	{
		local foe = _targetTile.getEntity();
		if (::Wuxia.Teamwork.hasOpening(foe)) return false;
		this.m.WX_Used = true;
		::Wuxia.Teamwork.leaveOpening(_user, foe);
		::Wuxia.Teamwork.motion("signal", _user.getTile(), _targetTile);
		return true;
	}
});
