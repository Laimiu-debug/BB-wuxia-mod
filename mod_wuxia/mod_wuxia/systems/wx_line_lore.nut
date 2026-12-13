// NPC shoulder knots double as tells. The advantage is a change of target,
// not a roll bonus. Only the first successful read can give a new opening.
::Wuxia.LineLore <- {
	ByType = {
		bandit_thug = "knot", bandit_raider = "knot", bandit_marksman = "feather",
		nomad_cutthroat = "sand", nomad_outlaw = "sand",
		footman = "scale", conscript = "scale", billman = "silk", arbalester = "silk",
		barbarian_thrall = "fang", barbarian_marauder = "fang"
	},
	Signs = {
		knot = { Name = "红绳", Habit = "爱跟同伙围人", Reply = "两人分站他两侧，彼此不相邻时贴身出手", Men = [1,2,3,18], Women = [15,13] },
		feather = { Name = "翠翎", Habit = "专挑无盾的人", Reply = "贴身出手，逼他收势", Men = [1,3,18], Women = [13,15] },
		sand = { Name = "黄巾", Habit = "爱截落单的人", Reply = "与同伴并肩，贴身出手", Men = [7,8,9], Women = [16,17] },
		scale = { Name = "青鳞", Habit = "爱替身边同袍解围", Reply = "趁他身边没有同伙，贴身出手", Men = [4,5,6,14], Women = [13,17] },
		silk = { Name = "白绶", Habit = "专挑已被缠住的人", Reply = "同伴贴住他，你隔一格或更远接应", Men = [4,5,6,14], Women = [13,17] },
		fang = { Name = "黑牙", Habit = "爱追气血只剩半数或更少的人", Reply = "等他近战落空，在他下回合前贴身还手", Men = [10,11,12], Women = [15,17] }
	},
	Fallen = ["02","03","27","20","05","08","17","12","30","19","32","08","37","15","45","35","47","31"]
};
local line = ::Wuxia.LineLore;

line.dress <- function( _who, _key )
{
	local m = _who.m;
	if (!(_key in this.ByType) || "WX_LineSign" in m || "WX_CustomEnemyBust" in m
		|| "WX_Duel" in m || "WX_BossID" in m || "WX_Trial" in m || "WX_SchoolRole" in m) return;
	m.WX_LineSign <- this.ByType[_key];
	m.WX_LoreSeed <- ::Wuxia.Appearance.computeActorSeed(_who);
	m.WX_LoreSpent <- false;
	m.WX_LineMissed <- false;
};

line.face <- function( _who, _fi )
{
	local seed = _who.m.WX_LoreSeed;
	if (seed % 5 == 0) return "wx_head_" + ::Wuxia.Appearance.pad2(_fi);
	local row = this.Signs[_who.m.WX_LineSign];
	local pool = ::Wuxia.Appearance.isFemaleFace(_fi) ? row.Women : row.Men;
	return "wx_roadface_" + ::Wuxia.Appearance.pad2(pool[(seed / 17) % pool.len()]);
};

// Adjacent to tile and allied to side. Do not disclose a hidden reinforcement
// in the hover text. A pincer needs two non-adjacent approaches to one hex.
line.hasMate <- function( _side, _tile, _pincer = false, _players = false )
{
	for (local i = 0; i < ::Const.Direction.COUNT; ++i)
	{
		if (!_tile.hasNextTile(i)) continue;
		local adj = _tile.getNextTile(i);
		if (!adj.IsOccupiedByActor || !adj.IsVisibleForPlayer) continue;
		local ally = adj.getEntity();
		if (ally.getID() == _side.getID() || !ally.isAlive() || !_side.isAlliedWith(ally)
			|| !::Wuxia.Breathing.visible(ally) || (_players && !ally.isPlayerControlled())) continue;
		if (!_pincer || adj.getDistanceTo(_side.getTile()) > 1) return true;
	}
	return false;
};

line.focus <- function( _who, _target, _skill )
{
	if (!_target.isPlayerControlled() || !_skill.isAttack() || _who.isAlliedWith(_target)
		|| !::Wuxia.isOnMap(_who) || !::Wuxia.isOnMap(_target)) return 1.0;
	local t = _target.getTile();
	local fav = false;
	switch (_who.m.WX_LineSign)
	{
		case "knot": fav = this.hasMate(_who, t); break;
		case "feather": fav = !_target.isArmedWithShield(); break;
		case "sand": fav = !this.hasMate(_target, t); break;
		case "scale":
			// The comrade must be next to both the guard and their intended foe.
			local tile = _who.getTile();
			for (local i = 0; i < ::Const.Direction.COUNT; ++i)
			{
				if (!tile.hasNextTile(i)) continue;
				local adj = tile.getNextTile(i);
				if (adj.IsOccupiedByActor && adj.getDistanceTo(t) == 1 && adj.getEntity().isAlive()
					&& _who.isAlliedWith(adj.getEntity())) { fav = true; break; }
			}
			break;
		case "silk": fav = this.hasMate(_who, t); break;
		case "fang": fav = _target.getHitpoints() * 2 <= _target.getHitpointsMax(); break;
	}
	return fav ? 1.24 : 1.0;
};

line.miss <- function( _who, _target, _skill )
{
	if (!("WX_LineSign" in _who.m) || _who.m.WX_LineSign != "fang" || _who.m.WX_LoreSpent
		|| _target == null || !_target.isPlayerControlled() || _who.isAlliedWith(_target)
		|| _skill.isRanged() || !::Wuxia.Breathing.visible(_who) || !::Wuxia.Breathing.visible(_target)) return;
	_who.m.WX_LineMissed = true;
};

line.matches <- function( _foe, _user, _skill )
{
	if (_foe.m.WX_LoreSpent || _user == null || _skill == null || !("m" in _skill)
		|| !("IsWeaponSkill" in _skill.m) || !_skill.m.IsWeaponSkill || ("IsAOE" in _skill.m && _skill.m.IsAOE)
		|| !_skill.isAttack() || _skill.getID().find("actives.wx_") == 0 || !_user.isPlayerControlled()
		|| !_user.isAlive() || !_foe.isAlive() || _user.isAlliedWith(_foe) || !::Wuxia.TileField.isLiveTactical()
		|| !::Wuxia.Breathing.visible(_user) || !::Wuxia.Breathing.visible(_foe)
		|| ::Wuxia.Teamwork.hasOpening(_foe)) return false;
	local active = ::Tactical.TurnSequenceBar.getActiveEntity();
	if (active == null || active.getID() != _user.getID()) return false;
	local here = _user.getTile(), there = _foe.getTile();
	local reach = here.getDistanceTo(there);
	if (_foe.m.WX_LineSign == "silk") return reach >= 2 && this.hasMate(_user, there, false, true);
	if (reach != 1 || _skill.isRanged()) return false;
	switch (_foe.m.WX_LineSign)
	{
		case "knot": return this.hasMate(_user, there, true, true);
		case "feather": return true;
		case "sand": return this.hasMate(_user, here, false, true);
		case "scale": return !this.hasMate(_foe, there);
		case "fang": return _foe.m.WX_LineMissed;
	}
	return false;
};

line.reveal <- function( _foe, _user )
{
	if (!_foe.isAlive() || !::Wuxia.isOnMap(_foe) || _foe.m.WX_LoreSpent || ::Wuxia.Teamwork.hasOpening(_foe)) return;
	_foe.m.WX_LoreSpent = true;
	::Wuxia.Teamwork.leaveOpening(_user, _foe);
	::Wuxia.RiverForms.response(_foe.getTile(), "pair", _user);
	local sign = this.Signs[_foe.m.WX_LineSign].Name;
	::Tactical.EventLog.log("【识招·" + sign + "】" + _user.getName() + "看穿了" + _foe.getName() + "的路数，留下破绽。");
};

line.tip <- function( _foe, _skill, _ret )
{
	if (!::Wuxia.TileField.isLiveTactical() || !this.Signs.rawin(_foe.m.WX_LineSign)
		|| _foe.isAlliedWithPlayer() || !::Wuxia.Breathing.visible(_foe)) return;
	local key = _foe.m.WX_LineSign, row = this.Signs[key];
	local user = ::Tactical.TurnSequenceBar.getActiveEntity();
	local info = "【" + row.Name + "】" + row.Habit + "。";
	if (_foe.m.WX_LoreSpent) info += "已识破。";
	else if (this.matches(_foe, user, _skill) && ::Wuxia.Teamwork.returnTarget(user, _skill, _foe) == null)
		info += "[color=" + ::Const.UI.Color.PositiveValue + "]此击伤人或伤甲可留破绽。[/color]";
	else if (key == "fang" && _foe.m.WX_LineMissed) info += "刚刚扑空！他再动前，贴身普攻可破。";
	else if (!::Wuxia.Teamwork.hasOpening(_foe)) info += row.Reply + "。普攻伤人或伤甲可破一次。";
	_ret.push({ id = 342, type = "text", icon = "ui/wx_fengchen/wx_livery_" + key + ".png", text = info });
};
