// Human AI vs human AI. The fixture never spawns a party in the campaign.
this.wx_qa_army <- this.inherit("scripts/scenarios/tactical/scenario_template", {
	m = {},
	function generate()
	{
		local run=::WX_Foundation;
		local seed=run.Seed+run.Battles;
		++run.Battles;
		if (run.Name!="control") ::Wuxia.VFX.Config.ShowSkillVfx=run.Effects;
		::Math.seedRandom(seed);
		this.createStash();
		this.Stash.clear();
		this.Stash.resize(63);
		this.Stash.setLocked(true);
		if (run.Name!="control") this.m.Music=[::Wuxia.Config.Music.DetectedPrefix + ::Wuxia.Config.Music.Tracks.Noble1];
		local map = this.MapGen.get("tactical.combat_basics");
		local w=this.Math.max(32,map.getMinX()), h=this.Math.max(28,map.getMinY());
		this.Tactical.resizeScene(w,h);
		map.fill({ X=0,Y=0,W=w,H=h },null);
		local x=w/2, y=h/2;
		for (local i=-8;i<=8;++i) for (local j=-8;j<=8;++j)
		{
			local t=this.Tactical.getTileSquare(x+i,y+j);
			t.removeObject();
			t.Level=0;
		}
		if (run.Name=="apprentice" || run.Name=="credit" || run.Name=="paired" || run.Name=="fallen" || run.Name=="facing" || run.Name=="ranged")
		{
			try { run.populate(x,y); }
			catch (err) { run.fail(err); }
			return;
		}
		if (run.Name=="lifecycle")
		{
			run.Victims <- [];
			run.Step <- 0;
			foreach (idx,off in [-2,2,-3])
			{
				local t=this.Tactical.getTileSquare(x+off,y);
				local a=this.Tactical.spawnEntity("scripts/entity/tactical/humans/noble_footman",t.Coords);
				a.setFaction(idx==1 ? this.Const.Faction.Bandits : this.Const.Faction.Player);
				if (a.getItems().getItemAtSlot(this.Const.ItemSlot.Mainhand)==null) a.assignRandomEquipment();
				a.getBaseProperties().Initiative=500-idx*180;
				a.getSkills().removeByID("perk.nine_lives");
				a.getSkills().update();
				if (idx<2) run.Victims.push(a);
			}
			run.note("spawn size=2x1 lethal "+(run.Battles%2 ? "wait" : "end"));
			this.Tactical.CameraDirector.addJumpToTileEvent(0,this.Tactical.getTileSquare(x,y),1,null,null,0,100);
			return;
		}
		local half=(run.N+1)/2, armed=0, agents=0, controlled=0, active=0;
		for(local side=0;side<2;++side)
		{
			for(local i=0;i<run.N;++i)
			{
				local row=i%half, rear=i>=half;
				local role = !rear ? (row==half/2 ? "greatsword" : "footman")
					: (row==half/2 ? "sergeant" : (row%3==0 ? "arbalester" : "billman"));
				local dx=(rear ? 3 : 2)*(side==0 ? -1 : 1);
				local t=this.Tactical.getTileSquare(x+dx,y+row-half/2);
				local a=this.Tactical.spawnEntity("scripts/entity/tactical/humans/noble_"+role,t.Coords);
				a.setFaction(side==0 ? this.Const.Faction.Player : this.Const.Faction.Bandits);
				if (a.getItems().getItemAtSlot(this.Const.ItemSlot.Mainhand)==null) a.assignRandomEquipment();
				a.getSkills().update();
				if (a.getItems().getItemAtSlot(this.Const.ItemSlot.Mainhand)!=null) ++armed;
				if (a.getAIAgent()!=null) ++agents;
				if (a.isPlayerControlled()) ++controlled;
				foreach (s in a.getSkills().getAllSkillsOfType(this.Const.SkillType.Active))
					if (s.getID().find("actives.wx_")==0) ++active;
			}
		}
		run.note("spawn size="+run.N+"x"+run.N+" seed="+seed+" agents="+agents+" armed="+armed+" wx="+active+" controlled="+controlled);
		if (agents!=2*run.N || armed!=agents || controlled!=0) return run.fail("invalid line-up");
		this.Tactical.CameraDirector.addJumpToTileEvent(0,this.Tactical.getTileSquare(x,y),1,null,null,0,100);
	}
});
