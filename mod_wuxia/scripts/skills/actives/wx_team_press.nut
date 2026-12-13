// A setup costs some damage. On a follow-up, use the same opening as a
// normal hit, trading a fresh mark for a short-lived defensive disruption.
this.wx_team_press <- this.inherit("scripts/skills/actives/wx_move_base", {
	m = {},

	function create()
	{
		this.wx_move_base.create();
		::Wuxia.Teamwork.configure(this, "press");
		this.m.MinRange = 1;
		this.m.MaxRange = 1;
		this.m.WX_ChoreoID = "wx_team_press";
		this.m.WX_VfxBrush = "wx_vfx_05";
		this.m.SoundOnUse = ["sounds/combat/cleave_01.wav", "sounds/combat/cleave_02.wav"];
	}

	function getDescription() { return ::Wuxia.Teamwork.describe(this, "press"); }
	function wxHasRequiredWeapon() { return ::Wuxia.Teamwork.matches(this); }
	function wxFormatWeaponList() { return "须与传授此招的外功相合"; }
	function isUsable() { return !this.m.WX_Used && this.wx_move_base.isUsable(); }
	function onTurnStart() { this.m.WX_Used = false; }
	function onCombatStarted() { this.m.WX_Used = false; }
	function onCombatFinished() { this.m.WX_Used = false; }
	function onVerifyTarget( _originTile, _targetTile )
	{
		if (!this.skill.onVerifyTarget(_originTile, _targetTile) || !_targetTile.IsOccupiedByActor) return false;
		local foe = _targetTile.getEntity();
		return !this.getContainer().getActor().isAlliedWith(foe)
			&& (::Wuxia.Teamwork.hasOpening(foe) || ::Wuxia.Teamwork.canSetUp(this, _targetTile));
	}

	function onAnySkillUsed( _skill, _targetEntity, _properties )
	{
		if (_skill == this) _properties.DamageTotalMult *= 0.80;
	}

	function onUse( _user, _targetTile )
	{
		local foe = _targetTile.getEntity();
		local opening = foe.getSkills().getSkillByID("effects.wx_status_opening");
		local window = opening != null ? opening.m.WX_Window : null;
		this.m.WX_Used = true;
		::Wuxia.VFX.playSkillVfx(this, _user, _targetTile, this.m.WX_VfxBrush);
		local hit = this.attackEntity(_user, foe);
		if (!hit || !foe.isAlive()) return hit;
		if (window == null)
		{
			if (!::Wuxia.Teamwork.hasOpening(foe))
				this.wxApplyStatusToTarget(foe, "effects.wx_status_opening", "scripts/skills/effects/wx_status_opening");
		}
		else if (window.Spent && "Actor" in window && window.Actor == _user.getID() && window.Skill == this.getID())
		{
			this.wxApplyStatusToTarget(foe, "effects.wx_status_offbalance", "scripts/skills/effects/wx_status_offbalance");
			::Wuxia.VFX.playTriggerVfx(foe, "wx_vfx_05", null, 0, 0, 0.84);
		}
		return hit;
	}
});
