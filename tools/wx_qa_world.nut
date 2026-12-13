// Strictly for the isolated copy. Generate one brand new map. No saved campaign
// input, no save output, no character creation shortcuts or biography stubs.
local wxWorldProbe = ::Hooks.register("mod_wx_fresh_world", "1.0.0", "本机新建战役检查");
wxWorldProbe.require(["mod_wuxia"]);
wxWorldProbe.queue(">mod_wuxia",function()
{
	local plan = {
		key = "WX_ORIGIN", seed = "WX_SEED",
		begun = false, inspected = false, closed = false, menu = false, failed = false, passed = false,
		function fail(reason)
		{
			if (this.failed) return;
			this.failed = true;
			::logError("[WX-PROBE] FAIL world "+reason);
		},
		function note(s) { ::logInfo("[WX-CHECK] world 1 "+s); },
		function verify()
		{
			if (!this.failed && this.inspected && this.closed && this.menu && !this.passed)
			{
				this.passed = true;
				::logInfo("[WX-PROBE] PASS world "+this.key+" seed="+this.seed+" clean return");
			}
		}
	};
	local expected = {jianghu_start=5, blood_remnant=3, shaolin_monks=3, wudu_healer=4, frontier_veterans=4, lone_sword=1};
	local control = plan.key=="early_access";
	local wanted = control ? "scenario.early_access" : "scenario.wx_" + (plan.key=="jianghu_start" ? "" : "origin_") + plan.key;
	local samples=0, ready=0;
	local visit=null, enterAmbush=null, inAmbush=false;
	local checkOrigin=function(a)
	{
		local id=plan.key;
		local buy = id=="blood_remnant" ? 1.12 : (id=="lone_sword" ? 0.92 : (id=="wudu_healer" ? 1.06 : 1.0));
		local garrison = id=="frontier_veterans";
		local expectedFields = {BuyPriceMult=buy, SellPriceMult=garrison?0.92:1.0,
			RepairSpeedMult=garrison?1.25:1.0, DailyWageMult=garrison?0.85:1.0,
			HitpointsPerHourMult=id=="wudu_healer"?1.25:1.0, RelationDecayGoodMult=id=="jianghu_start"?0.75:1.0,
			BrothersMax=id=="lone_sword"?12:20};
		local txt="rules="+id;
		foreach (key,num in expectedFields)
		{
			if(::Math.absf(a.m[key]-num)>0.0001) throw "origin "+key+" "+a.m[key]+" vs "+num;
			txt+=" "+key+"="+a.m[key];
		}
		// Only read the sects with an explicit starting change. Avoid discovering
		// unknown groups merely to test a default.
		local relations={};
		if(id=="blood_remnant") relations={heifeng=35,yinsha=35,wudu=35,shaolin=-25,taihe=-25};
		if(id=="shaolin_monks") relations={shaolin=35};
		if(id=="wudu_healer") relations={wudu=30};
		foreach (key,num in relations)
		{
			local actual=::Wuxia.SectRelations.getRelation(key);
			if(actual!=::Wuxia.Config.Sects[key].DefaultRel+num) throw "opening standing "+key+" "+actual;
			txt+=" "+key+"="+actual;
		}
		plan.note(txt);
	};
	// Test repeated resets after completing all other checks on this throwaway map.
	local checkLegacy=function(assets)
	{
		local id=plan.key;
		if(id!="blood_remnant" && id!="shaolin_monks") return;
		local initial=assets.getMoralReputation();
		local old=id=="blood_remnant" ? 20.0 : 72.0, delta=id=="blood_remnant" ? 13.0 : -13.0;
		if(initial!=old) throw "start moral "+initial;
		local before=assets.getBuyPriceMult();
		assets.addMoralReputation(delta);
		local earned=assets.getMoralReputation();
		assets.resetToDefaults();
		local first=assets.getMoralReputation();
		assets.resetToDefaults();
		local second=assets.getMoralReputation(), after=assets.getBuyPriceMult();
		plan.note("moral="+initial+" played="+earned+" refresh="+first+" again="+second+" prices="+before+"/"+after);
		if(earned!=initial+delta || first!=earned || second!=earned || ::Math.absf(before-after)>0.0001)
			throw "recalculation erased reputation or changed prices";
	};
	// A campaign may offer its first ambition while the party is travelling.
	// Accept only a real offered choice through the normal event screen.
	local takeAmbition=function(scene)
	{
		if(scene.m.IsContract || !scene.isVisible() || scene.isAnimating() || scene.isJustShown()) return false;
		local e=::World.Events.m.ActiveEvent;
		if(e==null) return false;
		if(e.getID()!="event.choose_ambition") throw "unrelated event "+e.getID();
		// The manager releases Selection as soon as the event fires.
		// Inspect exactly what remains available on the open page.
		local choices=e.getUIButtons(), count=choices.len(), texts={};
		if(count==0 || (!control && count<3)) throw "insufficient ambition buttons "+count;
		foreach(i,item in choices)
		{
			if(item.id!=i || item.text==null || item.text.len()==0 || item.text in texts)
				throw "ambiguous ambition "+i;
			texts[item.text] <- true;
		}
		scene.onButtonPressed(choices[0].id);
		local current=::World.Ambitions.getActiveAmbition();
		if(current==null || current.getID()=="ambition.none" ||
			::World.Ambitions.getLastPickedAmbitionID()!=current.getID()) throw "ambition not accepted";
		plan.note("ambition="+current.getID()+" choices="+count);
		return true;
	};
	// WX_PORTRAITS
	// WX_ROAD_COMBAT
	// WX_TOWN_VISIT
	local inspect=null;
	inspect=function(state)
	{
		try
		{
			if (plan.failed || plan.inspected) return;
			local world=::World;
			if(control)
			{
				if(++samples>90) throw "control loading or intro timed out";
				local scene=state.getEventScreen();
				if(scene.isVisible() && !scene.isJustShown() && !scene.isAnimating())
				{
					local event=world.Events.m.ActiveEvent;
					if(event==null || event.getID()!="event.early_access_scenario_intro") throw "unexpected control event";
					scene.onButtonPressed(0);
				}
				if(state.isInLoadingScreen() || !state.m.IsUpdatedOnce || scene.isVisible() || scene.isAnimating() ||
					state.getMenuStack().hasBacksteps() || state.m.IsGameAutoPaused || samples<9)
				{
					::Time.scheduleEvent(::TimeUnit.Real,500,inspect,state);
					return;
				}
				if("Wuxia" in getroottable() || world.Assets.isIronman() ||
					world.Assets.getOrigin().getID()!=wanted || world.getTime().Days>1) throw "unexpected control campaign";
				plan.note("control=early_access");
				visit(state);
				return;
			}
			local S=::Wuxia.Slots;
			// A long generation frame consumes real-time timers before the loading
			// screen is hidden. Wait for the simulation to populate civilian offers.
			local listed=world.Contracts.getOpenContracts().len();
			if(!state.m.IsUpdatedOnce || state.isInLoadingScreen() || listed==0) ready=0;
			else ++ready;
			if(++samples==1 || samples%12==0)
				plan.note("waiting update="+state.m.IsUpdatedOnce+" loading="+state.isInLoadingScreen()+" listed="+listed);
			if(samples>=55 && (state.isInLoadingScreen() || !state.m.IsUpdatedOnce)) throw "map not shown";
			if(ready<7 && samples<55)
			{
				::Time.scheduleEvent(::TimeUnit.Real,500,inspect,state);
				return;
			}
			local assets=world.Assets;
			if (state.m.IsAutosaving || assets.isIronman() || assets.getOrigin().getID()!=wanted || world.getTime().Days>1)
				throw "unexpected campaign";
			local size=world.getMapSize(), party=world.getPlayerRoster().getAll();
			local towns=world.EntityManager.getSettlements(), sites=world.EntityManager.getLocations();
			local player=state.getPlayer(), tile=player.getTile(), nearest=9999, seen=0, last=0;
			local closest=null, offers=0, jobTile=null, jobRange=9999;
			local factions=world.FactionManager.getFactions();
			foreach(f in factions) if(f!=null) last=::Math.max(last,f.getID());
			foreach(town in towns)
			{
				if(town==null || !town.isAlive()) continue;
				local d=tile.getDistanceTo(town.getTile());
				if(d<nearest) { nearest=d; closest=town.getTile(); }
				if(!town.isDiscovered()) continue;
				++seen;
				foreach(contract in town.getContracts())
				{
					if(contract.isActive()) continue;
					++offers;
					if(d<jobRange){jobRange=d; jobTile=town.getTile();}
				}
			}
			plan.note("map="+size.X+"x"+size.Y+" towns="+towns.len()+" known="+seen+" nearest="+nearest+
				" sites="+sites.len()+" factions="+factions.len()+" maxID="+last+" day="+world.getTime().Days);
			if(!player.isAlive() || nearest==9999 || seen==0 || sites.len()==0 || last>=64 || last==0)
				throw "missing world or factions";
			local nav=world.getNavigator(), opts=nav.createSettings();
			opts.ActionPointCosts=::Const.World.TerrainTypeNavCost;
			opts.RoadMult=1.0/::Const.World.MovementSettings.RoadMult;
			local reachable=@(other)other!=null && (tile.getDistanceTo(other)==0 || !nav.findPath(tile,other,opts,0).isEmpty());
			local connected=reachable(closest);
			plan.note("paths town="+connected+" offers="+offers+" closestJob="+(jobTile==null?-1:jobRange)+" route="+reachable(jobTile));
			if(!connected) throw "unreachable town";
			plan.note("start="+plan.key+" roster="+party.len()+" money="+assets.getMoney()+" food="+assets.getFood()+
				" wage="+assets.getDailyMoneyCost()+" eat="+assets.getDailyFoodCost()+" rep="+assets.getBusinessReputation());
			if(party.len()!=expected[plan.key] || assets.getFood()<=0 || assets.getMoney()<=0) throw "supplies";
			local equipped=0, inactive=0, skills=0, warnings=0, books=0, maxMoves=0;
			foreach(i,actor in party)
			{
				local c=S.getContainer(actor), data=::Wuxia.UI.buildBrotherMartialData(actor);
				if(c==null || data==null || data.slots.len()!=7 || data.battlePlan.limit!=9 || data.actionPointsMax>11)
					throw "martial panel "+i;
				local moves=actor.getSkills().queryActives().len();
				maxMoves=::Math.max(maxMoves,moves);
				if(moves>9) throw "HUD "+i;
				books+=data.learnedManuals.len();
				skills+=data.activeMoves.len();
				foreach(line in data.buildDiagnostics) if(line.level=="warn")
				{
					++warnings;
					plan.note("panel hint "+i+" "+line.short);
				}
				local hand=actor.getItems().getItemAtSlot(::Const.ItemSlot.Mainhand);
				foreach(idx,slot in c.m.Slots)
				{
					if(slot.ManualID==null) continue;
					local def=S.getPracticedDef(c,slot);
					if(def==null || !S.isCategoryAllowedInSlot(idx,def.Category)) throw "invalid slot "+i+" "+idx;
					if(def.Category=="waigong" && !::Wuxia.CombatRules.matchesWeapon(hand,def.WeaponTypes)) ++inactive;
					++equipped;
				}
			}
			local stash=::Wuxia.UI.buildStashWuxiaItems(party[0]);
			local shelf=::Wuxia.UI.buildLibraryUIData(party[0]);
			plan.note("panels="+party.len()+" books="+books+" equipped="+equipped+" inactive="+inactive+
				" moves="+skills+" maxHUD="+maxMoves+" warnings="+warnings+" library="+shelf.items.len()+" stash="+stash.items.len());
			if(equipped==0 || inactive>0) throw "unmatched opening";
			checkOrigin(assets);
			local foodText="", payText="";
			foreach(key, needle in {Food="存粮", Money="现银", Supplies=" / ", Medicine=" / ", Ammo=" / ",
				MoralReputation="评价", Brothers="在册", BusinessReputation="威名值"})
			{
				local rows=::TooltipEvents.onQueryUIElementTooltipData(null,"assets."+key,"");
				local desc="";
				foreach(row in rows) if(row.type=="description") desc+=row.text;
				if(desc.find(needle)==null) throw "missing tooltip "+key+" "+desc.slice(0,::Math.min(64,desc.len()));
				if(key=="Brothers")
				{
					local handoff=desc.find("能使「起剑」")!=null;
					if(desc.find("上阵 "+party.len()+" / ")==null || desc.find("候补 0 人")==null ||
						(plan.key=="jianghu_start" && (!handoff || desc.find("15%")==null))) throw "formation "+desc;
					plan.note("line="+party.len()+" handoff="+handoff);
				}
				if(key=="Food") foodText=desc;
				if(key=="Money") payText=desc;
			}
			if(foodText.find("最近可进")==null || payText.find("日饷")==null) throw "missing route or wage";
			plan.note("supplies=8 food="+foodText.slice(0,foodText.find("临期"))+" wage="+payText);

			if (!state.m.IsGamePaused || state.m.IsGameAutoPaused || world.getSpeedMult()!=0
				|| state.m.EventScreen.isVisible() || state.getMenuStack().hasBacksteps()) throw "opening pause";
			state.topbar_daytime_module_onPauseButtonClicked();
			if (state.isPaused() || world.getSpeedMult()<=0) throw "cannot start time";
			state.topbar_daytime_module_onPauseButtonClicked();
			if (!state.m.IsGamePaused || state.m.IsGameAutoPaused || world.getSpeedMult()!=0) throw "cannot pause time";
			plan.note("time=manual play=ok pause=ok");
			if (visit!=null)
			{
				visit(state);
				return;
			}
			checkLegacy(assets);
			plan.inspected=true;
			plan.note("return to menu");
			state.exitGame();
		}
		catch(e){ plan.fail(e); }
	};
	wxWorldProbe.hook("scripts/states/world_state",function(q)
	{
		q.saveCampaign = @(__original) function(_name,_label=null) { plan.fail("save refused"); };
		q.loadCampaign = @(__original) function(_name) { plan.fail("load refused"); throw "QA new world only"; };
		q.autosave = @(__original) function() { plan.note("autosave skipped"); };
		q.startNewCampaign = @(__original) function(...)
		{
			if(!plan.begun || this.m.CampaignToLoadFileName!=null || this.m.CampaignSettings==null ||
				this.m.CampaignSettings.Ironman || this.m.CampaignSettings.StartingScenario.getID()!=wanted)
			{
				plan.fail("refused other world");
				throw "QA new world only";
			}
			this.m.IsAutosaving=false;
			plan.note("generate "+plan.key+" seed="+plan.seed);
			vargv.insert(0,this);
			return __original.acall(vargv);
		};
		q.onShow = @(__original) function()
		{
			local r=__original();
			if(plan.begun && !plan.inspected && !inAmbush) ::Time.scheduleEvent(::TimeUnit.Real,500,inspect,this);
			return r;
		};
		q.onFinish = @(__original) function()
		{
			local r=__original();
			plan.note("state closed");
			plan.closed=true;
			plan.verify();
			return r;
		};
	});
	wxWorldProbe.hook("scripts/states/main_menu_state",function(q)
	{
		// WX_MENU_AUDIO
		q.onShow = @(__original) function()
		{
			local r=__original();
			if(plan.begun)
			{
				plan.note("menu shown");
				plan.menu=true;
				plan.verify();
				return r;
			}
			plan.begun=true;
			local ready=null, tries=0;
			ready=function(menu)
			{
				try
				{
					if(!menu.isKeyInputPermitted())
					{
						if(++tries>120) throw "new game menu did not finish opening";
						::Time.scheduleEvent(::TimeUnit.Real,250,ready,menu);
						return;
					}
					if(menu.m.SelectedCampaignFileName!=null || menu.m.ScenarioManager.getScenario(wanted)==null)
						throw "no fresh menu or origin";
					menu.campaign_menu_module_onStartPressed({StartingScenario=wanted,Name="行旅验收",
						Banner=::Const.PlayerBanners[0],Seed=plan.seed,Ironman=false,PermanentDestruction=false,
						ExplorationMode=false,Difficulty=1,EconomicDifficulty=1,BudgetDifficulty=1,GreaterEvil=0});
				}
				catch(e){plan.fail(e);}
			};
			::Time.scheduleEvent(::TimeUnit.Real,1800,ready,this);
			return r;
		};
	});
});
