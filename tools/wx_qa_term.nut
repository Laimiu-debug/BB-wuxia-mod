// Optional campaign economy sample for Shaoshi. Use a real discovered town,
// the calendar, food inventory, normal event choices and the actual tavern.
// No save files or time, cash, roster, encounter or item injections.
visit=function(state)
{
	local world=::World, a=world.Assets, player=state.getPlayer(), S=::Wuxia.SectRelations;
	local panel=state.getTownScreen(), from=player.getTile();
	local nav=world.getNavigator(), opts=nav.createSettings(), town=null, path=null;
	opts.ActionPointCosts=::Const.World.TerrainTypeNavCost;
	opts.RoadMult=1.0/::Const.World.MovementSettings.RoadMult;
	foreach(t in world.EntityManager.getSettlements())
	{
		if(t==null || !t.isAlive() || !t.isEnterable() || !t.isAlliedWithPlayer() || !t.isDiscovered() ||
			!t.hasBuilding("building.tavern") || !t.hasBuilding("building.marketplace") ||
			from.isSameTileAs(t.getTile())) continue;
		local route=nav.findPath(from,t.getTile(),opts,0);
		if(route.isEmpty() || (path!=null && path.getSize()<=route.getSize())) continue;
		town=t;
		path=route;
	}
	if(town==null) throw "no known market with tavern";
	local rt=getroottable(), ignored=0;
	if(!rt.rawin("updateAchievement")) throw "achievement isolation";
	rt.rawset("updateAchievement",function(...){ ++ignored; });
	local open=function(key){
		foreach(i,b in town.m.Buildings)
			if(b!=null && b.getID()==key && !b.isHidden()){panel.onSlotClicked(i);return;}
		throw "missing "+key;
	};
	local money=a.getMoney(), food=a.getFood(), wages=0, shopping=0, bought=0, packs=0;
	local lastPaid=a.m.LastDayPaid, events=0, nextLesson=0, pupil=null, book=null, classes=0, xp=0, rel=0;
	local home=S.getRelation("shaolin"), lastVisit=0, visited=0, seen=0;
	local dayInspect=function()
	{
		local current=world.getTime();
		if(current.Days>seen)
		{
			if(current.Days!=seen+1) throw "skipped day";
			seen=current.Days;
			plan.note("morning="+seen+" money="+a.getMoney()+" food="+a.getFood()+" relation="+S.getRelation("shaolin"));
		}
		if(a.m.LastDayPaid>lastPaid)
		{
			if(a.m.LastDayPaid!=lastPaid+1) throw "skipped wages";
			lastPaid=a.m.LastDayPaid;
			wages+=a.getDailyMoneyCost();
			plan.note("dailyPay="+lastPaid+" wage="+a.getDailyMoneyCost()+" money="+a.getMoney()+" food="+a.getFood());
		}
	};
	local shop=function()
	{
		local counter=panel.getShopDialogModule(), qty=a.getFood(), goal=6*a.getDailyFoodCost();
		for(local round=0;round<5 && qty<goal;++round)
		{
			local data=counter.queryShopInformation(), items=counter.getShop().getStash().getItems(), pos=null, unit=0.0;
			foreach(i,it in items)
			{
				if(it==null || !it.isItemType(::Const.Items.ItemType.Food) || it.getAmount()<=0 ||
					it.getBuyPrice()<=0 || it.getBuyPrice()+a.getDailyMoneyCost()>a.getMoney()) continue;
				local price=it.getBuyPrice().tofloat()/it.getAmount();
				if(pos==null || price<unit) { pos=i; unit=price; }
			}
			if(pos==null) break;
			local it=items[pos], before=a.getMoney(), bill=it.getBuyPrice(), units=it.getAmount();
			local result=counter.onSwapItem([pos,"world-town-screen-shop-dialog-module.shop",null,"world-town-screen-shop-dialog-module.stash"]);
			if(result==null || result.Result!=0 || a.getMoney()!=before-bill ||
				a.getStash().getItems().find(it)==null) throw "market debit";
			qty+=units;
			bought+=units;
			shopping+=bill;
			++packs;
			plan.note("restock="+units+" spent="+bill+" cash="+a.getMoney());
		}
		counter.onLeaveButtonPressed();
	};
	local study=function()
	{
		local inn=panel.getTavernDialogModule(), directory=inn.onWXGetSectRelations();
		local day=world.getTime().Days, cd=S.getTeaCooldownLeft("spar","shaolin",5);
		if(!directory.ok || !directory.inTown || !directory.townSeatedCount) throw "unavailable tavern";
		local present=null;
		foreach(row in directory.sects) if(row.id=="shaolin") present=row;
		if(present==null || !present.isSeatedInTown || cd!=present.sparCd || cd!=0) throw "teacher absent or busy";
		local meeting=S.resolveActiveMeeting("shaolin"), menu=inn.WX_queryLessons(["shaolin","spar"]);
		if(!meeting.Ok || meeting.AtSanctum || !menu.ok) throw "lesson page";
		local pick=null, details=null, chance=101;
		foreach(st in menu.students)
		{
			if(st.chance>=chance) continue;
			foreach(choice in st.books)
			{
				local rec=S.lessonChoices("shaolin","spar",meeting,choice.ticket);
				if(!rec.ok || rec.Slot!=1) continue;
				if(pupil!=null && (rec.Actor.getID()!=pupil || rec.Def.ID!=book)) continue;
				pick=choice;
				details=rec;
				chance=st.chance;
				break;
			}
		}
		if(!pick)
		{
			if(pupil==null) throw "no eligible student";
			plan.note("finishedBook="+day);
			nextLesson=plan.days+1;
			inn.onLeaveButtonPressed();
			return;
		}
		pupil=details.Actor.getID();
		book=details.Def.ID;
		local remaining=function(){
			local slot=::Wuxia.Slots.getContainer(details.Actor).m.Slots[details.Slot];
			if(slot.ManualID!=book) throw "wrong book";
			return ::Wuxia.Mastery.remainingLessonExp(slot,details.Def);
		};
		local capacity=remaining(), cash=a.getMoney(), request=["shaolin","spar",pick.ticket];
		local result=inn.onWXTeaHouseSpar(request);
		if(!result.ok || !("wxShowcase" in result)) throw "spar refused";
		local won=result.wxShowcase.strongWin, delta=won?pick.winExp:pick.studyExp, standing=won?menu.winRelation:menu.studyRelation;
		if(inn.onWXTeaHouseSpar(request).ok || S.getTeaCooldownLeft("spar","shaolin",5)!=5 ||
			S.getRelation("shaolin")-present.relation!=standing || capacity-remaining()!=delta ||
			result.wxShowcase.expGain!=delta || result.wxShowcase.relGain!=standing || cash!=a.getMoney())
			throw "training charge, cooldown or progress";
		++classes;
		xp+=delta;
		rel+=standing;
		nextLesson=day+5;
		plan.note("practiceDay="+day+" chance="+chance+" won="+won+" exp="+delta+" left="+remaining()+
			" relation="+standing+" standing="+S.getRelation("shaolin")+" cd=5");
		inn.onLeaveButtonPressed();
	};
	local next=null, phase=0, tick=0, previous="", repeated=0, lastReport=-1;
	// A route may be interrupted by an actual roaming party. In --escape
	// mode, use the game's retreat, pay its costs and resume from the new
	// tile only after the battle screen and tactical objects are gone.
	local interruptions=0, departureMoney=0, stoppedDay=0;
	if(enterAmbush!=null) plan.resumeTerm <- function(s)
	{
		player=s.getPlayer();
		panel=s.getTownScreen();
		previous="";
		repeated=0;
		local resumeDay=world.getTime().Days;
		if(stoppedDay!=resumeDay || !town.isAlive() || !town.isAlliedWithPlayer() || !town.isEnterable())
			throw "cannot resume at this market";
		local length=0;
		if(!player.getTile().isSameTileAs(town.getTile()))
		{
			local homeward=nav.findPath(player.getTile(),town.getTile(),opts,0);
			if(homeward.isEmpty()) throw "lost route to tavern";
			length=homeward.getSize();
			phase=0;
			s.m.AutoEnterLocation=::WeakTableRef(town);
			panel.getMainDialogModule().preload(town);
			player.setPath(homeward);
			s.setFastTime();
		}
		else if(phase==0) s.enterLocation(town);
		else s.setFastTime();
		plan.note("resumeDay="+resumeDay+" index="+interruptions+" path="+length+" phase="+phase+
			" before="+departureMoney+" after="+a.getMoney()+" survivors="+world.getPlayerRoster().getSize());
		::Time.scheduleEvent(::TimeUnit.Real,500,next,s);
	};
	next=function(s)
	{
		try
		{
			if(plan.failed || plan.inspected) return;
			local day=world.getTime().Days, hour=world.getTime().Hours;
			if(++tick>plan.days*430+200 || day>plan.days+1) throw "training timeout";
			dayInspect();
			local here=player.getTile(), atTown=here.isSameTileAs(town.getTile());
			local progress=day+"/"+hour+"/"+phase+"/"+here.SquareCoords.X+"/"+here.SquareCoords.Y;
			if(progress==previous) ++repeated; else {repeated=0;previous=progress;}
			if(tick%50==0 || repeated==28) plan.note("termStep="+progress+" holds="+repeated+" pause="+s.isPaused()+
				" menu="+s.getMenuStack().hasBacksteps()+" inn="+panel.isVisible()+" notices="+events);
			if(repeated>80) throw "calendar stopped at "+progress;
			if(s.m.CombatDialog.isVisible())
			{
				if(enterAmbush==null) throw "unexpected attack at day "+day;
				if(!s.m.CombatDialog.isAnimating())
				{
					if((phase!=0 && phase!=6) || ++interruptions>6) throw "cannot resume route after encounter";
					departureMoney=a.getMoney();
					stoppedDay=day;
					plan.note("interceptedDay="+day+" index="+interruptions+" phase="+phase);
					enterAmbush(s);
					return;
				}
			}
			else if(s.m.EventScreen.isVisible())
			{
				local scene=s.m.EventScreen, event=world.Events.m.ActiveEvent;
				if(scene.m.IsContract) throw "unexpected job";
				if(event!=null && !scene.isAnimating() && !scene.isJustShown())
				{
					if(event.getID()=="event.choose_ambition") takeAmbition(scene);
					else
					{
						local opts=event.getUIButtons();
						if(!opts.len() || events>plan.days*4) throw "stuck event";
						// Read cash on both sides of the native event callback. The long
						// study route passes on optional purchases to stretch its food budget.
						local id=event.getID(), before=a.getMoney(), relation=S.getRelation("shaolin"), option=opts[0];
						if(plan.days>=30 && opts.len()>1 &&
							["event.wx_sect_tangmen_peddler","event.wx_sect_wudu_barter","event.wx_martial_page_exchange",
							 "event.wx_martial_herbalist_cauldron","event.wx_sect_gaibang_tip","event.wx_road_wandering_blacksmith",
							 "event.wx_camp_tailor_lining"].find(id)!=null)
							option=opts.top();
						scene.onButtonPressed(option.id);
						plan.note("encountered="+id+" day="+day+" choices="+opts.len()+" choice="+option.id+
							" before="+before+" after="+a.getMoney()+" change="+(a.getMoney()-before)+
							" standing="+(S.getRelation("shaolin")-relation));
						++events;
					}
				}
			}
			else if(s.m.WorldEventPopupScreen.isVisible())
			{
				if(!s.m.WorldEventPopupScreen.isAnimating()) s.getMenuStack().pop();
			}
			else if(panel.isVisible() && !panel.isAnimating())
			{
				if(s.getCurrentTown()!=town || !atTown) throw "market unavailable";
				if(phase==0)
				{
					lastVisit=day;
					++visited;
					plan.note("stop="+day+" shopFood="+a.getFood()+" money="+a.getMoney()+" cd="+S.getTeaCooldownLeft("spar","shaolin",5));
					if(a.getFood()<3*a.getDailyFoodCost())
					{
						open("building.marketplace");
						phase=1;
					}
					else phase=2;
				}
				else if(phase==1) { shop(); phase=2; }
				else if(phase==2)
				{
					if(day>=nextLesson) { open("building.tavern"); phase=3; }
					else phase=4;
				}
				else if(phase==3) { study(); phase=4; }
				else if(phase==4) { s.town_screen_main_dialog_module_onLeaveButtonClicked(); phase=5; }
			}
			else if(!panel.isAnimating() && !s.getMenuStack().hasBacksteps() && s.getCurrentTown()==null)
			{
				if(phase==5) phase=6;
				if(phase==6 && !atTown) throw "left study town";
				if(phase==6 && day>1 && hour>=10 && lastReport!=day)
				{
					lastReport=day;
					local cd=S.getTeaCooldownLeft("spar","shaolin",5);
					if(nextLesson<=plan.days && cd!=::Math.max(0,nextLesson-day)) throw "cooldown drift";
					plan.note("closeDay="+day+" food="+a.getFood()+" silver="+a.getMoney()+" wageSum="+wages+" lessons="+classes+" cd="+cd);
				}
				if(phase==6 && day>=plan.days && hour>=10)
				{
					s.setPausedTime();
					if(classes<1 || lastPaid!=day || seen!=day) throw "missing calendar days";
					local difference=a.getMoney()-(money-shopping-wages);
					plan.note("term=ok end="+day+" start="+money+" balance="+a.getMoney()+" wages="+wages+" expenses="+shopping+
						" additional="+difference+" foodStart="+food+" bought="+bought+" packs="+packs+" foodEnd="+a.getFood()+
						" roster="+world.getPlayerRoster().getSize()+" visits="+visited+" pages="+events+
						" lessons="+classes+" exp="+xp+" initial="+home+" earned="+rel+" standing="+S.getRelation("shaolin"));
					plan.inspected=true;
					s.exitGame();
					return;
				}
				if(phase==6 && day>lastVisit && hour>=10 && (day>=nextLesson || a.getFood()<2*a.getDailyFoodCost()))
				{
					if(!town.isAlive() || !town.isAlliedWithPlayer() || !town.isEnterable()) throw "study town closed";
					phase=0;
					s.enterLocation(town);
				}
				else if(s.isPaused() && !s.m.IsGameAutoPaused) s.setFastTime();
			}
			::Time.scheduleEvent(::TimeUnit.Real,500,next,s);
		}
		catch(err) { plan.fail("term phase="+phase+" "+err); }
	};
	plan.note("termRoute="+path.getSize()+" origin="+plan.key+" days="+plan.days);
	state.m.AutoEnterLocation=::WeakTableRef(town);
	panel.getMainDialogModule().preload(town);
	player.setPath(path);
	state.setFastTime();
	::Time.scheduleEvent(::TimeUnit.Real,500,next,state);
};
