// The native contract remains the sole owner of the job and its payment.
// An optional challenge lives in that same contract's serialized flag bag.
// Only the resulting letter survives after the job has gone away.
::Wuxia.Pledges <- {
	Rows = ::Wuxia.Config.WX_Pledges, Offer = null, Serial = 0,
	Names = { swift = "争朝夕", crew = "一个不少", cargo = "认货路", pair = "两人接招", chart = "探新路", rescue = "出手解围" }
};
local vows = ::Wuxia.Pledges;

vows.active <- function()
{
	if (!::Wuxia.hasWorldField("Contracts") || ::World.Contracts == null) return null;
	local c = ::World.Contracts.getActiveContract();
	if (c == null || !("Flags" in c.m) || c.m.Flags == null) return null;
	local f = c.m.Flags;
	return f.has("wx_vow_kind") && !f.has("wx_vow_ended") ? f : null;
};

vows.chart <- function( _before = null )
{
	local log = "|";
	foreach (group in [::World.EntityManager.getSettlements(),::World.EntityManager.getLocations()])
	{
		foreach (s in group)
		{
			if (s == null || !s.isAlive() || !s.isDiscovered()) continue;
			local id = "|" + s.getID() + "|";
			if (_before != null && _before.find(id) == null) return s.getName();
			if (_before == null) log += s.getID() + "|";
		}
	}
	return _before == null ? log : "";
};

vows.pitch <- function( _contract, _spec )
{
	if (_spec == null || !("Flags" in _contract.m) || _contract.m.Flags == null || !::Wuxia.Events.isWorldReady()) return null;
	local kind = null;
	foreach (k,d in this.Rows)
	{
		foreach (t in d.Types)
		{
			local key = "contract." + t;
			if (key in ::Wuxia.Contracts.SpecMap && ::Wuxia.Contracts.SpecMap[key] == _spec) { kind = k; break; }
		}
		if (kind != null) break;
	}
	local f = _contract.m.Flags;
	if (kind == null || f.has("wx_vow_ended")) return null;
	local d = this.Rows[kind];
	// Revisiting a listing before accepting it takes a fresh roster and date.
	if (!f.has("wx_vow_kind") || this.active() != f)
	{
		f.set("wx_vow_kind",kind);
		f.set("wx_vow_day",::World.getTime().Days);
		if (!f.has("wx_vow_way")) f.set("wx_vow_way",d.Plans[0]);
		if (d.Plans.find("crew") != null)
		{
			local ids = "";
			foreach (bro in ::Wuxia.Events.getAliveBros())
				if (::Wuxia.OldFriends.eligible(bro)) ids += ::Wuxia.OldFriends.tag(bro,true) + ",";
			f.set("wx_vow_crew",ids);
		}
		if (d.Plans.find("chart") != null) f.set("wx_vow_sites",this.chart());
		if (d.Plans.find("cargo") != null)
		{
			local origin = "Home" in _contract.m ? _contract.m.Home : null;
			f.set("wx_vow_origin",origin == null ? "" : ::Wuxia.Streets.key(origin));
		}
	}
	this.Offer = f.weakref();
	++this.Serial;
	return kind;
};

vows.way <- function( _f, _way )
{
	local d = this.Rows[_f.get("wx_vow_kind")], due = _f.getAsInt("wx_vow_day") + d.Days;
	switch (_way)
	{
		case "swift": return "第 " + due + " 日结束前交差";
		case "crew": return "接活时的同伴全员在队存活";
		case "pair": return "委托期间接上同伴的破绽一次";
		case "rescue": return "委托期间换位或叫阵解围一次";
		case "chart": return "新发现一处聚落或据点";
		case "cargo":
			local k = _f.get("wx_vow_origin"), goods = ::Wuxia.Goods.Rows;
			return "交差时带" + (k in goods ? goods[k].Name : "一包地方特产") + "，留在行囊";
	}
	return "";
};

// Only a live listing can receive a choice. The two native price / accept
// buttons never depend on the asynchronous control in the picture caption.
vows.select <- function( _args )
{
	local f = this.Offer;
	if (f == null || f.has("wx_vow_ended") || _args[0] != f.get("wx_vow_kind")) return null;
	local k = _args[0], d = this.Rows[k];
	if (_args.len() > 1)
	{
		if (_args[1] != this.Serial || d.Plans.find(_args[2]) == null) return null;
		f.set("wx_vow_way",_args[2]);
	}
	local list = [];
	foreach (plan in d.Plans) list.push({ id = plan, title = this.Names[plan], need = this.way(f,plan) });
	return { serial = this.Serial, key = k, plans = list, picked = f.get("wx_vow_way"), name = d.Person, title = d.Name };
};

vows.deed <- function( _kind, _line )
{
	local f = this.active();
	if (f == null || f.has("wx_vow_deed")) return;
	local key = f.get("wx_vow_way");
	if ((key == "pair" && _kind == "strike") || (key == "rescue" && (_kind == "cover" || _kind == "challenge")))
		f.set("wx_vow_deed",_line);
};

vows.proof <- function( _f )
{
	local d = this.Rows[_f.get("wx_vow_kind")], plan = _f.get("wx_vow_way"), day = ::World.getTime().Days;
	switch (plan)
	{
		case "swift":
			local due = _f.getAsInt("wx_vow_day") + d.Days;
			return day == due ? "踩着最后一天交差" : day < due ? "第 " + day + " 日交差，比约期早 " + (due-day) + " 天" : "";
		case "crew":
			local live = {}, ids = _f.get("wx_vow_crew");
			foreach (b in ::Wuxia.Events.getAliveBros())
				if (::Wuxia.OldFriends.eligible(b)) live[::Wuxia.OldFriends.tag(b).tostring()] <- true;
			foreach (id in split(ids,",")) if (id.len() && !(id in live)) return "";
			return ids == "" ? "" : "启程时的同伴都在";
		case "cargo":
			local origin = _f.get("wx_vow_origin");
			foreach (k,cnt in ::Wuxia.Goods.cargo())
				if (k == origin || origin == "") return "随身带着" + ::Wuxia.Goods.Rows[k].Name;
			return "";
		case "chart":
			if (_f.has("wx_vow_deed")) return _f.get("wx_vow_deed");
			local s = this.chart(_f.get("wx_vow_sites"));
			return s != "" ? "新访" + s : "";
	}
	return _f.has("wx_vow_deed") ? _f.get("wx_vow_deed") : "";
};

// The same contract can visit several payment screens. Seal it once, on
// the explicit reward stage already used for settlement reputation.
vows.end <- function( _contract )
{
	if (!("Flags" in _contract.m) || _contract.m.Flags == null) return null;
	local f = _contract.m.Flags;
	if (!f.has("wx_vow_kind")) return null;
	local k = f.get("wx_vow_kind"), d = this.Rows[k], plan = f.get("wx_vow_way");
	if (!f.has("wx_vow_ended"))
	{
		local line = this.proof(f);
		f.set("wx_vow_ended",line);
		if (line != "")
		{
			local t = ::Wuxia.Tides, code = k + "_" + plan;
			t.set("mail_" + code,t.val("mail_" + code) + 1);
			t.set("when_" + code,::World.getTime().Days);
			t.set("proof_" + code,line);
		}
	}
	local proof = f.get("wx_vow_ended");
	local note = proof != "" ? proof + "。进任一城，点街旁风信领" + d.Person + "的谢礼。" :
		"没有赶上" + d.Person + "的托付。原议报酬照旧。";
	return { key = k, note = "【" + d.Name + "】" + note, ok = proof != "" };
};

vows.letters <- function()
{
	local list = [], t = ::Wuxia.Tides;
	foreach (k,d in this.Rows)
	{
		foreach (i,plan in d.Plans)
		{
			local code = k + "_" + plan, n = t.val("mail_" + code);
			if (!n) continue;
			list.push({ code = code, k = k, day = t.val("when_" + code), n = n, branch = i, plan = plan });
		}
	}
	list.sort(@(a,b) a.day != b.day ? b.day <=> a.day : a.code <=> b.code);
	return list;
};

vows.mail <- function( _town )
{
	local out = [], t = ::Wuxia.Tides;
	foreach (p in this.letters())
	{
		local d = this.Rows[p.k], prize = t.prize(d);
		out.push({ tag = "l" + p.code, id = p.code, key = p.k, start = p.n, phase = "mail", title = d.Name, name = d.Person,
			person = this.Names[p.plan], pin = false, localVisit = true, when = "第 " + p.day + " 日",
			bearing = "待领 " + p.n + " 份", text = p.branch == 0 ? d.First : d.Other, image = "job_" + p.k + "_end",
			deal = t.val("proof_" + p.code,""), note = "三样谢礼选一份。百工帖可在风信里请人解急，最多存三张。",
			options = [
				{ id = "guild", title = "收百工帖", info = "行内匠人替你解一次急　现有 " + t.val("guild") + " 张", enabled = t.val("guild") < 3 },
				{ id = "supply", title = "领补给", info = d.Return + prize, enabled = prize.find("+") != null },
				{ id = "tea", title = "请众人喝茶", info = "全队心情略有好转", enabled = true }
			] });
	}
	return out;
};

vows.claim <- function( _town, _id, _count, _which )
{
	local t = ::Wuxia.Tides;
	foreach (p in this.letters())
	{
		if (p.code != _id || p.n != _count) continue;
		local d = this.Rows[p.k], grant = d.Supply, note = "";
		if (_which == "guild" && t.val("guild") < 3)
		{
			t.set("guild",t.val("guild") + 1);
			note = "收下一张百工帖。进有急事的城就能请人帮忙。";
		}
		else if (_which == "supply" && t.prize(d).find("+") != null)
		{
			note = "收下补给" + t.prize(d) + "。";
			::Wuxia.Events.addSupplies(grant[0],grant[1],grant[2]);
		}
		else if (_which == "tea")
		{
			::Wuxia.Events.addCompanyMood(0.35,"在" + _town.getName() + "同" + d.Person + "喝过茶");
			note = "在" + _town.getName() + "喝了一壶好茶，全队心情略有好转。";
		}
		if (note != "") t.set("mail_" + p.code,p.n - 1);
		return note;
	}
	return "";
};

vows.tracker <- function( _list )
{
	local f = this.active(), letters = this.letters(), owed = 0;
	foreach (p in letters) owed += p.n;
	if (f == null && !owed) return _list;
	local row = { wxVow = true, owed = owed, canComplete = false, active = f != null,
		brief = "风信 · 有谢礼", title = "街坊托付　" + owed + " 份谢礼", detail = "进任一城，点街右风信", proof = "领百工帖或补给" };
	if (f != null)
	{
		local k = f.get("wx_vow_kind"), path = f.get("wx_vow_way"), d = this.Rows[k];
		row.brief = "托付 · " + this.Names[path];
		row.title = d.Person + " · " + this.Names[path];
		row.detail = this.way(f,path);
		local proof = this.proof(f);
		if (path == "chart" && proof != "") f.set("wx_vow_deed",proof);
		if (path == "swift") row.proof = proof != "" ? "今日第 " + ::World.getTime().Days + " 日" : "已经过期，主约照旧";
		else if (path == "crew") row.proof = proof != "" ? "眼下人都齐" : "有人离队，主约照旧";
		else row.proof = proof == "" ? "还没办到，主约照旧" : proof;
		if (owed > 0) row.proof += "　另有谢礼 " + owed;
	}
	if (f != null) _list.insert(0,row);
	else _list.push(row);
	return _list;
};
