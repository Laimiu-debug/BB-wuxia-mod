// A rescued teammate can return the favour with one ordinary strike.
// No permanent actor reference, skill button, numerical aura or AP refund.
this.wx_guard_return <- this.inherit("scripts/skills/skill", {
	m = { WX_Guard = 0, WX_Name = "" },

	function create()
	{
		this.m.ID = "effects.wx_guard_return";
		this.m.Name = "回护";
		this.m.Icon = "skills/wx_seal_return.png";
		this.m.IconMini = "wx_seal_return_mini";
		this.m.Type = this.Const.SkillType.StatusEffect;
		this.m.IsActive = false;
		this.m.IsStacking = false;
		this.m.IsSerialized = false;
		this.m.IsRemovedAfterBattle = true;
	}

	function WX_Link( _guard )
	{
		this.m.WX_Guard = _guard.getID();
		this.m.WX_Name = _guard.getName();
		this.m.Description = this.m.WX_Name + "替你解了围。到你下次结束行动前，用单体普通攻击打伤贴着"
			+ this.m.WX_Name + "的敌人，若其仍站着且原本没有破绽，便可留一处破绽。只能回护一次，落空仍可再试。";
	}

	function onTurnEnd() { this.removeSelf(); }
});
