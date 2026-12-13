// Shared keepsakes are cosmetic. The permanent key is the pair, not either
// member's battle ID. Only their present partnership can advance a wish.
::Wuxia.Wishes <- {
	Rows = [
		{ ID = "carp", Name = "逆水双鲤", Thread = "金鲤与银鲤", Task = "并肩上阵。一人用「换位接阵」或「揽敌护友」替另一人解围，两人平安归队。", Hint = "替彼此换位或叫阵解围。", Line = "“你别松手。”那人用力一拽，自己也跌进了泥里。", Ending = "“上岸的时候，你手抖个什么劲？”那人不答，只摊开掌心。两枚鲤鱼扣一金一银，叫汗水浸得发亮。" },
		{ ID = "crane", Name = "两地书", Thread = "白鹤与金鹤", Task = "在驿站让其中一人携家书，亲手送达或带回回音。也可隔日到另一座城的酒肆，共写一封家信。", Hint = "亲自送信，或隔日在异地酒肆合写家信。", Line = "“你写，我念。”半个时辰过去，纸上只有平安二字。", Ending = "一人记起檐下的柿子，一人记起母亲晒的被褥。信写了三张，舍不得丢的草纸折成两只鹤，别在彼此肩头。" },
		{ ID = "peaks", Name = "共看山河", Thread = "日峰与月岭", Task = "一同走到两处不同的山河风物地点。旧地重游也算，路过城镇、听人指路都不算。", Hint = "亲访两处不同的山河风物。", Line = "“书上的山河好看么？”“缺了你我，差了那么一点。”", Ending = "一人把山头的太阳画在布上，一人等到入夜才动笔。两片衣角拼在一处，便有了山里的一整天。" }
	],
	ByKey = {}
};
local wishes = ::Wuxia.Wishes;
foreach (d in wishes.Rows) wishes.ByKey[d.ID] <- d;

wishes.read <- function( _key, _town = null )
{
	local pals = ::Wuxia.OldFriends, f = ::World.Flags, k = _key;
	local w = { active = pals.word(f,k+"want"), worn = pals.word(f,k+"silk"),
		first = pals.word(f,k+"seen"), town = pals.word(f,k+"send"), date = pals.number(f,k+"date"),
		canWrite = false, done = {}, total = 0, seal = "" };
	w.canWrite = w.active == "crane" && _town != null && _town.getID() != pals.number(f,k+"from") && ::World.getTime().Days > w.date;
	foreach (d in this.Rows)
	{
		local day = pals.number(f,k+"done_"+d.ID);
		if (!day) continue;
		w.done[d.ID] <- { day = day, memory = pals.word(f,k+"story_"+d.ID) };
		w.total++;
	}
	w.seal = w.active + "/" + w.worn + "/" + w.total;
	return w;
};

wishes.brief <- function( _k )
{
	local pals = ::Wuxia.OldFriends, f = ::World.Flags, id = pals.word(f,_k+"want");
	if (!(id in this.ByKey)) return "";
	local d = this.ByKey[id], line = d.Hint;
	if (id == "peaks" && pals.word(f,_k+"seen") != "") line = "已去" + pals.word(f,_k+"seen") + "，还差另一处。";
	return "\n同心愿 · " + d.Name + "　" + line;
};

wishes.badge <- function( _flags )
{
	if (!::Wuxia.hasWorldField("Flags")) return "";
	local pals = ::Wuxia.OldFriends, id = pals.number(_flags,"wx_pal_no"), mate = pals.number(_flags,"wx_pal_with");
	if (!id || !mate) return "";
	local k = pals.key(id,mate), f = ::World.Flags, cloth = pals.word(f,k+"silk");
	if (!(cloth in this.ByKey)) return "";
	return "wx_wish_" + cloth + (pals.number(f,k+"lead") == id ? "1" : "2");
};

wishes.finish <- function( _a, _b, _id, _memory )
{
	local pals = ::Wuxia.OldFriends, f = ::World.Flags, k = pals.key(pals.tag(_a),pals.tag(_b));
	if (pals.word(f,k+"want") != _id || pals.number(f,k+"done_"+_id)) return "";
	f.set(k+"done_"+_id,::World.getTime().Days);
	f.set(k+"story_"+_id,_memory);
	f.set(k+"want","");
	f.set(k+"silk",_id);
	foreach (p in [_a,_b]) ::Wuxia.Appearance.refreshActorSprites(p);
	local words = _a.getName() + "与" + _b.getName() + "如愿，得「" + this.ByKey[_id].Name + "」。";
	return words;
};

wishes.choose <- function( _row, _a, _b, _op, _town )
{
	local w = _row.wish, f = ::World.Flags, k = _row.key;
	if (!_row.active || _row.grade < 2) return "两人相知并结伴后，才能一起立愿。";
	if (_op == "write")
	{
		if (!w.canWrite) return "隔日到另一座城的酒肆，再来共写家书。";
		local memory = "从" + w.town + "到" + _town.getName() + "，两人在客栈借了纸笔，给家里捎了一声平安。";
		return this.finish(_a,_b,"crane",memory);
	}
	if (_op == "rest")
	{
		f.set(k+"want","");
		return "心愿先搁一搁，走过的地方还记着。";
	}
	if (_op == "plain" || _op in w.done)
	{
		f.set(k+"silk",_op == "plain" ? "" : _op);
		foreach (p in [_a,_b]) ::Wuxia.Appearance.refreshActorSprites(p);
		return _op == "plain" ? "换回立约时的信物。" : "换上「" + this.ByKey[_op].Name + "」。手选的风物披肩仍会盖住它。";
	}
	if (!(_op in this.ByKey) || w.active == _op) return "这一桩已记下。";
	f.set(k+"want",_op);
	f.set(k+"date",::World.getTime().Days);
	f.set(k+"from",_town.getID());
	f.set(k+"send",_town.getName());
	return "定下「" + this.ByKey[_op].Name + "」。" + this.ByKey[_op].Hint;
};

wishes.post <- function( _who, _title, _where )
{
	local pals = ::Wuxia.OldFriends;
	if (!pals.tag(_who)) return "";
	local mate = pals.partner(_who,pals.all());
	if (mate == null) return "";
	return this.finish(_who,mate,"crane",_who.getName() + "把《" + _title + "》送到了" + _where + "。");
};

wishes.visit <- function( _place )
{
	local pals = ::Wuxia.OldFriends, f = ::World.Flags, people = pals.all(), lines = [];
	foreach (id,bro in people)
	{
		local mate = pals.partner(bro,people);
		if (mate == null || pals.tag(mate) <= id) continue;
		local k = pals.key(id,pals.tag(mate));
		if (pals.word(f,k+"want") != "peaks") continue;
		local seen = pals.word(f,k+"seen");
		if (seen == "")
		{
			f.set(k+"seen",_place);
			lines.push(bro.getName() + "与" + mate.getName() + "同游" + _place + "，再访一处便能如愿。");
		}
		else if (seen != _place) lines.push(this.finish(bro,mate,"peaks","两人一起走过" + seen + "与" + _place + "。"));
	}
	if (!lines.len()) return "";
	return lines[0] + (lines.len() > 1 ? "另有 " + (lines.len()-1) + " 对，回酒肆翻看。" : "");
};
