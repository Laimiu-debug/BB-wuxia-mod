// Extra probe installed only for the throwaway road test. No enemy spawning,
// repositioning, protection, initiative adjustment or forced combat result.
local freshRoad=function(){
	return {phase=0, turns=0, ticks=0, result="", next=0.0, done=0, outcome=0, ignored=0, fighters=0, before={},
		copper={}, iron={}, facingSamples=0, lastTurn=-1, lastProgress=0};
};
local road=freshRoad();
local drill=function(bro)
{
	local snapshot={};
	foreach(slot in ::Wuxia.Slots.getContainer(bro).m.Slots)
	{
		if(slot.ManualID==null || slot.IsFragment || slot.Tier<=0) continue;
		snapshot[slot.ManualID] <- [slot.Tier,slot.Exp];
	}
	return snapshot;
};
local retreatAudit=function()
{
	local inactive=0, paid=0, held=0, acted=0;
	foreach(bro in ::World.getPlayerRoster().getAll())
	{
		local key=bro.getID();
		if(!(key in road.before) || !("WX_LastPractice" in bro.m) || !bro.m.WX_PracticePaid)
			throw "missing survivor practice record";
		local stats=bro.getCombatStats();
		local contact=road.result=="won" || bro.m.WX_PracticeAttacked || stats.Kills>0 || stats.XPGained>0 ||
			stats.DamageReceivedHitpoints>0 || stats.DamageReceivedArmor>0 ||
			stats.DamageDealtHitpoints>0 || stats.DamageDealtArmor>0;
		local page=::Wuxia.UI.buildBrotherMartialData(bro);
		if((page.lastPracticeBase>0)!=contact || (contact==false && page.lastPracticeBase!=0))
			throw "wrong basis shown on practice panel";
		local old=road.before[key], after=drill(bro);
		if(contact) ++acted; else ++inactive;
		foreach(id,line in bro.m.WX_LastPractice)
		{
			if(!(id in old) || !(id in after)) throw "practice manual changed";
			local gained=old[id][0]<after[id][0] || (old[id][0]==after[id][0] && old[id][1]<after[id][1]);
			if(contact)
			{
				if(line.find("未交手")!=null) throw "wrongly excluded a participant";
				if(gained) ++paid;
			}
			else
			{
				if(line.find("未交手")==null || old[id][0]!=after[id][0] || old[id][1]!=after[id][1]) throw "unearned practice "+id;
				++held;
			}
		}
	}
	if(inactive>0 && held==0) throw "missing early exit receipt";
	plan.note((road.result=="won" ? "victory=" : "withdrawal=")+inactive+" acted="+acted+" held="+held+" earned="+paid);
};
enterAmbush=function(s,site=false)
{
	if((s.m.EngageByPlayer && !site) || inAmbush || s.m.CombatProperties!=null || s.m.IsAutosaving)
		throw "unexpected encounter";
	foreach(bro in ::World.getPlayerRoster().getAll()) road.before[bro.getID()] <- drill(bro);
	// Avoid profile achievements for a diagnostic retreat. This process exits
	// at the menu, and no private wrapper is included in the main archive.
	local rt=getroottable();
	if(!rt.rawin("updateAchievement")) throw "cannot isolate achievement write";
	rt.rawset("updateAchievement",function(...){ ++road.ignored; });
	inAmbush=true;
	plan.note("accepting road encounter");
	s.combat_dialog_module_onEngagePressed();
};

local takeAction=null;
// WX_ACT_BEFORE_ESCAPE
local returned=null;
returned=function(state)
{
	try
	{
		if(plan.failed || plan.inspected) return;
		if(++road.ticks>35) throw "post battle timeout";
		if(!state.isVisible() || state.isInLoadingScreen() || state.getCombatStartTime()!=0 ||
			(state.m.IsGameOver && !state.m.WorldGameFinishScreen.isVisible()))
		{
			::Time.scheduleEvent(::TimeUnit.Real,350,returned,state);
			return;
		}
		if(road.phase!=3 || road.done!=1 || road.outcome!=1 || ::Wuxia.KineticVFX.PendingCasts.len()!=0 ||
			::Tactical.State!=null || ::Tactical.Entities!=null) throw "unclean world return";
		local n=::World.getPlayerRoster().getSize();
		if(state.m.IsGameOver!=(n==0)) throw "party and result disagree";
		if(n>0)
		{
			if(!state.m.IsGamePaused || state.m.IsGameAutoPaused || ::Stash.isLocked()) throw "world input locked";
			local bro=::World.getPlayerRoster().getAll()[0];
			local page=::Wuxia.UI.buildBrotherMartialData(bro);
			retreatAudit();
			if(page==null || page.slots.len()!=7 || page.battlePlan.limit!=9) throw "post-retreat panel";
		}
		plan.note("undead="+road.facingSamples+" copper="+road.copper.len()+" iron="+road.iron.len());
		plan.note("escape="+road.result+" units="+road.fighters+" turns="+road.turns+" survivors="+n+
			" stale=0 callbacks="+road.done+" achievementWritesBlocked="+road.ignored);
		if("resumeTerm" in plan)
		{
			if(n==0 || road.result!="retreated") throw "no surviving party to continue";
			// All normal checks above are required before handing the party
			// back to the calendar. Do not keep references from this battle.
			road=freshRoad();
			inAmbush=false;
			plan.resumeTerm(state);
			return;
		}
		plan.inspected=true;
		if(n==0)state.game_finish_dialog_onQuitPressed();else state.exitGame();
	}
	catch(e){plan.fail("on return "+e);}
};

wxWorldProbe.hook("scripts/states/tactical_state",function(q)
{
	q.turnsequencebar_onEntityEnteredFirstSlot = @(__original) function(a)
	{
		if(inAmbush && a!=null)
		{
			++road.turns;
			if(a.isAlive() && a.hasSprite("body"))
			{
				local body=a.getSprite("body");
				local name=body.HasBrush ? body.getBrush().Name : "";
				local copper=name=="wx_char_enemy_corpse" || name=="wx_char_enemy_corpse_injured";
				local iron=name=="wx_enemy_iron_jiangshi" || name=="wx_enemy_iron_jiangshi_injured";
				if(copper || iron)
				{
					local right=(body.isFlippedHorizontally()==copper);
					if(!body.Visible || right!=a.isAlliedWithPlayer()) plan.fail("wrong in-world facing "+name);
					if(copper) road.copper[a.getID()] <- true; else road.iron[a.getID()] <- true;
					++road.facingSamples;
				}
			}
		}
		return __original(a);
	};
	q.onBattleEnded = @(__original) function()
	{
		if(inAmbush) ++road.outcome;
		return __original();
	};
	q.onUpdate = @(__original) function()
	{
		local ret=__original();
		if(!inAmbush || plan.failed || road.phase==3 || ::Time.getRealTimeF()<road.next) return ret;
		road.next=::Time.getRealTimeF()+0.25;
		try
		{
			if(++road.ticks>(("fight" in road) ? 1600 : 390)) throw "tactical timeout";
			if(road.turns!=road.lastTurn) { road.lastProgress=road.ticks; road.lastTurn=road.turns; }
			if(road.ticks%32==0)
			{
				local bar=::Tactical.TurnSequenceBar, a=bar.getActiveEntity();
				local report="road combat step="+road.phase+" turns="+road.turns+" paused="+this.isPaused()+" outcome="+road.outcome+
					" turnLock="+bar.m.IsLocked+" input="+this.m.IsInputLocked+" camera="+::Tactical.CameraDirector.isInputAllowed()+
					" speed="+::Time.getVirtualSpeed()+" virtual="+::Time.hasEventScheduled(::TimeUnit.Virtual)+
					" pending="+::Wuxia.KineticVFX.PendingCasts.len()+" state="+this.getCurrentActionState()+" selected="+this.getSelectedSkillID();
				if(a!=null && a.isAlive()) report+=" active="+a.getID()+" player="+a.isPlayerControlled()+" ap="+a.getActionPoints()+
					" busy="+a.getSkills().isBusy()+" moving="+::Tactical.getNavigator().isTravelling(a);
				plan.note(report);
			}
			if(road.ticks-road.lastProgress>=145) throw "no first-slot change for over 36s";
			if(("fight" in road) && road.phase==0 && !road.accepted && !this.m.IsBattleEnded &&
				this.m.IsEnemyRetreatDialogShown && this.m.TacticalDialogScreen.isVisible() && !this.m.TacticalDialogScreen.isAnimating())
			{
				road.accepted=true;
				plan.note("accepted enemy retreat");
				this.tactical_retreat_screen_onYesPressed();
				return ret;
			}
			if(this.m.IsBattleEnded)
			{
				local screen=this.m.TacticalCombatResultScreen;
				if(screen!=null && screen.isVisible() && !screen.isAnimating())
				{
					if(::Wuxia.KineticVFX.PendingCasts.len()!=0) throw "stale effects at result";
					local code=::Tactical.Entities.getCombatResult(), k=::Const.Tactical.CombatResult;
					if(code==k.PlayerRetreated) road.result="retreated";
					else if(code==k.PlayerDestroyed) road.result="lost";
					else if(("fight" in road) && (code==k.EnemyDestroyed || code==k.EnemyRetreated))
					{
						road.result="won";
						if(!road.picked && !this.Settings.getGameplaySettings().AutoLoot && !this.m.StrategicProperties.IsLootingProhibited)
						{
							road.picked=true;
							screen.onLootAllItemsButtonPressed();
							return ret;
						}
					}
					else throw "unknown retreat outcome "+code;
					if("fight" in road)
					{
						local pair=::Wuxia.Mastery.openingReport(), solo=0, passed=0;
						foreach(w in road.windows)
						{
							if(!w.Spent) continue;
							if(w.SourceID==w.Actor) ++solo; else ++passed;
						}
						plan.note("opportunities="+road.windows.len()+" solo="+solo+" others="+passed+
							" unused="+(road.windows.len()-solo-passed)+" offered="+road.offers+" waits="+road.waits+" relay="+("relay" in road));
						plan.note("hold="+road.result+" rounds="+::Tactical.TurnSequenceBar.getCurrentRound()+" attacks="+road.attacks+
							" participants="+road.fightersUsed.len()+" opening="+road.openers+" handoffs="+(pair==null ? 0 : pair.Total)+
							" reloads="+road.refills+" lootRequested="+road.picked+" conceded="+road.accepted);
					}
					road.phase=3;
					plan.note("road result="+road.result);
					this.tactical_combat_result_screen_onLeavePressed();
				}
			}
			else if(road.phase==0 && road.turns>0 && !this.isPaused() && !this.isInputLocked())
			{
				if(this.isScenarioMode() || this.m.StrategicProperties==null) throw "not a campaign";
				local bar=::Tactical.TurnSequenceBar, actor=bar.getActiveEntity();
				if(actor!=null && actor.isPlayerControlled() && !bar.m.IsLocked && !actor.getSkills().isBusy())
				{
					if(road.fighters==0)
					{
						road.fighters=::Tactical.Entities.getAllInstancesAsArray().len();
						local sp=this.getStrategicProperties(), strength=0, parties={};
						foreach(p in sp.Parties)
						{
							if(p.isAlliedWithPlayer() || p.getID() in parties) continue;
							parties[p.getID()] <- true;
							strength+=p.getStrength();
						}
						if(strength<=0 || this.m.WX_EnemyStrength!=strength) throw "wrong deployment difficulty";
						local xp=::Wuxia.Mastery.computeBaseBattleExp({m={}});
						local expected=strength<90?24:(strength<160?32:(strength<280?40:(strength<420?52:68)));
						if(sp.LocationTemplate!=null) expected+=8;
						if(xp!=expected) throw "wrong difficulty preview "+xp+" vs "+expected;
						plan.note("parties="+parties.len()+" hostile="+strength+" preview="+xp+" location="+(sp.LocationTemplate!=null));
						plan.note("ordinary encounter units="+road.fighters+" first player action="+road.turns);
					}
					if(takeAction!=null && takeAction(this,bar,actor)) return ret;
					if(!this.topbar_options_onFleeButtonClicked()) throw "flee not allowed";
					road.phase=1;
				}
			}
			else if(road.phase==1 && this.m.TacticalDialogScreen.isVisible() && !this.m.TacticalDialogScreen.isAnimating())
			{
				plan.note("confirm retreat");
				road.phase=2;
				this.tactical_flee_screen_onFleePressed();
			}
		}
		catch(e){plan.fail("road combat "+e);}
		return ret;
	};
	q.onFinish = @(__original) function()
	{
		local ret=__original();
		if(inAmbush && !plan.failed)
		{
			++road.done;
			road.ticks=0;
			::Time.scheduleEvent(::TimeUnit.Real,1000,returned,::World.State);
		}
		return ret;
	};
});
