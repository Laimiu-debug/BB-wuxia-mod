// Two people keep one memory from the field. Reenactment and teaching
// spend the same signed pair of marks. No new resource, item or slot.
::Wuxia.Apprentice <- {};
local lesson = ::Wuxia.Apprentice;

lesson.place <- function( _bro, _book )
{
	local c = ::Wuxia.Slots.getContainer(_bro);
	if (c == null) return null;
	c.ensureSlotsRegisteredInLearned();
	local prior = c.getLearnedEntry(_book.ID);
	if (prior != null && !prior.IsFragment) return null;
	local inner = _book.Category == "neigong";
	local slot = inner ? 0 : 1;
	local hand = _bro.getItems().getItemAtSlot(::Const.ItemSlot.Mainhand);
	local fits = inner || (hand != null && ::Wuxia.CombatRules.matchesWeapon(hand, _book.WeaponTypes));
	// An empty primary slot can still have another inner art in a free slot.
	// Let the player decide whether to take the risk of conflicting elements.
	if (inner) foreach (other in c.m.Slots)
	{
		local def = ::Wuxia.Slots.getPracticedDef(c, other);
		if (def != null && def.Category == "neigong") { fits = false; break; }
	}
	local equip = fits && c.m.Slots[slot].ManualID == null && ::Wuxia.Slots.canEquipManual(_bro, slot, _book.ID, false).Ok;
	local label = prior != null ? "补全残本" : (equip ? "即学即用" : (fits || inner ? "留在已学" : "需换兵器"));
	return { id = _bro.getID(), name = _bro.getName(), label = label, equip = equip, slot = slot, fragment = prior != null };
};

lesson.receive <- function( _pupil, _id, _place )
{
	local res = ::Wuxia.Slots.learnManual(_pupil, _id, false);
	if (!res.Ok) return { ok = false, message = res.Reason };
	local used = _place.equip && ::Wuxia.Slots.equipLearnedManual(_pupil, _place.slot, _id).Ok;
	local verb = res.UpgradedFragment ? "补全了" : "学会了";
	local where = used ? (_place.slot == 0 ? "已配入主修内功槽。" : "已配入基础外功槽。") : "原有配槽不变。";
	return { ok = true, message = _pupil.getName() + verb + "《" + res.ManualName + "》，" + where };
};

lesson.offers <- function( _student = null )
{
	local roster = {}, ready = [], later = [];
	foreach (bro in ::Wuxia.Events.getAliveBros())
	{
		local mark = ::Wuxia.Mastery.lessonMark(bro);
		if (mark != 0 && !bro.isGuest()) roster[mark] <- bro;
	}
	foreach (mark, teacher in roster)
	{
		if (!((-mark) in roster) || teacher.getFlags().has("wx_passed_flame")) continue;
		local pupil = roster[-mark];
		if (_student != null && pupil.getID() != _student.getID()) continue;
		if (pupil.getFlags().has("wx_received_flame")) continue;
		local c = ::Wuxia.Slots.getContainer(teacher), flags = teacher.getFlags();
		if (c == null) continue;
		local scene = flags.has("wx_lesson_scene") ? flags.get("wx_lesson_scene") : "strike";
		local lead = mark > 0 ? teacher.getName() : pupil.getName(), other = mark > 0 ? pupil.getName() : teacher.getName();
		local act = scene == "step" ? lead + "掩护" + other + "脱身" : scene == "cover" ? lead + "换下了" + other : (scene == "challenge" ? lead + "替" + other + "引开强敌"
			: lead + "先开了破绽，" + other + "随后接招");
		local foe = flags.has("wx_lesson_rival") ? flags.get("wx_lesson_rival") : "旧敌";
		foreach (slot in c.m.Slots)
		{
			if (slot.Tier < 2 || slot.IsFragment) continue;
			local book = ::Wuxia.Slots.getPracticedDef(c, slot);
			if (book == null || book.Quality != "common" || (book.Category != "neigong" && book.Category != "waigong")) continue;
			local place = this.place(pupil, book);
			if (place == null || (_student != null && !place.equip)) continue;
			local move = book.Category == "neigong" ? "主修后，二级可择行功法" : "配上相合的兵器后生效";
			if ("WX_FieldForm" in book) move = "一重可使「" + ::Wuxia.Teamwork.Forms[book.WX_FieldForm].Name + "」";
			if (book.ID == "wx_manual_jichujian") move = "一重可使「清风连环剑·起剑」";
			local row = {
				ticket = mark + "/" + teacher.getID() + "/" + pupil.getID() + "/" + book.ID + "/" + slot.Tier + "/" + place.label + "/" + place.equip,
				master = teacher.getID(), pupil = pupil.getID(), mid = book.ID, teacher = teacher.getName(), name = pupil.getName(),
				book = book.Name, icon = book.Icon, hint = move, tier = slot.Tier, label = place.label, equip = place.equip, slot = place.slot, fragment = place.fragment,
				inner = book.Category == "neigong", text = "那回对阵" + foe + "，" + act + "。"
			};
			if (_student != null)
			{
				row.first <- book.Levels[0].Summary;
				row.next <- ::Wuxia.Teamwork.breakthrough(book.ID,2);
			}
			if (place.equip || place.fragment) ready.push(row);
			else later.push(row);
		}
	}
	foreach (item in later) ready.push(item);
	return ready;
};

// A shortcut into the existing lesson, not another way to earn one.
// Only display compatible empty first-level slots. Learning to keep a book
// for later or completing an equipped fragment still uses the inn.
lesson.inCompany <- function( _pupil )
{
	if (_pupil == null || !::Wuxia.hasWorldField("Flags") || ::Wuxia.ReadyMoves.inBattle()
		|| !::Wuxia.Mastery.lessonMark(_pupil) || _pupil.getFlags().has("wx_received_flame")) return [];
	return this.offers(_pupil);
};

lesson.teach <- function( _list, _ticket, _town )
{
	local offer = null;
	foreach (row in _list) if (row.ticket == _ticket) offer = row;
	if (offer == null) return { ok = false, message = "这段往事已变，请重新看一看搭档和功法。" };
	local teacher = null, pupil = null;
	foreach (bro in ::Wuxia.Events.getAliveBros())
	{
		if (bro.getID() == offer.master) teacher = bro;
		else if (bro.getID() == offer.pupil) pupil = bro;
	}
	if (teacher == null || pupil == null) return { ok = false, message = "搭档已离队。" };
	local result = this.receive(pupil, offer.mid, offer);
	if (!result.ok) return result;
	local tf = teacher.getFlags(), pf = pupil.getFlags();
	::Wuxia.OldFriends.closeLesson(teacher,pupil);
	tf.set("wx_lesson_pair", 0);
	pf.set("wx_lesson_pair", 0);
	local where = _town == null ? "行军途中，" : "在" + _town.getName() + "，";
	tf.set("wx_passed_flame", where + "把《" + offer.book + "》传给了" + pupil.getName() + "。");
	pf.set("wx_received_flame", where + "跟" + teacher.getName() + "学了《" + offer.book + "》。");
	::Wuxia.UI.playShowcaseSound(_town == null ? "leaf_turn" : "wx_cross_cups");
	result.teacher <- offer.teacher;
	result.pupil <- offer.name;
	result.book <- offer.book;
	result.text <- offer.text;
	return result;
};
