// Combat feedback only. Never modify a roll, spend resources or move an actor here.
::Wuxia.BattleSound <- { Recent = {}, Steps = {}, Stamp = 0, Voices = 0, Epoch = 0 };

::Wuxia.BattleSound.reset <- function()
{
	this.Recent.clear();
	this.Steps.clear();
	this.Stamp = 0;
	this.Voices = 0;
	++this.Epoch;
};

::Wuxia.BattleSound.now <- function()
{
	if ("Time" in getroottable() && ::Wuxia.hasMember(::Time, "getRealTimeF")) return ::Time.getRealTimeF();
	return ::Wuxia.VFX.getNowF();
};

// Preserve the opening and response when several hits land at once.
// A repeated cue still sounds only once per burst, including on area attacks.
::Wuxia.BattleSound.admit <- function( _key, _now, _major = false )
{
	if (_key == "wx_open" || _key == "wx_follow") _major = true;
	if (_now < this.Stamp || _now - this.Stamp >= 0.115)
	{
		this.Stamp = _now;
		this.Voices = 0;
	}
	if (_key in this.Recent && _now >= this.Recent[_key] &&
		_now - this.Recent[_key] < (_major ? 0.18 : 0.12)) return false;
	if (!_major && this.Voices >= 2) return false;
	this.Recent[_key] <- _now;
	this.Voices++;
	return true;
};

::Wuxia.BattleSound.at <- function( _tile, _key, _volume = 0.53, _major = false )
{
	if (_tile == null || !::Wuxia.VFX.isSfxEnabled() || !("Sound" in getroottable())
		|| !::Wuxia.TileField.isLiveTactical() || !_tile.IsVisibleForPlayer) return;
	try
	{
		if (!this.admit(_key, this.now(), _major)) return;
		::Sound.play("sounds/wx_combat/" + _key + ".wav", ::Const.Sound.Volume.Skill * _volume, _tile.Pos);
	}
	catch (e) { ::Wuxia.VFX.logOnce("wx_sfx_" + _key, e); }
};

::Wuxia.BattleSound.actor <- function( _actor, _key, _volume = 0.53 )
{
	if (_actor == null || !::Wuxia.TileField.isLiveTactical() || !::Wuxia.isOnMap(_actor)) return;
	this.at(_actor.getTile(), _key, _volume);
};

// The departure and travelling sound belong to the cast. The footfall waits
// for the actor to arrive, including the vanilla navigator's asynchronous path.
::Wuxia.BattleSound.takeoff <- function( _actor, _from, _to, _time )
{
	if (!::Wuxia.VFX.isSfxEnabled() || _from == null || _to == null || _from.ID == _to.ID ||
		!::Wuxia.TileField.isLiveTactical() || (!_from.IsVisibleForPlayer && !_to.IsVisibleForPlayer)) return;
	local id = _actor.getID();
	local p = { Epoch = this.Epoch, Actor = _actor, Start = _from, Goal = _to, ID = id, Count = 0 };
	this.Steps[id] <- p;
	this.at(_from, "wx_step_rise", 0.58);
	::Time.scheduleEvent(::TimeUnit.Virtual, ::Math.max(45, (_time * 0.37).tointeger()), function( _p )
	{
		local s = ::Wuxia.BattleSound;
		if (_p.Epoch == s.Epoch && (_p.ID in s.Steps) && s.Steps[_p.ID] == _p && _p.Actor.isAlive())
			s.at(_p.Start, "wx_step_glide", 0.48);
	}, p);
};

::Wuxia.BattleSound.landing <- function( _p )
{
	local s = ::Wuxia.BattleSound;
	if (_p.Epoch != s.Epoch || !(_p.ID in s.Steps) || s.Steps[_p.ID] != _p) return;
	if (::Wuxia.TileField.isLiveTactical() && _p.Actor.isAlive() && ::Wuxia.isOnMap(_p.Actor))
	{
		if (_p.Actor.getTile().ID == _p.Goal.ID)
			s.at(_p.Goal, "wx_step_land", 0.64);
		else if (++_p.Count < 8)
		{
			::Time.scheduleEvent(::TimeUnit.Virtual, 65, s.landing, _p);
			return;
		}
	}
	delete s.Steps[_p.ID];
};

::Wuxia.BattleSound.touchdown <- function( _actor, _ok )
{
	if (this.Steps.len() == 0 || _actor == null) return;
	local id = _actor.getID();
	if (!(id in this.Steps)) return;
	if (_ok) ::Time.scheduleEvent(::TimeUnit.Virtual, 125, this.landing, this.Steps[id]);
	else delete this.Steps[id];
};
