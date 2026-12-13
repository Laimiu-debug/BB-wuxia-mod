// Select an existing ordinary hostile site for a controlled expedition.
// The test knows the site's tile. The party must walk there, discover it,
// accept battle through the game dialog and leave through the result UI.
visit=function(state)
{
	local w=::World, player=state.getPlayer(), start=player.getTile(), nav=w.getNavigator(), opts=nav.createSettings();
	opts.ActionPointCosts=::Const.World.TerrainTypeNavCost;
	opts.RoadMult=1.0/::Const.World.MovementSettings.RoadMult;
	local goal=null, path=null, length=65;
	// An undiscovered site can generate defenders only on approach.
	foreach(site in w.EntityManager.getLocations())
	{
		if(site==null || !site.isAlive() || !site.isAttackable() || site.isEnterable() || site.isAlliedWithPlayer() ||
			site.isLocationType(::Const.World.LocationType.Unique) || site.getFaction()==0) continue;
		local d=start.getDistanceTo(site.getTile());
		if(d==0 || d>=length) continue;
		local route=nav.findPath(start,site.getTile(),opts,0);
		if(route.isEmpty() || route.getSize()>=length) continue;
		length=route.getSize();
		path=route;
		goal=site;
	}
	if(goal==null) throw "no reachable non-unique site";
	local rt=getroottable();
	if(!rt.rawin("updateAchievement")) throw "achievement isolation";
	rt.rawset("updateAchievement",function(...){ ++road.ignored; });
	local next=null, ticks=0, enter=false;
	next=function(s)
	{
		try
		{
			if(inAmbush || plan.failed || plan.inspected) return;
			if(++ticks>470 || w.getTime().Days>4) throw "expedition timeout";
			if(s.m.CombatDialog.isVisible())
			{
				if(!s.m.CombatDialog.isAnimating())
				{
					plan.note("contact="+(s.m.EngageByPlayer?"site":"road")+" day="+w.getTime().Days+" planned="+length);
					enterAmbush(s,enter);
					return;
				}
			}
			else if(s.m.EventScreen.isVisible()) takeAmbition(s.m.EventScreen);
			else if(s.m.WorldEventPopupScreen.isVisible() && !s.m.WorldEventPopupScreen.isAnimating()) s.getMenuStack().pop();
			else if(!s.getMenuStack().hasBacksteps())
			{
				if(!goal.isAlive() || goal.isAlliedWithPlayer()) throw "site changed";
				if(!enter && goal.isDiscovered())
				{
					s.m.AutoEnterLocation=::WeakTableRef(goal);
					enter=true;
					plan.note("site discovered distance="+player.getTile().getDistanceTo(goal.getTile()));
				}
				if(ticks%30==0) plan.note("expedition distance="+player.getTile().getDistanceTo(goal.getTile())+" moving="+player.hasPath());
				if(s.isPaused() && !s.m.IsGameAutoPaused) s.setFastTime();
			}
			::Time.scheduleEvent(::TimeUnit.Real,400,next,s);
		}
		catch(e) { plan.fail("expedition "+e); }
	};
	plan.note("expedition route="+length+" beforeDiscovery="+goal.getTroops().len()+" known="+goal.isDiscovered());
	player.setPath(path);
	state.setFastTime();
	::Time.scheduleEvent(::TimeUnit.Real,300,next,state);
};
