// Use the normal selection and execution paths once. Neither movement,
// a hit, damage nor a successful escape is guaranteed by this probe.
local acted=null;
takeAction=function(s,bar,actor)
{
	if(acted!=null)
	{
		if(!acted.isAlive()) throw "participant did not survive";
		if(acted.getSkills().isBusy() || ::Wuxia.KineticVFX.PendingCasts.len()!=0 ||
			::Time.hasEventScheduled(::TimeUnit.Virtual)) return true;
		if(!acted.m.WX_PracticeAttacked) throw "real attack not counted";
		return false;
	}

	if(bar.getCurrentRound()>5) throw "no available opening action";
	local tiles=[];
	foreach(foe in ::Tactical.Entities.getAllInstancesAsArray())
	{
		if(!::Wuxia.isOnMap(foe) || !foe.getTile().IsVisibleForPlayer || actor.isAlliedWith(foe)) continue;
		tiles.push(foe.getTile());
	}
	foreach(sk in actor.getSkills().queryActives())
	{
		if(!sk.isAttack() || !sk.isTargeted() || !sk.isUsable() || !sk.isAffordable()) continue;
		foreach(tile in tiles)
		{
			if(!sk.isUsableOn(tile)) continue;
			local ap=actor.getActionPoints(), cost=sk.getActionPointCost();
			s.setActionStateBySkillId(sk.getID());
			if(s.getSelectedSkillID()!=sk.getID()) throw "selection refused";
			s.executeEntitySkill(actor,tile);
			if(cost<=0 || actor.getActionPoints()!=ap-cost) throw "unpaid action "+sk.getID();
			acted=actor;
			plan.note("exchange="+sk.getID()+" cost="+cost+" round="+bar.getCurrentRound()+" turns="+road.turns);
			return true;
		}
	}
	bar.initNextTurn();
	return true;
};
