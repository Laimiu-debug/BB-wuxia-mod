// Worn over the lower edge of a coat. The source of truth is the current,
// effective martial slot. No equipment, extra skills, or persistent tier copy.
::Wuxia.Regalia <- {
	Styles = {
		crane = ["云鹤", "剑法", "云纹过江，白鹤振翅。"],
		wolf = ["朔狼", "刀法", "红绸束风，狼顾关山。"],
		lotus = ["金莲", "拳掌", "一拳收处，一朵莲开。"],
		dragon = ["游龙", "枪戟", "青鳞衔水，长虹入海。"],
		bamboo = ["青篁", "棍法", "空心藏节，霜雪难折。"],
		turtle = ["玄龟", "重兵", "铜钉如甲，脚下生根。"],
		moon = ["弦月", "短兵", "一弯冷月，出没无声。"],
		eagle = ["长鹰", "远射", "翎上有风，眼底千山。"],
		sun = ["赤日", "阳刚内功", "丹田一点，照彻长天。"],
		plum = ["雪梅", "阴柔内功", "雪里一枝，暗香入骨。"],
		deer = ["松鹿", "平和内功", "鹿过松间，足下不惊。"],
		snake = ["玄蛇", "奇门内功", "身藏九曲，伏而未发。"],
		swallow = ["掠燕", "轻功", "雨脚未落，燕过长街。"],
		mountain = ["叠嶂", "横练杂学", "千岩并立，守住一山。"]
	},
	Schools = {
		Sword = "crane", Cleaver = "wolf", Saber = "wolf", Fist = "lotus", Spear = "dragon", Polearm = "dragon",
		Staff = "bamboo", Hammer = "turtle", Flail = "turtle", Axe = "turtle", Mace = "turtle", Dagger = "moon",
		Throwing = "eagle", Bow = "eagle", Crossbow = "eagle", Firearm = "eagle"
	},
	Names = ["", "素绣", "铜章", "金错"]
};
local silk = ::Wuxia.Regalia;

silk.style <- function( _def )
{
	if (_def.Category == "neigong")
		return _def.Element == "yang" ? "sun" : _def.Element == "yin" ? "plum" : _def.Element == "evil" ? "snake" : "deer";
	if (_def.Category == "qinggong") return "swallow";
	if (_def.Category == "waigong")
		foreach (kind in _def.WeaponTypes)
			if (kind in this.Schools) return this.Schools[kind];
	return "mountain";
};

silk.mode <- function( _actor )
{
	local f = _actor.getFlags();
	return f.has("wx_silk_slot") ? f.getAsInt("wx_silk_slot") : -1;
};

// -1: follow the best developed active school. -2: show the plain coat.
// A pinned slot can temporarily be empty after a book is removed.
silk.choose <- function( _c, _mode )
{
	if (_c == null || _mode == -2) return null;
	local best = null, rank = 0;
	foreach (idx,slot in _c.m.Slots)
	{
		if (_mode >= 0 && idx != _mode) continue;
		if (slot.ManualID == null || slot.Tier < 1) continue;
		local d = ::Wuxia.Slots.getPracticedDef(_c,slot);
		if (d == null) continue;
		local score = slot.Tier * 4 + (d.Category == "waigong" ? 2 : d.Category == "neigong" ? 1 : 0);
		if (score <= rank) continue;
		rank = score;
		best = { idx = idx, key = this.style(d), tier = ::Math.min(3,slot.Tier), def = d };
	}
	return best;
};

silk.owner <- function( _actor )
{
	return _actor != null && ::Wuxia.hasMember(_actor,"isPlayerControlled") && _actor.isPlayerControlled()
		&& ::Wuxia.hasMember(_actor,"getFlags") && !("WX_Trial" in _actor.m) && !("WX_TrialCoat" in _actor.m)
		&& !("WX_Duel" in _actor.m) && !("WX_LineSign" in _actor.m);
};

silk.brush <- function( _actor, _map = false )
{
	if (!this.owner(_actor)) return "";
	local skills = _actor.getSkills();
	if (skills == null) return "";
	local c = skills.getSkillByID("special.wx_martial_container");
	local choice = this.choose(c,this.mode(_actor));
	return choice == null ? "" : (_map ? "wx_silk_map_" : "wx_silk_") + choice.key + "_" + choice.tier;
};

silk.refresh <- function( _actor )
{
	if (!this.owner(_actor) || !_actor.hasSprite("body") || !_actor.hasSprite("armor_upgrade_front")) return;
	if (!::Wuxia.Appearance.isEligibleHumanActor(_actor)) return;
	::Wuxia.Appearance.refreshActorSprites(_actor);
	if (!::Wuxia.Events.isWorldReady() || ::Wuxia.TileField.isLiveTactical()) return;
	local all = ::World.getPlayerRoster().getAll();
	if (all.len() > 0 && all[0].getID() == _actor.getID()) ::Wuxia.WorldVisuals.syncPlayerLeadAppearance();
};

silk.portrait <- function( _actor, _active = null )
{
	local layers = [], preview = false;
	// Return existing, visible artwork only. Previewing a locked tier on the
	// paper figure never temporarily equips it, even for the selected character.
	foreach (layer in ["body","tattoo_body","surcoat","armor_upgrade_back","head","tattoo_head","beard","hair","helmet"])
	{
		if (!_actor.hasSprite(layer)) continue;
		local part = _actor.getSprite(layer);
		if (!part.Visible || !part.HasBrush) continue;
		local name = part.getBrush().Name;
		if (name.find("wx_") != 0) continue;
		if (layer == "body") preview = true;
		layers.push(name);
	}
	local sash = _active != null ? _active.key + "_" + _active.tier : null;
	return { layers = layers, preview = preview, sash = sash };
};

silk.figure <- function( _actor )
{
	local c = _actor.getSkills().getSkillByID("special.wx_martial_container");
	return this.portrait(_actor,this.choose(c,this.mode(_actor)));
};

silk.page <- function( _actor, _c )
{
	local mode = this.mode(_actor), active = this.choose(_c,mode), autoChoice = this.choose(_c,-1);
	local list = [];
	foreach (i,s in _c.m.Slots)
	{
		local row = this.choose(_c,i);
		if (row == null) continue;
		local style = this.Styles[row.key];
		list.push({ slot = i, key = row.key, tier = row.tier, school = style[1], title = style[0], verse = style[2],
			name = row.def.Name, id = row.def.ID, xp = s.Exp, goal = ::Wuxia.Mastery.getNextTierExpNeeded(s),
			fragment = s.IsFragment, focus = active != null && active.idx == i });
	}
	local portrait = this.portrait(_actor,active), preview = portrait.preview;
	return { options = list, layers = portrait.layers, mode = mode, chosen = active != null ? active.idx : -1,
		autoSlot = autoChoice != null ? autoChoice.idx : -1, preview = preview,
		canWear = this.owner(_actor) && _actor.hasSprite("armor_upgrade_front") && preview,
		locked = ::Wuxia.ReadyMoves.inBattle() };
};

silk.wear <- function( _actor, _idx, _id )
{
	if (!this.owner(_actor) || !_actor.isAlive() || ::Wuxia.ReadyMoves.inBattle()) return null;
	local c = _actor.getSkills().getSkillByID("special.wx_martial_container");
	if (c == null || _idx < -2 || _idx >= c.m.Slots.len()) return null;
	local row = this.choose(c,_idx);
	if (_idx >= 0 && (row == null || _id != row.def.ID)) return null;
	_actor.getFlags().set("wx_silk_slot",_idx);
	this.refresh(_actor);
	::Wuxia.UI.playShowcaseSound(row != null && row.tier == 3 ? "wx_silk_master" : "wx_silk_knot");
	if (_idx == -2) return "收起武绦，仍穿原来的衣甲。";
	local mark = row == null ? "" : this.Styles[row.key][0] + " · " + this.Names[row.tier];
	return _idx == -1 ? "随功换绦，当前" + (mark == "" ? "尚未配功" : mark) + "。" : "系上" + mark + "，往后跟随这个功法位。";
};
