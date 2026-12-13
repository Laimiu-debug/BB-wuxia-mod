// Mastery Manager: exp accumulation, requirement validation, 3-tier breakthroughs, pill infusion

::Wuxia.Mastery.getActorBaseStat <- function( _actor, _statKey )
{
	if (_actor == null) return 0;
	local b = _actor.getBaseProperties();
	if (b == null) return 0;
	if (::Wuxia.hasMember(b, _statKey)) return b[_statKey];
	return 0;
};

::Wuxia.Mastery.checkRequirements <- function( _actor, _manualDef )
{
	if (_manualDef == null || !("Requirements" in _manualDef))
		return { Met = true, Missing = [] };

	local missing = [];
	local statLabels = {
		Hitpoints     = "气血",
		Bravery       = "定力",
		Stamina       = "内息",
		Initiative    = "身法",
		MeleeSkill    = "武艺",
		RangedSkill   = "射艺",
		MeleeDefense  = "招架",
		RangedDefense = "避暗"
	};

	foreach (k, reqVal in _manualDef.Requirements)
	{
		if (k == "MinStarsOnAny")
		{
			local maxStar = 0;
			if (::Wuxia.Appearance.hasMember(_actor, "m") && ::Wuxia.Appearance.hasMember(_actor.m, "Talents"))
			{
				foreach (st in _actor.m.Talents)
				{
					if (st > maxStar) maxStar = st;
				}
			}
			if (maxStar < reqVal)
				missing.push("任意根骨需 ≥ " + reqVal + "★");
		}
		else
		{
			local cur = ::Wuxia.Mastery.getActorBaseStat(_actor, k);
			if (cur < reqVal)
			{
				local lbl = (k in statLabels) ? statLabels[k] : k;
				missing.push(lbl + "需 ≥ " + reqVal + "（当前 " + cur + "）");
			}
		}
	}

	return {
		Met = missing.len() == 0,
		Missing = missing
	};
};

::Wuxia.Mastery.getNextTierExpNeeded <- function( _slot )
{
	if (_slot == null || _slot.ManualID == null || _slot.Tier <= 0) return 0;
	local def = ::Wuxia.Slots.getManualDef(_slot.ManualID);
	if (def == null) return 0;
	if (_slot.IsFragment) return 0; // Fragment-learned manuals cap at Tier 1
	if (_slot.Tier >= def.Levels.len()) return 0;
	return def.Levels[_slot.Tier].ExpNeeded;
};

::Wuxia.Mastery.tryAdvanceSlot <- function( _actor, _slotIndex )
{
	local c = ::Wuxia.Slots.getContainer(_actor);
	if (c == null || _slotIndex < 0 || _slotIndex >= c.m.Slots.len())
		return { Advanced = false, BlockedByReq = false, Missing = [] };

	local slot = c.m.Slots[_slotIndex];
	if (slot.ManualID == null || slot.Tier <= 0 || slot.IsFragment)
		return { Advanced = false, BlockedByReq = false, Missing = [] };

	local def = ::Wuxia.Slots.getPracticedDef(c, slot);
	if (def == null || slot.Tier >= def.Levels.len())
		return { Advanced = false, BlockedByReq = false, Missing = [] };

	local needed = def.Levels[slot.Tier].ExpNeeded;
	if (slot.Exp < needed)
		return { Advanced = false, BlockedByReq = false, Missing = [] };

	// Gate Tier 3 (Grandmaster breakthrough) behind Requirements
	local nextTier = slot.Tier + 1;
	if (nextTier >= 3)
	{
		local reqCheck = ::Wuxia.Mastery.checkRequirements(_actor, def);
		if (!reqCheck.Met)
		{
			slot.Exp = needed; // Hold at cap until requirements are met
			c.syncSlotToLearned(_slotIndex);
			return { Advanced = false, BlockedByReq = true, Missing = reqCheck.Missing };
		}
	}

	slot.Exp -= needed;
	slot.Tier = nextTier;
	c.syncSlotToLearned(_slotIndex);

	// Grant one-time unique mastery rewards (e.g. Taixu Zhenjing Tier 3 Wash Chance)
	local lvlData = def.Levels[slot.Tier - 1];
	if ("GrantWashChance" in lvlData.Flags && lvlData.Flags.GrantWashChance > 0)
	{
		if (!(def.ID in c.m.UsedUniqueEffects))
		{
			c.m.UsedUniqueEffects[def.ID] <- true;
			c.m.PendingWashChances += lvlData.Flags.GrantWashChance;
		}
	}

	c.syncGrantedSkills();
	_actor.getSkills().update();

	return { Advanced = true, NewTier = slot.Tier, ManualName = def.Name, BlockedByReq = false, Missing = [] };
};

::Wuxia.Mastery.applyMasteryBonus <- function( _amount, _bonus )
{
	return _bonus > 0.001 ? ::Math.max(_amount + 1, ::Math.round(_amount * (1.0 + _bonus)).tointeger()) : _amount;
};

// Paid lessons and consumables stop at the last usable point. Ordinary
// practice and old saves retain their original overflow behaviour.
::Wuxia.Mastery.remainingLessonExp <- function( _slot, _def )
{
	local remaining = -_slot.Exp;
	for (local i = _slot.Tier; i < _def.Levels.len(); ++i)
		remaining += _def.Levels[i].ExpNeeded;
	return ::Math.max(0, remaining);
};

::Wuxia.Mastery.addExpToSlot <- function( _actor, _slotIndex, _amount, _limitToUsable = false )
{
	if (_amount <= 0) return { Advanced = false };
	local c = ::Wuxia.Slots.getContainer(_actor);
	if (c == null || _slotIndex < 0 || _slotIndex >= c.m.Slots.len())
		return { Advanced = false };

	local slot = c.m.Slots[_slotIndex];
	if (slot.ManualID == null || slot.Tier <= 0 || slot.IsFragment)
		return { Advanced = false };

	local def = ::Wuxia.Slots.getPracticedDef(c, slot);
	if (def == null || slot.Tier >= def.Levels.len())
		return { Advanced = false };

	local previousExp = slot.Exp;
	local spentOnBreakthroughs = 0;
	local bonus = ("Traits" in ::Wuxia) ? ::Wuxia.Traits.getMasteryBonusMult(_actor, def) : 0.0;
	local effAmount = ::Wuxia.Mastery.applyMasteryBonus(_amount, bonus);
	if (_limitToUsable) effAmount = ::Math.min(effAmount, this.remainingLessonExp(slot,def));
	if (effAmount <= 0) return { Advanced = false, ExpGained = 0 };
	slot.Exp += effAmount;
	c.syncSlotToLearned(_slotIndex);

	local result = { Advanced = false, NewTier = slot.Tier, BlockedByReq = false, Missing = [], ExpGained = 0 };
	// Allow chained advances if a huge pill/battle burst crosses a threshold
	local guard = 0;
	while (guard < 3)
	{
		guard = ++guard;
		local step = ::Wuxia.Mastery.tryAdvanceSlot(_actor, _slotIndex);
		if (step.Advanced)
		{
			result.Advanced = true;
			result.NewTier = step.NewTier;
			spentOnBreakthroughs += def.Levels[step.NewTier - 1].ExpNeeded;
		}
		else
		{
			result.BlockedByReq = step.BlockedByReq;
			result.Missing = step.Missing;
			break;
		}
	}
	result.ExpGained = slot.Exp + spentOnBreakthroughs - previousExp;
	return result;
};

// Backward-compatible alias used by Sanctum Elder Empowerment & Tea Sparring
::Wuxia.Mastery.addSlotExp <- ::Wuxia.Mastery.addExpToSlot;

// Record eligibility at deployment and actual use, never by inspecting
// end-of-battle equipment alone. Keep only IDs, not item or actor references.
::Wuxia.Mastery.notePractice <- function( _actor, _skillID = null, _isAttack = false )
{
	local items = ::Wuxia.hasMember(_actor, "getItems") ? _actor.getItems() : null;
	local hand = items != null ? items.getItemAtSlot(::Const.ItemSlot.Mainhand) : null;
	local c = ::Wuxia.Slots.getContainer(_actor);
	if (c == null) return;
	local notes = _actor.m.WX_BattlePractice, credited = null;
	foreach (slot in c.m.Slots)
	{
		if (slot.ManualID == null || slot.IsFragment || slot.Tier <= 0) continue;
		local def = ::Wuxia.Slots.getPracticedDef(c, slot);
		if (def == null || slot.Tier >= def.Levels.len()) continue;
		if (def.Category == "waigong" && !::Wuxia.CombatRules.matchesWeapon(hand, def.WeaponTypes)) continue;
		local grants = false;
		if (_skillID != null)
		{
			foreach (id in def.Levels[slot.Tier - 1].GrantSkills)
				if (id == _skillID || "actives." + id == _skillID) { grants = true; break; }
			if (!grants && !_isAttack) continue;
		}
		if (!(def.ID in notes)) notes[def.ID] <- { Uses = {}, Bonus = 0, Shared = "" };
		// One activation can belong to only one slot. The first equipped
		// provider still in training wins. Repeated uses retain the 18 cap.
		if (!grants) continue;
		local note = notes[def.ID];
		if (credited != null) { note.Shared = credited; continue; }
		credited = def.Name;
		local n = _skillID in note.Uses ? note.Uses[_skillID] + 1 : 1;
		note.Uses[_skillID] <- n;
		note.Bonus = ::Math.max(note.Bonus, ::Math.min(18, 8 + n * 4));
	}
};

::Wuxia.Mastery.resetBattleSkillUses <- function( _actor )
{
	if (_actor == null || !::Wuxia.hasMember(_actor, "m") || _actor.m == null) return;
	_actor.m.WX_BattleUsedSkills <- {};
	_actor.m.WX_BattlePractice <- {};
	_actor.m.WX_PracticePaid <- false;
	_actor.m.WX_PracticeAttacked <- false;
	this.notePractice(_actor);
};

::Wuxia.Mastery.recordSkillUse <- function( _actor, _skillID, _isAttack = false )
{
	if (_actor == null || _skillID == null || _skillID == "" || !::Wuxia.hasMember(_actor, "m") || _actor.m == null) return;
	if ("WX_PracticePaid" in _actor.m && _actor.m.WX_PracticePaid) return;
	if (!("WX_BattlePractice" in _actor.m)) this.resetBattleSkillUses(_actor);
	if (_isAttack) _actor.m.WX_PracticeAttacked <- true;
	local used = _actor.m.WX_BattleUsedSkills;
	used[_skillID] <- _skillID in used ? used[_skillID] + 1 : 1;
	this.notePractice(_actor, _skillID, _isAttack);
};

// World encounters supply Parties. Snapshot hostile strength before losses
// change their troop lists. Never count the same party twice or include allies.
::Wuxia.Mastery.contactStrength <- function( _sp )
{
	if (_sp == null) return null;
	local many = "Parties" in _sp && typeof _sp.Parties == "array" && _sp.Parties.len() > 0;
	local parties = many ? _sp.Parties : ("Party" in _sp ? [_sp.Party] : []);
	local seen = {}, total = 0;
	foreach (p in parties)
	{
		if (p == null || !::Wuxia.hasMember(p, "getStrength")) continue;
		if (::Wuxia.hasMember(p, "isAlliedWithPlayer") ? p.isAlliedWithPlayer() : many) continue;
		local id = ::Wuxia.hasMember(p, "getID") ? p.getID() : p;
		if (id in seen) continue;
		seen[id] <- true;
		local n = p.getStrength();
		if ((typeof n == "integer" || typeof n == "float") && n > 0) total += n;
	}
	return total > 0 ? total : null;
}

// Tactical.State is a native WeakTableRef. Its "m" is readable through
// delegation even when the Squirrel "in" operator reports false.
::Wuxia.Mastery.battleState <- function()
{
	if (!("Tactical" in getroottable()) || ::Tactical == null || !("State" in ::Tactical)
		|| ::Tactical.State == null || !::Wuxia.hasMember(::Tactical.State, "m")) return null;
	return ::Tactical.State.m;
}

// A partner can earn the same personal credit as a finisher. Anonymous
// contributions (ordinary hits or blocks) keep their existing calculation.
// All keys are tactical entity IDs and go away with the battle report.
::Wuxia.Mastery.creditPartner <- function( _report, _id, _subjectID )
{
	local deeds = _report.TeamCredit;
	if (!(_id in deeds)) deeds[_id] <- {};
	deeds[_id][_subjectID] <- true;
};

::Wuxia.Mastery.teamCredit <- function( _actor )
{
	local report = this.openingReport();
	if (report == null || _actor == null || !(_actor.getID() in report.TeamCredit)) return 0;
	return ::Math.min(18, report.TeamCredit[_actor.getID()].len() * 5);
};

::Wuxia.Mastery.computeBaseBattleExp <- function( _actor, _receipt = null )
{
	local baseExp = 28, personal = 0;
	local m = this.battleState();
	local sp = m != null && "StrategicProperties" in m ? m.StrategicProperties : null;
	if (sp != null)
	{
		local str = "WX_EnemyStrength" in m ? m.WX_EnemyStrength : this.contactStrength(sp);
		if (str != null)
		{
			if (str >= 420) baseExp = 68;
			else if (str >= 280) baseExp = 52;
			else if (str >= 160) baseExp = 40;
			else if (str >= 90) baseExp = 32;
			else baseExp = 24;
		}
		if ("IsBossFight" in sp && sp.IsBossFight) baseExp += 18;
		if ("LocationTemplate" in sp && sp.LocationTemplate != null) baseExp += 8;
	}

	if (m != null && _actor != null && ::Wuxia.hasMember(_actor, "m") && "CombatStats" in _actor.m && _actor.m.CombatStats != null)
	{
		local stats = _actor.m.CombatStats;
		local kills = "Kills" in stats ? stats.Kills : 0;
		local dmg = "DamageDealtHitpoints" in stats ? stats.DamageDealtHitpoints : 0;
		local taken = "DamageReceivedHitpoints" in stats ? stats.DamageReceivedHitpoints : 0;
		personal = ::Math.min(18, kills * 5 + (dmg >= 120 ? 5 : 0) + (taken >= 30 ? 4 : 0));
	}

	// ShanHai Apex Boss fight global bonus
	if ("World" in getroottable() && ::World != null && ("Flags" in ::World) && ::World.Flags != null && ::World.Flags.get("wx_last_battle_shanhai_boss"))
	{
		baseExp += 28;
	}

	local credit = this.teamCredit(_actor);
	local earned = ::Math.min(95, baseExp + ::Math.max(credit,personal));
	if (_receipt != null && earned > baseExp + personal)
		_receipt.Team <- earned - baseExp - personal;
	return ::Math.max(20, earned);
};

// One actual hit joins two different visible, player-controlled actors.
// Keep the first partnership for teaching. The additional practice does
// not transfer a kill, grant character XP or change combat damage.
::Wuxia.Mastery.openingReport <- function( _create = false )
{
	local m = this.battleState();
	if (m == null) return null;
	if (!("WX_SharedOpenings" in m) || m.WX_SharedOpenings == null)
	{
		if (!_create) return null;
		m.WX_SharedOpenings <- { Total = 0, First = "", Openers = {}, Followers = {}, Pairs = {}, Guards = {}, Helped = {}, TeamCredit = {} };
	}
	return m.WX_SharedOpenings;
};

// First partnership per person, not first partnership for the entire party.
// A second pair of actors can remember their own moment in the same battle.
::Wuxia.Mastery.keepPair <- function( _page, _lead, _follow, _enemy, _kind, _line )
{
	if (++_page.Total == 1) _page.First = _line;
	::Wuxia.OldFriends.record(_page,_lead,_follow,_enemy,_kind);
	if (_lead in _page.Pairs || _follow in _page.Pairs) return;
	local pair = { Lead = _lead, Follow = _follow, Against = _enemy, Kind = _kind, Mark = 0 };
	_page.Pairs[_lead] <- pair;
	_page.Pairs[_follow] <- pair;
};

::Wuxia.Mastery.recordRescue <- function( _guard, _ally, _enemy, _kind )
{
	if (_guard == null || _ally == null || _enemy == null || !_guard.isPlayerControlled()
		|| !_ally.isPlayerControlled() || _guard.getID() == _ally.getID()) return;
	local page = this.openingReport(true);
	if (page == null) return;
	::Wuxia.Wayfarers.deed("monk", _guard);
	local a = _guard.getID(), b = _ally.getID(), who = _guard.getName(), friend = _ally.getName();
	local action = _kind == "cover" ? "换位" : (_kind == "step" ? "侧身掩退" : "叫阵");
	this.keepPair(page, a, b, _enemy, _kind, who + action + "替" + friend + "解围");
	if (!(a in page.Guards)) page.Guards[a] <- { Count = 0, Name = friend, Action = action };
	if (!(b in page.Helped)) page.Helped[b] <- { Count = 0, Name = who, Action = action };
	this.creditPartner(page, a, b);
	++page.Guards[a].Count;
	++page.Helped[b].Count;
};

::Wuxia.Mastery.recordHandoff <- function( _window, _attacker, _target )
{
	if (!_window.Spent || !("SourceID" in _window) || _window.SourceID == _attacker.getID()
		|| "WX_Recorded" in _window) return;
	local report = this.openingReport(true);
	if (report == null) return;
	_window.WX_Recorded <- true;
	::Wuxia.Wayfarers.deed("ember", _attacker);
	local a = _window.SourceID, b = _attacker.getID(), who = _window.SourceName;
	local ally = _attacker.getName(), opponent = _target.getName();
	this.keepPair(report, a, b, opponent, "strike", who + "留破绽，" + ally + "接招");
	if (!(a in report.Openers)) report.Openers[a] <- { Count = 0, Ally = ally, Target = opponent };
	if (!(b in report.Followers)) report.Followers[b] <- { Count = 0, Ally = who, Target = opponent };
	// Swapping roles on the same enemy never creates a second award.
	this.creditPartner(report, a, _target.getID());
	this.creditPartner(report, b, _target.getID());
	++report.Openers[a].Count;
	++report.Followers[b].Count;
};

// On a real campaign only, give the two participants opposite halves
// of a single matching mark. Their names, IDs and the combat map need
// not survive a reload. A new first pairing replaces an old one.
::Wuxia.Mastery.rememberPair <- function( _actor )
{
	local page = this.openingReport();
	::Wuxia.OldFriends.remember(_actor,page);
	if (page == null || !(_actor.getID() in page.Pairs) || !::Wuxia.hasMember(_actor, "getFlags")) return;
	local id = _actor.getID(), pair = page.Pairs[id];
	if (::Tactical.State.isScenarioMode() || !::Wuxia.hasWorldField("Flags")) return;
	local flags = _actor.getFlags();
	if (flags == null) return;
	if (pair.Mark == 0)
	{
		local world = ::World.Flags;
		pair.Mark = world.has("wx_lesson_number") ? world.getAsInt("wx_lesson_number") + 1 : 1;
		world.set("wx_lesson_number", pair.Mark);
	}
	flags.set("wx_lesson_pair", id == pair.Lead ? pair.Mark : -pair.Mark);
	flags.set("wx_lesson_rival", pair.Against);
	flags.set("wx_lesson_scene", pair.Kind);
};

// A single journal note follows the matching pair across saves. Both
// names come from the present roster, even if someone was renamed.
::Wuxia.Mastery.lessonMark <- function( _actor )
{
	local f = ::Wuxia.hasMember(_actor, "getFlags") ? _actor.getFlags() : null;
	return f != null && f.has("wx_lesson_pair") ? f.getAsInt("wx_lesson_pair") : 0;
};

::Wuxia.Mastery.pendingLesson <- function( _actor )
{
	local mark = this.lessonMark(_actor);
	if (!mark || !::Wuxia.hasWorldField("Flags")) return "";
	foreach (mate in ::Wuxia.Events.getAliveBros())
	{
		if (this.lessonMark(mate) != -mark) continue;
		local f = _actor.getFlags();
		local against = f.has("wx_lesson_rival") ? f.get("wx_lesson_rival") : "旧敌";
		local memory = mark > 0 ? "你留了破绽，" + mate.getName() + "接得正好。"
			: mate.getName() + "留了破绽，你接得正好。";
		local scene = f.has("wx_lesson_scene") ? f.get("wx_lesson_scene") : "strike";
		if (scene == "cover" || scene == "challenge" || scene == "step")
		{
			local how = scene == "cover" ? "换位" : (scene == "step" ? "绕后" : "叫阵");
			memory = mark > 0 ? "你" + how + "替" + mate.getName() + "解了围。" : mate.getName() + how + "替你解了围。";
		}
		return "对阵" + against + "那回，" + memory
			+ "可在茶座或山门合练。若同伴能传你入门功法，点空着的内外功槽便可受教。";
	}
	return "";
};

::Wuxia.Mastery.handoffLines <- function( _actor )
{
	local report = this.openingReport(), lines = [];
	if (report == null) return lines;
	local id = _actor.getID();
	if (id in report.Guards)
	{
		local act = report.Guards[id];
		lines.push("替同伴解围 " + act.Count + " 次。" + (act.Count > 1 ? "头一次，" : "") + "你" + act.Action + "护住了" + act.Name + "。");
	}
	if (id in report.Helped)
	{
		local act = report.Helped[id];
		lines.push(act.Name + "曾" + act.Action + "替你解围。");
	}
	if (id in report.Openers)
	{
		local hit = report.Openers[id];
		lines.push("同伴接招 " + hit.Count + " 次。" + (hit.Count > 1 ? "头一次，" : "")
			+ "你让" + hit.Target + "露出破绽，" + hit.Ally + "紧跟着击中了对方。");
	}
	if (id in report.Followers)
	{
		local hit = report.Followers[id];
		lines.push("接应同伴 " + hit.Count + " 次。" + (hit.Count > 1 ? "头一次，" : "")
			+ hit.Ally + "破了" + hit.Target + "的架势，你趁势命中。");
	}
	return lines;
};

if ("HooksMod" in ::Wuxia)
{
	::Wuxia.HooksMod.hook("scripts/states/tactical_state", function(q)
	{
		q.setStrategicProperties = @(__original) function( _p )
		{
			local ret = __original(_p);
			this.m.WX_EnemyStrength <- ::Wuxia.Mastery.contactStrength(this.m.StrategicProperties);
			return ret;
		};

		q.onFinish = @(__original) function()
		{
			if ("WX_EnemyStrength" in this.m) delete this.m.WX_EnemyStrength;
			if ("WX_SharedOpenings" in this.m) this.m.WX_SharedOpenings = null;
			if ("WX_ReturnMusic" in this.m) delete this.m.WX_ReturnMusic;
			return __original();
		};
	});
}

// An immediate withdrawal is not a practice session. Keep credit for actual
// attacks (including misses), absorbing blows and party XP on a fighting retreat.
::Wuxia.Mastery.foughtBeforeRetreat <- function( _actor )
{
	if ("WX_PracticeAttacked" in _actor.m && _actor.m.WX_PracticeAttacked) return true;
	if (this.teamCredit(_actor) > 0) return true;
	if (!("CombatStats" in _actor.m) || _actor.m.CombatStats == null) return false;
	local stats = _actor.m.CombatStats;
	foreach (key in ["Kills", "XPGained", "DamageReceivedHitpoints", "DamageReceivedArmor", "DamageDealtHitpoints", "DamageDealtArmor"])
		if (key in stats && stats[key] > 0) return true;
	return false;
}

::Wuxia.Mastery.awardPostBattleExp <- function( _actor, _retreated = false )
{
	local c = ::Wuxia.Slots.getContainer(_actor);
	if (c == null) return;

	if ("WX_PracticePaid" in _actor.m && _actor.m.WX_PracticePaid) return;
	if (!("WX_BattlePractice" in _actor.m)) this.resetBattleSkillUses(_actor);
	_actor.m.WX_PracticePaid = true;
	// A session-only receipt. Never persist references to a battle or actor.
	local report = {};
	_actor.m.WX_LastPractice <- report;
	_actor.m.WX_LastHandoffs <- this.handoffLines(_actor);
	this.rememberPair(_actor);
	local notes = _actor.m.WX_BattlePractice;
	local withdrewEarly = _retreated && !this.foughtBeforeRetreat(_actor);
	local receipt = {};
	local baseGain = withdrewEarly ? 0 : this.computeBaseBattleExp(_actor, receipt);
	_actor.m.WX_PracticeTeam <- "Team" in receipt ? receipt.Team : 0;
	_actor.m.WX_LastPracticeBase <- baseGain;
	local sk = (::Wuxia.hasMember(_actor, "getSkills")) ? _actor.getSkills() : null;

	// 1. Pill Tihu buff multiplier
	local mult = 1.0;
	local pBuff = sk != null ? sk.getSkillByID("effects.wx_pill_battle_buff") : null;
	if (pBuff != null && ("HasTihu" in pBuff.m) && pBuff.m.HasTihu)
	{
		local sc = (("PotencyScalePct" in pBuff.m) ? pBuff.m.PotencyScalePct : 100) / 100.0;
		mult += 0.50 * sc;
	}
	else if (("WX_TihuMasteryMult" in _actor.m) && _actor.m.WX_TihuMasteryMult > 1.0)
	{
		mult += (_actor.m.WX_TihuMasteryMult - 1.0);
	}
	if ("WX_TihuMasteryMult" in _actor.m)
		_actor.m.WX_TihuMasteryMult = 1.0;

	// 2. Town Training Hall (`effects.trained` -> 演武木人馆) grants +45% martial mastery XP
	//    (also honors `WX_HadTrainedThisBattle` when a 1-battle training buff just expired in `onCombatFinished`!)
	local hadTrained = (sk != null && sk.hasSkill("effects.trained"))
		|| (("WX_HadTrainedThisBattle" in _actor.m) && _actor.m.WX_HadTrainedThisBattle);
	if (hadTrained)
		mult += 0.45;
	if ("WX_HadTrainedThisBattle" in _actor.m)
		_actor.m.WX_HadTrainedThisBattle = false;

	// 3. Retinue Drill Sergeant (`follower.drill_sergeant` -> 演武总教头) boosts Tier 1-2 manuals by +25%!
	local hasDrill = ("World" in getroottable() && ::World != null && ("Retinue" in ::World) && ::World.Retinue != null && ::World.Retinue.hasFollower("follower.drill_sergeant"));

	// 4. Starting Origin persistent mastery rules
	local originID = "";
	if ("World" in getroottable() && ::World != null && ("Assets" in ::World) && ::World.Assets != null && ::World.Assets.getOrigin() != null)
		originID = ::World.Assets.getOrigin().getID();
	if (originID == "scenario.wx_origin_lone_sword")
		mult += 0.25;

	for (local i = 0; i < c.m.Slots.len(); i = ++i)
	{
		local slot = c.m.Slots[i];
		if (slot.ManualID == null || slot.Tier <= 0 || slot.IsFragment) continue;
		local def = ::Wuxia.Slots.getPracticedDef(c, slot);
		if (def == null) continue;

		local slotMult = mult;
		if (hasDrill && slot.Tier < 3)
			slotMult += 0.25;
		if (originID == "scenario.wx_origin_shaolin_monks" && (def.Category == "neigong" || def.Category == "henglian"))
			slotMult += 0.20;

		if (slot.Tier >= def.Levels.len()) continue;
		if (withdrewEarly)
		{
			report[def.ID] <- "未交手便撤退，未得实战火候。";
			continue;
		}
		if (!(slot.ManualID in notes))
		{
			if (def.Category == "waigong") report[def.ID] <- "兵器不合，未得实战火候。";
			continue;
		}
		local note = notes[slot.ManualID];
		local finalGain = ::Math.max(12, ::Math.round((baseGain + note.Bonus) * slotMult).tointeger());
		local result = this.addExpToSlot(_actor, i, finalGain);
		if (!("ExpGained" in result)) continue;
		local line = "火候 +" + result.ExpGained;
		if (result.BlockedByReq) line += "，已到突破门槛";
		else if (result.Advanced)
		{
			line += "，升至" + ::Wuxia.Text.TierNames[result.NewTier];
			if ("Regalia" in ::Wuxia)
			{
				local cloth = ::Wuxia.Regalia;
				local choice = cloth.choose(c,cloth.mode(_actor));
				if (choice != null && choice.idx == i)
					line += "，武绦换作" + cloth.Styles[choice.key][0] + "·" + cloth.Names[choice.tier];
			}
		}
		if (note.Bonus > 0 && result.ExpGained > 0 && !result.BlockedByReq) line += "，含出招加成";
		if (note.Shared != "") line += "。共用招式的加成归《" + note.Shared + "》";
		report[def.ID] <- line + "。" + (result.Advanced ? ::Wuxia.Teamwork.breakthrough(def.ID, result.NewTier) : "");
	}

	_actor.m.WX_BattleUsedSkills.clear();
	notes.clear();
};

::Wuxia.Mastery.lastPractice <- function( _actor, _id )
{
	if (_actor == null || !("WX_LastPractice" in _actor.m) || !(_id in _actor.m.WX_LastPractice)) return "";
	return _actor.m.WX_LastPractice[_id];
};

::Wuxia.Mastery.addExpToEquipped <- function( _actor, _baseGain, _receipt = null )
{
	local c = ::Wuxia.Slots.getContainer(_actor);
	if (c == null) return;

	local gain = _baseGain;
	if (_actor != null && ::Wuxia.hasMember(_actor, "m") && _actor.m != null)
	{
		local mult = 1.0;
		local sk = (::Wuxia.hasMember(_actor, "getSkills")) ? _actor.getSkills() : null;
		local pBuff = sk != null ? sk.getSkillByID("effects.wx_pill_battle_buff") : null;
		if (pBuff != null && ("HasTihu" in pBuff.m) && pBuff.m.HasTihu)
		{
			local sc = (("PotencyScalePct" in pBuff.m) ? pBuff.m.PotencyScalePct : 100) / 100.0;
			mult = 1.0 + 0.50 * sc;
		}
		else if (("WX_TihuMasteryMult" in _actor.m) && _actor.m.WX_TihuMasteryMult > 1.0)
		{
			mult = _actor.m.WX_TihuMasteryMult;
		}
		if (mult > 1.0)
			gain = ::Math.max(_baseGain + 1, ::Math.round(_baseGain * mult).tointeger());
		if ("WX_TihuMasteryMult" in _actor.m)
			_actor.m.WX_TihuMasteryMult = 1.0;
	}

	for (local i = 0; i < c.m.Slots.len(); i = ++i)
	{
		local slot = c.m.Slots[i];
		if (slot.ManualID == null || slot.Tier <= 0 || slot.IsFragment) continue;
		// Keep the same award and advancement path. The receipt only counts
		// usable progress, including exp spent on breakthroughs in this call.
		local def = _receipt == null ? null : ::Wuxia.Slots.getPracticedDef(c, slot);
		local room = def == null ? 0 : ::Wuxia.Mastery.remainingLessonExp(slot, def);
		local outcome = ::Wuxia.Mastery.addExpToSlot(_actor, i, gain);
		if (room > 0 && "ExpGained" in outcome && outcome.ExpGained > 0)
			_receipt.push({ Name = def.Name, Gain = ::Math.min(room, outcome.ExpGained) });
	}
};

::Wuxia.Mastery.grantFlatExpToEquipped <- ::Wuxia.Mastery.addExpToEquipped;

::Wuxia.Mastery.checkInfusionSlot <- function( _actor, _container, _slotIndex )
{
	if (_container == null || typeof _slotIndex != "integer" || _slotIndex < 0 || _slotIndex >= _container.m.Slots.len())
		return { Ok = false, Reason = "无效槽位。" };

	local slot = _container.m.Slots[_slotIndex];
	if (slot.ManualID == null || slot.Tier <= 0)
		return { Ok = false, Reason = "该插槽尚未装配功法。" };
	if (slot.IsFragment)
		return { Ok = false, Reason = "残本强修止步一重，无法灌注火候。" };

	local def = ::Wuxia.Slots.getPracticedDef(_container, slot);
	if (def == null)
		return { Ok = false, Reason = "此功法已封存，更换较早槽位的同类功法即可恢复。" };
	if (slot.Tier >= def.Levels.len())
		return { Ok = false, Reason = "该功法已达三重大成。" };
	if (slot.Tier >= 2 && slot.Exp >= def.Levels[slot.Tier].ExpNeeded && !this.checkRequirements(_actor, def).Met)
		return { Ok = false, Reason = "此功法火候已满，须先满足三重突破条件。" };

	if (this.remainingLessonExp(slot, def) < 1)
		return { Ok = false, Reason = "此功法火候已满，无须再耗材料。" };
	return { Ok = true, Def = def };
};

::Wuxia.Mastery.infuseWithPill <- function( _actor, _slotIndex, _expAmount )
{
	local check = this.checkInfusionSlot(_actor, ::Wuxia.Slots.getContainer(_actor), _slotIndex);
	if (!check.Ok) return check;
	if (_expAmount <= 0) return { Ok = false, Reason = "此物无法增进火候。" };
	local res = ::Wuxia.Mastery.addExpToSlot(_actor, _slotIndex, _expAmount, true);
	return {
		Ok = true,
		ManualName = check.Def.Name,
		ExpAmount = res.ExpGained,
		Advanced = res.Advanced,
		NewTier = res.NewTier,
		BlockedByReq = res.BlockedByReq,
		Missing = res.Missing
	};
};

// Infuse 1 spare martial page into an equipped non-fragment manual slot (参悟化功)
::Wuxia.Mastery.getPageBaseExp <- function( _quality )
{
	if (_quality == "unique") return 120;
	if (_quality == "secret") return 75;
	if (_quality == "sect")   return 40;
	return 20;
};

::Wuxia.Mastery.pageEffect <- function( def, pageDef )
{
	local baseExp = ::Wuxia.Mastery.getPageBaseExp(pageDef.Quality);
	local mult = 1.0;
	local resonance = "";
	if (pageDef.ID == def.ID)
	{
		mult = 1.5;
		resonance = "同名印证 (+50%)";
	}
	else if (pageDef.Category == def.Category)
	{
		mult = 1.25;
		resonance = "同脉触类 (+25%)";
	}

	return { Amount = ::Math.max(1, ::Math.floor(baseExp * mult)).tointeger(), Note = resonance };
};

::Wuxia.Mastery.infuseWithPage <- function( _actor, _slotIndex, _pageManualID )
{
	local check = this.checkInfusionSlot(_actor, ::Wuxia.Slots.getContainer(_actor), _slotIndex);
	if (!check.Ok) return check;
	local pageDef = ::Wuxia.Slots.getManualDef(_pageManualID);
	if (pageDef == null) return { Ok = false, Reason = "未知武学残页。" };
	local info = this.pageEffect(check.Def, pageDef);
	local res = this.addExpToSlot(_actor, _slotIndex, info.Amount, true);
	return {
		Ok = true,
		ManualName = check.Def.Name,
		PageManualName = pageDef.Name,
		ExpAmount = res.ExpGained,
		Resonance = info.Note,
		Advanced = res.Advanced,
		NewTier = res.NewTier,
		BlockedByReq = res.BlockedByReq,
		Missing = res.Missing
	};
};
