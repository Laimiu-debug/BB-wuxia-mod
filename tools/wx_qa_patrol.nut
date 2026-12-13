// Optional ordinary road trip. Walk between discovered, friendly settlements.
// Pick only a visible hostile party. No extra troops, forced contact or map reveal.
visit=function(state)
{
	local w=::World, player=state.getPlayer(), nav=w.getNavigator(), opts=nav.createSettings();
	opts.ActionPointCosts=::Const.World.TerrainTypeNavCost;
	opts.RoadMult=1.0/::Const.World.MovementSettings.RoadMult;
	local t=0, legs=0, seen={}, chosen={}, visited={}, distance=0, automatic=null;
	local rt=getroottable();
	if(!rt.rawin("updateAchievement")) throw "achievement isolation";
	rt.rawset("updateAchievement",function(...){ ++road.ignored; });
	local depart=function()
	{
		local path=null, town=null;
		foreach(site in w.EntityManager.getSettlements())
		{
			if(site==null || !site.isAlive() || !site.isDiscovered() || !site.isEnterable() ||
				!site.isAlliedWithPlayer() || site.getID() in visited || player.getTile().isSameTileAs(site.getTile())) continue;
			local route=nav.findPath(player.getTile(),site.getTile(),opts,0);
			if(route.isEmpty() || (path!=null && path.getSize()<=route.getSize())) continue;
			town=site;
			path=route;
		}
		if(town==null) return false;
		visited[town.getID()] <- true;
		distance+=path.getSize();
		++legs;
		plan.note("leg="+legs+" route="+path.getSize()+" day="+w.getTime().Days+" food="+w.Assets.getFood());
		player.setPath(path);
		return true;
	};
	local visible=function(p)
	{
		return p!=null && p.isAlive() && p.isParty() && p.getID()!=player.getID() && p.getFaction()!=0 &&
			p.isAttackable() && p.getVisibilityMult()!=0.0 && !p.isAlliedWithPlayer() &&
			!p.isHiddenToPlayer() && player.isAbleToSee(p);
	};
	local next=null;
	next=function(s)
	{
		try
		{
			if(inAmbush || plan.failed || plan.inspected) return;
			if(++t>1100 || w.getTime().Days>4) throw "no road contact on a short trip";
			if(s.m.CombatDialog.isVisible())
			{
				if(!s.m.CombatDialog.isAnimating())
				{
					plan.note("patrol="+legs+" seen="+seen.len()+" chosen="+chosen.len()+" provisions="+w.Assets.getFood());
					plan.note("contact="+(s.m.EngageByPlayer?"approach":"road")+" day="+w.getTime().Days+" planned="+distance);
					enterAmbush(s,true);
					return;
				}
			}
			else if(s.m.EventScreen.isVisible()) takeAmbition(s.m.EventScreen);
			else if(s.m.WorldEventPopupScreen.isVisible())
			{
				if(!s.m.WorldEventPopupScreen.isAnimating()) s.getMenuStack().pop();
			}
			else if(!s.getMenuStack().hasBacksteps())
			{
				if(w.Assets.getFood()<=1) throw "no road contact before provisions ran out";
				if(automatic!=null && (!visible(automatic) || s.m.AutoAttack==null))
				{
					s.m.AutoAttack=null;
					s.m.LastAutoAttackPath=0.0;
					player.setPath(null);
					player.setDestination(null);
					automatic=null;
				}
				if(automatic==null)
				{
					local nearest=null, best=6;
					foreach(p in w.getAllEntitiesAtPos(player.getPos(),player.getVisionRadius()))
					{
						if(!visible(p)) continue;
						local count=p.getTroops().len();
						if(!(p.getID() in seen))
						{
							seen[p.getID()] <- count;
							plan.note("sighted="+count+" distance="+player.getTile().getDistanceTo(p.getTile()));
						}
						if(count<1 || count>best || p.getID() in chosen) continue;
						nearest=p;
						best=count;
					}
					if(nearest!=null)
					{
						chosen[nearest.getID()] <- best;
						s.m.LastAutoAttackPath=0.0;
						s.m.AutoAttack=::WeakTableRef(nearest);
						automatic=nearest;
						plan.note("follow="+best+" day="+w.getTime().Days);
					}
					else if(!player.hasPath() && !depart())
					{
						visited.clear();
						if(!depart()) throw "no known onward route";
					}
				}
				if(s.isPaused() && !s.m.IsGameAutoPaused) s.setFastTime();
			}
			::Time.scheduleEvent(::TimeUnit.Real,350,next,s);
		}
		catch(e) { plan.fail("patrol "+e); }
	};
	if(!depart()) throw "no initial road";
	state.setFastTime();
	::Time.scheduleEvent(::TimeUnit.Real,300,next,state);
};
