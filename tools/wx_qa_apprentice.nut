// Isolated tactical test. Real starter creation, no world, no autosave, no campaign.
local run=::WX_Foundation, C=::Wuxia.CombatRules, S=::Wuxia.Slots;
local require=function(ok,why){if(!ok) throw why;};
local sword="actives.wx_sword_combo", stab="actives.wx_sword_qinggang", lance="actives.wx_spear_liuhua";
local mark="effects.wx_status_opening";
// Observe the one transaction. A separate on-hit skill can also restore Qi.
local redeem=C.redeemOpening, audit=null;
C.redeemOpening=function(receipt,actor,target,skill,chase)
{
	local watch=audit!=null;
	if(watch && (actor.getID()!=audit.source || skill.getID()!=stab || target.getID()!=audit.target))
		throw "unexpected beneficiary";
	local before=watch ? actor.getFatigue() : 0;
	local ok=redeem.call(this,receipt,actor,target,skill,chase);
	if(watch && ok)
	{
		++audit.claims;
		audit.delta+=before-actor.getFatigue();
	}
	return ok;
};
// Observe elemental effects independently of the opening payment. In
// particular, bleeding can be present at impact even after a clean preview.
local streams=::Wuxia.Streams, reaction=streams.triggerFourMeridianReaction;
streams.triggerFourMeridianReaction=function(actor,target,tile,hit)
{
	if(audit==null || actor==null || actor.getID()!=audit.source) return reaction.call(this,actor,target,tile,hit);
	local before=actor.getFatigue(), state=S.getContainer(actor);
	local ready=state.m.WX_MeridianUses<2;
	local element=::Wuxia.TileField.getPrimaryNeigongElement(actor);
	local siphon=element=="evil" && hit && target!=null && target.isAlive() &&
		(target.getSkills().hasSkill("effects.bleeding") || target.getSkills().hasSkill("effects.wx_status_poison_dart"));
	local bonus=ready && hit ? (siphon ? 5 : (element=="harmony" ? 3 : 0)) : 0;
	local result=reaction.call(this,actor,target,tile,hit);
	local delta=before-actor.getFatigue();
	require(delta==bonus && (result=="evil_siphon_qi")== (ready && siphon),"unexpected reaction "+result+" delta="+delta);
	if(delta>0)
	{
		require(audit.extra==0,"multiple elemental refunds");
		audit.extra=delta;
		audit.cause=result;
	}
	return result;
};
local tip=function(t,withSkill=null)
{
	local texts="";
	foreach(row in t.getTooltip(withSkill))
		if("id" in row && (row.id==336 || row.id==337) && "text" in row) texts+=row.text;
	return texts;
};
// Count calls before the mixer and the actual admissions separately.
// This process runs with -nosound; never claim that audio was heard here.
local sound=::Wuxia.BattleSound, actorCue=sound.actor, allow=sound.admit;
local opens=0, follows=0, admittedOpen=0, admittedFollow=0;
sound.actor=function(a,key,vol=0.53)
{
	if(key=="wx_open") ++opens;
	if(key=="wx_follow") ++follows;
	return actorCue.call(this,a,key,vol);
};
sound.admit=function(key,when,priority=false)
{
	local ok=allow.call(this,key,when,priority);
	if(ok && key=="wx_open") ++admittedOpen;
	if(ok && key=="wx_follow") ++admittedFollow;
	return ok;
};
// Read the same actor and target through the live skill, UI and AI APIs.
// Re-seeding is confined to this optional scenario; never used on a campaign.
local hover=function(a,t,sk,key,bag=null)
{
	local raw=S.getContainer(a);
	local capture=C.captureOpening(t);
	local q=a.getFatigue(), ap=a.getActionPoints(), hp=t.getHitpoints();
	local uses=raw.m.WX_MeridianUses, hits=raw.m.HitsRegenThisTurn;
	local n=bag!=null ? bag.getCharges() : 0;
	local made=opens, spent=follows;
	local id=run.Seed+7919*run.Battles+run.Step;
	local draw=@() ::Math.rand(1,1000000);
	::Math.seedRandom(id);
	local first=draw(), second=draw();
	::Math.seedRandom(id);
	local name=null, chance=null, ai=null, cost=null, use=null;
	for (local i=0; i<30; ++i)
	{
		local rows=sk.getTooltip();
		require(rows!=null && rows.len()>0,"empty tooltip "+key);
		local charge=sk.getFatigueCost();
		local can=sk.isAffordable() && sk.isUsable();
		if (i==0) { cost=charge; use=can; }
		require(cost==charge && use==can,"changed quote "+key);
		if (bag!=null)
		{
			require(bag.getCharges()==n,"preview consumed a charge");
			continue;
		}
		local text=tip(t,sk);
		local p=sk.getHitchance(t), mult=C.evaluateAISkillTargetMult(a,t,sk);
		if (i==0) { name=text; chance=p; ai=mult; }
		require(text!="" && name==text && chance==p && mult==ai,"preview drift "+key);
		local again=C.captureOpening(t);
		require(capture!=null && again!=null && capture.Window==again.Window && !capture.Window.Spent,
			"preview claimed an opening "+key);
	}
	local r=draw(), r2=draw();
	require(first==r && second==r2,"preview consumed random numbers "+key);
	require(q==a.getFatigue() && ap==a.getActionPoints() && hp==t.getHitpoints() &&
		uses==raw.m.WX_MeridianUses && hits==raw.m.HitsRegenThisTurn &&
		made==opens && spent==follows && !::Wuxia.KineticVFX.PendingCasts.len(),"preview side effect "+key);
	run.note("preview="+key+" repeats=30 rng=stable cost=stable charges=stable mark=stable");
};
local book=function(a,i,id,t)
{
	local c=S.getContainer(a);
	local r=S.equipManual(a,i,"wx_manual_"+id);
	if(!r.Ok) throw id+" "+r.Reason;
	c.m.Slots[i].Tier=t;
	c.syncSlotToLearned(i);
	c.syncGrantedSkills();
	a.getSkills().update();
};
run.populate <- function(x,y)
{
	opens=0; follows=0; admittedOpen=0; admittedFollow=0;
	this.Exercised <- false;
	this.Step <- 0;
	this.Tries <- 0;
	this.Team <- [];
	local mid=::Tactical.getTileSquare(x,y);
	local origin=::new("scripts/scenarios/world/wx_jianghu_start");
	local roster=::World.getPlayerRoster();
	local dirs=[0,1,2,3,4];
	origin.WX_gatherCompanions(function(i){
		local t=mid.getNextTile(dirs[i]);
		if(i==4) t=t.getNextTile(dirs[i]);
		local a=::Tactical.spawnEntity("scripts/entity/tactical/player",t.Coords);
		roster.add(a);
		a.m.WX_Trial <- true;
		a.setFaction(::Const.Faction.Player);
		run.Team.push(a);
		return a;
	});
	require(this.Team.len()==5 && roster.getSize()==5,"starting roster");
	foreach(i,a in this.Team)
	{
		local c=S.getContainer(a), it=a.getItems().getItemAtSlot(::Const.ItemSlot.Mainhand);
		require(it!=null && c!=null && c.m.Slots.len()==7,"kit "+i);
		local out=c.m.Slots[1];
		this.note("starter="+i+" lv="+a.getLevel()+" weapon="+it.getID()+" inner="+c.m.Slots[0].ManualID+" outer="+out.ManualID);
		require(c.m.Slots[0].Tier==1 && out.Tier==1 && out.ManualID!=null,"starter level "+i);
		local def=S.getManualDef(out.ManualID);
		require(C.matchesWeapon(it,def.WeaponTypes),"outer weapon mismatch "+i);
		if(i==1) require(out.ManualID=="wx_manual_jichujian" && a.getSkills().hasSkill(sword),"no opening");
		a.getBaseProperties().Initiative=i==1 ? 550 : (i==0 ? 410 : 250-i*20);
		a.getSkills().update();
	}
	local enemy=::Tactical.spawnEntity("scripts/entity/tactical/humans/noble_footman",mid.Coords);
	enemy.setFaction(::Const.Faction.Bandits);
	enemy.getBaseProperties().Hitpoints=3200;
	enemy.getBaseProperties().MeleeDefense=-25;
	enemy.getBaseProperties().Bravery=450;
	enemy.getBaseProperties().Initiative=5;
	enemy.getSkills().removeByID("perk.nine_lives");
	enemy.getSkills().update();
	enemy.setHitpoints(enemy.getHitpointsMax());
	this.Dummy <- enemy;
	this.note("spawn size=5x1 origin="+origin.getID()+" seed="+(this.Seed+this.Battles-1)+" effects="+this.Effects);
	::Tactical.CameraDirector.addJumpToTileEvent(0,mid,1,null,null,0,100);
};
local ready=function(a){
	a.setActionPoints(a.getActionPointsMax());
	a.setFatigue(0);
};
local fire=function(a,s,t){
	local sk=a.getSkills().getSkillByID(s);
	require(sk!=null && sk.isUsable() && sk.isAffordable(),"cannot use "+s);
	local ap=a.getActionPoints(), qi=a.getFatigue(), cost=sk.getActionPointCost();
	local chance=sk.getHitchance(t);
	local success=sk.use(t.getTile());
	local pending=::Wuxia.KineticVFX.PendingCasts.len();
	run.note("skill="+s+" chance="+chance+" result="+success+" ap="+ap+"->"+a.getActionPoints()+" qi="+qi+"->"+a.getFatigue()+" pending="+pending);
	require(a.getActionPoints()==ap-cost,"action cost "+s);
	if(pending) require(a.getSkills().isBusy(),"input while striking");
};
// Controlled native damage, separate from the real, rolled attacks above.
// Exercise the same receiver, item and skill-container dispatch for each case.
local damage=function(a,t,q,hp,armor)
{
	local info=clone ::Const.Tactical.HitInfo;
	info.DamageRegular=hp; info.DamageArmor=armor; info.DamageDirect=armor>0?0.0:1.0;
	info.DamageFatigue=0; info.DamageMinimum=0; info.BodyPart=::Const.BodyPart.Body;
	info.BodyDamageMult=1.0; info.FatalityChanceMult=0.0; info.Injuries=[];
	info.InjuryThresholdMult=0.0; info.Tile=t.getTile();
	t.onDamageReceived(a,q,info);
	return info;
};
local boundaries=function(a,t)
{
	local c=S.getContainer(a), sk=t.getSkills(), q=a.getSkills().getSkillByID(stab);
	sk.removeByID(mark);
	sk.add(::new("scripts/skills/effects/wx_status_opening"));
	local receipt=C.captureOpening(t);
	require(receipt!=null,"probe mark");
	damage(a,t,q,0,0);
	damage(a,t,null,1,0);
	require(C.captureOpening(t)!=null && !receipt.Window.Spent,"zero or passive spent");
	local body=::Const.BodyPart.Body, armor=t.getBaseProperties().Armor[body];
	t.getBaseProperties().Armor[body]=80; sk.update();
	local before=t.getHitpoints();
	local arm=damage(a,t,q,0,10);
	require(arm.DamageInflictedArmor>=11 && t.getHitpoints()==before && receipt.Window.Spent &&
		sk.getSkillByID(mark)==null && !sk.hasSkill(mark),"armor-only or late removal");
	t.getBaseProperties().Armor[body]=armor; sk.update();
	local flags=c.m.CachedAggFlags, percent=flags.ExposeOnHitPct;
	flags.ExposeOnHitPct=100;
	c.onTargetHit(q,t,body,0,arm.DamageInflictedArmor);
	flags.ExposeOnHitPct=percent;
	local newer=C.captureOpening(t);
	require(newer!=null && newer.Window!=receipt.Window,"onTargetHit reapplication");
	require(C.redeemOpening(receipt,a,t,q,true) && !newer.Window.Spent && t.getHitpoints()==before-10,"old and new mixed");
	local count=0;
	foreach (hp in [1,11,12,40])
	{
		t.setHitpoints(hp+1);
		if (!sk.hasSkill(mark)) sk.add(::new("scripts/skills/effects/wx_status_opening"));
		local prev=C.captureOpening(t);
		a.setFatigue(18);
		damage(a,t,q,1,0);
		require(t.getHitpoints()==hp && prev.Window.Spent && C.captureOpening(t)==null,"posthit "+hp+" got "+t.getHitpoints());
		require(C.redeemOpening(prev,a,t,q,true) && t.getHitpoints()==(hp>11?hp-10:hp) && a.getFatigue()==10,"boundary "+hp);
		++count;
	}
	t.setHitpoints(t.getHitpointsMax());
	sk.add(::new("scripts/skills/effects/wx_status_opening"));
	sk.getSkillByID(mark).onTurnEnd();
	require(C.captureOpening(t)==null,"mark expired");
	ready(a);
	run.note("native mark: zero/tick protected, armor="+arm.DamageInflictedArmor+" HP=0, new mark preserved; boundaries="+count+" expiry=1");
};
local lethal=function(a,t,q)
{
	t.getSkills().add(::new("scripts/skills/effects/wx_status_opening"));
	t.setHitpoints(1);
	local before=C.captureOpening(t);
	damage(a,t,q,12,0);
	require(before!=null && before.Window.Spent && !t.isAlive() && !C.redeemOpening(before,a,t,q,true) &&
		!before.Window.Redeemed,"dead target refunded");
	run.note("native lethal mark consumed, refund=0");
};
local full=function(a,t)
{
	local c=S.getContainer(a);
	// Set up a separate lvl 11 sample on the same actor without a scatter penalty.
	c.initEmptySlots(); c.syncGrantedSkills(); a.m.Level=11;
	foreach(i,id in ["taixu","tianwai","lingbo","juyiling","taiji_zhenjian","wanjian_guizong","gufeng"]) book(a,i,id,3);
	local f=C.getAggregateFlags(c), skills=a.getSkills();
	local q=skills.getSkillByID(stab);
	local p=skills.buildPropertiesForUse(q,t);
	local ap=a.getActionPointsMax();
	run.note("max AP="+ap+" attack="+f.Stats.MeleeSkill+" defense="+f.Stats.MeleeDefense+" direct="+p.DamageDirectAdd+" raw="+skills.queryActives().len());
	require(p.DamageDirectAdd<=0.25001 && p.DamageDirectAdd>=0.24999 && ap==11 && f.Stats.MeleeSkill==10,"end build");
	a.setActionPoints(ap);
	c.grantTemporaryAP(5);
	require(a.getActionPoints()==13 && a.getActionPointsMax()==13,"burst cap");
	c.onTurnEnd();
	require(a.getActionPointsMax()==11,"AP reset");
	ready(a);
	// A counter before the initiative slot and a subsequent kill are still one round.
	a.setActionPoints(4);
	c.onNewRound();
	c.onTargetKilled(t,q);
	local refund=a.getActionPoints();
	c.onTurnStart();
	c.onTargetKilled(t,q);
	c.onTargetKilled(t,q);
	require(refund==6 && a.getActionPoints()==6,"second kill refund before/after turn start "+refund+"/"+a.getActionPoints());
	c.onNewRound(); c.onTargetKilled(t,q);
	require(a.getActionPoints()==8,"missing fresh round refund");
	ready(a);
	local bag=a.getItems(), bagTest=[];
	foreach(id in ["wx_gadget_duanlong","wx_tact_xuanshuang"])
	{
		local it=::new("scripts/items/misc/"+id);
		bag.addToBag(it); bagTest.push(it);
	}
	::Wuxia.CraftBridge.syncBagTacticalSkills(a);
	skills.update();
	local hud=::Tactical.TurnSequenceBar.convertEntitySkillsToUIData(a);
	local ids=[], line="";
	foreach(row in hud) { ids.push(row.id); line+=" "+row.id; }
	run.note("HUD shown="+ids.len()+" pool="+skills.getAllSkillsOfType(::Const.SkillType.Active).len()+" list"+line);
	require(ids.len()<=9 && ids.len()>=6 && ids.find("actives.wx_item_bag_gadget")!=null && ids.find("actives.wx_item_tactical_powder")!=null,"bag or HUD slots");
	require(ids.find("actives.wx_rally_command")!=null,"tactics entirely crowded out");
	local beforePlan=::Wuxia.ReadyMoves.forActor(a);
	local chosen=["actives.wx_sword_wanjian","actives.wx_sword_tianwai",stab,"actives.wx_rally_command"];
	require(!::Wuxia.ReadyMoves.set(a,beforePlan.Token,chosen).Ok,"client battle lock");
	a.getFlags().set(::Wuxia.ReadyMoves.Flag,"actives.wx_sword_wanjian|actives.wx_sword_tianwai|"+stab+"|actives.wx_rally_command");
	local again=::Tactical.TurnSequenceBar.convertEntitySkillsToUIData(a);
	local raw=skills.queryActives();
	foreach(i,id in chosen) require(again[i+5].id==id && raw[i+5].getID()==id,"key ordering "+i);
	run.Bag <- bagTest;
	run.Step=7;
};
local useTool=function(a,t,i)
{
	local id=i==0 ? "actives.wx_item_bag_gadget" : "actives.wx_item_tactical_powder";
	local tool=a.getSkills().getSkillByID(id);
	run.Charges <- run.Bag[i].getCharges();
	if ("Hover" in run) hover(a,t,tool,"tool"+i,run.Bag[i]);
	local paid=tool.use(i==0 ? t.getTile() : a.getTile());
	run.note("tool="+id+" used="+paid+" old="+run.Charges+" AP="+a.getActionPoints()+" pending="+::Wuxia.KineticVFX.PendingCasts.len());
	require(paid,"tool blocked "+i);
};
local checkTool=function(i)
{
	local now=run.Bag[i].getCharges();
	run.note("after impact tool="+i+" charges="+run.Charges+"->"+now);
	require(now==run.Charges-1,"charge mismatch "+i);
};
local styles=function(a,t)
{
	local c=S.getContainer(a), skills=a.getSkills(), bag=a.getItems();
	local q=skills.getSkillByID(stab), f=null;
	local slots=::Const.ItemSlot;
	run.note("hands: shield");
	local extra=::new("scripts/items/shields/wooden_shield");
	bag.equip(extra);
	skills.update();
	require(!C.hasSingleHandEmptyOffhand(a) && skills.buildPropertiesForUse(q,t).DamageDirectAdd<0.25001,"shield");
	local main=bag.getItemAtSlot(slots.Mainhand);
	bag.unequip(extra); bag.unequip(main);
	run.note("hands: paired");
	local wraps=::new("scripts/items/weapons/wx_fist_wraps");
	bag.equip(wraps); skills.update();
	require(!C.hasSingleHandEmptyOffhand(a) && wraps.m.BlockedSlotType==slots.Offhand && !q.isUsable(),"paired fists");
	bag.unequip(wraps);
	run.note("hands: two");
	local large=::new("scripts/items/weapons/greatsword");
	bag.equip(large); skills.update();
	require(!C.hasSingleHandEmptyOffhand(a) && skills.buildPropertiesForUse(q,t).DamageDirectAdd<0.25001,"two hands");
	bag.unequip(large);bag.equip(main);skills.update();
	require(C.hasSingleHandEmptyOffhand(a) && skills.buildPropertiesForUse(q,t).DamageDirectAdd<0.25001,"restore empty hand");
	c.initEmptySlots(); c.syncGrantedSkills();
	foreach(i,id in ["taixu","tianwai","lingbo","jinchan","taiji_zhenjian","tuna","shenxing_baibian"]) book(a,i,id,3);
	local sub=S.getManualDef("wx_manual_tuna").Levels[2].Stats;
	f=C.getAggregateFlags(c);
	require(f.Stats.Stamina==40+::Math.floor(sub.Stamina*0.5) && f.Stats.FatigueRecoveryRate==6+::Math.floor(sub.FatigueRecoveryRate*0.5),"secondary inner bonus");
	require(f.Stats.Initiative==30 && f.InitToDefRatio<=0.20001 && a.getActionPointsMax()==11,"stacked dodge "+f.Stats.Initiative);
	require(!S.canEquipManual(a,6,"wx_manual_guiyuan").Ok && !S.canEquipManual(a,5,"wx_manual_jianbu").Ok,"third inner/step");
	local helm=bag.getItemAtSlot(slots.Head), gear=bag.getItemAtSlot(slots.Body);
	if(helm!=null) bag.unequip(helm);
	if(gear!=null) bag.unequip(gear);
	run.note("light build");
	local shirt=::new("scripts/items/armor/basic_mail_shirt");bag.equip(shirt);
	local cost=0;
	foreach(weight in [14,15,16,25]) foreach(avail in [0,1,100])
	{
		shirt.m.StaminaModifier=-weight;
		skills.update();
		local diag=::Wuxia.UI.buildBuildDiagnostics(a,c,f,[],5);
		local capWarning=false;
		foreach(line in diag) if(line.short=="卸力护体60%封顶") capWarning=true;
		require(capWarning==(weight<=16),"armor cap hint "+weight);
		local before=a.getCurrentProperties().DamageReceivedRegularMult;
		a.setFatigue(::Math.max(0,a.getFatigueMax()-avail));
		local initial=a.getFatigue(), p2=a.getCurrentProperties().getClone();
		c.onBeforeDamageReceived(null,null,{DamageRegular=100},p2);
		local after=p2.DamageReceivedRegularMult, used=a.getFatigue()-initial;
		local expected=weight<=15 ? 0.45 : 0.45+0.025*(weight-15);
		require(::Math.absf(before-expected)<0.0001 && after>=0.39999 && used==::Math.ceil((before-after)*50-0.0001) && used<=avail,
			"ward case "+weight+" "+avail+" "+before+"->"+after+" charged="+used);
		cost+=used;
	}
	c.m.Slots[3].ManualID=null;
	book(a,3,"tiebushan",3);
	ready(a);
	require(skills.hasSkill("perk.brawny") && skills.hasSkill("perk.steel_brow") && skills.getSkillByID(stab).isAffordable(),"heavy guard loadout");
	run.note("cap checks hand=4 tool=2 ap=11/13 reaction=1 ward=12 cost="+cost+" third=blocked secondary="+f.Stats.Stamina+"/"+f.Stats.FatigueRecoveryRate+" initiative="+f.Stats.Initiative);
};
// A hit in each direction. Check the result data and independent per-player
// text only after the game has assembled its own statistics roster.
run.reviewHandoff <- function(s)
{
	local state=s.m.TacticalCombatResultScreen;
	local receipt=::Wuxia.Mastery.openingReport();
	// Check a mixed deployment through the real weak reference. Restore the scenario.
	local original=s.getStrategicProperties(), xp=null, strength=70.0;
	try
	{
		local team={getID=@()7, getStrength=@()strength, isAlliedWithPlayer=@()false};
		s.setStrategicProperties({Parties=[team,team,
			{getID=@()8,getStrength=@()400,isAlliedWithPlayer=@()true},
			{getID=@()9,getStrength=@()50,isAlliedWithPlayer=@()false}]});
		strength=0;
		xp=::Wuxia.Mastery.computeBaseBattleExp({m={}});
	}
	catch(e) { s.setStrategicProperties(original); throw e; }
	s.setStrategicProperties(original);
	require(xp==32,"live strategic hook "+xp);
	require(receipt!=null && receipt.Total==2,"missing team result");
	for(local i=0;i<2;++i)
	{
		local data=state.onQueryCombatInformation();
		require("wxHandoff" in data && data.wxHandoff.total==2 && data.wxHandoff.first==
			this.Team[1].getName()+"留破绽，"+this.Team[0].getName()+"接招","result subtitle");
	}
	foreach(idx,bro in this.Team)
	{
		local u=::Wuxia.UI.buildBrotherMartialData(bro), notes=u.lastHandoffs;
		require(u.lastPracticeBase>=20 && u.lastPracticeBase<=95,"missing battle basis");
		if(idx>1) { require(notes.len()==0,"credit to bystander"); continue; }
		local peer=this.Team[1-idx].getName();
		require(notes.len()==2 && notes[0].find("同伴接招 1 次")!=null && notes[1].find("接应同伴 1 次")!=null &&
			notes[0].find(peer)!=null && notes[1].find(peer)!=null,"handoff detail "+idx+" lines="+notes.len());
	}
	this.note("team=2 roles=2 witnesses=3 repeated=ok");
};

local checkStreamLimit=function(a,t)
{
	// A stationary fighter can gain a first reaction before any combo or move.
	if(S.getContainer(a).m.Slots[0].ManualID!="wx_manual_duzhang_bi") book(a,0,"duzhang_bi",1);
	local poison="effects.wx_status_poison_dart", ts=t.getSkills();
	local missing=!ts.hasSkill(poison);
	if(missing) ts.add(::new("scripts/skills/effects/wx_status_poison_dart"));
	local before=a.getFatigue(), state=streams.getState(a);
	a.setFatigue(30);
	local start=a.getFatigue(), tag="evil_siphon_qi", count=0;
	for(local i=0;i<3;++i)
		if(streams.triggerFourMeridianReaction(a,t,t.getTile(),true)==tag) ++count;
	run.note("stream fresh="+(state==null)+" reactions="+count+" restored="+(start-a.getFatigue()));
	require(count==2 && start-a.getFatigue()==10 && S.getContainer(a).m.WX_MeridianUses==2 &&
		streams.meridianHint(a).find("已用尽")!=null,"two-reaction limit");
	a.setFatigue(before);
	if(missing) ts.removeByID(poison);
};
run.exercise <- function(active)
{
	if (this.Exercised || ::Time.hasEventScheduled(::TimeUnit.Virtual)) return;
	local starter=this.Team[1], ally=this.Team[0], t=this.Dummy;
	local first=starter.getSkills().getSkillByID(sword);
	if(this.Step==0 || this.Step==1) require(active==starter,"first turn order "+active.getID());
	if(this.Step==0)
	{
		require(first.m.WX_FormLimit==1 && first.getActionPointCost()==3,"starter form");
		this.Before <- t.getHitpoints();
		fire(starter,sword,t);
		this.Step=1;
		return;
	}
	if(this.Step==1)
	{
		require(!first.isUsable() && first.wxGetActiveComboForm().Stage==0,"unearned second form");
		this.Window <- C.captureOpening(t);
		if(this.Window==null)
		{
			require(t.getHitpoints()==this.Before && ++this.Tries<=3,"starter left no opening");
			this.note("opening missed, retry next start");
			first.onTurnStart(); ready(starter); this.Step=0; return;
		}
		require("SourceID" in this.Window.Window && this.Window.Window.SourceID==starter.getID(),"wrong source credit");
		local notes=starter.m.WX_BattlePractice;
		local uses=notes.wx_manual_jichujian.Uses[sword];
		require(uses==this.Tries+1 && notes.wx_manual_jichujian.Bonus==::Math.min(18,8+uses*4),"real exercise credit");
		this.note("first form attempts="+(this.Tries+1)+" practice="+uses+" bonus="+notes.wx_manual_jichujian.Bonus);
		local text=tip(t);
		require(text.find(starter.getName())!=null && text.find("+15%")!=null && text.find("回合结束前")!=null && text.find("可引爆")==null,"starter preview: "+text);
		require(opens==1 && follows==0 && ::Wuxia.Mastery.openingReport()==null,"duplicate cue or stale handoff");
		this.Step=11;
		::Tactical.TurnSequenceBar.initNextTurn();
		return;
	}
	if(this.Step==11)
	{
		require(active==ally,"second turn order "+active.getID());
		require(C.captureOpening(t)!=null,"opening expired between allies");
		local basic=null;
		foreach(sk in ally.getSkills().queryActives())
			if(sk.isAttack() && !sk.isRanged() && sk.isUsable() && sk.isAffordable() && sk.getMinRange()<=1)
			{ basic=sk;break; }
		require(basic!=null,"no followup");
		this.Ally <- ally;
		this.Basic <- basic.getID();
		if ("Hover" in run) hover(ally,t,basic,"ordinary");
		this.Before=t.getHitpoints();
		this.Tries=0;
		fire(ally,this.Basic,t);
		this.Step=2;
		return;
	}
	if(this.Step==2)
	{
		if(!this.Window.Window.Spent && t.getHitpoints()==this.Before && ++this.Tries<=3)
		{
			ready(this.Ally);
			fire(this.Ally,this.Basic,t);
			return;
		}
		require(this.Window.Window.Spent && !this.Window.Window.Redeemed && C.captureOpening(t)==null,"ordinary followup");
		local pair=::Wuxia.Mastery.openingReport();
		require(tip(t)=="" && follows==1 && pair!=null && pair.Total==1,"stale handoff or duplicate response");
		this.note("early handoff use="+this.Basic+" spent=1 remaining=0 cues="+opens+"/"+follows+" admitted="+admittedOpen+"/"+admittedFollow);
		if(::Wuxia.VFX.isSfxEnabled() && ("Sound" in getroottable()))
			require(admittedOpen==1 && admittedFollow==1,"dropped opening/response");
		this.Step=3;
	}
	if(this.Step==3)
	{
		// The second check advances these same people to level 7, without
		// injecting skills that the supplied manuals do not actually grant.
		ally.m.Level=7; starter.m.Level=7;
		book(ally,4,"cuijia_liuhua",3);
		book(starter,4,"songyang_tiejian_ru",3);
		// All three first handoffs use actual starting equipment. Check a
		// known siphon in trial two and on-hit passive in trial three.
		if(this.Battles==2)
		{
			if(S.getContainer(starter).m.Slots[0].ManualID!="wx_manual_duzhang_bi") book(starter,0,"duzhang_bi",1);
			if(!t.getSkills().hasSkill("effects.wx_status_poison_dart"))
				t.getSkills().add(::new("scripts/skills/effects/wx_status_poison_dart"));
		}
		if(this.Battles==3 && S.getContainer(starter).m.Slots[0].ManualID!="wx_manual_xingqi")
			book(starter,0,"xingqi",1);
		ready(ally); ready(starter);
		local fin=starter.getSkills().getSkillByID(stab);
		require(fin!=null && fin.isUsable(),"learned piercing");
		this.Cold <- starter.getSkills().buildPropertiesForUse(fin,t);
		this.ColdAI <- C.evaluateAISkillTargetMult(starter,t,fin);
		this.Tries=0;
		fire(ally,lance,t);
		this.Step=4;
		return;
	}
	if(this.Step==4)
	{
		local w=C.captureOpening(t);
		if(w==null && ++this.Tries<=3)
		{
			ready(ally);
			fire(ally,lance,t);
			return;
		}
		require(w!=null,"lance failed to mark");
		local fin=starter.getSkills().getSkillByID(stab);
		local text=tip(t,fin);
		if(this.Battles==2)
		{
			local left=2-S.getContainer(starter).m.WX_MeridianUses;
			local help="";
			foreach(row in fin.getTooltip()) if("id" in row && row.id==20 && "text" in row) help+=row.text;
			require(help.find("邪脉")!=null && help.find("5 点")!=null && help.find(left+" 次")!=null &&
				left==2-S.getContainer(starter).m.WX_MeridianUses,"missing live meridian preview");
		}
		require(text.find(ally.getName())!=null && text.find("+15%")!=null && text.find("武艺 +12")!=null && text.find("8 点")!=null,"detonate preview: "+text);
		local hot=starter.getSkills().buildPropertiesForUse(fin,t);
		local ai=C.evaluateAISkillTargetMult(starter,t,fin);
		this.note("setup skill "+this.Cold.MeleeSkill+"->"+hot.MeleeSkill+" direct "+this.Cold.DamageDirectAdd+"->"+hot.DamageDirectAdd+" ai "+this.ColdAI+"->"+ai);
		require(hot.MeleeSkill==this.Cold.MeleeSkill+12 && hot.DamageDirectAdd<0.25001 && ai>this.ColdAI && !w.Window.Spent,"preview or AI disagrees");
		this.Window=w;
		if ("Hover" in run) hover(starter,t,fin,"piercing");
		local c=S.getContainer(starter), flags=c.m.CachedAggFlags;
		local trait=starter.getSkills().getSkillByID("trait.wx_zaolie");
		local hit=c.m.HitsRegenThisTurn<flags.OnHitQiCap ? flags.OnHitQiRegen : 0;
		local bonus=trait!=null && trait.m.WX_HitQiCount<2 ? 1 : 0;
		audit={source=starter.getID(), target=t.getID(), cost=fin.getFatigueCost(), hit=hit, trait=bonus, claims=0, delta=0, extra=0, cause="none"};
		this.ExpectedQi <- audit.cost-8-hit-bonus;
		this.Tries=0;
		fire(starter,stab,t);
		this.Step=5;
		return;
	}
	if(this.Step==5)
	{
		local w=this.Window.Window;
		this.note("resolution spent="+w.Spent+" redeemed="+w.Redeemed+" new="+(C.captureOpening(t)!=null)+" fatigue="+starter.getFatigue()+" predicted="+(this.ExpectedQi-audit.extra));
		if(!w.Spent && C.captureOpening(t)!=null && ++this.Tries<=3)
		{
			ready(starter);
			fire(starter,stab,t);
			return;
		}
		require(w.Spent && w.Redeemed,"pierce failed to redeem");
		require(!C.redeemOpening(this.Window,starter,t,starter.getSkills().getSkillByID(stab),true),"double dip");
		this.note("qi cost="+audit.cost+" opening="+audit.delta+" claims="+audit.claims+" passive="+audit.hit+
			" trait="+audit.trait+" reaction="+audit.extra+" cause="+audit.cause+" fatigue="+starter.getFatigue());
		require(audit.delta==8 && audit.claims==1 && starter.getFatigue()==this.ExpectedQi-audit.extra,"unexpected qi source or total");
		if(this.Battles==2) require(audit.extra==5 && audit.cause=="evil_siphon_qi","missing poison interaction");
		audit=null;
		require(opens==2 && follows==2 && tip(t)=="","late handoff cue or stale tooltip");
		this.note("handoff tooltip=ordinary+detonate cleared twice, cues="+opens+"/"+follows+" admitted="+admittedOpen+"/"+admittedFollow);
		this.Step=6;
	}
	if(this.Step==6)
	{
		if(this.Battles==2) checkStreamLimit(this.Team[4],t);
		boundaries(starter,t);
		full(starter,t);
		useTool(starter,t,0);
		return;
	}
	if(this.Step==7)
	{
		checkTool(0);
		useTool(starter,t,1);
		this.Step=8;
		return;
	}
	if(this.Step==8)
	{
		checkTool(1);
		styles(starter,t);
		this.Exercised=true;
		lethal(starter,t,starter.getSkills().getSkillByID(stab));
	}
};
