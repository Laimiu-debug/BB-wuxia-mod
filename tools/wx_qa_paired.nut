// Disposable tactical scenario. Test linked actors with real bleed and the
// native action bar. No forced deaths, queue edits, or end-of-battle calls.
local probe=::WX_Foundation;
probe.populate <- function(x,y)
{
	local i=this.Battles-1;
	this.WantTail <- i%8>=4;
	this.WaitHere <- i%2==0;
	this.More <- (i/2)%2==0;
	this.Step <- 0;
	this.SawPair <- false;
	local f=::Const.Faction;
	local addMan=function(dx,fac,init)
	{
		local a=::Tactical.spawnEntity("scripts/entity/tactical/humans/noble_footman",::Tactical.getTileSquare(x+dx,y).Coords);
		a.setFaction(fac);
		if (a.getItems().getItemAtSlot(::Const.ItemSlot.Mainhand)==null) a.assignRandomEquipment();
		a.getBaseProperties().Initiative=init;
		a.getSkills().removeByID("perk.nine_lives");
		a.getSkills().update();
		return a.getID();
	};
	local b=::Tactical.spawnEntity("scripts/entity/tactical/enemies/lindwurm",::Tactical.getTileSquare(x+2,y).Coords);
	b.setFaction(f.Bandits);
	b.getBaseProperties().Initiative=600;
	b.getSkills().update();
	local t=b.getTail();
	if (t==null || t.isNull() || !t.isAlive()) throw "paired actors missing";
	this.PairBody <- b.getID();
	this.PairTail <- t.getID();
	this.NextEnemy <- this.More ? addMan(4,f.Bandits,300) : -1;
	this.Ally <- addMan(-2,f.Player,70);
	this.note("spawn size=1x"+(this.More ? 3 : 2)+" pair body="+this.PairBody+" tail="+this.PairTail+" next="+this.NextEnemy+" ally="+this.Ally);
	::Tactical.CameraDirector.addJumpToTileEvent(0,::Tactical.getTileSquare(x,y),1,null,null,0,100);
};
probe.inQueue <- function(id)
{
	foreach (e in ::Tactical.TurnSequenceBar.m.CurrentEntities) if (e.getID()==id) return true;
	return false;
};
probe.exercise <- function(a)
{
	local bar=::Tactical.TurnSequenceBar;
	local id=a.getID();
	if (this.Step==3) return;
	if (this.Step==2)
	{
		if (!this.More || id!=this.NextEnemy || !a.isAlive() || this.inQueue(this.PairBody) || this.inQueue(this.PairTail))
			return this.fail("wrong next actor or paired corpses still queued");
		this.Step=3;
		local poison=::new("scripts/skills/effects/wx_status_poison_dart");
		a.getSkills().add(poison);
		a.setHitpoints(1);
		poison.m.DamagePerTurn=80;
		bar.initNextTurn();
		if (a.isAlive()) return this.fail("surviving actor did not end its turn");
		this.note("survivor="+id+" activated=1 stale=0 ended=1");
		return;
	}
	if (this.Step==0 && this.WantTail)
	{
		if (id!=this.PairBody || !this.inQueue(this.PairTail)) return this.fail("wrong body slot");
		this.Step=1;
		if (!bar.entityWaitTurn(a) || !a.isWaitActionSpent() || !a.isAlive())
			return this.fail("native body wait did not advance to tail");
		return;
	}
	if (id!=(this.WantTail ? this.PairTail : this.PairBody) || !this.inQueue(this.PairBody) || !this.inQueue(this.PairTail))
		return this.fail("incorrect order for linked actors");
	local peer=::Tactical.getEntityByID(this.WantTail ? this.PairBody : this.PairTail);
	if (peer==null || !peer.isAlive()) return this.fail("other part already dead");
	local bleed=::new("scripts/skills/effects/bleeding_effect");
	bleed.setDamage(80);
	a.getSkills().add(bleed);
	a.setHitpoints(1);
	local ticks=bleed.m.TurnsLeft;
	local before=bar.m.CurrentEntities.len();
	this.Step=this.More ? 2 : 3;
	if (this.WaitHere) bar.entityWaitTurn(a); else bar.initNextTurn();
	local dead=(!a.isAlive() && !peer.isAlive());
	this.note("blood="+(this.WantTail ? "tail" : "body")+" action="+(this.WaitHere ? "wait" : "end")+
		" more="+this.More+" both="+dead+" ticks="+(ticks-bleed.m.TurnsLeft)+" queue="+before+"->"+bar.m.CurrentEntities.len());
	if (!dead || ticks-bleed.m.TurnsLeft!=1 || a.isWaitActionSpent()!=this.WaitHere)
		return this.fail("paired bleed not settled exactly once");
	this.SawPair=true;
};
