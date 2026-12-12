// Combat Status: 破绽 (Next incoming hit deals +15% damage, 1 turn)

this.wx_status_opening <- this.inherit("scripts/skills/skill", {
	m = {
		TurnsLeft = 1,
		WX_Window = null,
		WX_Incoming = null
	},

	function create()
	{
		this.m.ID = "effects.wx_status_opening";
		this.m.WX_Window = { Spent = false, Redeemed = false };
		this.m.Name = "破绽";
		this.m.Description = "下次攻击伤害提高 15%。伤甲也会耗掉破绽，空招和持续伤害不会。可让同伴用带「破绽引爆」的招式接手。";
		this.m.Icon = "skills/wx_status_opening.png";
		this.m.IconMini = "status_effect_78_mini";
		this.m.Type = this.Const.SkillType.StatusEffect;
		this.m.IsActive = false;
		this.m.IsStacking = false;
		this.m.IsRemovedAfterBattle = true;
	}

	function resetDuration( _turns = 1 )
	{
		this.m.WX_Window = { Spent = false, Redeemed = false };
		this.m.TurnsLeft = ::Math.max(this.m.TurnsLeft, _turns);
	}

	function onBeforeDamageReceived( _attacker, _skill, _hitInfo, _properties )
	{
		this.m.WX_Incoming = null;
		if (_attacker == null || _skill == null || !::Wuxia.hasMember(_skill, "isAttack") || !_skill.isAttack()
			|| _hitInfo == null || (_hitInfo.DamageRegular <= 0 && _hitInfo.DamageArmor <= 0)
			|| this.m.WX_Window.Spent) return;
		this.m.WX_Incoming = { Window = this.m.WX_Window, Actor = _attacker.getID(), Skill = _skill.getID() };
		_properties.DamageReceivedTotalMult *= 1.15;
	}

	function onDamageReceived( _attacker, _damageHitpoints, _damageArmor )
	{
		local incoming = this.m.WX_Incoming;
		this.m.WX_Incoming = null;
		if (incoming == null || _attacker == null || _attacker.getID() != incoming.Actor
			|| (_damageHitpoints <= 0 && _damageArmor <= 0)) return;
		incoming.Window.Actor <- incoming.Actor;
		incoming.Window.Skill <- incoming.Skill;
		incoming.Window.Spent = true;
		if (incoming.Window == this.m.WX_Window) this.removeSelf();
	}

	function onTurnEnd()
	{
		this.m.TurnsLeft -= 1;
		if (this.m.TurnsLeft <= 0) this.removeSelf();
	}
});
