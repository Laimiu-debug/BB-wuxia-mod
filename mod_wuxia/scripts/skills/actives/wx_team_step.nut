this.wx_team_step <- this.inherit("scripts/skills/actives/footwork", {
	m = {},

	function create()
	{
		this.footwork.create();
		::Wuxia.Teamwork.configure(this, "step");
	}

	function getDescription() { return ::Wuxia.Teamwork.describe(this, "step"); }
	function wxHasRequiredWeapon() { return ::Wuxia.Teamwork.matches(this); }
	function wxFormatWeaponList() { return "须与传授此招的外功相合"; }
	function isHidden() { return this.footwork.isHidden() || !this.wxHasRequiredWeapon(); }
	function isUsable() { return ::Wuxia.Teamwork.ready(this) && this.footwork.isUsable(); }
	function onTurnStart() { this.m.WX_Used = false; }
	function onCombatStarted() { this.m.WX_Used = false; }
	function onCombatFinished() { this.m.WX_Used = false; }
	function getTooltip() { return this.getDefaultUtilityTooltip(); }

	function onVerifyTarget( _originTile, _targetTile )
	{
		if (!this.footwork.onVerifyTarget(_originTile, _targetTile)) return false;
		local actor = this.getContainer().getActor();
		if (!::Wuxia.Teamwork.beside(actor, _originTile, false)) return false;
		if (::Wuxia.Teamwork.beside(actor, _targetTile, true)) return true;
		local team = ::Wuxia.Teamwork;
		if (team.tier(this) < 2) return false;
		return (team.beside(actor, _originTile, true) && !team.beside(actor, _targetTile, false))
			|| team.flank(actor, _originTile, _targetTile) != null;
	}

	function onUse( _user, _targetTile )
	{
		local from = _user.getTile(), team = ::Wuxia.Teamwork;
		local line = team.tier(this) >= 2 ? team.flank(_user, from, _targetTile) : null;
		if (!this.footwork.onUse(_user, _targetTile)) return false;
		this.m.WX_Used = true;
		team.motion("step", from, _targetTile);
		if (line != null) team.offerExit(line);
		return true;
	}
});
