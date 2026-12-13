// One ordered list for the native number keys and the icons in the turn bar.
// Granting skills and learning manuals remain independent of this selection.
::Wuxia.ReadyMoves <- { Flag = "wx_ready_moves_v1" };

::Wuxia.ReadyMoves.preference <- function( _actor )
{
	if (_actor == null || !::Wuxia.hasMember(_actor, "getFlags")) return "";
	local f = _actor.getFlags();
	local raw = f != null && f.has(this.Flag) ? f.get(this.Flag) : "";
	return typeof raw == "string" ? raw : "";
};

::Wuxia.ReadyMoves.inBattle <- function()
{
	return ("Tactical" in getroottable()) && ::Tactical != null && ::Tactical.isActive();
};

::Wuxia.ReadyMoves.plan <- function( _actor, _actives )
{
	local cap = ::Wuxia.CraftBridge.MaxActiveHudSkills;
	local pref = this.preference(_actor), stamp = pref + ";";
	local items = [], basic = [], moves = [], byID = {}, selected = {}, visible = [];
	foreach (s in _actives)
	{
		if (s == null || !s.isActive() || s.isHidden() || s.isGarbage()) continue;
		local id = s.getID();
		if (id == null || id in byID) continue;
		byID[id] <- s;
		stamp += id + "|";
		if (id == "actives.wx_item_bag_gadget" || id == "actives.wx_item_tactical_powder") items.push(id);
		else if (id.find("actives.wx_") != 0) basic.push(id);
		else moves.push(id);
	}
	local slots = ::Math.min(moves.len(), ::Math.max(0, cap - items.len() - basic.len()));
	local push = function(id)
	{
		if (visible.len() >= cap || id in selected) return;
		selected[id] <- true;
		visible.push(byID[id]);
	};
	// A net or other urgent contextual action must still be reachable on an
	// unusually crowded vanilla/third party bar. Normal hotkey order stays fixed.
	if (basic.len() + items.len() > cap)
	{
		foreach (id in basic)
			if (id.find("break_free") != null || id.find("reload") != null) push(id);
		foreach (id in items) push(id);
	}
	foreach (id in basic) push(id);
	foreach (id in items) push(id);
	foreach (id in ::Wuxia.Slots.splitPipe(pref)) if (moves.find(id) != null) push(id);
	// Fill vacant positions from distinct disciplines first, so a new learn
	// cannot silently crowd out every movement, recovery or support option.
	local group = function(id)
	{
		foreach (key in ["qinggong_", "neigong_", "rally_", "tactics_", "shield_"])
			if (id.find("actives.wx_" + key) == 0) return key;
		if (id == "actives.wx_meditate") return "neigong_";
		return "attack";
	};
	local used = {};
	foreach (id in moves) if (id in selected) used[group(id)] <- true;
	foreach (id in moves)
	{
		local row = group(id);
		if (row in used) continue;
		used[row] <- true;
		push(id);
	}
	foreach (id in moves) push(id);
	return { Visible = visible, Selected = selected, Slots = slots, Moves = moves, Fixed = basic.len() + items.len(),
		Token = stamp, Count = byID.len(), Cap = cap };
};

::Wuxia.ReadyMoves.forActor <- function( _actor )
{
	return this.plan(_actor, _actor.getSkills().getAllSkillsOfType(::Const.SkillType.Active));
};

::Wuxia.ReadyMoves.set <- function( _actor, _token, _choices )
{
	if (this.inBattle()) return { Ok = false, Reason = "交手中不能更换出战招式。" };
	if (_actor == null || typeof _choices != "array" || typeof _token != "string")
		return { Ok = false, Reason = "请重新打开出战招式。" };
	local p = this.forActor(_actor);
	if (_token != p.Token || _choices.len() != p.Slots || p.Slots < 1 || p.Moves.len() <= p.Slots)
		return { Ok = false, Reason = "兵装或招式已经变化，请重新选择。" };
	local used = {}, pref = "";
	foreach (id in _choices)
	{
		if (typeof id != "string" || p.Moves.find(id) == null || id in used || id.find("|") != null)
			return { Ok = false, Reason = "所选招式重复或已不可用。" };
		used[id] <- true;
		pref += (pref == "" ? "" : "|") + id;
	}
	_actor.getFlags().set(this.Flag, pref);
	return { Ok = true };
};

if ("HooksMod" in ::Wuxia)
{
	::Wuxia.HooksMod.hook("scripts/skills/skill_container", function(q)
	{
		q.queryActives = @(__original) function()
		{
			local all = __original();
			if (all.len() <= ::Wuxia.CraftBridge.MaxActiveHudSkills || !::Wuxia.ReadyMoves.inBattle()) return all;
			local actor = this.getActor();
			if (actor == null || !actor.isPlayerControlled() || !this.hasSkill("special.wx_martial_container")) return all;
			return ::Wuxia.ReadyMoves.plan(actor, all).Visible;
		};
	});
}
