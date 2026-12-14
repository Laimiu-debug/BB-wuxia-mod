// Martial Slot Manager: validation, equip/overwrite, scatter penalty, page crafting, conflict check

::Wuxia.Slots.getContainer <- function( _actor, _create = true )
{
	if (_actor == null) return null;
	local skills = _actor.getSkills();
	if (skills == null) return null;

	// onUpdate already records this skill for aura lookups. A replaced or
	// removed container must never survive an equipment change or reload.
	if ("m" in _actor && _actor.m != null && "WX_Container" in _actor.m)
	{
		local live = _actor.m.WX_Container;
		if (live != null && live.getContainer() == skills && !live.isGarbage()) return live;
	}
	local c = skills.getSkillByID("special.wx_martial_container");
	if (c == null && _create)
	{
		c = ::new("scripts/skills/special/wx_martial_container");
		skills.add(c);
	}
	return c;
};

::Wuxia.Slots.getManualDef <- function( _manualID )
{
	if (_manualID == null || !(_manualID in ::Wuxia.Config.Manuals))
		return null;
	return ::Wuxia.Config.Manuals[_manualID];
};

::Wuxia.Slots.isCategoryAllowedInSlot <- function( _slotIndex, _category )
{
	if (_slotIndex < 0 || _slotIndex >= ::Wuxia.Config.SlotLayout.len())
		return false;
	local cfg = ::Wuxia.Config.SlotLayout[_slotIndex];
	foreach (allowed in cfg.AllowedCategories)
	{
		if (allowed == _category) return true;
	}
	return false;
};

// Pre-fix anatomists and dancers could receive a mobility/misc book in
// slot 1. Read current level only after the player is fully deserialized.
// Keep the best learned progress, spend no grace and never displace a book.
::Wuxia.Slots.restoreMisplacedStarter <- function( _actor, _c )
{
	local slots = _c.m.Slots, old = slots[1], mid = old.ManualID;
	if (mid != "wx_manual_jianbu" && mid != "wx_manual_xiushou") return false;
	local def = this.getManualDef(mid);
	if (def == null || this.isCategoryAllowedInSlot(1, def.Category) || old.Tier <= 0) return false;
	_c.ensureSlotsRegisteredInLearned();
	local saved = _c.getLearnedEntry(mid);
	if (saved == null) return false;
	old.ManualID = null;
	old.Tier = 0;
	old.Exp = 0;
	old.IsFragment = false;
	local idx = def.Category == "qinggong" ? 2 : 3;
	foreach (i, sl in slots)
		if (sl.ManualID == mid) { idx = i; break; }
	local to = slots[idx];
	if (to.ManualID == mid || (to.ManualID == null && this.canEquipManual(_actor, idx, mid, saved.IsFragment).Ok))
	{
		to.ManualID = mid;
		to.Tier = saved.Tier;
		to.Exp = saved.Exp;
		to.IsFragment = saved.IsFragment;
	}
	return true;
};

// Older campaigns can carry a third internal or movement manual. Keep its saved
// mastery intact and let it reactivate when one of the earlier slots is replaced.
::Wuxia.Slots.getPracticedDef <- function( _container, _slot )
{
	local def = ::Wuxia.Slots.getManualDef(_slot.ManualID);
	if (def == null || _slot.Tier <= 0) return null;
	if (def.Category != "neigong" && def.Category != "qinggong") return def;
	local earlier = 0;
	for (local i = 0; i < _slot.SlotIndex; ++i)
	{
		local slot = _container.m.Slots[i], other = ::Wuxia.Slots.getManualDef(slot.ManualID);
		if (slot.Tier > 0 && other != null && other.Category == def.Category && ++earlier == 2) return null;
	}
	return def;
};

::Wuxia.Slots.getActorLevel <- function( _actor )
{
	return _actor == null ? 1 : _actor.getLevel();
};

::Wuxia.Slots.isSlotUnlocked <- function( _actor, _slotIndex )
{
	if (_slotIndex < 0 || _slotIndex >= ::Wuxia.Config.SlotLayout.len())
		return false;
	local cfg = ::Wuxia.Config.SlotLayout[_slotIndex];
	return ::Wuxia.Slots.getActorLevel(_actor) >= cfg.UnlockLevel;
};

::Wuxia.Slots.hasManualEquipped <- function( _actor, _manualID )
{
	local c = ::Wuxia.Slots.getContainer(_actor);
	if (c == null) return false;
	foreach (s in c.m.Slots)
	{
		if (s.ManualID == _manualID) return true;
	}
	return false;
};

::Wuxia.Slots.hasNeigongConflict <- function( _actor, _prospective = null )
{
	local c = ::Wuxia.Slots.getContainer(_actor);
	if (c == null) return false;

	local elements = [];
	local hasHarmonize = false;

	foreach (s in c.m.Slots)
	{
		if (s.ManualID == null || s.Tier <= 0) continue;
		local def = ::Wuxia.Slots.getPracticedDef(c, s);
		if (def == null) continue;
		if (def.Category == "neigong" && def.Element != null)
		{
			elements.push(def.Element);
		}
		local lvl = def.Levels[::Math.min(s.Tier, def.Levels.len()) - 1];
		if ("HarmonizeConflict" in lvl.Flags && lvl.Flags.HarmonizeConflict)
		{
			hasHarmonize = true;
		}
	}

	if (_prospective != null && _prospective.Category == "neigong")
	{
		if (_prospective.Element != null) elements.push(_prospective.Element);
		local flags = _prospective.Levels[0].Flags;
		if ("HarmonizeConflict" in flags && flags.HarmonizeConflict) hasHarmonize = true;
	}
	if (hasHarmonize || elements.len() <= 1) return false;

	local hasYang = false;
	local hasYin = false;
	local hasEvil = false;
	foreach (el in elements)
	{
		if (el == "yang") hasYang = true;
		else if (el == "yin") hasYin = true;
		else if (el == "evil") hasEvil = true;
	}

	// Yang + Yin conflict, or Yang + Evil conflict
	if (hasYang && hasYin) return true;
	if (hasYang && hasEvil) return true;
	return false;
};

::Wuxia.Slots.canEquipManual <- function( _actor, _slotIndex, _manualID, _isFragment = false )
{
	local def = ::Wuxia.Slots.getManualDef(_manualID);
	if (def == null)
		return { Ok = false, Reason = "未知武学秘籍。" };
	if (typeof _slotIndex != "integer" || _slotIndex < 0 || _slotIndex >= ::Wuxia.Config.SlotLayout.len())
		return { Ok = false, Reason = "无效的武学槽位。" };
	local c = ::Wuxia.Slots.getContainer(_actor);
	if (c == null) return { Ok = false, Reason = "无法读取侠客武学。" };

	if (!::Wuxia.Slots.isSlotUnlocked(_actor, _slotIndex))
	{
		local reqLvl = ::Wuxia.Config.SlotLayout[_slotIndex].UnlockLevel;
		return { Ok = false, Reason = "该插槽需角色达到 " + reqLvl + " 级方可解锁。" };
	}

	if (!::Wuxia.Slots.isCategoryAllowedInSlot(_slotIndex, def.Category))
	{
		local slotName = ::Wuxia.Config.SlotLayout[_slotIndex].Label;
		return { Ok = false, Reason = "「" + def.Name + "」不可装入「" + slotName + "」槽位。" };
	}

	if (_isFragment && !def.AllowFragmentLearn)
		return { Ok = false, Reason = "此功法无残本强修路径。" };

	local slot = c.m.Slots[_slotIndex];

	// Prevent duplicating the same manual in a different slot
	local sameCategory = 0;
	for (local i = 0; i < c.m.Slots.len(); i = ++i)
	{
		if (i == _slotIndex || c.m.Slots[i].ManualID == null) continue;
		if (c.m.Slots[i].ManualID == _manualID)
			return { Ok = false, Reason = "角色已在其他槽位修习「" + def.Name + "」。" };
		local other = ::Wuxia.Slots.getManualDef(c.m.Slots[i].ManualID);
		if (other != null && other.Category == def.Category) ++sameCategory;
	}
	if (sameCategory >= 2 && (def.Category == "neigong" || def.Category == "qinggong"))
		return { Ok = false, Reason = "一人至多兼修两门内功、两门轻功。" };

	local isOverwrite = (slot.ManualID != null);
	local oldDef = isOverwrite ? ::Wuxia.Slots.getManualDef(slot.ManualID) : null;
	local penaltyDays = 0;
	local causesInternalInjury = false;

	if (isOverwrite && oldDef != null)
	{
		penaltyDays = (oldDef.Quality in ::Wuxia.Config.ScatterPenaltyDays) ? ::Wuxia.Config.ScatterPenaltyDays[oldDef.Quality] : 3;
		if (_slotIndex == 0 || oldDef.Quality == "secret" || oldDef.Quality == "unique")
			causesInternalInjury = true;
	}

	return {
		Ok = true,
		IsOverwrite = isOverwrite,
		OldManualName = oldDef != null ? oldDef.Name : "",
		PenaltyDays = penaltyDays,
		CausesInternalInjury = causesInternalInjury
	};
};

::Wuxia.Slots.applyScatterPenalty <- function( _actor, _days, _withLightInternalInjury )
{
	if (_actor == null || _days <= 0) return;
	local skills = _actor.getSkills();

	local weak = skills.getSkillByID("effects.wx_scatter_weakness");
	if (weak == null)
	{
		weak = ::new("scripts/skills/effects/wx_scatter_weakness");
		// The two-day default is for direct combat infliction. A switch supplies its own duration.
		weak.m.DaysRemaining = 0;
		skills.add(weak);
	}
	weak.setDaysRemaining(_days);

	if (_withLightInternalInjury)
	{
		local inj = skills.getSkillByID("effects.wx_internal_injury");
		if (inj == null)
		{
			inj = ::new("scripts/skills/effects/wx_internal_injury");
			skills.add(inj);
		}
		inj.applySeverity(1, _days);
	}
};

::Wuxia.Slots.getSwitchWeaknessDays <- function( _quality )
{
	if (_quality == "unique") return 4;
	if (_quality == "secret") return 3;
	if (_quality == "sect")   return 2;
	return 1;
};

// Consume a manual (or fragment page) to permanently add it to the character's LearnedManuals pool
::Wuxia.Slots.learnManual <- function( _actor, _manualID, _isFragment = false )
{
	if (_actor == null)
		return { Ok = false, Reason = "未选择侠客。" };
	local def = ::Wuxia.Slots.getManualDef(_manualID);
	if (def == null)
		return { Ok = false, Reason = "未知武学秘籍。" };
	if (_isFragment && !def.AllowFragmentLearn)
		return { Ok = false, Reason = "此功法无残本强修路径。" };

	local c = ::Wuxia.Slots.getContainer(_actor);
	if (c == null)
		return { Ok = false, Reason = "无法读取侠客武学数据。" };
	c.ensureSlotsRegisteredInLearned();

	if (_manualID in c.m.LearnedManuals)
	{
		local prev = c.m.LearnedManuals[_manualID];
		if (!prev.IsFragment)
		{
			return {
				Ok     = false,
				Reason = _actor.getName() + " 已习得《" + def.Name + "》，无需重复研读消耗秘籍。"
			};
		}
		if (_isFragment)
		{
			return {
				Ok     = false,
				Reason = _actor.getName() + " 已残修《" + def.Name + "》。"
			};
		}

		// Upgrade previously fragment-learned manual to complete manual!
		prev.IsFragment = false;
		foreach (s in c.m.Slots)
		{
			if (s.ManualID == _manualID) s.IsFragment = false;
		}
		c.syncGrantedSkills();
		_actor.getSkills().update();
		return {
			Ok               = true,
			UpgradedFragment = true,
			ManualName       = def.Name
		};
	}

	c.m.LearnedManuals[_manualID] <- {
		Tier       = 1,
		Exp        = 0,
		IsFragment = _isFragment
	};

	return {
		Ok               = true,
		UpgradedFragment = false,
		ManualName       = def.Name
	};
};

// Validate equipping a manual that the character has ALREADY learned (preserves outgoing manual mastery!)
::Wuxia.Slots.canEquipLearnedManual <- function( _actor, _slotIndex, _manualID )
{
	local def = ::Wuxia.Slots.getManualDef(_manualID);
	if (def == null)
		return { Ok = false, Reason = "未知武学秘籍。" };
	local c = ::Wuxia.Slots.getContainer(_actor);
	if (c == null)
		return { Ok = false, Reason = "无法读取侠客武学。" };
	c.ensureSlotsRegisteredInLearned();

	if (!(_manualID in c.m.LearnedManuals))
		return { Ok = false, Reason = _actor.getName() + " 尚未研习《" + def.Name + "》，请先使用秘籍或前往藏经阁研读。" };

	local check = ::Wuxia.Slots.previewManualSwitch(_actor, _slotIndex, _manualID, c.m.LearnedManuals[_manualID].IsFragment);
	if (!check.Ok) return check;
	if (check.OldManualID == _manualID)
		return { Ok = false, Reason = "《" + def.Name + "》已装配于当前插槽。" };
	return check;
};

// Also used before consuming a book or a page from the company library.
::Wuxia.Slots.previewManualSwitch <- function( _actor, _slotIndex, _manualID, _isFragment )
{
	local check = ::Wuxia.Slots.canEquipManual(_actor, _slotIndex, _manualID, _isFragment);
	if (!check.Ok) return check;
	local oldID = ::Wuxia.Slots.getContainer(_actor).m.Slots[_slotIndex].ManualID;
	local oldDef = ::Wuxia.Slots.getManualDef(oldID);
	check.OldManualID <- oldID;
	check.IsOverwrite = oldID != null && oldID != _manualID;
	check.PenaltyDays = check.IsOverwrite && oldDef != null ? ::Wuxia.Slots.getSwitchWeaknessDays(oldDef.Quality) : 0;
	check.NewManualName <- ::Wuxia.Slots.getManualDef(_manualID).Name;
	check.IsFragment <- _isFragment;
	return check;
};

// Equip a learned manual into a slot on the Perk page (outgoing manual returns to LearnedManuals with full Tier & Exp!)
::Wuxia.Slots.equipLearnedManual <- function( _actor, _slotIndex, _manualID )
{
	local check = ::Wuxia.Slots.canEquipLearnedManual(_actor, _slotIndex, _manualID);
	if (!check.Ok) return check;

	local c = ::Wuxia.Slots.getContainer(_actor);
	local slot = c.m.Slots[_slotIndex];
	local entry = c.m.LearnedManuals[_manualID];

	// Preserve outgoing manual's current Tier & Exp in LearnedManuals (never destroyed!)
	if (slot.ManualID != null && slot.Tier > 0)
	{
		c.syncSlotToLearned(_slotIndex);
		::Wuxia.Slots.applyScatterPenalty(_actor, check.PenaltyDays, false);
	}

	slot.ManualID   = _manualID;
	slot.Tier       = entry.Tier;
	slot.Exp        = entry.Exp;
	slot.IsFragment = entry.IsFragment;

	c.syncGrantedSkills();
	_actor.getSkills().update();

	// Re-check if stored capped Exp now meets Tier 3 requirements
	if (!slot.IsFragment && slot.Tier < 3)
	{
		::Wuxia.Mastery.tryAdvanceSlot(_actor, _slotIndex);
	}

	return {
		Ok            = true,
		IsOverwrite   = check.IsOverwrite,
		OldManualName = check.OldManualName,
		NewManualName = check.NewManualName,
		PenaltyDays   = check.PenaltyDays,
		HasConflict   = ::Wuxia.Slots.hasNeigongConflict(_actor)
	};
};

// Unequip an occupied slot back to LearnedManuals (preserves Tier & Exp, applies brief meridian recovery)
::Wuxia.Slots.canUnequipSlot <- function( _actor, _slotIndex )
{
	local c = ::Wuxia.Slots.getContainer(_actor);
	if (c == null || _slotIndex < 0 || _slotIndex >= c.m.Slots.len())
		return { Ok = false, Reason = "无效的武学槽位。" };
	local slot = c.m.Slots[_slotIndex];
	if (slot.ManualID == null || slot.Tier <= 0)
		return { Ok = false, Reason = "该插槽当前未装配功法。" };

	local oldDef = ::Wuxia.Slots.getManualDef(slot.ManualID);
	local days = (oldDef != null) ? ::Wuxia.Slots.getSwitchWeaknessDays(oldDef.Quality) : 1;
	return {
		Ok            = true,
		OldManualID   = slot.ManualID,
		OldManualName = (oldDef != null) ? oldDef.Name : slot.ManualID,
		PenaltyDays   = days
	};
};

::Wuxia.Slots.unequipSlot <- function( _actor, _slotIndex )
{
	local check = ::Wuxia.Slots.canUnequipSlot(_actor, _slotIndex);
	if (!check.Ok) return check;

	local c = ::Wuxia.Slots.getContainer(_actor);
	c.syncSlotToLearned(_slotIndex);

	local slot = c.m.Slots[_slotIndex];
	slot.ManualID   = null;
	slot.Tier       = 0;
	slot.Exp        = 0;
	slot.IsFragment = false;

	::Wuxia.Slots.applyScatterPenalty(_actor, check.PenaltyDays, false);
	c.syncGrantedSkills();
	_actor.getSkills().update();

	return {
		Ok            = true,
		OldManualName = check.OldManualName,
		PenaltyDays   = check.PenaltyDays
	};
};

::Wuxia.Slots.equipManual <- function( _actor, _slotIndex, _manualID, _isFragment = false )
{
	local check = ::Wuxia.Slots.canEquipManual(_actor, _slotIndex, _manualID, _isFragment);
	if (!check.Ok) return check;

	local c = ::Wuxia.Slots.getContainer(_actor);
	local slot = c.m.Slots[_slotIndex];

	if (check.IsOverwrite)
	{
		c.syncSlotToLearned(_slotIndex);
		::Wuxia.Slots.applyScatterPenalty(_actor, check.PenaltyDays, check.CausesInternalInjury);
	}

	local saved = c.getLearnedEntry(_manualID);
	slot.ManualID   = _manualID;
	slot.Tier       = (saved != null && saved.Tier > 1) ? saved.Tier : 1;
	slot.Exp        = (saved != null) ? saved.Exp : 0;
	slot.IsFragment = (saved != null && !saved.IsFragment) ? false : _isFragment;
	c.syncSlotToLearned(_slotIndex);

	c.syncGrantedSkills();
	_actor.getSkills().update();

	return {
		Ok = true,
		IsOverwrite = check.IsOverwrite,
		PenaltyDays = check.PenaltyDays,
		CausesInternalInjury = check.CausesInternalInjury,
		HasConflict = ::Wuxia.Slots.hasNeigongConflict(_actor)
	};
};

// Collect sorted candidate spare stacks of the same Quality (smallest PageCount first so 1-page orphans are consumed before 2/3 stacks)
::Wuxia.Slots.collectSparePageStacks <- function( _stash, _targetManualID, _quality )
{
	local list = [];
	if (_stash == null) return list;
	local items = _stash.getItems();
	for (local i = 0; i < items.len(); i = ++i)
	{
		local it = items[i];
		if (it == null || it.getID() != "misc.wx_page_item") continue;
		local mid = it.getManualID();
		if (mid == _targetManualID) continue;
		local odef = ::Wuxia.Slots.getManualDef(mid);
		if (odef == null || odef.Quality != _quality) continue;
		list.push({ item = it, count = it.getPageCount(), name = odef.Name, category = odef.Category });
	}
	list.sort(function( a, b ) {
		if (a.count != b.count) return a.count < b.count ? -1 : 1;
		return a.name <=> b.name;
	});
	return list;
};

::Wuxia.Slots.previewWildcardCraft <- function( _stash, _manualID )
{
	if (_stash == null)
		return { ok = false, reason = "无法访问行囊。" };
	local def = ::Wuxia.Slots.getManualDef(_manualID);
	if (def == null || def.FragmentsNeeded <= 0)
		return { ok = false, reason = "此功法不可由残页拼合。" };

	local totalOwn = 0;
	foreach (it in _stash.getItems())
	{
		if (it != null && it.getID() == "misc.wx_page_item" && it.getManualID() == _manualID)
			totalOwn += it.getPageCount();
	}
	if (totalOwn <= 0)
		return { ok = false, reason = "至少需持有 1 张本篇残页方可融会补缺。" };
	if (totalOwn >= def.FragmentsNeeded)
		return { ok = true, needsWildcard = false, manualID = _manualID, manualName = def.Name };

	local missingOwn = def.FragmentsNeeded - totalOwn;
	local spareNeeded = missingOwn * 2;
	local spares = ::Wuxia.Slots.collectSparePageStacks(_stash, _manualID, def.Quality);
	local availSpare = 0;
	foreach (sp in spares) availSpare += sp.count;
	if (availSpare < spareNeeded)
	{
		return {
			ok = false,
			reason = "同品阶闲置残页不足（尚缺 " + missingOwn + " 张本篇残页，需 " + spareNeeded + " 张同阶残页按 2:1 补缺，当前仅有 " + availSpare + " 张）。"
		};
	}

	local rem = spareNeeded;
	local sacrificedList = [];
	foreach (sp in spares)
	{
		if (rem <= 0) break;
		local take = ::Math.min(rem, sp.count);
		sacrificedList.push("《" + sp.name + "》残页 ×" + take);
		rem -= take;
	}

	return {
		ok               = true,
		needsWildcard    = true,
		manualID         = _manualID,
		manualName       = def.Name,
		qualityLabel     = (def.Quality in ::Wuxia.Text.Qualities) ? ::Wuxia.Text.Qualities[def.Quality] : def.Quality,
		ownPages         = totalOwn,
		fragmentsNeeded  = def.FragmentsNeeded,
		missingPages     = missingOwn,
		spareNeeded      = spareNeeded,
		sacrificedList   = sacrificedList
	};
};

::Wuxia.Slots.craftManualFromStash <- function( _stash, _manualID, _allowWildcard = false )
{
	if (_stash == null)
		return { Ok = false, Reason = "无法访问行囊。" };

	local def = ::Wuxia.Slots.getManualDef(_manualID);
	if (def == null || def.FragmentsNeeded <= 0)
		return { Ok = false, Reason = "此功法不可由残页拼合。" };

	local stacks = [];
	local replaceable = null;
	local totalPages = 0;

	foreach (it in _stash.getItems())
	{
		if (it != null && it.getID() == "misc.wx_page_item" && it.getManualID() == _manualID)
		{
			stacks.push(it);
			if (it.getPageCount() <= def.FragmentsNeeded) replaceable = it;
			totalPages += it.getPageCount();
		}
	}

	// Path A: Exact own-page crafting (totalPages >= FragmentsNeeded)
	if (totalPages >= def.FragmentsNeeded)
	{
		local manualItem = ::new("scripts/items/misc/wx_manual_item");
		manualItem.initManual(_manualID);
		local remaining = def.FragmentsNeeded;
		// In a full stash, an exhausted stack can supply the book's slot.
		local releaseStack = !_stash.isResizable() && !_stash.hasEmptySlot() && replaceable != null;
		if (releaseStack) _stash.remove(replaceable);
		if (_stash.add(manualItem) == null)
		{
			if (releaseStack) _stash.add(replaceable);
			return { Ok = false, Reason = "行囊已满，请先腾出一格存放秘籍。" };
		}
		if (releaseStack) remaining -= replaceable.getPageCount();
		foreach (stack in stacks)
		{
			if (remaining == 0) break;
			if (releaseStack && stack == replaceable) continue;
			local take = ::Math.min(remaining, stack.getPageCount());
			if (take == stack.getPageCount()) _stash.remove(stack);
			else stack.addPageCount(-take);
			remaining -= take;
		}
		if (::Wuxia.hasWorldField("Flags"))
			::World.Flags.set("wx_crafted_page_manual", true);

		return {
			Ok = true,
			ManualName = def.Name,
			UsedWildcard = false,
			SacrificedCount = 0
		};
	}

	// Path B: 2-for-1 Same-Quality Wildcard Page Completion
	if (!_allowWildcard)
		return { Ok = false, Reason = "残页不足（当前 " + totalPages + " / " + def.FragmentsNeeded + "）。" };
	if (totalPages <= 0)
		return { Ok = false, Reason = "至少需持有 1 张本篇残页方可进行补缺拼合。" };

	local missingOwn = def.FragmentsNeeded - totalPages;
	local spareNeeded = missingOwn * 2;
	local spares = ::Wuxia.Slots.collectSparePageStacks(_stash, _manualID, def.Quality);
	local availSpare = 0;
	foreach (sp in spares) availSpare += sp.count;
	if (availSpare < spareNeeded)
		return { Ok = false, Reason = "同阶闲置残页不足（差 " + missingOwn + " 张本篇残页，需 " + spareNeeded + " 张同品阶残页补缺）。" };

	// Since totalPages < FragmentsNeeded and totalPages >= 1, stacks[0] is guaranteed to be 100% consumed!
	local manualItemW = ::new("scripts/items/misc/wx_manual_item");
	manualItemW.initManual(_manualID);
	local firstOwn = stacks[0];
	local releaseOwn = !_stash.isResizable() && !_stash.hasEmptySlot();
	if (releaseOwn) _stash.remove(firstOwn);
	if (_stash.add(manualItemW) == null)
	{
		if (releaseOwn) _stash.add(firstOwn);
		return { Ok = false, Reason = "行囊已满，请先腾出一格存放秘籍。" };
	}

	foreach (stack in stacks)
	{
		if (releaseOwn && stack == firstOwn) continue;
		_stash.remove(stack);
	}

	local remSpare = spareNeeded;
	foreach (sp in spares)
	{
		if (remSpare <= 0) break;
		local takeSp = ::Math.min(remSpare, sp.item.getPageCount());
		if (takeSp == sp.item.getPageCount()) _stash.remove(sp.item);
		else sp.item.addPageCount(-takeSp);
		remSpare -= takeSp;
	}
	if (::Wuxia.hasWorldField("Flags"))
		::World.Flags.set("wx_crafted_page_manual", true);

	return {
		Ok = true,
		ManualName = def.Name,
		UsedWildcard = true,
		SacrificedCount = spareNeeded
	};
};

// =============================================================================
// Per-Brother 3-Slot Martial Loadout Presets (`武学配槽方案 壹 / 贰 / 叁`)
// Stored in `actor.getFlags()` (`wx_preset_0..2`), 100% zero-byte stream compatible with all saves!
// =============================================================================
::Wuxia.Slots.PresetDefaultNames <- ["常规江湖", "破尸诛邪", "猎妖攻坚"];

::Wuxia.Slots.splitPipe <- function( _s )
{
	local out = [];
	if (_s == null || typeof _s != "string" || _s == "") return out;
	local start = 0;
	while (true)
	{
		local idx = _s.find("|", start);
		if (idx == null)
		{
			out.push(_s.slice(start));
			break;
		}
		out.push(_s.slice(start, idx));
		start = idx + 1;
	}
	return out;
};

// A missing field in a short legacy record is different from an intentional
// empty slot. Never turn an unknown or unavailable book into an unequip.
::Wuxia.Slots.currentLoadout <- function( _c )
{
	local joined = "";
	foreach (i, slot in _c.m.Slots)
	{
		if (i > 0) joined += "|";
		if (slot.ManualID != null && slot.Tier > 0) joined += slot.ManualID;
	}
	return joined;
};

::Wuxia.Slots.checkLoadout <- function( _actor, _c, _raw )
{
	local plan = { manualIDs = [null, null, null, null, null, null, null],
		manualNames = [], warning = "", removes = [], count = 0 };
	if (_raw == "") return plan;
	local parts = ::Wuxia.Slots.splitPipe(_raw);
	if (_c == null || parts.len() == 0 || parts.len() > 7 || _c.m.Slots.len() != 7)
	{
		plan.warning = "穴位记录不完整，请重新存入方案。";
		return plan;
	}

	local seen = {}, ng = 0, qg = 0, present = 0;
	foreach (i, slot in _c.m.Slots)
	{
		local unlocked = ::Wuxia.Slots.isSlotUnlocked(_actor, i);
		local id = i < parts.len() ? parts[i] : null;
		if (id != null && id != "") ++present;
		if (!unlocked && id != null && id != "")
		{
			plan.warning = "需达到 " + ::Wuxia.Config.SlotLayout[i].UnlockLevel + " 级才能启用此方案。";
			break;
		}
		if (!unlocked || id == null) id = slot.ManualID;
		if (id == "") id = null;
		plan.manualIDs[i] = id;
		if (slot.ManualID != null && slot.ManualID != id)
		{
			local old = ::Wuxia.Slots.getManualDef(slot.ManualID);
			plan.removes.push(old == null ? "旧功法" : old.Name);
		}
		if (id == null) continue;
		local def = ::Wuxia.Slots.getManualDef(id);
		if (def == null) plan.warning = "第 " + (i + 1) + " 穴的旧功法已无法识别。";
		else if (!(id in _c.m.LearnedManuals) || _c.m.LearnedManuals[id].Tier < 1)
			plan.warning = "尚未习得《" + def.Name + "》。";
		else if (id in seen) plan.warning = "《" + def.Name + "》重复装配。";
		else if (!::Wuxia.Slots.isCategoryAllowedInSlot(i, def.Category))
			plan.warning = "《" + def.Name + "》不适合第 " + (i + 1) + " 穴。";
		else if ((def.Category == "neigong" && ++ng > 2) || (def.Category == "qinggong" && ++qg > 2))
			plan.warning = "一人至多兼修两门内功、两门轻功。";
		if (plan.warning != "") break;
		seen[id] <- true;
		plan.manualNames.push(def.Name);
		++plan.count;
	}
	if (plan.warning == "" && present == 0) plan.warning = "方案中没有功法，请先装配再存入。";
	return plan;
};

::Wuxia.Slots.getLoadoutPresets <- function( _actor )
{
	local res = [], S = ::Wuxia.Slots;
	local flags = _actor != null && ::Wuxia.hasMember(_actor, "getFlags") ? _actor.getFlags() : null;
	local c = S.getContainer(_actor);
	if (c != null) c.ensureSlotsRegisteredInLearned();
	local prefs = "ReadyMoves" in ::Wuxia ? ::Wuxia.ReadyMoves.preference(_actor) : "";
	local grace = c != null && (_actor.getSkills().hasSkill("effects.wx_wangchen_grace") ||
		(flags != null && flags.get("wx_wangchen_grace") == true));
	local stamp = c == null ? "" : _actor.getID() + ":" + _actor.getLevel() + ":" +
		S.currentLoadout(c) + ":" + prefs + (grace ? ":1:" : ":0:");
	for (local p = 0; p < 3; ++p)
	{
		local raw = flags != null && flags.has("wx_preset_" + p) ? flags.get("wx_preset_" + p) : "";
		local name = flags != null && flags.has("wx_preset_nm_" + p) ? flags.get("wx_preset_nm_" + p) : "";
		local moves = flags != null && flags.has("wx_preset_moves_" + p) ? flags.get("wx_preset_moves_" + p) : null;
		local plan = S.checkLoadout(_actor, c, raw);
		plan.index <- p;
		plan.label <- typeof name == "string" && name != "" ? name : S.PresetDefaultNames[p];
		plan.saved <- raw != "";
		plan.moveCount <- typeof moves == "string" ? S.splitPipe(moves).len() : -1;
		plan.useGrace <- grace && plan.removes.len() > 0;
		plan.token <- stamp + p + ":" + (typeof raw == "string" ? raw : "?") + ":" +
			(typeof moves == "string" ? moves : "-") + ":" + plan.label;
		res.push(plan);
	}
	return res;
};

::Wuxia.Slots.saveLoadoutPreset <- function( _actor, _presetIdx, _customLabel = "", _token = null )
{
	if (_actor == null || !::Wuxia.hasMember(_actor, "getFlags") || _actor.getFlags() == null)
		return { Ok = false, Reason = "无法读取侠客档案标记。" };
	if (typeof _presetIdx != "integer" || _presetIdx < 0 || _presetIdx >= 3)
		return { Ok = false, Reason = "无效的预设槽编号。" };

	local c = ::Wuxia.Slots.getContainer(_actor);
	if (c == null)
		return { Ok = false, Reason = "无法读取侠客武学插槽。" };
	c.ensureSlotsRegisteredInLearned();

	if ("ReadyMoves" in ::Wuxia && ::Wuxia.ReadyMoves.inBattle())
		return { Ok = false, Reason = "交手中不能改写方案。" };
	if (_token != null && _token != ::Wuxia.Slots.getLoadoutPresets(_actor)[_presetIdx].token)
		return { Ok = false, Reason = "配槽已变化，请重新打开方案。" };
	local joined = ::Wuxia.Slots.currentLoadout(c);
	local plan = ::Wuxia.Slots.checkLoadout(_actor, c, joined);
	if (plan.warning != "") return { Ok = false, Reason = plan.warning };
	local cnt = plan.count;

	local flags = _actor.getFlags();
	flags.set("wx_preset_" + _presetIdx, joined);
	if ("ReadyMoves" in ::Wuxia) flags.set("wx_preset_moves_" + _presetIdx, ::Wuxia.ReadyMoves.preference(_actor));
	if (typeof _customLabel == "string" && _customLabel != "")
		flags.set("wx_preset_nm_" + _presetIdx, _customLabel);

	local presets = ::Wuxia.Slots.getLoadoutPresets(_actor);
	return {
		Ok          = true,
		PresetIndex = _presetIdx,
		PresetLabel = presets[_presetIdx].label,
		SavedCount  = cnt
	};
};

::Wuxia.Slots.applyLoadoutPreset <- function( _actor, _presetIdx, _confirmed = false, _token = null )
{
	if (_actor == null || !::Wuxia.hasMember(_actor, "getFlags") || _actor.getFlags() == null)
		return { Ok = false, Reason = "无法读取侠客档案。" };
	if (typeof _presetIdx != "integer" || _presetIdx < 0 || _presetIdx >= 3)
		return { Ok = false, Reason = "无效的预设方案。" };

	local presets = ::Wuxia.Slots.getLoadoutPresets(_actor);
	local preset = presets[_presetIdx];
	if (!preset.saved)
		return { Ok = false, Reason = "「" + preset.label + "」尚未保存任何配槽记录。" };

	if (preset.warning != "") return { Ok = false, Reason = preset.warning + "原配槽已保留。" };
	if (_token != null && _token != preset.token)
		return { Ok = false, Reason = "配槽或药力已变化，请重新打开方案。" };
	local c = ::Wuxia.Slots.getContainer(_actor);
	local targetIDs = preset.manualIDs;
	local changedCount = 0;
	local maxPenaltyDays = 0;
	local hasWangchen = preset.useGrace;

	for (local sIdx = 0; sIdx < 7; sIdx = ++sIdx)
	{
		if (!::Wuxia.Slots.isSlotUnlocked(_actor, sIdx)) continue;
		local curID = c.m.Slots[sIdx].ManualID;
		local nxtID = targetIDs[sIdx];
		if (curID != nxtID)
		{
			changedCount += 1;
			if (curID != null && !hasWangchen)
			{
				local oldDef = ::Wuxia.Slots.getManualDef(curID);
				local pDays = (oldDef != null) ? ::Wuxia.Slots.getSwitchWeaknessDays(oldDef.Quality) : 1;
				if (pDays > maxPenaltyDays) maxPenaltyDays = pDays;
			}
		}
	}

	local moveKey = "wx_preset_moves_" + _presetIdx;
	local flags = _actor.getFlags();
	if ("ReadyMoves" in ::Wuxia && ::Wuxia.ReadyMoves.inBattle())
		return { Ok = false, Reason = "交手中不能换用配槽方案。" };
	local moves = ("ReadyMoves" in ::Wuxia) && flags.has(moveKey) ? flags.get(moveKey) : null;
	local changeMoves = typeof moves == "string" && moves != ::Wuxia.ReadyMoves.preference(_actor);
	if (changedCount == 0 && changeMoves)
	{
		flags.set(::Wuxia.ReadyMoves.Flag, moves);
		return { Ok = true, PresetIndex = _presetIdx, PresetLabel = preset.label,
			ChangedCount = 0, PenaltyDays = 0, UsedWangchen = false };
	}
	if (changedCount == 0)
		return { Ok = false, Reason = _actor.getName() + " 当前穴位已与「" + preset.label + "」完全一致。" };

	if (maxPenaltyDays > 0 && !_confirmed)
	{
		return {
			Ok           = false,
			NeedsConfirm = true,
			PresetIndex  = _presetIdx,
			PresetLabel  = preset.label,
			ChangedCount = changedCount,
			PenaltyDays  = maxPenaltyDays
		};
	}

	// Preserve all current slot mastery in LearnedManuals first, then apply target slots atomically
	for (local k = 0; k < 7; k = ++k)
	{
		if (c.m.Slots[k].ManualID != null && c.m.Slots[k].Tier > 0)
			c.syncSlotToLearned(k);
	}
	for (local m = 0; m < 7; m = ++m)
	{
		if (!::Wuxia.Slots.isSlotUnlocked(_actor, m)) continue;
		local nMid = targetIDs[m];
		if (nMid == null)
		{
			c.m.Slots[m].ManualID   = null;
			c.m.Slots[m].Tier       = 0;
			c.m.Slots[m].Exp        = 0;
			c.m.Slots[m].IsFragment = false;
		}
		else
		{
			local ent = c.m.LearnedManuals[nMid];
			c.m.Slots[m].ManualID   = nMid;
			c.m.Slots[m].Tier       = ent.Tier;
			c.m.Slots[m].Exp        = ent.Exp;
			c.m.Slots[m].IsFragment = ent.IsFragment;
		}
	}

	if (changeMoves) flags.set(::Wuxia.ReadyMoves.Flag, moves);
	if (hasWangchen)
	{
		if (_actor.getSkills() != null && _actor.getSkills().hasSkill("effects.wx_wangchen_grace"))
			_actor.getSkills().removeByID("effects.wx_wangchen_grace");
		if (::Wuxia.hasMember(_actor, "getFlags") && _actor.getFlags() != null && _actor.getFlags().get("wx_wangchen_grace"))
			_actor.getFlags().set("wx_wangchen_grace", false);
	}
	else if (maxPenaltyDays > 0)
	{
		::Wuxia.Slots.applyScatterPenalty(_actor, maxPenaltyDays, false);
	}

	c.syncGrantedSkills();
	_actor.getSkills().update();
	for (local adv = 0; adv < 7; adv = ++adv)
	{
		if (c.m.Slots[adv].ManualID != null && !c.m.Slots[adv].IsFragment && c.m.Slots[adv].Tier < 3)
			::Wuxia.Mastery.tryAdvanceSlot(_actor, adv);
	}

	return {
		Ok           = true,
		PresetIndex  = _presetIdx,
		PresetLabel  = preset.label,
		ChangedCount = changedCount,
		PenaltyDays  = hasWangchen ? 0 : maxPenaltyDays,
		UsedWangchen = hasWangchen
	};
};
