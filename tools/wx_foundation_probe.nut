// Test-only script, loaded exclusively in a copy of the game. No campaign API.
local mod = ::Hooks.register("mod_wx_fixtures", "1.0.0", "本机普通战斗验收");
mod.require(["mod_wuxia"]);
mod.queue(">mod_wuxia", function()
{
	local run = {
		Name = "WX_PROBE", Seed = WX_SEED, Rate = WX_RATE,
		N = WX_SIZE, Runs = WX_RUNS, Effects = WX_EFFECTS,
		Battles = 0, Rounds = 0, Turns = 0, Ended = 0, Finished = 0,
		Menu = null, Next = null, WaitForMenu = 0, Seen = 0, Ticks = 0, Live = false, Last = "", Repeats = 0, Failed = false,
		function fail(e)
		{
			if (this.Failed) return;
			this.Failed = true;
			::logError("[WX-PROBE] FAIL " + this.Name + " " + e);
		},
		function note(s) { ::logInfo("[WX-CHECK] " + this.Name + " " + this.Battles + " " + s); }
	};
	::WX_Foundation <- run;
	// WX_PORTRAITS
	if (run.Name != "control") ::Wuxia.WX_Probe <- run;
	if (run.Name == "apprentice" || run.Name == "credit" || run.Name == "items" || run.Name == "fallen" || run.Name == "ranged")
	{
		if (run.Name != "items") ::include("scripts/wx_qa_"+run.Name);
		// The scenario map has no settlements for biography interpolation.
		mod.hook("scripts/skills/backgrounds/character_background",function(q)
		{
			q.buildDescription = @(__original) function(_isFinal=false)
			{
				this.setScenarioOnly(true);
				return __original(_isFinal);
			};
		});
	}
	if (run.Name=="paired" || run.Name=="facing") ::include("scripts/wx_qa_"+run.Name);
	local inspect = function(s)
	{
		if (!run.Live || run.Failed) return;
		// Keep the engine stack on unexpected failures in the full character checks.
		if ((run.Name=="apprentice" || run.Name=="credit") && !s.m.IsBattleEnded && !s.isPaused() && ::Wuxia.KineticVFX.PendingCasts.len()==0)
		{
			local bar=::Tactical.TurnSequenceBar;
			if (!bar.m.IsLocked && bar.getActiveEntity()!=null) run.exercise(bar.getActiveEntity());
		}
		try
		{
			local bar = ::Tactical.TurnSequenceBar;
			local a = bar.getActiveEntity();
			local pending = run.Name=="control" ? 0 : ::Wuxia.KineticVFX.PendingCasts.len();
			local id = a == null ? "none" : "" + a.getID() + "/" + a.getActionPoints() + "/" + a.getHitpoints();
			local tracking = bar.getCurrentRound() + "/" + run.Turns + "/" + id + "/" + pending + "/" + s.isBattleEnded();
			if (tracking == run.Last) ++run.Repeats;
			else { run.Last = tracking; run.Repeats = 0; }
			if (run.Ticks++ % 14 == 0 || run.Repeats == 20)
			{
				local state = "state=" + tracking + " queue=" + bar.m.CurrentEntities.len() + " paused=" + s.isPaused()
					+ " lock=" + bar.m.IsLocked + " input=" + s.isInputLocked() + " speed=" + ::Time.getVirtualSpeed();
				if (a!=null) state += " alive=" + a.isAlive() + " busy=" + a.getSkills().isBusy() + " control=" + a.isPlayerControlled();
				run.note(state);
			}
			if (run.Repeats >= 60) return run.fail("no progress for 30s " + tracking);
			if ((run.Name=="paired" || run.Name=="fallen" || run.Name=="facing" || run.Name=="ranged") && !s.m.IsBattleEnded && a!=null && !bar.m.IsLocked &&
				!s.isPaused() && !::Time.hasEventScheduled(::TimeUnit.Virtual)) run.exercise(a);
			if (run.Name=="lifecycle" && !s.m.IsBattleEnded && a!=null && run.Step<2
				&& !bar.m.IsLocked && !s.isPaused() && !::Time.hasEventScheduled(::TimeUnit.Virtual))
			{
				if (a!=run.Victims[run.Step]) return run.fail("unexpected first slot "+id);
				if (run.Step==0)
				{
					::Wuxia.TileField.setField(::Tactical.getTileSquare(16,14),"drought_scorch",3,a);
					if (::Wuxia.TileField.Fields.len()!=1) return run.fail("field missing");
				}
				local poison=::new("scripts/skills/effects/wx_status_poison_dart");
				a.getSkills().add(poison);
				a.setHitpoints(1);
				poison.m.DamagePerTurn=80;
				local wait=run.Battles%2==1;
				local before=bar.m.CurrentEntities.len();
				++run.Step;
				if (wait) bar.entityWaitTurn(a); else bar.initNextTurn();
				run.note("lethal "+(wait ? "wait" : "end")+" unit="+a.getID()+" died="+(!a.isAlive())+
					" wasWaiting="+a.isWaitActionSpent()+" queue="+before+"->"+bar.m.CurrentEntities.len()+" result="+s.m.IsBattleEnded);
				if (a.isAlive() || poison.m.TurnsLeft!=2 || a.isWaitActionSpent()!=wait)
					return run.fail("lethal tick count, wait or death");
				if (!s.m.IsBattleEnded && bar.m.CurrentEntities.find(a)!=null) return run.fail("dead actor requeued");
			}
			if (s.m.IsBattleEnded && s.m.TacticalCombatResultScreen != null && s.m.TacticalCombatResultScreen.isVisible()
				&& !s.m.TacticalCombatResultScreen.isAnimating())
			{
				if ((run.Name=="apprentice" || run.Name=="credit") && !run.Exercised) return run.fail("missing class");
				if (run.Name=="ranged" && run.Step!=3) return run.fail("incomplete reload");
				if (run.Name=="facing" && run.Step!=11) return run.fail("incomplete facing scene");
				if (run.Name=="fallen" && run.Step!=5) return run.fail("unfinished casualty scene");
				if (run.Name=="paired" && (run.Step!=3 || !run.SawPair)) return run.fail("incomplete paired death");
				if (run.Name=="lifecycle" && run.Step!=2) return run.fail("missing death");
				if (++run.Seen < 5)
				{
					::Time.scheduleEvent(::TimeUnit.Real, 500, ::WX_Foundation.Poll, s);
					return;
				}
				run.Seen=0;
				if (run.Name=="apprentice") run.reviewHandoff(s);
				run.note("result displayed, pending=" + pending);
				run.Live = false;
				s.tactical_combat_result_screen_onLeavePressed();
				return;
			}
			if (!s.isPaused() && !s.isBattleEnded() && ::Time.getVirtualSpeed() != run.Rate)
				::Time.setVirtualSpeed(run.Rate);
			::Time.scheduleEvent(::TimeUnit.Real, 500, ::WX_Foundation.Poll, s);
		}
		catch(e){run.fail(e);}
	};
	run.Poll <- inspect;
	mod.hook("scripts/states/main_menu_state", function(q)
	{
		q.onShow = @(__original) function()
		{
			local ret=__original();
			if (run.Failed) return ret;
			// Menus show *before* tactical.onFinish clears all scheduled events.
			run.Menu=this;
			run.note("menu shown");
			if (run.Battles>0) return ret;
			run.Next=function(menu)
			{
				try
				{
					if (run.Name == "items")
					{
						::include("scripts/wx_qa_items");
						run.Items();
						::include("scripts/wx_qa_brew");
						run.Brew();
						::include("scripts/wx_qa_party");
						run.Party();
						::logInfo("[WX-PROBE] PASS items");
						return;
					}
					if (run.Battles>0)
					{
						if (run.Ended!=run.Battles || run.Finished!=run.Battles) return run.fail("duplicate or missing finish");
						if (run.Name!="control" && (::Wuxia.KineticVFX.PendingCasts.len() || ::Wuxia.ShanHaiMultiBody.Registry.len()
							|| ::Wuxia.TileField.Fields.len() || ::Wuxia.BattleSound.Steps.len())) return run.fail("leaked state");
						if (run.Battles >= run.Runs)
						{
							::logInfo("[WX-PROBE] PASS " + run.Name + " results=" + run.Ended + " turns=" + run.Turns + " rounds=" + run.Rounds + " clean return");
							return;
						}
					}
					// A real click is only available after the previous loading screen has
				// hidden. Under load, the 1.8s real-time event may run in onFinish's frame.
				if (!menu.isKeyInputPermitted())
				{
					if (run.WaitForMenu++ == 0)
						run.note("waitMenu="+(run.Battles+1)+" loading="+menu.isInLoadingScreen()+
							" visible="+menu.m.MainMenuScreen.isVisible()+" animating="+menu.m.MainMenuScreen.isAnimating());
					if (run.WaitForMenu > 120) return run.fail("menu still not interactive");
					::Time.scheduleEvent(::TimeUnit.Real,250,run.Next,menu);
					return;
				}
				run.note("launch="+(run.Battles+1)+" waited="+run.WaitForMenu);
				run.WaitForMenu=0;
				menu.scenario_menu_module_onPlayPressed(97);
				}
				catch(e){run.fail(e);}
			};
			::Time.scheduleEvent(::TimeUnit.Real,1800,run.Next,run.Menu);
			return ret;
		};
		q.onSiblingAdded = @(__original) function(name)
		{
			if (name!="TacticalState" || this.m.SelectedScenarioID!=97) return __original(name);
			this.RootState.get(name).setScenario(::new("scripts/scenarios/tactical/wx_qa_army"));
		};
	});
	mod.hook("scripts/states/tactical_state", function(q)
	{
		// Real-time update intervals on the hidden test client, not rendered FPS.
		local measured=run.Name=="army" || run.Name=="control";
		local t0=null, frame=null, turn=null, frames=[], gaps=[];
		local elapsed=@(t,since)::Math.max(0,::Math.round((t-since)*1000).tointeger());
		local stats=function(a)
		{
			if (!a.len()) return "0/0/0";
			a.sort();
			return a[(a.len()-1)/2]+"/"+a[::Math.ceil(a.len()*0.95).tointeger()-1]+"/"+a[a.len()-1];
		};
		// Attribute elapsed intervals to the last state seen by the test
		// client. Evaluation includes path and scheduling delays. Animation
		// includes movement and pending skill effects. These are mutually
		// exclusive samples of wall time, not a CPU profiler.
		local slot=-1, roundID=0, phase=2, spans=[0,0,0], stamp=0;
		local sample=function(now)
		{
			local dt=elapsed(now,t0);
			spans[phase]+=::Math.max(0,dt-stamp);
			stamp=dt;
		};
		local finishSlot=function(now)
		{
			sample(now);
			run.note("actor="+slot+" round="+roundID+" atMS="+stamp+" evalMS="+spans[0]+
				" motionMS="+spans[1]+" otherMS="+spans[2]);
			spans=[0,0,0];
			phase=2;
		};
		if(measured) q.onUpdate = @(__original) function()
		{
			if(frame!=null)
			{
				local now=::Time.getRealTimeF();
				frames.push(elapsed(now,frame));
				frame=now;
				sample(now);
				local a=::Tactical.TurnSequenceBar.getActiveEntity();
				phase=2;
				if(a!=null && a.isAlive() && a.getID()==slot)
				{
					if((run.Name!="control" && ::Wuxia.KineticVFX.PendingCasts.len()>0) ||
						a.isPlayingRenderAnimation() || ::Tactical.getNavigator().isTravelling(a)) phase=1;
					else if(a.getAIAgent()!=null && a.getAIAgent().isEvaluating()) phase=0;
				}
			}
			return __original();
		};
		q.turnsequencebar_onNextRound = @(__original) function(n)
		{
			++run.Rounds;
			run.note("round=" + n);
			return __original(n);
		};
		q.turnsequencebar_onEntityEnteredFirstSlot = @(__original) function(a)
		{
			local r = __original(a);
			if (run.Name=="lifecycle" || run.Name=="paired" || run.Name=="fallen" || run.Name=="facing" || run.Name=="ranged" || run.Name=="apprentice" || run.Name=="credit") this.m.IsAIPaused=true;
			if(measured && !this.m.IsBattleEnded)
			{
				local now=::Time.getRealTimeF();
				if(t0==null) { t0=now; frame=now; stamp=0; }
				else
				{
					finishSlot(now);
					gaps.push(elapsed(now,turn));
				}
				slot=a.getID();
				roundID=::Tactical.TurnSequenceBar.getCurrentRound();
				turn=now;
			}
			++run.Turns;
			run.note("turn=" + run.Turns + " unit=" + a.getID() + " side=" + a.getFaction()
				+ " hp=" + a.getHitpoints() + " ap=" + a.getActionPoints() + " pending=" + (run.Name=="control" ? 0 : ::Wuxia.KineticVFX.PendingCasts.len()));
			if (!run.Live)
			{
				run.Live=true;
				::Time.scheduleEvent(::TimeUnit.Real,500,run.Poll,this);
			}
			return r;
		};
		q.onBattleEnded = @(__original) function()
		{
			if(measured && t0!=null)
			{
				local now=::Time.getRealTimeF();
				gaps.push(elapsed(now,turn));
				finishSlot(now);
				frame=null;
				run.note("timing totalMS="+elapsed(now,t0)+" updates="+frames.len()+" gapCount="+gaps.len()+
					" tickMS="+stats(frames)+" gapMS="+stats(gaps));
				t0=null; turn=null; frames.clear(); gaps.clear();
			}
			++run.Ended;
			if (run.Name=="lifecycle" && (run.Step!=2 || run.Victims[0].isAlive() || run.Victims[1].isAlive()))
				run.fail("wrong end callback");
			run.note("end=" + run.Ended + " result=" + ::Tactical.Entities.getCombatResult());
			return __original();
		};
		q.onFinish = @(__original) function()
		{
			run.Live=false;
			local v=__original();
			++run.Finished;
			run.note("finished=" + run.Finished);
			::Time.scheduleEvent(::TimeUnit.Real,1800,run.Next,run.Menu);
			return v;
		};
	});
});
