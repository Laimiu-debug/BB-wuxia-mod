// Stand-alone encounters, routed through the native scenario menu. No campaign IDs.
::Wuxia.Trials <- {
	Fights = [
		{ ID = "boss_jiuwei", Name = "青丘 · 三灯照影", Terrain = "combat_basics", Band = "入门", Count = 5,
		  Brief = "月灯断近击换影，檐灯散迷障，结灯暂封替命。破灯后，趁九尾行动前换人远射本体，能压住狐火扇。" },
		{ ID = "boss_xingtian", Name = "常羊 · 舞干戚", Terrain = "combat_basics", Band = "进阶", Count = 6,
		  Brief = "引刑天狂舞，挥空也会露脐。收招后先用斧击，再换同伴攻其弱处。别让整队都站在他身边。" },
		{ ID = "boss_baize", Name = "东望 · 无字卷", Terrain = "combat_basics", Band = "进阶", Count = 6,
		  Brief = "白泽会记住见过的招式。两人接连用它还没见过的招，能打断识破。留一手绝活，不要一上来全交。" },
		{ ID = "boss_zhuyin", Name = "钟山 · 天地开阖", Terrain = "combat_basics", Band = "险局", Count = 7,
		  Brief = "闭目是寒夜，睁眼是赤昼。等它吞风时出手，换斧手补上重击。别在寒夜前用尽内息。" },
		{ ID = "boss_xiangliuwang", Name = "共工台 · 九首毒泽", Terrain = "combat_basics", Band = "险局", Count = 7,
		  Brief = "血首还在，苦泽就能养出新头。让修习阳功的弟子斩首封住断口，再由弓手远射本体。先看脚下的泽。" },
		{ ID = "boss_gonggong", Name = "不周 · 逆浪登高", Terrain = "combat_basics", Band = "险局", Count = 7,
		  Brief = "共工留下三道水纹，下次行动时结冰。先上高地，从高处换人接连命中本体，或击碎蛇躯，都可止水。" }
	]
};

::Wuxia.Trials.find <- function( _id )
{
	foreach (fight in this.Fights) if (fight.ID == _id) return fight;
	return null;
};

::Wuxia.Trials.picture <- function( _id )
{
	return this.find(_id) == null ? "gfx/ui/events/wx_ev_21.png" : "gfx/ui/events/wx_omen_" + _id.slice(5) + ".png";
};

// A native scenario key is a number < 100. Allocate unused values per screen
// instead of replacing any base scenario or assuming a fixed list length.
::Wuxia.Trials.extend <- function( _state, _rows )
{
	if (_rows == null || typeof _rows != "array") return _rows;
	local used = {}, assigned = {}, result = [];
	foreach (row in _rows) if ("id" in row) used[row.id] <- true;
	local id = 80;
	foreach (f in this.Fights)
	{
		while (id < 100 && (id in used)) id++;
		if (id >= 100) break;
		assigned[id] <- f.ID;
		result.push({ id = id, name = "演武 · " + f.Name,
			description = "[p=c][img]" + this.picture(f.ID) + "[/img][/p]\n[p=c]" + f.Band + "  ·  " + f.Count
				+ " 人  ·  单场演武[/p]\n[p=c]" + f.Brief + "[/p]\n[p=c]独立队伍，不读写战役进度。[/p]" });
		id++;
	}
	_state.m.WX_TrialIds <- assigned;
	result.extend(_rows);
	return result;
};

::Wuxia.HooksMod.hook("scripts/states/main_menu_state", function( q )
{
	if (!::Wuxia.qHas(q, "scenario_menu_module_onQueryData") || !::Wuxia.qHas(q, "onSiblingAdded")) return;

	q.scenario_menu_module_onQueryData = @(__original) function()
	{
		return ::Wuxia.Trials.extend(this, __original());
	};

	q.onSiblingAdded = @(__original) function( _stateName )
	{
		local id = this.m.SelectedScenarioID;
		if (_stateName == "TacticalState" && id != null && "WX_TrialIds" in this.m && id in this.m.WX_TrialIds)
		{
			local trial = ::new("scripts/scenarios/tactical/wx_mountain_trial");
			trial.m.WX_Fight = ::Wuxia.Trials.find(this.m.WX_TrialIds[id]);
			this.RootState.get(_stateName).setScenario(trial);
			return;
		}
		return __original(_stateName);
	};
});
