// Included only in the disposable no-save world with --visit. Follow the same
// path, arrival, shop, hire and leave handlers as the regular town screen.
local attendLesson=null;
// WX_LESSON
visit=function(state)
{
	local world=::World, player=state.getPlayer(), from=player.getTile();
	local withTea=attendLesson!=null, endPhase=withTea ? 7 : 5;
	local town=null, distance=999, nav=world.getNavigator(), opts=nav.createSettings();
	opts.ActionPointCosts=::Const.World.TerrainTypeNavCost;
	opts.RoadMult=1.0/::Const.World.MovementSettings.RoadMult;
	foreach(t in world.EntityManager.getSettlements())
	{
		if(t==null || !t.isAlive() || !t.isEnterable() || !t.isAlliedWithPlayer() || !t.isDiscovered()) continue;
		local d=from.getDistanceTo(t.getTile());
		if(d>0 && d<distance && (!withTea || t.hasBuilding("building.tavern")) && t.hasBuilding("building.crowd") && t.hasBuilding("building.marketplace"))
		{
			town=t;
			distance=d;
		}
	}
	if(town==null || distance>(withTea?32:16)) throw "no nearby known town";
	local path=nav.findPath(from,town.getTile(),opts,0);
	if(path.isEmpty()) throw "no route";
	local panel=state.getTownScreen(), a=world.Assets;
	local phase=0, checks=0, next=null;
	local sum=0, cost=0, food=0, bill=0, hired=0, oldSize=0, oldRate=0, sold=0, soldFood=0;
	local open=function(key) {
		foreach(i,b in town.m.Buildings)
			if(b!=null && b.getID()==key && !b.isHidden()){ panel.onSlotClicked(i); return; }
		throw "missing "+key;
	};
	local tooltip=function(key,term) {
		local rows=::TooltipEvents.onQueryUIElementTooltipData(null,"assets."+key,"");
		foreach(row in rows)
			if(row.type=="description" && row.text.find(term)!=null) return;
		throw "stale after town "+key+" "+term;
	};
	next=function(s)
	{
		try
		{
			if(plan.failed || plan.inspected) return;
			if(++checks>(withTea?210:110) || world.getTime().Days>2) throw "visit timeout step "+phase;
			if(checks%12==0 || checks==1) plan.note("visit step="+phase+" distance="+player.getTile().getDistanceTo(town.getTile())+
				" paused="+s.isPaused()+" shown="+panel.isVisible()+" locked="+s.isInputLocked()+
				" auto="+s.m.IsGameAutoPaused+" manual="+s.m.IsGamePaused+" event="+s.m.EventScreen.isVisible()+
				" menu="+s.getMenuStack().hasBacksteps()+" speed="+world.getSpeedMult());
			if(phase==0)
			{
				if (s.getMenuStack().hasBacksteps() && !panel.isVisible() && s.getCurrentTown()==null)
				{
					// Never decline an uncancellable ambush or force a menu closed to get a pass.
					if (s.m.CombatDialog.isVisible())
					{
						plan.note("intercept remaining="+player.getTile().getDistanceTo(town.getTile())+
							" initiated="+s.m.EngageByPlayer+" day="+world.getTime().Days);
						if (enterAmbush==null) throw "travel interrupted by combat";
						if(!s.m.CombatDialog.isAnimating())
						{
							enterAmbush(s);
							return;
						}
					}
					else if(s.m.EventScreen.isVisible()) takeAmbition(s.m.EventScreen);
					else if(s.m.WorldEventPopupScreen.isVisible() && !s.m.WorldEventPopupScreen.isAnimating())
					{
						plan.note("read-only world notice");
						s.getMenuStack().pop();
					}
					else if(checks%6==0) plan.note("en route combat="+s.m.CombatDialog.isVisible()+
						" camp="+s.m.CampfireScreen.isVisible()+" event="+s.m.EventScreen.isVisible()+
						" menu="+s.m.WorldMenuScreen.isVisible()+" finish="+s.m.WorldGameFinishScreen.isVisible());
				}
				if(checks==5 && s.isPaused() && !s.getMenuStack().hasBacksteps() && !panel.isVisible())
					s.topbar_daytime_module_onPauseButtonClicked();
				if(checks==13 && s.isPaused() && !s.getMenuStack().hasBacksteps() && !panel.isVisible())
					throw "cannot leave spawn after normal speed and pause button";
				if(panel.isVisible() && !panel.isAnimating())
				{
					if(s.getCurrentTown()!=town || !player.getTile().isSameTileAs(town.getTile())) throw "arrival";
					local info=panel.queryTownInformation();
					if(info.Slots.len()==0 || info.Assets==null) throw "town data";
					plan.note("arrived="+distance+" contracts="+info.Contracts.len()+" places="+info.Slots.len());
					sum=a.getMoney();
					food=a.getFood();
					oldSize=world.getPlayerRoster().getSize();
					oldRate=a.getDailyMoneyCost();
					open("building.marketplace");
					phase=1;
				}
			}
			else if (phase<endPhase && panel.isVisible() && !panel.isAnimating())
			{
				if(phase==1)
				{
					local shop=panel.getShopDialogModule(), data=shop.queryShopInformation();
					local pos=null, best=null, list=shop.getShop().getStash().getItems();
					foreach(i,item in list)
					{
						if(item==null || !item.isItemType(::Const.Items.ItemType.Food) || item.getAmount()<=0 || item.getBuyPrice()<=0) continue;
						local unit=item.getBuyPrice().tofloat()/item.getAmount();
						if(best!=null && unit>=best) continue;
						best=unit;
						pos=i;
					}
					if(pos==null || data.Shop.len()==0) throw "market empty";
					local parcel=list[pos], amount=parcel.getAmount();
					cost=parcel.getBuyPrice();
					if(sum<cost+2*oldRate) throw "food unaffordable";
					local res=shop.onSwapItem([pos,"world-town-screen-shop-dialog-module.shop",null,
						"world-town-screen-shop-dialog-module.stash"]);
					if(res==null || res.Result!=0 || a.getMoney()!=sum-cost ||
						a.getStash().getItems().find(parcel)==null) throw "market amount mismatch";
					plan.note("market="+data.Shop.len()+" paid="+cost+" provisions="+amount);
					if("sellFood" in plan)
				{
					// Use only the original frontier rations. The newly purchased
					// provision must stay in the caravan.
					local item=null, stock=a.getStash().getItems();
					foreach(f in stock)
						if(f!=null && f!=parcel && f.getID()=="supplies.cured_rations") { item=f; break; }
					if(item==null || item.isBought()) throw "old frontier supplies missing";
					local unitPrice=item.getValue()*item.getSellPriceMult()*town.getFoodPriceMult();
					local actual=town.getSellPriceMult(), scale=a.getSellPriceMult();
					// The reputation adjustment in the original town method is additive.
					local normal=actual+town.getPriceMult()*(scale/0.92-scale)*town.m.Modifiers.SellPriceMult;
					local rate=::Const.World.Assets.SellPriceNotProducedHere;
					local original=::Math.floor(unitPrice*normal*rate);
					sold=item.getSellPrice();
					soldFood=item.getAmount();
					if(sold!=::Math.floor(unitPrice*actual*rate) || sold<=0 || sold>=original)
						throw "no real sale difference "+sold+"/"+original;
					local index=stock.find(item);
					local receipt=shop.onSwapItem([index,"world-town-screen-shop-dialog-module.stash",null,
						"world-town-screen-shop-dialog-module.shop"]);
					if(receipt==null || receipt.Result!=0 || a.getMoney()!=sum-cost+sold ||
						a.getStash().getItems().find(item)!=null || a.getStash().getItems().find(parcel)==null ||
						shop.getShop().getStash().getItems().find(item)==null) throw "wrong price, duplicate or missing item";
					plan.note("sale="+sold+" neutral="+original+" units="+soldFood+" balance="+a.getMoney());
				}
				shop.onLeaveButtonPressed();
				}
				else if(phase==2) open("building.crowd");
				else if(phase==3)
				{
					local desk=panel.getHireDialogModule(), list=desk.queryHireInformation().Roster;
					local person=null;
					foreach(actor in world.getRoster(town.getID()).getAll())
					{
						local price=::Math.ceil(actor.getHiringCost()*a.m.HiringCostMult);
						if(price<=0 || price+2*oldRate>a.getMoney() || (person!=null && price>=bill)) continue;
						person=actor;
						bill=price;
					}
					if(person==null || list.len()==0) throw "no affordable hire";
					local id=person.getID(), res=desk.onHireRosterEntry(id);
					if(res==null || res.Result!=0 || a.getMoney()!=sum-cost+sold-bill ||
						world.getPlayerRoster().getSize()!=oldSize+1 || desk.findEntityWithinRoster(id)!=null)
						throw "hire receipt";
					local bro=::Wuxia.UI.buildBrotherMartialData(person);
					if(bro==null || bro.slots.len()!=7 || person.getSkills().queryActives().len()>9) throw "hire panel";
					local repeat=desk.onHireRosterEntry(id);
					if(repeat.Result==0 || world.getPlayerRoster().getSize()!=oldSize+1 || a.getMoney()!=sum-cost+sold-bill)
						throw "duplicate hire";
					plan.note("recruit="+list.len()+" hired="+bill+" manuals="+bro.learnedManuals.len()+" duplicate=rejected");
					hired=id;
					desk.onLeaveButtonPressed();
				}
				else if(phase==4 && withTea) open("building.tavern");
				else if(phase==5 && withTea) attendLesson(panel,plan.lesson=="strong");
				else if(phase==endPhase-1) s.town_screen_main_dialog_module_onLeaveButtonClicked();
				++phase;
			}
			else if(phase==endPhase && s.getCurrentTown()==null && !s.getMenuStack().hasBacksteps() && !panel.isVisible() && !panel.isAnimating())
			{
				s.setPausedTime();
				if(a.getMoney()!=sum-cost+sold-bill || a.getFood()<=food-soldFood || a.getDailyMoneyCost()<oldRate || hired==0)
					throw "after town money="+a.getMoney()+" food="+a.getFood()+" was="+food+" wage="+a.getDailyMoneyCost();
				tooltip("Brothers","在册 "+(oldSize+1)+" / ");
				tooltip("Money","现银 "+a.getMoney()+" 两");
				tooltip("Money","日饷 "+a.getDailyMoneyCost()+" 两");
				tooltip("Food","存粮 "+::Wuxia.TravelSupplies.amount(a.getFood())+" 份");
				plan.note("visit=ok day="+world.getTime().Days+" party="+world.getPlayerRoster().getSize()+
					" before="+sum+" foodCost="+cost+" hireCost="+bill+" balance="+a.getMoney()+" oldFood="+food+
					" nowFood="+a.getFood()+" oldWage="+oldRate+" nowWage="+a.getDailyMoneyCost());
				checkLegacy(a);
				plan.inspected=true;
				s.exitGame();
				return;
			}
			::Time.scheduleEvent(::TimeUnit.Real,600,next,s);
		}
		catch(e){ plan.fail("town step="+phase+" "+e); }
	};
	plan.note("route to town distance="+distance);
	state.m.AutoEnterLocation=::WeakTableRef(town);
	panel.getMainDialogModule().preload(town);
	player.setPath(path);
	local status=function(label) { plan.note("play "+label+" manual="+state.m.IsGamePaused+" auto="+state.m.IsGameAutoPaused+
		" menu="+state.getMenuStack().hasBacksteps()+" event="+state.m.EventScreen.isVisible()+
		" paused="+state.isPaused()+" speed="+world.getSpeedMult()); };
	status("before");
	state.setNormalTime();
	status("after");
	::Time.scheduleEvent(::TimeUnit.Real,600,next,state);
};
