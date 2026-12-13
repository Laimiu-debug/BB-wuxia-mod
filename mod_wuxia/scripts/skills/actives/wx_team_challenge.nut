this.wx_team_challenge <- this.inherit("scripts/skills/actives/taunt", {
	m = {},

	function create()
	{
		this.taunt.create();
		::Wuxia.Teamwork.configure(this, "challenge");
		this.m.MinRange = 1;
		this.m.MaxRange = 2;
	}

	function getMaxRange() { return ::Wuxia.Teamwork.tier(this) >= 2 ? 2 : 1; }
	function getDescription() { return ::Wuxia.Teamwork.describe(this, "challenge"); }
	function wxHasRequiredWeapon() { return ::Wuxia.Teamwork.matches(this); }
	function wxFormatWeaponList() { return "须与传授此招的外功相合"; }
	function isHidden() { return this.taunt.isHidden() || !this.wxHasRequiredWeapon(); }
	function isUsable() { return ::Wuxia.Teamwork.ready(this) && this.taunt.isUsable(); }
	function onTurnStart() { this.m.WX_Used = false; }
	function onCombatStarted() { this.m.WX_Used = false; }
	function onCombatFinished() { this.m.WX_Used = false; }
	function getTooltip() { return this.getDefaultUtilityTooltip(); }

	function onVerifyTarget( _originTile, _targetTile )
	{
		if (!this.taunt.onVerifyTarget(_originTile, _targetTile)) return false;
		return _originTile.getDistanceTo(_targetTile) <= this.getMaxRange() && ::Wuxia.Teamwork.engaged(this, _targetTile);
	}

	function onUse( _user, _targetTile )
	{
		local from = _user.getTile();
		local foe = _targetTile.getEntity();
		local ally = ::Wuxia.Teamwork.rescueNeighbour(_user, _targetTile, true);
		if (!this.taunt.onUse(_user, _targetTile)) return false;
		if (ally != null && foe.getSkills().hasSkill("effects.taunted"))
		{
			::Wuxia.Mastery.recordRescue(_user, ally, foe.getName(), "challenge");
			::Wuxia.Teamwork.offerReturn(_user, ally);
		}
		this.m.WX_Used = true;
		::Wuxia.Teamwork.motion("challenge", from, _targetTile);
		return true;
	}
});
