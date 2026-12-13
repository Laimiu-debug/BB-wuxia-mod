// No route, no IO, no time jump. Follow one stationary party with map
// acceleration selected via the same button handlers the player has.
// A hidden client has no mouse position. Mirror only the null-coordinate
// check provided by the mod when the comparison build omits it.
if(control) wxWorldProbe.hook("scripts/ui/screens/tooltip/modules/tooltip",function(q)
{
	q.mouseHoverTile = @(__original) function(x,y)
	{
		if(x==null || y==null) return;
		return __original(x,y);
	};
	q.mouseEnterTile = @(__original) function(x,y,entity=null)
	{
		if(x==null || y==null) return;
		return __original(x,y,entity);
	};
});
local staging=false;
wxWorldProbe.hook("scripts/states/world_state",function(q)
{
	q.setWorldmapMusic = @(__original) function(keep)
	{
		plan.note("map music start keep="+keep);
		local value=__original(keep);
		plan.note("map music returned keep="+keep);
		return value;
	};
});
local buildings=0, houses=0, lit=0, daytime=0, nearFade=0;
if(!control) wxWorldProbe.hook("scripts/entity/world/settlement",function(q)
{
	if(!::Wuxia.qHas(q,"WX_RebuildHouseTiles")) return;
	q.WX_RebuildHouseTiles = @(__original) function(prof,only=false)
	{
		local count=__original(prof,only);
		if(staging && only)
		{
			++buildings;
			local size=this.m.HousesTiles!=null?this.m.HousesTiles.len():0;
			houses+=size;
			if(::World.getTime().IsDaytime) daytime+=size;
			if(!this.getSprite("lighting").IsFadingDone) ++nearFade;
			if(count!=null) lit+=count;
		}
		return count;
	};
});
visit=function(state)
{
	local w=::World, a=w.Assets;
	local rt=getroottable(), ignored=0, next=null, ticks=0;
	if(!rt.rawin("updateAchievement")) throw "achievement isolation";
	rt.rawset("updateAchievement",function(...){ ++ignored; });
	local lastHour=-1, lastPeriod=-1, start=a.getMoney(), food=a.getFood(), pay=a.getDailyMoneyCost();
	plan.note("time seed virtual="+::Time.getVirtualTimeF()+" mindelay="+::Const.Events.GlobalMinDelay+" lastEvent="+w.Events.m.LastEventTime+" perhour="+w.getTime().SecondsPerHour);
	staging=true;
	next=function(s)
	{
		try
		{
			if(plan.failed || plan.inspected) return;
			local clock=w.getTime();
			if(++ticks>650) throw "clock timeout";
			if(clock.Hours!=lastHour || clock.TimeOfDay!=lastPeriod || ticks%32==0)
			{
				plan.note("clock="+clock.Days+" h="+clock.Hours+" sky="+clock.TimeOfDay+" daylit="+clock.IsDaytime+
					" money="+a.getMoney()+" food="+a.getFood()+" lights="+buildings+" placed="+lit+"/"+houses+
					" music="+::Math.floor(::Time.getRealTimeF()-s.m.LastMusicUpdate)+" pause="+s.isPaused());
				lastHour=clock.Hours;
				lastPeriod=clock.TimeOfDay;
			}
			if(s.m.CombatDialog.isVisible())
			{
				if(enterAmbush==null) throw "intercepted";
				if(!s.m.CombatDialog.isAnimating())
				{
					enterAmbush(s);
					return;
				}
			}
			else if(s.m.EventScreen.isVisible()) takeAmbition(s.m.EventScreen);
			else if(s.m.WorldEventPopupScreen.isVisible() && !s.m.WorldEventPopupScreen.isAnimating())
				s.getMenuStack().pop();
			else if(!s.getMenuStack().hasBacksteps() && clock.Days>=2 && clock.Hours>=10)
			{
				s.setPausedTime();
				plan.note("houses="+houses+" daytime="+daytime+" applied="+lit+" fade="+nearFade);
				if(!control && (houses<=0 || daytime<=0 || houses!=lit)) throw "incomplete evening lights";
				if(a.m.LastDayPaid!=2 || a.getMoney()!=start-pay || a.getFood()>=food) throw "pay or food";
				plan.note("calendar=ok day="+clock.Days+" pay="+pay+" balance="+a.getMoney()+" food="+a.getFood()+" lights="+buildings+
					" houses="+houses+" daytime="+daytime+" applied="+lit+" fade="+nearFade);
				plan.inspected=true;
				s.exitGame();
				return;
			}
			else if(!s.getMenuStack().hasBacksteps() && s.isPaused() && !s.m.IsGameAutoPaused)
				s.setFastTime();
			::Time.scheduleEvent(::TimeUnit.Real,250,next,s);
		}
		catch(e){plan.fail("clock "+e);}
	};
	state.setFastTime();
	::Time.scheduleEvent(::TimeUnit.Real,250,next,state);
};
