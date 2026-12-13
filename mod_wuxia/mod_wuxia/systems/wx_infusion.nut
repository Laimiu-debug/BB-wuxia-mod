// A preview is tied to one brother, the target slot and the actual source.
// The stamp is deterministic and is never persisted in a player save.
::Wuxia.Infusion <- {};

::Wuxia.Infusion.stashKey <- function( _it )
{
	local key = _it.getInstanceID() + "/" + _it.getID();
	if (_it.getID() == "misc.wx_pill_item")
		return key + "/" + _it.getPillID() + "/" + _it.getPillGrade() + "/" +
			_it.getPotencyPct() + "/" + _it.getAuxNature() + "/" + _it.getCoreImprint();
	if (::Wuxia.hasMember(_it.m,"CoreID")) return key + "/" + _it.m.CoreID;
	if (::Wuxia.hasMember(_it.m,"HerbID")) return key + "/" + _it.m.HerbID;
	return key;
};

::Wuxia.Infusion.itemEffect <- function( it, bro, slotIndex, mdef )
{
	local expAmt = 0;
	local curesScatter = false;
	local curesInternal = false;
	local healHP = 0;
	local resonanceNote = "";
	if (it.getID() == "misc.wx_pill_item")
	{
		local pid = it.getPillID();
		if (!(pid in ::Wuxia.Config.Pills) || ::Wuxia.Config.Pills[pid].Kind != "infuse_exp")
			return { Reason = "此丹药不可用于灌注火候。" };
		local pdef = ::Wuxia.Config.Pills[pid];
		if (::Wuxia.hasMember(it, "getInfuseExpForSlot"))
		{
			local infInfo = it.getInfuseExpForSlot(bro, slotIndex);
			expAmt = infInfo.ExpAmount;
			resonanceNote = infInfo.Note;
		}
		else
		{
			expAmt = pdef.ExpAmount;
		}
		curesScatter = ("CuresScatter" in pdef) && pdef.CuresScatter;
		curesInternal = ("CuresInternal" in pdef) && pdef.CuresInternal;
		healHP = ("HealHP" in pdef) ? ::Math.round(pdef.HealHP * ((::Wuxia.hasMember(it, "getPotencyPct")) ? it.getPotencyPct() : 100) / 100.0).tointeger() : 0;
	}
	else if (::Wuxia.hasMember(it.m, "HerbID") && ("Herbs" in ::Wuxia.Config) && (it.m.HerbID in ::Wuxia.Config.Herbs))
	{
		local hdef = ::Wuxia.Config.Herbs[it.m.HerbID];
		if (hdef.Kind != "herb_infuse")
			return { Reason = "此奇草请直接点击服用或携往百工炼丹房入炉。" };
		expAmt = hdef.ExpAmount;
	}
	else if (::Wuxia.hasMember(it.m, "CoreID") && (it.m.CoreID in ::Wuxia.Config.ShanHaiCores))
	{
		local baseExp = ::Wuxia.Config.ShanHaiCores[it.m.CoreID].ExpAmount;
		expAmt = baseExp;
		if (mdef != null)
		{
			expAmt = ::Wuxia.ShanHai.getCoreInfuseExp(it.m.CoreID, mdef);
			if (expAmt >= baseExp + 180) resonanceNote = "（山海孤本大共鸣！）";
			else if (expAmt > baseExp) resonanceNote = "（内丹气脉共鸣！）";
		}
	}
	else
	{
		return null;
	}

	return { Amount = expAmt, Note = resonanceNote, HealHP = healHP, CuresScatter = curesScatter, CuresInternal = curesInternal };
};

// Integer sources are stash slots. String sources are IDs from the library.
// No item handles or mutable slot tables are returned to Coherent.
::Wuxia.Infusion.target <- function( _bro, _slotIndex )
{
	local M = ::Wuxia.Mastery, c = ::Wuxia.Slots.getContainer(_bro);
	local check = M.checkInfusionSlot(_bro, c, _slotIndex);
	if (!check.Ok || !::Wuxia.Slots.isSlotUnlocked(_bro, _slotIndex)) return null;
	local slot = c.m.Slots[_slotIndex], def = check.Def;
	return { slot = slot, def = def, left = M.remainingLessonExp(slot, def),
		gate = !M.checkRequirements(_bro, def).Met,
		bonus = "Traits" in ::Wuxia ? ::Wuxia.Traits.getMasteryBonusMult(_bro, def) : 0.0 };
};

::Wuxia.Infusion.quote <- function( _bro, _slotIndex, _source, _stash, _target = null )
{
	local M = ::Wuxia.Mastery, t = _target == null ? this.target(_bro, _slotIndex) : _target;
	if (t == null) return null;
	local slot = t.slot, def = t.def;
	local key = "", info = null, count = 1, need = 0, rare = false;
	if (typeof _source == "integer" && _stash != null)
	{
		local items = _stash.getItems();
		if (_source < 0 || _source >= items.len() || items[_source] == null) return null;
		local it = items[_source];
		info = this.itemEffect(it, _bro, _slotIndex, def);
		if (info == null || !("Amount" in info)) return null;
		key = this.stashKey(it);
		rare = ::Wuxia.hasMember(it.m, "CoreID") || (it.getID() == "misc.wx_pill_item" && it.getPillGrade() >= 3);
	}
	else if (typeof _source == "string")
	{
		local page = ::Wuxia.Slots.getManualDef(_source);
		if (page == null) return null;
		count = ::Wuxia.Library.getPageCount(_source);
		if (count < 1) return null;
		need = page.FragmentsNeeded;
		rare = page.Quality == "unique" || page.Quality == "secret";
		info = M.pageEffect(def, page);
		key = _source + "/" + count;
	}
	else return null;
	local gain = M.applyMasteryBonus(info.Amount, t.bonus);
	local amount = ::Math.min(gain, t.left);
	if (amount < 1) return null;
	local full = t.gate && amount == t.left;
	local confirm = rare || gain > amount || (need > 0 && count <= need);
	local ticket = _bro.getID() + "/" + _slotIndex + "/" + def.ID + "/" + slot.Tier + "/" + slot.Exp
		+ "/" + _source + "/" + key + "/" + gain + "/" + amount + (full ? "/1" : "/0");
	return { manualID = def.ID, slotIndex = _slotIndex, tier = slot.Tier, exp = slot.Exp,
		source = _source, key = key, count = count, need = need, rare = rare,
		amount = amount, unused = gain - amount, note = info.Note, atGate = full,
		confirm = confirm, ticket = ticket };
};

::Wuxia.Infusion.claim <- function( _bro, _slotIndex, _source, _stash, _ticket, _confirmed )
{
	local q = this.quote(_bro, _slotIndex, _source, _stash);
	if (q == null || typeof _ticket != "string" || _ticket != q.ticket)
		return { Ok = false, Reason = "功法或材料已经变化，请重新核对。未消耗材料。" };
	if (q.confirm && _confirmed != true)
		return { Ok = false, Reason = "请先核对本次用料和可得火候。" };
	if (typeof _source == "string") return ::Wuxia.Library.infuseSlotWithPage(_bro, _slotIndex, _source);

	local it = _stash.getItems()[_source];
	local info = this.itemEffect(it, _bro, _slotIndex, ::Wuxia.Slots.getManualDef(q.manualID));
	local res = ::Wuxia.Mastery.infuseWithPill(_bro, _slotIndex, info.Amount);
	if (!res.Ok) return res;
	res.Effect <- info;
	res.Item <- it;
	_stash.removeByIndex(_source);
	return res;
};
