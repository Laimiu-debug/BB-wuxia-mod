// Reproduce the last action before a timeout on an ordinary campaign road.
// Only an isolated tactical scenario. Never clear a skill, camera or input lock.
local probe=::WX_Foundation;
probe.populate <- function(x,y)
{
	this.Step <- 0;
	this.Shots <- 0;
	this.Hits <- 0;
	this.Longest <- 0;
	local origin=::new("scripts/scenarios/world/wx_jianghu_start");
	local kit=origin.WX_starterKit()[4];
	kit.Wpns=[kit.Wpns[1]];
	origin.WX_starterKit=function(){return [kit];};
	origin.WX_gatherCompanions(function(i){
		local a=::Tactical.spawnEntity("scripts/entity/tactical/player",::Tactical.getTileSquare(x-2,y).Coords);
		::World.getPlayerRoster().add(a);
		a.m.WX_Trial <- true;
		a.setFaction(::Const.Faction.Player);
		probe.Archer <- a;
		return a;
	});
	local a=this.Archer;
	a.getBaseProperties().Initiative=550;
	a.getSkills().update();
	this.Ammo <- a.getItems().getItemAtSlot(::Const.ItemSlot.Ammo).getAmmo();
	if(this.Ammo<6 || a.getSkills().getSkillByID("actives.shoot_bolt")==null) throw "starting kit";
	local t=::Tactical.getTileSquare(x+2,y);
	this.Mob <- ::Tactical.spawnEntity("scripts/entity/tactical/enemies/zombie",t.Coords);
	this.Mob.setFaction(::Const.Faction.Bandits);
	this.Mob.m.ResurrectionChance=0;
	this.Mob.getBaseProperties().Initiative=10;
	this.Mob.getBaseProperties().Hitpoints=3100;
	this.Mob.getSkills().update();
	this.Mob.setHitpoints(this.Mob.getHitpointsMax());
	this.note("spawn size=1x1 ranged="+this.Battles+" seed="+(this.Seed+this.Battles-1));
	::Tactical.CameraDirector.addJumpToTileEvent(0,::Tactical.getTileSquare(x,y),1,null,null,0,100);
};
probe.exercise <- function(a)
{
	if(this.Step>=3) return;
	local s=::Tactical.State, bar=::Tactical.TurnSequenceBar;
	if(a==this.Mob) {bar.initNextTurn(); return;}
	if(a!=this.Archer || !a.isAlive()) throw "unexpected ranged turn";
	if(s.isInputLocked() || a.getSkills().isBusy() || ::Wuxia.KineticVFX.PendingCasts.len()>0 ||
		::Tactical.getNavigator().isTravelling(a) || s.getCurrentActionState()!=null) return;
	local item=a.getItems().getItemAtSlot(::Const.ItemSlot.Mainhand);
	local ammo=a.getItems().getItemAtSlot(::Const.ItemSlot.Ammo).getAmmo(), ap=a.getActionPoints();
	local score=function(){
		local stats=a.getCombatStats();
		return stats.DamageDealtHitpoints+stats.DamageDealtArmor;
	};
	if(this.Step==0)
	{
		local id="actives.shoot_bolt", target=this.Mob.getTile();
		local sk=a.getSkills().getSkillByID(id);
		if(ammo!=this.Ammo-this.Shots || !item.isLoaded() || !sk.isUsableOn(target)) throw "unexpected ready state";
		local cost=sk.getActionPointCost();
		this.LastScore <- score();
		this.From <- ::Time.getRealTimeF();
		s.setActionStateBySkillId(id);
		if(s.getSelectedSkillID()!=id) throw "selection refused";
		s.executeEntitySkill(a,target);
		if(item.isLoaded() || a.getActionPoints()!=ap-cost || ammo!=a.getItems().getItemAtSlot(::Const.ItemSlot.Ammo).getAmmo()) throw "fire cost";
		this.Step=1;
		return;
	}
	if(this.Step==1)
	{
		local diff=((::Time.getRealTimeF()-this.From)*1000).tointeger();
		if(diff>this.Longest) this.Longest=diff;
		if(score()>this.LastScore) ++this.Hits;
		local id="actives.reload_bolt", sk=a.getSkills().getSkillByID(id);
		if(sk==null || !sk.isUsable() || !sk.isAffordable()) throw "missing reload";
		local cost=sk.getActionPointCost();
		s.setActionStateBySkillId(id);
		if(!item.isLoaded() || a.getActionPoints()!=ap-cost || ammo-1!=a.getItems().getItemAtSlot(::Const.ItemSlot.Ammo).getAmmo())
			throw "reload cost";
		++this.Shots;
		this.note("cycle="+this.Shots+" atRound="+bar.getCurrentRound()+" reloadMS="+diff+" ammo="+(ammo-1));
		this.Step=2;
		return;
	}
	if(this.Shots<6)
	{
		this.Step=0;
		bar.initNextTurn();
		return;
	}
	this.note("ranged="+this.Shots+" damaged="+this.Hits+" longestMS="+this.Longest);
	this.Step=3;
	this.Mob.kill();
};
