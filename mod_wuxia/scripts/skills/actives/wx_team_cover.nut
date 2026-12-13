this.wx_team_cover <- this.inherit("scripts/skills/actives/rotation", {
	m = {},

	function create()
	{
		this.rotation.create();
		::Wuxia.Teamwork.configure(this, "cover");
	}

	function getDescription() { return ::Wuxia.Teamwork.describe(this, "cover"); }
	function wxHasRequiredWeapon() { return ::Wuxia.Teamwork.matches(this); }
	function wxFormatWeaponList() { return "须与传授此招的外功相合"; }
	function isHidden() { return this.rotation.isHidden() || !this.wxHasRequiredWeapon(); }
	function isUsable() { return ::Wuxia.Teamwork.ready(this) && this.rotation.isUsable(); }
	function onTurnStart() { this.m.WX_Used = false; }
	function onCombatStarted() { this.m.WX_Used = false; }
	function onCombatFinished() { this.m.WX_Used = false; }
	function getTooltip() { return this.getDefaultUtilityTooltip(); }

	function onVerifyTarget( _originTile, _targetTile )
	{
		if (!this.rotation.onVerifyTarget(_originTile, _targetTile)) return false;
		if (!_targetTile.IsOccupiedByActor) return false;
		if (::Wuxia.Teamwork.beside(_targetTile.getEntity(), _targetTile, false)) return true;
		return ::Wuxia.Teamwork.tier(this) >= 2
			&& !::Wuxia.Teamwork.beside(this.getContainer().getActor(), _originTile, false);
	}

	function onUse( _user, _targetTile )
	{
		local ally = _targetTile.getEntity(), from = _user.getTile();
		local foe = ::Wuxia.Teamwork.distressed(ally) ? ::Wuxia.Teamwork.rescueNeighbour(_user, _targetTile, false) : null;
		local clear = foe != null && !::Wuxia.Teamwork.beside(_user, from, false);
		if (!this.rotation.onUse(_user, _targetTile)) return false;
		this.m.WX_Used = true;
		local saved = ::Wuxia.Teamwork.hasOpening(ally);
		if (saved)
		{
			ally.getSkills().removeByID("effects.wx_status_opening");
			if (_user.isPlayerControlled() && ::Tactical.EventLog != null)
				::Tactical.EventLog.log("【换位接阵】" + _user.getName() + "接住阵线，替" + ally.getName() + "化解了破绽。");
		}
		if (foe != null && (saved || clear))
		{
			::Wuxia.Mastery.recordRescue(_user, ally, foe.getName(), "cover");
			::Wuxia.Teamwork.offerReturn(_user, ally);
		}
		::Wuxia.Teamwork.motion("cover", from, _targetTile, saved);
		return true;
	}
});
