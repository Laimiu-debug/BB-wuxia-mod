// Diagnostic only. Take an existing civilian delivery via the town, walk
// both legs and verify the normal cash, contract and reputation changes.
visit=function(state)
{
	local world=::World, a=world.Assets, jobs=world.Contracts, player=state.getPlayer();
	local panel=state.getTownScreen(), scene=state.getEventScreen(), origin=player.getTile();
	local nav=world.getNavigator(), opts=nav.createSettings();
	opts.ActionPointCosts=::Const.World.TerrainTypeNavCost;
	opts.RoadMult=1.0/::Const.World.MovementSettings.RoadMult;
	if(jobs.getActiveContract()!=null || jobs.getContractsDone()!=0) throw "expected no existing contracts";
	local rt=getroottable(), skipped=0;
	if(!rt.rawin("updateAchievement")) throw "cannot isolate achievements";
	rt.rawset("updateAchievement",function(...){ ++skipped; });

	local home=null, dest=null, task=null, total=9999, n=0, first=0, leg=0;
	foreach(town in world.EntityManager.getSettlements())
	{
		if(town==null || !town.isAlive() || !town.isEnterable() || !town.isDiscovered() || !town.isAlliedWithPlayer()) continue;
		foreach(c in town.getContracts())
		{
			if(c.getType()!="contract.deliver_item" || c.isActive() || c.isStarted() || !c.isValid()) continue;
			local end=c.m.Destination;
			if(end==null || end.isNull() || !end.isAlive() || !end.isEnterable() || !end.isDiscovered() || !end.isAlliedWithPlayer()) continue;
			local p1=nav.findPath(origin,town.getTile(),opts,0);
			local p2=nav.findPath(town.getTile(),end.getTile(),opts,0);
			if(p1.isEmpty() || p2.isEmpty()) continue;
			++n;
			// Limit risk to the initial five. Prefer the shortest combined route.
			if(p1.getSize()+p2.getSize()>=total) continue;
			first=p1.getSize(); leg=p2.getSize(); total=first+leg;
			home=town; dest=end; task=c;
		}
	}
	plan.note("deliveries="+n+" first="+first+" second="+leg);
	if(task==null) throw "no connected delivery";
	plan.note("from="+origin.SquareCoords.X+","+origin.SquareCoords.Y+
		" town="+home.getTile().SquareCoords.X+","+home.getTile().SquareCoords.Y+
		" end="+dest.getTile().SquareCoords.X+","+dest.getTile().SquareCoords.Y);
	local id=task.getID(), next=null, phase=0, ticks=0;
	local start=a.getMoney(), initialFame=a.getBusinessReputation(), food=a.getFood(), wage=a.getDailyMoneyCost();
	local advanced=0, due=0, snap=0, expected=start, charged=0, lastPaid=a.m.LastDayPaid, lastEvent="";
	local travel=function(s,town,enter)
	{
		local path=nav.findPath(player.getTile(),town.getTile(),opts,0);
		if(path.isEmpty()) throw "route lost";
		if(enter)
		{
			s.m.AutoEnterLocation=::WeakTableRef(town);
			panel.getMainDialogModule().preload(town);
		}
		player.setPath(path);
		s.setFastTime();
		plan.note("walk="+phase+" tiles="+path.getSize()+" speed="+world.getSpeedMult());
	};
	next=function(s)
	{
		try
		{
			if(plan.failed || plan.inspected) return;
			if(++ticks>440 || world.getTime().Days>4) throw "delivery time limit";
			local menu=s.getMenuStack().hasBacksteps();
			local here=player.getTile();
			if(ticks%4==0) plan.note("run="+phase+" day="+world.getTime().Days+" hour="+world.getTime().Hours+
				" x="+here.SquareCoords.X+" y="+here.SquareCoords.Y+" type="+here.Type+" cash="+a.getMoney()+" ration="+a.getFood()+
				" paused="+s.isPaused()+" town="+panel.isVisible()+" menu="+menu+" event="+scene.isVisible()+
				" distance="+player.getTile().getDistanceTo((phase<3?home:dest).getTile()));
			if(s.m.CombatDialog.isVisible()) throw "interrupted by an ordinary encounter";
			if(lastPaid!=a.m.LastDayPaid)
			{
				if(a.m.LastDayPaid!=lastPaid+1 || a.getDailyMoneyCost()!=wage) throw "payroll changed";
				lastPaid=a.m.LastDayPaid;
				charged+=wage;
				expected-=wage;
				plan.note("payroll="+wage+" expected="+expected+" cash="+a.getMoney());
			}
			if((phase==0 || phase==3) && s.m.WorldEventPopupScreen.isVisible() && !s.m.WorldEventPopupScreen.isAnimating())
			{
				plan.note("travel notice");
				s.getMenuStack().pop();
			}
			else if(scene.isVisible())
			{
				if(!scene.m.IsContract) takeAmbition(scene);
				else if(!scene.isAnimating() && !scene.isJustShown())
				{
					if(!scene.m.IsContract || jobs.m.LastShown==null || jobs.m.LastShown.getID()!=id) throw "unrelated event";
					local current=task.getActiveScreen();
					if(current==null || task.getUIButtons().len()==0) throw "missing contract page";
					local page=current.ID;
					if(page==lastEvent) throw "repeated contract page "+page;
					lastEvent=page;
					plan.note("page="+page+" step="+phase+" cash="+a.getMoney());
					if(phase==1)
					{
						if(["Intro","Task","TaskSouthern","Negotiation","Overview"].find(page)==null)
							throw "unexpected offer stage "+page;
						if(page=="Overview")
						{
							advanced=task.getPayment().getInAdvance();
							due=task.getPayment().getOnCompletion();
							if(advanced<0 || due<=0 || a.getMoney()!=expected) throw "invalid quote";
							plan.note("quote="+advanced+" due="+due);
							phase=2;
							expected+=advanced;
						}
					}
					else if(phase==3 && (page=="Success1" || page=="Success2"))
					{
						if(!task.isPlayerAt(dest) || jobs.getActiveContract()==null || a.getMoney()!=expected)
							throw "delivery before arrival";
						snap=a.getMoney();
						expected+=due;
						phase=4;
					}
					else throw "interrupted contract "+page;
					scene.onButtonPressed(0);
				}
			}
			else if(phase==0 && panel.isVisible() && !panel.isAnimating())
			{
				if(s.getCurrentTown()!=home || !player.getTile().isSameTileAs(home.getTile())) throw "wrong town";
				local found=false;
				foreach(item in panel.queryTownInformation().Contracts) if(item.ID==id) found=true;
				if(!found || a.getMoney()!=expected) throw "offer expired or money mismatch";
				phase=1;
				panel.onContractClicked(id);
			}
			else if(phase==2 && panel.isVisible() && !panel.isAnimating() && !scene.isAnimating())
			{
				if(jobs.getActiveContract()==null || jobs.getActiveContract().getID()!=id ||
					!task.isActive() || a.getMoney()!=expected) throw "contract or advance missing";
				s.town_screen_main_dialog_module_onLeaveButtonClicked();
				phase=21;
			}
			else if(phase==21 && s.getCurrentTown()==null && !menu && !panel.isVisible() && !panel.isAnimating())
			{
				phase=3;
				travel(s,dest,false);
			}
			else if(phase==4 && !menu && !scene.isAnimating())
			{
				s.setPausedTime();
				if(a.getMoney()!=expected || a.getMoney()!=snap+due || a.getBusinessReputation()<=initialFame ||
					jobs.getContractsDone()!=1 || jobs.getContractsFinished()!=1 || jobs.getContractsCancelled()!=0 ||
					jobs.getActiveContract()!=null || ::Stash.isLocked() || s.m.IsGameAutoPaused) throw "bad completion";
				local live=::Wuxia.TravelSupplies.describe("assets.Money");
				if(live.find("现银 "+expected+" 两")==null) throw "stale balance";
				plan.note("delivery=ok first="+first+" leg="+leg+" day="+world.getTime().Days+
					" cash="+start+" advance="+advanced+" due="+due+" wages="+charged+" balance="+a.getMoney()+
					" oldFood="+food+" food="+a.getFood()+" fame="+initialFame+" rep="+a.getBusinessReputation()+
					" finished="+jobs.getContractsFinished()+" achievementsBlocked="+skipped);
				plan.inspected=true;
				s.exitGame();
				return;
			}
			else if((phase==0 || phase==3) && !menu && !panel.isVisible() && s.isPaused() && !s.m.IsGameAutoPaused)
				s.setFastTime();
			::Time.scheduleEvent(::TimeUnit.Real,500,next,s);
		}
		catch(e){plan.fail("delivery step="+phase+" "+e);}
	};
	travel(state,home,true);
	::Time.scheduleEvent(::TimeUnit.Real,500,next,state);
};
