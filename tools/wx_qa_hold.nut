// Optional volunteer party test. Never modify combat properties, equipment,
// targets, deployments or turns. Let the encounter and the dice decide it.
road.fight <- true;
road.attacks <- 0;
road.fightersUsed <- {};
road.lastHitAttempt <- 0;
road.openers <- 0;
road.windows <- [];
road.offers <- 0;
road.waits <- 0;
// Keep just the token the combat rule already created. No actor reference,
// extra target queries, extra rolls or changes to the expiration time.
wxWorldProbe.hook("scripts/skills/effects/wx_status_opening",function(q)
{
	q.WX_credit = @(__original) function(a,t)
	{
		__original(a,t);
		local win=this.m.WX_Window;
		if(inAmbush && win!=null && ("SourceID" in win) && road.windows.find(win)==null)
			road.windows.push(win);
	};
});
road.refills <- 0;
road.accepted <- false;
road.picked <- false;
takeAction=function(s,bar,actor)
{
	if(::Time.hasEventScheduled(::TimeUnit.Virtual) || ::Wuxia.KineticVFX.PendingCasts.len() ||
		::Tactical.getNavigator().isTravelling(actor) || s.getCurrentActionState()!=null) return true;
	local round=bar.getCurrentRound();
	// Do not loop forever if neither side wants to advance to the other.
	if(round>16 || round-road.lastHitAttempt>5) return false;
	local choice=null, slot=null, high=-10000;
	local reload=null;
	local here=actor.getTile(), engaged=false;
	local foes=[], others=[], relay=("relay" in road), saved=false;
	foreach(foe in ::Tactical.Entities.getAllInstancesAsArray())
	{
		if(!::Wuxia.isOnMap(foe) || !foe.isAlive() || !foe.getTile().IsVisibleForPlayer) continue;
		if(actor.isAlliedWith(foe))
		{
			if(relay && foe!=actor && foe.isPlayerControlled()) others.push(foe);
			continue;
		}
		foes.push(foe);
		if(here.getDistanceTo(foe.getTile())==1) engaged=true;
	}
	foreach(sk in actor.getSkills().queryActives())
	{
		if(!sk.isUsable() || !sk.isAffordable() || sk.getActionPointCost()<=0) continue;
		local id=sk.getID();
		if(id=="actives.reload_bolt" || id=="actives.reload_crossbow") reload=sk;
		if(relay && id=="actives.knock_back") continue;
		if(!sk.isAttack() || !sk.isTargeted()) continue;
		foreach(foe in foes)
		{
			if(!sk.isUsableOn(foe.getTile())) continue;
			local w=::Wuxia.CombatRules.captureOpening(foe);
			local own=w!=null && ("SourceID" in w.Window) && w.Window.SourceID==actor.getID();
			local score=sk.getHitchance(foe)-here.getDistanceTo(foe.getTile())*2;
			if(relay && (own || (id=="actives.wx_sword_combo" && w==null)))
			{
				local ready=false;
				foreach(bro in others)
					if(bro.getTile().getDistanceTo(foe.getTile())==1) { ready=true; break; }
				if(ready && own && !actor.isWaitActionSpent()) { saved=true; continue; }
				if(ready && !own) score+=30;
			}
			if(w!=null && !own) score+=220;
			else if(id=="actives.wx_sword_combo" && w==null) score+=180;
			else if(own) score-=120;
			if(!engaged && sk.isRanged() && score<14) continue;
			if(score>high) { choice=sk; slot=foe.getTile(); high=score; }
		}
	}
	if(choice==null && !engaged && reload!=null)
	{
		choice=reload;
		slot=here;
	}
	if(choice==null)
	{
		if(!actor.isWaitActionSpent() && (!engaged || saved) && bar.entityWaitTurn(actor))
		{
			if(saved) { ++road.waits; plan.note("waiting for companion round="+round+" by="+actor.getID()); }
			return true;
		}
		bar.initNextTurn();
		return true;
	}
	local id=choice.getID(), ap=actor.getActionPoints(), cost=choice.getActionPointCost(), who=actor.getID();
	if(choice!=reload && slot.IsOccupiedByActor)
	{
		local window=::Wuxia.CombatRules.captureOpening(slot.getEntity());
		if(window!=null && ("SourceID" in window.Window) && window.Window.SourceID!=who) ++road.offers;
	}
	s.setActionStateBySkillId(id);
	if(choice.isTargeted())
	{
		if(s.getSelectedSkillID()!=id) throw "attack selection refused "+id;
		s.executeEntitySkill(actor,slot);
	}
	if(actor.isAlive() && actor.getActionPoints()!=ap-cost) throw "action price "+id+" "+ap+"-"+cost+"->"+actor.getActionPoints();
	if(choice==reload) ++road.refills;
	else
	{
		road.lastHitAttempt=round;
		++road.attacks;
		road.fightersUsed[who] <- true;
		if(id=="actives.wx_sword_combo") ++road.openers;
	}
	plan.note("defend="+id+" round="+round+" by="+who+" ap="+cost);
	return true;
};
