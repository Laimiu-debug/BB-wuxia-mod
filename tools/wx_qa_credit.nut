// Count dispatch to sect relations from real onDeath callbacks, not the
// (separately tested) strategic reward. No campaign or faction is created.
local run=::WX_Foundation, emitted={};
local require=function(ok,why){ if(!ok) throw "credit "+why; };
::Wuxia.SectRelations.onCombatActorSlain=function(party,isBoss)
{
	if(party==null) return;
	local id=party.Index;
	if(!(id in emitted)) emitted[id]<-0;
	++emitted[id];
	run.note("reported "+id+" boss="+isBoss+" n="+emitted[id]);
	if(isBoss) ++run.Leaders;
};
run.populate <- function(x,y)
{
	this.Exercised <- false;
	this.Leaders <- 0;
	this.Targets <- [];
	this.Step <- 0;
	emitted.clear();
	local mid=::Tactical.getTileSquare(x,y);
	local hero=::Tactical.spawnEntity("scripts/entity/tactical/player",mid.Coords);
	::World.getPlayerRoster().add(hero);
	hero.setFaction(::Const.Faction.Player);
	hero.setStartValuesEx(["squire_background"]);
	hero.getBaseProperties().Initiative=980;
	hero.getSkills().update();
	this.Hero <- hero;
	// Two party members with no custom loot table, three with an override,
	// and one outlaw leader. Environmental, training and dummy targets do not pay.
	foreach(i,key in ["nomad_archer","nomad_slinger","nomad_outlaw","nomad_cutthroat","bandit_raider",
		"noPlayer","training","noParty","nomad_leader"])
	{
		local tile=::Tactical.getTileSquare(x+3+i/5,y-2+i%5);
		local path=key=="bandit_raider"?"enemies/bandit_raider":"humans/"+(i>=5 && i<8?"nomad_outlaw":key);
		local t=::Tactical.spawnEntity("scripts/entity/tactical/"+path,tile.Coords);
		t.setFaction(::Const.Faction.Bandits);
		t.getBaseProperties().Initiative=6;
		t.getBaseProperties().Bravery=500;
		t.getSkills().removeByID("perk.nine_lives");
		t.getSkills().update();
		this.Targets.push({Enemy=t,Key=key});
	}
	run.note("spawn size=1x9 native human credit seed="+(this.Seed+this.Battles-1));
	::Tactical.CameraDirector.addJumpToTileEvent(0,mid,1,null,null,0,100);
};
run.exercise <- function(active)
{
	if(this.Exercised || ::Time.hasEventScheduled(::TimeUnit.Virtual)) return;
	require(active==this.Hero,"unexpected activation");
	local row=this.Targets[this.Step++], t=row.Enemy, key=row.Key;
	local party={Index=key, function isNull(){return false;}, function removeTroop(t){}};
	if(key!="noParty") t.setWorldTroop({Party=party});
	if(key=="training") t.m.WX_Trial<-true;
	t.kill(key=="noPlayer"?null:active,null,::Const.FatalityType.None);
	require(!t.isAlive(),"survived "+key);
	run.note("report "+key+"="+(key in emitted?emitted[key]:0));
	if(this.Step<this.Targets.len()) return;
	local wrong=0;
	foreach(i,caseData in this.Targets)
	{
		local n=caseData.Key in emitted?emitted[caseData.Key]:0;
		if(n!=(i>=5 && i<8 ? 0:1)) ++wrong;
	}
	run.note("credit summary variants="+emitted.len()+" leader="+this.Leaders+" errors="+wrong);
	require(wrong==0 && this.Leaders==1,"missing or duplicate reports");
	this.Exercised=true;
};
