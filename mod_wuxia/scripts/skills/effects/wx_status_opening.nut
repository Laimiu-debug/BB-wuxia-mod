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
		this.m.Description = "此人本回合结束时收势。在此之前，下一次对他造成气血或护甲损失的攻击伤害提高 15%。落空和持续伤害不会消耗破绽。";
		this.m.Icon = "skills/wx_seal_opening.png";
		this.m.IconMini = "wx_seal_opening_mini";
		this.m.Type = this.Const.SkillType.StatusEffect;
		this.m.IsActive = false;
		this.m.IsStacking = false;
		this.m.IsRemovedAfterBattle = true;
	}

	function onAdded()
	{
		if ("BattleSound" in ::Wuxia && this.getContainer() != null)
			::Wuxia.BattleSound.actor(this.getContainer().getActor(), "wx_open", 0.52);
	}

	function resetDuration( _turns = 1 )
	{
		this.m.WX_Window = { Spent = false, Redeemed = false };
		this.m.TurnsLeft = ::Math.max(this.m.TurnsLeft, _turns);
	}

	function WX_credit( _actor, _target )
	{
		// No actor references across turns and no names revealed through fog.
		if (_actor == null || !::Wuxia.TileField.isLiveTactical() || !::Wuxia.isOnMap(_actor)
			|| !::Wuxia.isOnMap(_target) || !_actor.getTile().IsVisibleForPlayer
			|| !_target.getTile().IsVisibleForPlayer || !_actor.isPlayerControlled()) return;
		this.m.WX_Window.SourceID <- _actor.getID();
		this.m.WX_Window.SourceName <- _actor.getName();
		if ("EventLog" in ::Tactical && ::Tactical.EventLog != null)
			::Tactical.EventLog.log("【留破绽】" + _actor.getName() + "破了" + _target.getName() + "的架势。敌人回合结束前，下一击伤害提高 15%。");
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
		local target = this.getContainer() != null ? this.getContainer().getActor() : null;
		if (incoming.Window == this.m.WX_Window) this.removeSelf();
		if ("SourceID" in incoming.Window && incoming.Window.SourceID != incoming.Actor
			&& ::Wuxia.TileField.isLiveTactical() && ::Wuxia.isOnMap(_attacker) && _attacker.isPlayerControlled()
			&& target != null)
		{
			if (::Wuxia.isOnMap(target) && target.getTile().IsVisibleForPlayer && _attacker.getTile().IsVisibleForPlayer)
			{
				::Wuxia.Mastery.recordHandoff(incoming.Window, _attacker, target);
				if ("RiverForms" in ::Wuxia) ::Wuxia.RiverForms.response(target.getTile(), "pair", _attacker);
				if ("BattleSound" in ::Wuxia) ::Wuxia.BattleSound.actor(target, "wx_follow", 0.52);
				if ("EventLog" in ::Tactical && ::Tactical.EventLog != null)
					::Tactical.EventLog.log("【接招】" + _attacker.getName() + "接上" + incoming.Window.SourceName
						+ "的攻势，用掉了" + target.getName() + "的破绽。");
			}
		}
	}

	function onTurnEnd()
	{
		this.m.TurnsLeft -= 1;
		if (this.m.TurnsLeft <= 0) this.removeSelf();
	}
});
