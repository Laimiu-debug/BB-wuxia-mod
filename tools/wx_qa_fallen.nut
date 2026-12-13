// Campaign characters in a standalone scene. Exercise the normal casualty
// roster and turn bar, not just the enemy corpse and item readback paths.
local probe=::WX_Foundation;
probe.populate <- function(x,y)
{
	this.Step <- 0;
	this.Team <- [];
	local mid=::Tactical.getTileSquare(x,y);
	local origin=::new("scripts/scenarios/world/wx_jianghu_start");
	local roster=::World.getPlayerRoster();
	origin.WX_gatherCompanions(function(i){
		local a=::Tactical.spawnEntity("scripts/entity/tactical/player",mid.getNextTile(i).Coords);
		roster.add(a);
		a.m.WX_Trial <- true;
		a.setFaction(::Const.Faction.Player);
		probe.Team.push(a);
		return a;
	});
	if(this.Team.len()!=5 || roster.getSize()!=5) throw "casualty roster";
	foreach(i,a in this.Team)
	{
		local idx=(this.Battles-1)*4+i;
		local c=::Wuxia.Slots.getContainer(a);
		a.m.WX_TrialCoat <- 1+idx%6;
		c.m.FaceIdx=49+idx%9;
		::Wuxia.Appearance.refreshActorSprites(a);
		a.getBaseProperties().Initiative=1200-160*i;
		a.getBaseProperties().Bravery=500;
		a.getSkills().removeByID("perk.nine_lives");
		a.getSkills().update();
	}
	this.Foe <- ::Tactical.spawnEntity("scripts/entity/tactical/humans/noble_footman",mid.Coords);
	this.Foe.setFaction(::Const.Faction.Bandits);
	this.Foe.getBaseProperties().Initiative=320;
	this.Foe.getSkills().removeByID("perk.nine_lives");
	this.Foe.getSkills().update();
	this.note("spawn size=5x1 portraits="+this.Battles+" seed="+(this.Seed+this.Battles-1));
	::Tactical.CameraDirector.addJumpToTileEvent(0,mid,1,null,null,0,100);
};
probe.exercise <- function(active)
{
	if(this.Step>4) return;
	local bar=::Tactical.TurnSequenceBar;
	local i=this.Step++;
	local target=i<4 ? this.Team[i] : this.Foe;
	if(i<4)
	{
		local body=target.getSprite("body").getBrush().Name;
		local face=target.getSprite("head").getBrush().Name;
		local idx=(this.Battles-1)*4+i;
		if(body!="wx_travel_coat_"+(1+idx%6) || face!="wx_head_"+(49+idx%9)) throw "unexpected look "+body+"/"+face;
		this.note("casualty="+target.getID()+" garment="+(1+idx%6)+" face="+(49+idx%9)+" active="+(active==target));
	}
	local bleeding=::new("scripts/skills/effects/bleeding_effect");
	bleeding.setDamage(100);
	target.getSkills().add(bleeding);
	target.setHitpoints(1);
	if(target==active)
	{
		if(i%2==0) bar.entityWaitTurn(target); else bar.initNextTurn();
	}
	else bleeding.applyDamage();
	if(target.isAlive() || bleeding.m.TurnsLeft!=1) throw "casualty did not settle "+i;
	if(i==4)
	{
		local dead=::Tactical.getCasualtyRoster();
		if(dead.getSize()!=4 || !this.Team[4].isAlive()) throw "wrong count "+dead.getSize();
		foreach(stub in dead.getAll())
			if(!stub.hasSprite("body") || !stub.getSprite("body").HasBrush) throw "missing fallen body";
		this.note("fallen=4 standing=1");
	}
};
