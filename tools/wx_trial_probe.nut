// Test-only add-on. Not part of mod_wuxia. Never starts or loads a campaign.
local probe = ::Hooks.register("mod_wx_trial_probe", "1.0.0", "演武场本机检查");
probe.require(["mod_wuxia"]);
probe.queue(">mod_wuxia", function()
{
	local wanted = "boss_WX_PROBE";
	local hit = function( _target, _user, _ranged, _n, _armor = 0 )
	{
		local attack = null;
		foreach (skill in _user.getSkills().getAllSkillsOfType(::Const.SkillType.Active))
			if (skill.isAttack() && skill.isRanged() == _ranged) { attack = skill; break; }
		if (attack == null) throw "missing attack " + _user.getName();
		local info = clone ::Const.Tactical.HitInfo;
		info.DamageRegular = _n;
		info.DamageArmor = _armor;
		info.DamageDirect = _armor > 0 ? 0.5 : 1.0;
		info.DamageFatigue = 0;
		info.DamageMinimum = 0;
		info.BodyPart = ::Const.BodyPart.Body;
		info.BodyDamageMult = 1.0;
		info.FatalityChanceMult = 0.0;
		info.Injuries = [];
		info.InjuryThresholdMult = 0.0;
		info.Tile = _target.getTile();
		_target.onDamageReceived(_user, attack, info);
		return info.DamageInflictedHitpoints;
	};
	local fox = function( boss, tr, roster, lights )
	{
		local mb = ::Wuxia.ShanHaiMultiBody;
		local hp = boss.getHitpoints();
		local loss = hit(boss, roster[1], true, hp+1);
		::logInfo("[WX-PROBE] raw=" + (hp+1) + " effective=" + loss + " hp=" + boss.getHitpoints());
		if (loss <= 0 || loss >= hp || tr.m.NirvanaUsed || mb.getAliveTotems(boss).len()!=3) throw "early sacrifice";
		local before = boss.getTile().ID, after = lights[0].getTile().ID;
		hit(boss,roster[0],false,8);
		::Time.scheduleEvent(::TimeUnit.Real, 1450, function( _ )
		{
			try
			{
				if (boss.getTile().ID != after || lights[0].getTile().ID != before || !tr.m.SwapUsedThisTurn) throw "swap failed";
				::logInfo("[WX-PROBE] passive swap confirmed");
				local lamp = lights[1];
				hit(lamp, roster[0], false, 42);
				if (!lamp.isAlive() || lamp.getHitpointsPct() > 0.55) throw "lamp injury";
				hit(lamp, roster[0], false, 200);
				local d = boss.m.WX_Duel;
				if (mb.getAliveTotems(boss).len()!=2 || d.Lead!=roster[0].getID()) throw "breaking lantern did not start duet";
				hit(boss, roster[1], true, 6);
				local fan = boss.getSkills().getSkillByID(::Wuxia.BossDuels.Rules[d.ID].Move);
				if (!d.Won || fan.m.Cooldown < 2) throw "duet did not delay fan";
				hit(boss, roster[1], true, 2000);
				local left = mb.getAliveTotems(boss);
				if (!tr.m.NirvanaUsed || left.len()!=1 || left[0].getID()!=lights[0].getID() || !boss.isAlive() || !boss.isAbleToDie()) throw "revival";
				if (boss.getHitpoints() != ::Math.min(boss.getHitpointsMax(), ::Math.max(95, ::Math.floor(boss.getHitpointsMax()*0.4)))) throw "revival hp";
				::logInfo("[WX-PROBE] PASS boss_jiuwei injury break swap duet revival " + boss.getHitpoints());
			}
			catch (e) { ::logError("[WX-PROBE] FAIL fox " + e); }
		}, null);
	};
	local xingtian = function( b, tr, allies )
	{
		local d = b.m.WX_Duel, k = ::Wuxia.KineticVFX;
		local spin = b.getSkills().getSkillByID(::Wuxia.BossDuels.Rules[d.ID].Move);
		if (tr.m.InternalBroken || tr.m.BellyExposed) throw "bad guard at start";
		if (::Wuxia.ShanHaiBossLaws.countAdjacentEnemies(b) != 0) throw "need empty arc";
		local law = ::Wuxia.ShanHaiBossLaws, resolve = law.executeBossMove, times = 0;
		law.executeBossMove = function( move, u, src, dest )
		{
			if (move.getID() == spin.getID()) ++times;
			return resolve.call(this, move, u, src, dest);
		};
		spin.onUse(b, b.getTile());
		local queued = k.isCasting(b);
		::logInfo("[WX-PROBE] whirl queued=" + queued + " exposed=" + tr.m.BellyExposed + " resolutions=" + times);
		if (::Wuxia.VFX.isVfxEnabled() && b.getTile().IsVisibleForPlayer && (!queued || tr.m.BellyExposed || times!=0))
			throw "spin bypassed windup";
		::Time.scheduleEvent(::TimeUnit.Real, 2300, function( _ )
		{
			try
			{
				law.executeBossMove = resolve;
				if (times!=1 || k.isCasting(b) || !tr.m.BellyExposed || spin.m.Cooldown < 1) throw "missed whirl window";
				local cd = spin.m.Cooldown;
				hit(b, allies[2], false, 18);
				if (d.Lead != allies[2].getID() || tr.m.InternalBreakPts < 1) throw "axe did not open";
				hit(b, allies[0], false, 8);
				if (!d.Won || spin.m.Cooldown != cd + 1 || !tr.m.WX_KeepExposed) throw "belly follow";
				if (!tr.m.InternalBroken) hit(b, allies[2], false, 18);
				if (!tr.m.InternalBroken || !::Wuxia.ShanHaiMultiBody.isSkillLocked(b, "actives.wx_boss_xingtian_navel_roar")) throw "shield not broken";
				tr.onTurnStart();
				if (!tr.m.BellyExposed) throw "extra window lost";
				tr.onTurnStart();
				if (tr.m.BellyExposed) throw "window did not expire";
				::logInfo("[WX-PROBE] PASS boss_xingtian one delayed empty sweep, axe, recovery, locked charge");
			}
			catch(e) { ::logError("[WX-PROBE] FAIL xingtian " + e); }
		}, null);
	};
	local baize = function(b, tr, a)
	{
		local d=b.m.WX_Duel, m=tr.m;
		local hp=hit(b,a[0],false,24);
		if (m.LastEnemySkills.len()!=1 || d.Lead!=a[0].getID()) throw "first page";
		local mem=m.LastEnemySkills[0];
		local old=a[0].getFatigue();
		local again=hit(b,a[0],false,24);
		if (m.LastEnemySkills.len()!=1 || m.LastEnemySkills[0]!=mem || d.Won || hp<=again ||
			!a[0].getSkills().hasSkill("effects.wx_status_opening") || a[0].getFatigue()<old+10) throw "repeat response "+hp+"/"+again;
		hit(b,a[1],true,12);
		if (!d.Won || m.LastEnemySkills.len()!=0 || m.WX_MemoryNames.len()!=0) throw "did not forget";
		hit(b,a[0],false,10);
		hit(b,a[1],true,10);
		hit(b,a[2],false,10);
		if (m.LastEnemySkills.len()!=2 || m.LastEnemySkills.find(mem)!=null || m.WX_MemoryNames.len()!=2) throw "oldest page";
		::logInfo("[WX-PROBE] PASS boss_baize repeat "+hp+"->"+again+", duet, FIFO 2/3");
	};
	local xiangliu = function( b, tr, a, rec )
	{
		local d = b.m.WX_Duel, mb = ::Wuxia.ShanHaiMultiBody, fields = ::Wuxia.TileField;
		local h = rec.Appendages.crusher, lock = h.m.WX_LockedSkillID;
		local old = h.getID();
		if (mb.isFireOrYangAttack(a[0],null) || !mb.isFireOrYangAttack(a[2],null)) throw "element selection";
		hit(h,a[0],false,400);
		if (mb.getAliveAppendageCount(b)!=3 || !("crusher" in rec.SeveredParts) || ("crusher" in rec.CauterizedParts)
			|| !mb.isSkillLocked(b,lock)) throw "cut head";
		local wet = fields.getFieldsByKind("bitter_mire", b.getID()).len();
		if (wet < 1) throw "no mire";
		tr.onTurnStart(); tr.onTurnStart();
		if (tr.m.RegrowTicker!=2 || "crusher" in rec.Appendages || !mb.isSkillLocked(b,lock)) throw "early restore";
		tr.onTurnStart();
		if (mb.getAliveAppendageCount(b)!=4 || rec.Appendages.crusher.getID()==old || mb.isSkillLocked(b,lock)
			|| tr.m.RegrowTicker!=0 || fields.getFieldsByKind("bitter_mire", b.getID()).len()!=wet-1) throw "missing regrowth";
		::Wuxia.BossDuels.onTurnStart(b);
		hit(rec.Appendages.crusher,a[2],false,400);
		if (!("crusher" in rec.CauterizedParts) || d.Lead!=a[2].getID()) throw "cautery";
		hit(b,a[1],true,12);
		if (!d.Won) throw "follow up";
		for(local i=0;i<4;++i) tr.onTurnStart();
		if (mb.getAliveAppendageCount(b)!=3 || !mb.isSkillLocked(b,lock) || tr.m.RegrowTicker!=0) throw "sealed wound";
		hit(rec.Appendages.regen,a[0],false,400);
		local hp=b.getHitpoints();
		for(local i=0;i<4;++i) tr.onTurnStart();
		if (tr.isRegenHeadAlive(b) || b.getHitpoints()!=hp || mb.getAliveAppendageCount(b)!=2) throw "headless regeneration";
		::logInfo("[WX-PROBE] PASS boss_xiangliuwang 4->3->4 new head, consumed 1 mire, cautery, duet, blood head disabled");
	};
	local zhuyin = function( b, tr, a, rec )
	{
		local d=b.m.WX_Duel, mb=::Wuxia.ShanHaiMultiBody;
		tr.wxSetPhase(b, 2);
		if (!tr.m.IsInhalingWind || tr.m.IsDayPhase || ::Wuxia.TileField.getWeather().Kind!="zhuyin_night") throw "night";
		tr.wxSetPhase(b, 3);
		if (!tr.m.WindCharged || !tr.m.IsDayPhase || ::Wuxia.TileField.getWeather().Kind!="zhuyin_day") throw "unanswered wind";
		tr.wxSetPhase(b, 4);
		hit(b,a[0],false,12);
		if (!tr.m.IsInhalingWind || tr.m.WindBreakProgress!=1 || d.Lead!=a[0].getID()) throw "first wind hit";
		local hp=b.getHitpoints();
		hit(b,a[2],false,12);
		if (tr.m.IsInhalingWind || tr.m.WindCharged || hp-b.getHitpoints()<45 || !d.Won ||
			!b.getSkills().hasSkill("effects.wx_status_offbalance")) throw "interruption";
		tr.wxSetPhase(b,5);
		if (tr.m.WindCharged || tr.m.IsInhalingWind) throw "stale wind";
		local seg=rec.Segments[0], tail=rec.Segments[1];
		local before=b.getHitpoints();
		local n=hit(seg,a[2],false,18,600);
		local taken=before-b.getHitpoints();
		if (!tr.m.BodyBroken || !mb.isSkillLocked(b,"actives.wx_boss_zhuyin_coil_crush") ||
			taken!=::Math.floor(n*0.75)) throw "body "+n+"->"+taken;
		hit(tail,a[2],false,8,600);
		if (!tr.m.TailBroken) throw "tail scales";
		::logInfo("[WX-PROBE] PASS boss_zhuyin day/night, wind charged vs interrupted, applied loss "+n+"->"+taken+", two breaks");
	};
	local gonggong = function( b, tr, a, rec )
	{
		local d=b.m.WX_Duel, mb=::Wuxia.ShanHaiMultiBody, fields=::Wuxia.TileField;
		local marks = @() fields.getFieldsByKind("wx_tide_mark", b.getID());
		tr.onTurnStart();
		local first=marks();
		if (first.len()<1 || first.len()>5 || d.Tide.Next!=1) throw "first warning size "+first.len();
		foreach(f in first)
			if (f.TileRef.Level > b.getTile().Level || !("WX_Water" in f)) throw "missing water art or unsafe elevation";
		::Wuxia.BossGuide.update(b);
		::logInfo("[WX-PROBE] tide warning "+first.len());
		::Time.scheduleEvent(::TimeUnit.Real, 2000, function( _ )
		{
			try
			{
				// A replaced warning must not erase another field when water arrives.
				local keep = first[0].TileRef;
				fields.setField(keep, "sword_node", 3, a[0]);
				if (first[0].WX_Water.Alpha!=0) throw "water persisted";
				tr.onTurnStart();
				if (!fields.hasField(keep,"sword_node")) throw "overwrote node";
				for (local i=1;i<first.len();++i)
					if (!fields.hasField(first[i].TileRef, "abyss_frost")) throw "water did not freeze";
				local next = marks();
				if (next.len()<1 || d.Tide.Next!=2) throw "second warning";
				hit(rec.Segments[0],a[2],false,6,600);
				if (d.Tide!=null || marks().len()!=0 || !mb.isSkillLocked(b,"actives.wx_boss_gonggong_tilt_deluge"))
					throw "broken segment did not stop tide, armor=" + rec.Segments[0].getArmor(::Const.BodyPart.Body) + " marks=" + marks().len();
				tr.onTurnStart();
				if (marks().len()!=0) throw "tide restarted";
				hit(b,a[1],true,12);
				if (d.Lead!=-1) throw "low ground counted";
				foreach(j in [2,4])
				{
					local from=a[j].getTile(), dest=null;
					for(local q=0;q<6;++q) if (from.hasNextTile(q))
					{
						local t=from.getNextTile(q);
						if(t.Level > b.getTile().Level && t.IsEmpty && !t.IsOccupiedByActor) {dest=t;break;}
					}
					if (dest==null) throw "missing high tile "+j;
					::Tactical.getNavigator().teleport(a[j],dest,null,null,false);
				}
				::Time.scheduleEvent(::TimeUnit.Real, 1300, function( _ )
				{
					try
					{
						hit(b,a[2],false,12); hit(b,a[4],false,12);
						if (!d.Won) throw "high pair";
						::logInfo("[WX-PROBE] PASS boss_gonggong low bypass, "+(first.len()-1)+" frozen, 1 replaced, "+next.len()+" cancelled, two high attackers");
					}
					catch(e){::logError("[WX-PROBE] FAIL high " + e);}
				},null);
			}
			catch(e){::logError("[WX-PROBE] FAIL tide " + e);}
		},null);
	};
	// Exercise the in-engine serializer, including the pre-face, pre-library and
	// pre-hair schemas. No filesystem access or campaign world is required.
	local roundtrip = function( c )
	{
		local s = {
			buf = [], pos = 0,
			function getMetaData() { return { function getVersion(){return 66;} }; },
			function put(n, v) { this.buf.push([n,v]); },
			function take(n)
			{
				local r=this.buf[this.pos++];
				if (r[0]!=n) throw "archive type at "+(this.pos-1)+" ("+n+"/"+r[0]+")";
				return r[1];
			},
			function writeBool(v) { this.put("u8",v ? 1 : 0); },
			function writeU8(v) { if(v < 0 || v>255) throw "u8"; this.put("u8",v); },
			function writeI8(v) { if(v < -128 || v>127) throw "i8"; this.put("i8",v); },
			function writeU16(v) { this.put("u16",v); },
			function writeI32(v) { this.put("i32",v); },
			function writeString(v) { this.put("str",v); },
			function readBool() { return this.take("u8")==1; },
			function readU8() { return this.take("u8"); },
			function readI8() { return this.take("i8"); },
			function readU16() { return this.take("u16"); },
			function readI32() { return this.take("i32"); },
			function readString() { return this.take("str"); }
		};
		c.onSerialize(s);
		// skill.isNew + schema + slot count + 4 fields per slot + wash + uniques.
		local firstFace = 6+4*c.m.Slots.len()+c.m.UsedUniqueEffects.len();
		local ends=[0,firstFace,firstFace+4,s.buf.len()-2,s.buf.len()];
		for(local v=1;v<=4;++v)
		{
			s.pos=0;
			s.buf[1][1]=v;
			local dst=::new("scripts/skills/special/wx_martial_container");
			dst.onDeserialize(s);
			local m=dst.m;
			if(s.pos!=ends[v] || m.SchemaVersion!=4 || m.Slots.len()!=7) throw "migration v"+v+" position "+s.pos+"/"+ends[v];
			if(m.FaceIdx!=(v>1 ? c.m.FaceIdx : 0) || m.HairIdx!=(v>1 ? c.m.HairIdx : -1) ||
				m.HairToneIdx!=(v>3 ? c.m.HairToneIdx : -1) || m.BackIdx!=(v>3 ? c.m.BackIdx : -1)) throw "portrait migration";
			foreach(i,slot in c.m.Slots)
			{
				local got=m.Slots[i], id=slot.ManualID;
				if(got.ManualID!=id || got.Tier!=slot.Tier || got.Exp!=slot.Exp || got.IsFragment!=slot.IsFragment) throw "slot migration";
				if(id!=null && (!(id in m.LearnedManuals) || m.LearnedManuals[id].Tier!=slot.Tier)) throw "book migration";
			}
		}
	};
	local verify = function( _scenario )
	{
		try
		{
			if (_scenario == null || !::Wuxia.hasMember(_scenario.m, "WX_Fight") || _scenario.m.WX_Fight.ID != wanted)
				throw "wrong scenario";
			local f = _scenario.m.WX_Fight;
			local roster = ::World.getPlayerRoster().getAll();
			if (roster.len() != f.Count) throw "party count " + roster.len();
			local boss = null;
			foreach (side in ::Tactical.Entities.getAllInstances()) foreach (a in side)
				if (a != null && "WX_BossID" in a.m && a.m.WX_BossID == wanted) boss = a;
			if (boss == null || !boss.isAlive() || !::Wuxia.isOnMap(boss)) throw "missing boss";
			local count = 0;
			foreach (a in roster)
			{
				local c = a.getSkills().getSkillByID("special.wx_martial_container");
				if (c == null || c.m.Slots.len() != 7 || c.m.Slots[1].Tier != 2 || c.m.Slots[4].ManualID != null)
					throw "invalid player slots";
				if (!a.isAlive() || !a.isPlacedOnMap() || !a.isPlayerControlled()) throw "player placement";
				roundtrip(c);
				++count;
			}
			::logInfo("[WX-PROBE] schema 1-4 roundtrip x"+count+" ok");
			local mb = ::Wuxia.ShanHaiMultiBody;
			local rec = mb.getRecord(boss);
			local lights = mb.getAliveTotems(boss);
			local heads = mb.getAliveAppendageCount(boss);
			local body = rec == null ? 0 : rec.Segments.len();
			::logInfo("[WX-PROBE] " + wanted + " lights=" + lights.len() + " heads=" + heads + " body=" + body);
			if (wanted == "boss_jiuwei")
			{
				if (lights.len()!=3) throw "missing fox lights";
				foreach (i, key in ["moon", "ridge", "knot"])
				{
					if (lights[i].getHitpoints()!=70 || lights[i].getHitpointsMax()!=70) throw "wrong initial lamp hp "+lights[i].getHitpoints();
					if (lights[i].m.WX_BaseBrush != "wx_fox_" + key || !::Wuxia.Appearance.brushExists("wx_fox_" + key + "_injured")) throw "missing lamp " + key;
					local tip = [];
					::Wuxia.BossDuels.lampTooltip(lights[i], boss, tip);
					if (tip.len()!=1 || tip[0].icon.find("wx_fox_"+key) == null) throw "no lamp hint " + key;
				}
			}
			if (wanted == "boss_xiangliuwang")
			{
				if (heads!=4) throw "missing heads";
				foreach (key, a in rec.Appendages)
					if (a.getHitpoints()!=a.getHitpointsMax()) throw "injured at spawn "+key;
			}
			if (wanted == "boss_zhuyin" && body!=2) throw "missing segments";
			local enemies=0;
			foreach (group in ::Tactical.Entities.getAllInstances()) foreach (a in group)
				if (a!=null && a.isAlive() && ::Wuxia.isOnMap(a) && !roster[0].isAlliedWith(a)) ++enemies;
			if (enemies != 1+lights.len()+heads+body) throw "wrong enemy count "+enemies;
			::logInfo("[WX-PROBE] correct total of "+enemies+" opposing units");
			local tr = ::Wuxia.ShanHai.findBossTrait(boss.getSkills());
			if (tr == null) throw "trait not attached";
			local lines = [];
			::Wuxia.BossDuels.tooltip(boss,tr,lines);
			if (lines.len() < 2) throw "no counterplay hint";
			if (wanted == "boss_jiuwei") return fox(boss,tr,roster,lights);
			if (wanted == "boss_xingtian") return xingtian(boss,tr,roster);
			if (wanted == "boss_baize") return baize(boss,tr,roster);
			if (wanted == "boss_zhuyin") return zhuyin(boss,tr,roster,rec);
			if (wanted == "boss_xiangliuwang") return xiangliu(boss,tr,roster,rec);
			if (wanted == "boss_gonggong" && body != 1) throw "missing river body";
			if (wanted == "boss_gonggong") return gonggong(boss,tr,roster,rec);
			::logInfo("[WX-PROBE] PASS " + wanted + " party=" + count + " tips=" + lines.len());
		}
		catch (e) { ::logError("[WX-PROBE] FAIL " + wanted + " " + e); }
	};
	probe.hook("scripts/states/main_menu_state", function( q )
	{
		q.onShow = @(__original) function()
		{
			local ret = __original();
			if ("WX_ProbeRan" in this.m) return ret;
			this.m.WX_ProbeRan <- true;
			::logInfo("[WX-PROBE] waiting for menu");
			local ready=null, tries=0;
			ready=function( _menu )
			{
				try
				{
					if (!_menu.isKeyInputPermitted())
					{
						if (++tries > 120) throw "scenario menu did not finish opening";
						::Time.scheduleEvent(::TimeUnit.Real,250,ready,_menu);
						return;
					}
					local rows = _menu.scenario_menu_module_onQueryData();
					if (!("WX_TrialIds" in _menu.m)) throw "scenario registration";
					foreach (row in rows)
					{
						if (!(row.id in _menu.m.WX_TrialIds) || _menu.m.WX_TrialIds[row.id] != wanted) continue;
						::logInfo("[WX-PROBE] selected " + wanted + " / " + row.id);
						_menu.scenario_menu_module_onPlayPressed(row.id);
						return;
					}
					throw "missing entry";
				}
				catch (e) { ::logError("[WX-PROBE] FAIL menu " + e); }
			};
			::Time.scheduleEvent(::TimeUnit.Real,1800,ready,this);
			return ret;
		};
	});
	probe.hook("scripts/states/tactical_state", function( q )
	{
		q.turnsequencebar_onEntityEnteredFirstSlot = @(__original) function( _entity )
		{
			local ret = __original(_entity);
			if (this.isScenarioMode() && _entity.isPlayerControlled() && !("WX_Verified" in this.m))
			{
				this.m.WX_Verified <- true;
				::logInfo("[WX-PROBE] player has initiative");
				::Time.scheduleEvent(::TimeUnit.Real, 3800, verify, this.m.Scenario);
			}
			return ret;
		};
	});
});
