// Mixed native zombie classes, real sprite resources and faction callbacks.
local probe=::WX_Foundation;
probe.populate <- function(x,y)
{
	this.Step <- 0;
	this.Mobs <- [];
	this.Graves <- [];
	local f=::Const.Faction, center=::Tactical.getTileSquare(x,y);
	local guard=::Tactical.spawnEntity("scripts/entity/tactical/humans/noble_footman",::Tactical.getTileSquare(x-2,y).Coords);
	guard.setFaction(f.Player);
	guard.getBaseProperties().Initiative=1000;
	guard.getSkills().update();
	foreach(i,kind in ["zombie", "zombie_knight"])
	{
		local mob=::Tactical.spawnEntity("scripts/entity/tactical/enemies/"+kind,::Tactical.getTileSquare(x+1,y+i).Coords);
		mob.setFaction(f.Bandits);
		if(mob.getItems().getItemAtSlot(::Const.ItemSlot.Mainhand)==null) mob.assignRandomEquipment();
		mob.m.ResurrectionChance=0;
		mob.getSkills().update();
		this.Mobs.push(mob);
	}
	this.Other <- ::Tactical.spawnEntity("scripts/entity/tactical/humans/noble_footman",::Tactical.getTileSquare(x+4,y).Coords);
	this.Other.setFaction(f.Bandits);
	this.note("spawn size=1x3 facing="+this.Battles+" seed="+(this.Seed+this.Battles-1));
	::Tactical.CameraDirector.addJumpToTileEvent(0,center,1,null,null,0,100);
};
probe.verifyFacing <- function(who,i,friend,injured,phase)
{
	local body=who.getSprite("body"), id=i==0 ? "wx_char_enemy_corpse" : "wx_enemy_iron_jiangshi";
	local want=id+(injured ? "_injured" : "");
	if(!body.Visible || !body.HasBrush || body.getBrush().Name!=want)
		throw "unexpected sprite "+phase+" "+(body.HasBrush?body.getBrush().Name:"none")+" wanted "+want;
	local flipped=body.isFlippedHorizontally();
	// The copper corpse has its nose at frame left. The iron one looks right.
	local right=i==0 ? flipped : !flipped;
	this.note("facing="+phase+" id="+want+" allied="+who.isAlliedWithPlayer()+" flip="+flipped+" right="+right);
	if(who.isAlliedWithPlayer()!=friend || right!=friend) throw "wrong facing "+phase+" "+want;
};
probe.exercise <- function(active)
{
	if(this.Step>10)return;
	local f=::Const.Faction, app=::Wuxia.Appearance;
	foreach(i,mob in this.Mobs)
	{
		local id=i==0 ? "wx_char_enemy_corpse" : "wx_enemy_iron_jiangshi";
		switch(this.Step)
		{
			case 0:
				this.verifyFacing(mob,i,false,false,"spawn");
				break;
			case 1:
				mob.setFaction(f.Player);
				this.verifyFacing(mob,i,true,false,"change");
				break;
			case 2:
				app.applyCustomEnemyBust(mob,id+"_injured");
				this.verifyFacing(mob,i,true,true,"injured");
				break;
			case 3:
				mob.setFaction(f.Bandits);
				this.verifyFacing(mob,i,false,true,"return");
				break;
			case 4:
				app.applyCustomEnemyBust(mob,id);
				this.verifyFacing(mob,i,false,false,"restored");
				break;
			case 5:
				local b=mob.getSprite("body"), initial=b.isFlippedHorizontally();
				mob.m.WX_Motion <- {flippedTemp=true};
				b.setHorizontalFlipping(!initial);
				if(app.enforceWuxiaFacing(mob) || b.isFlippedHorizontally()==initial) throw "spin interrupted";
				mob.m.WX_Motion=null;
				app.enforceWuxiaFacing(mob);
				this.verifyFacing(mob,i,false,false,"spin");
				break;
			case 6:
				local snap=app.captureDeathLayers(mob);
				if(snap==null || !snap.isSingleBust || snap.bodyDead!=id+"_dead" || snap.isFlipped!=mob.getSprite("body").isFlippedHorizontally())
					throw "wrong corpse transfer "+id;
				mob.onFactionChanged();
				this.verifyFacing(mob,i,false,false,"settled");
				break;
			case 7:
				this.Graves.push(mob.getTile());
				mob.kill();
				break;
			case 8:
				local tile=this.Graves[i];
				if(!tile.IsEmpty || !tile.IsCorpseSpawned || !tile.Properties.has("Corpse")) throw "missing body "+id;
				// Invoke the same callback the camera uses after a natural revival.
				local fresh=::Tactical.Entities.onResurrect(tile.Properties.get("Corpse"));
				if(fresh==null || !fresh.isAlive()) throw "revival failed "+id;
				this.Mobs[i]=fresh;
				this.verifyFacing(fresh,i,false,false,"revived");
				break;
			case 9:
				this.verifyFacing(mob,i,false,false,"afterRise");
				break;
			case 10:
				mob.kill();
				break;
		}
	}
	if(this.Step==10) this.Other.kill();
	++this.Step;
};
