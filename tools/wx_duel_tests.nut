// Run from repo root using Squirrel 3.0.x. No BB install, real saves or archives required.
// Load production catalogs and handlers. Only the BB engine boundary is simulated.
if (vargv.len() && vargv[0]=="--compile")
{
	for (local i=1; i<vargv.len(); ++i) loadfile(vargv[i]);
	print("Compiled " + (vargv.len()-1) + "\n");
	return;
}
::Math <- { min = @(a,b) a < b ? a : b, max = @(a,b) a > b ? a : b,
	maxf = @(a,b) a > b ? a : b, minf = @(a,b) a < b ? a : b, floor = @(v) ::floor(v).tointeger(),
	round = @(v) ::floor(v+0.5).tointeger(), abs = @(v) v < 0 ? -v : v };
::Const <- { BodyPart = { Body = 0, Head = 1 }, ItemSlot = { Mainhand = 0, Offhand = 1 },
	Items = { ItemType = { Shield = 1 } } };
::Wuxia <- {
	Config = { ShanHaiBosses = {} },
	TileField = {
		isLiveTactical = @() false,
		hasField = @(t,k) t.Field == k,
		getPrimaryNeigongElement = @(u) u.Element,
		function dispelFieldsInRadius(t,n,ks) { if (ks.find(t.Field)!=null) t.Field = ""; }
	},
	CombatRules = {
		matchesWeapon = @(w,types) types.find(w.kind)!=null,
		isUndeadOrConstruct = @(who) false,
		function restoreQi(a,n) { a.Fatigue = ::Math.max(0,a.Fatigue-n); }
	},
	hasMember = @(o,k) o!=null && k in o, isOnMap = @(a) a!=null && a.isAlive() && a.isPlacedOnMap(),
	isTileOccupiedByActor = @(t) t != null && t.IsOccupiedByActor
};
::Tactical <- { isActive = @() true };
::inherit <- function(path, obj) { return obj; };
local sys = "mod_wuxia/mod_wuxia/systems/";
foreach (file in ["wx_shanhai_system","wx_shanhai_multibody","wx_shanhai_boss_laws",
	"wx_shanhai_boss_catalog_s1_s2","wx_shanhai_boss_catalog_s3_s4_s5","wx_boss_duels"])
	dofile(sys+file+".nut");

local D = ::Wuxia.BossDuels, M = ::Wuxia.ShanHaiMultiBody;
local checked = 0;
local check = function(ok,label) { if (!ok) throw label; checked++; };
local tile = function() {
	return { Level = 0, Field = "", Dir = 0, Dist = 1, Near = [], IsOccupiedByActor = false, IsVisibleForPlayer = false,
		function getDistanceTo(t) { return this.Dist; }, function getDirectionTo(t) { return this.Dir; },
		function hasNextTile(n) { return n<this.Near.len(); }, function getNextTile(n) { return this.Near[n]; } };
};
local actor = function(id,side) {
	return { m = {}, ID = id, Side = side, HP = 130, Armor = [70,20], Tile = tile(), Element = "", Dead = false, OnMap = true,
		Bravery = 68, Fatigue = 15, Weapon = { kind = "Hammer" }, Skills = {
			Table = {}, function getSkillByID(k) { return k in this.Table ? this.Table[k] : null; },
			function hasSkill(k) { return k in this.Table; },
			function add(s) { this.Table[s.m.ID] <- s; }, function removeByID(k) { if (k in this.Table) delete this.Table[k]; }
		},
		function getTile() { return this.Tile; }, function isAlive() { return !this.Dead; },
		function isPlacedOnMap() { return this.OnMap; }, function getFaction() { return this.Side; },
		function isAlliedWith(a) { return this.Side==a.Side; }, function getID() { return this.ID; },
		function getName() { return "Actor"+this.ID; }, function getCurrentProperties() { return this; },
		function getHitpoints() { return this.HP; }, function setHitpoints(h) { this.HP = h; },
		function getHitpointsMax() { return 400; }, function getHitpointsPct() { return this.HP / 400.0; },
		function getFatigue() { return this.Fatigue; }, function setFatigue(n) { this.Fatigue = n; },
		function getFatigueMax() { return 100; }, function getArmor(i) { return this.Armor[i]; },
		function getItems() { return this; }, function getItemAtSlot(i) { return i==1?{ isItemType = @(v) true }:this.Weapon; },
		function getSkills() { return this.Skills; },
		function killSilently() { if (!this.m.WX_TotemResolved) throw "sacrifice reentry"; this.Dead=true; }
	};
};
local skill = function(id) { return { ID = id, Ranged = false, function isRanged() { return this.Ranged; },
	function getID() { return this.ID; }, function getName() { return this.ID; }, function isAttack() { return true; } }; };
local occupied = function(a) { return { IsOccupiedByActor = true, getEntity = @() a }; };
local setup = function(b,a,tr,s,cue) {
	local m = tr.m;
	if (cue=="ranged") s.Ranged = true;
	if (cue=="point") s.ID = "actives.wx_sword_qinggang";
	if (cue=="dispel") s.ID = "actives.wx_fist_yiyang";
	if (cue=="frost" || cue=="season") a.Element = "yin";
	if (cue=="fire") a.Element = "yang";
	if (cue=="axe") a.Weapon.kind = "Axe";
	if (cue=="blade") a.Weapon.kind = "Sword";
	if (cue=="lowspirit") a.Bravery = 43;
	if (cue=="named") m.NamedPreyID = a.ID;
	if (cue=="paired") a.Tile.Near.push(occupied(actor(20,a.Side)));
	if (cue=="rear") b.Tile.Dir = 3;
	if (cue=="reach") b.Tile.Dist = 2;
	if (cue=="high") a.Tile.Level = 1;
	if (cue=="sealed") b.Skills.Table["effects.wx_status_regen_seal"] <- {};
};
local catalogs = ::Wuxia.ShanHai.BespokeBossSpecs;
local pairKeys = {}, names = {}, info = { DamageRegular=24, DamageArmor=9 };
check(catalogs.len()==64 && D.Rules.len()==64, "expected 64 rules");
foreach (id,spec in catalogs)
{
	local r=D.Rules[id], key=r.Start+"/"+r.Follow;
	check(!(r.Title in names) && !(key in pairKeys), id+" duplicate");
	names[r.Title]<-true; pairKeys[key]<-true;
	check(spec.Skills.find("scripts/skills/actives/"+r.Move.slice(8))!=null, id+" unavailable move "+r.Move);
	local b=actor(99,2), a=actor(1,1), c=actor(2,1);
	local tr = { getSpec = @() ::Wuxia.ShanHaiBossSpecs[id.slice(5)], m={ NirvanaUsed=false, SwapUsedThisTurn=false, LastEnemySkills=[], WX_MemoryNames=[], SeasonIdx=1, RoundCount=2, BellyExposed=true,
		IsInhalingWind=true, OrificeStacks=5, LawStacks=2, MovedLastTurn=true, DeafenedTurns=1, NamedPreyID=-1 } };
	local move={ m={ Cooldown=0 }, getName=@() "move" };
	b.Skills.Table[spec.TraitID]<-tr;
	b.Skills.Table[r.Move]<-move;
	b.Tile.Near=[occupied(a),occupied(c)];
	D.begin(b,id);
	::Wuxia.Config.ShanHaiBosses[id]<-{};
	check(::Wuxia.ShanHai.getBossCounterHint(id).find(r.Title)!=null,id+" missing hint");
	local ret=[]; D.tooltip(b,tr,ret); check(ret.len()>=2,id+" missing tooltip");
	local s=skill("actives.first"), t=skill("actives.second");
	setup(b,a,tr,s,r.Start);
	local lead = function(){
		if (["anchor","sever","cautery"].find(r.Start)!=null) D.part(b,a,r.Start);
		else
		{
			local shot=D.prepare(b,a,s,info); check(shot!=null,id+" first cue");
			D.resolve(b,a,shot);check(b.m.WX_Duel.Lead==-1,id+" no damage");
			b.Armor[0]--; D.resolve(b,a,shot);
		}
	};
	lead();check(b.m.WX_Duel.Lead==1,id+" first hit");
	D.onTurnStart(b);check(b.m.WX_Duel.Lead==-1,id+" expired");
	lead();
	check(D.prepare(b,a,s,info)==null,id+" same actor");
	setup(b,c,tr,t,r.Follow);
	c.Side=3;check(D.prepare(b,c,t,info)==null,id+" wrong team");c.Side=1;
	local second=D.prepare(b,c,t,info);check(second!=null,id+" second cue");
	b.HP--;D.resolve(b,c,second); D.resolve(b,c,second);
	check(b.m.WX_Duel.Won && move.m.Cooldown==2,id+" one award");
	D.onTurnStart(b);check(D.prepare(b,a,s,info)==null,id+" repeated award");
}
// All eight lantern subsets, including a dead last entry and a detached anchor.
local navigator = { function teleport(who,dest,cb,args,anim) { who.Tile=dest; who.OnMap=dest!=null; } };
::Tactical.getNavigator <- @() navigator;
local tiles = {};
::Tactical.addEntityToMap <- function(who,x,y) { who.Tile=tiles[x]; who.OnMap=true; };
for (local mask=0; mask<8; mask++)
{
	local b=actor(100+mask,2), a=actor(200,1), sk=skill("actives.hit");
	local tr={ m={ BossKey="jiuwei", InternalBroken=false, InternalBreakMax=0, SwapUsedThisTurn=false,
		IsChargingOmen=false, NirvanaUsed=false } };
	D.begin(b,"boss_jiuwei");
	local rec=M.getOrCreateRecord(b,"totems"), live=[];
	b.Tile.Coords <- { X=0,Y=0 }; tiles[0] <- b.Tile;
	for (local n=0;n<3;n++)
	{
		local t=actor(300+n,2);
		t.Tile.Coords <- { X=n+1,Y=0 }; tiles[n+1]<-t.Tile;
		t.Dead = (mask & (1<<n)) == 0;
		rec.Totems.push(t); if (!t.Dead) live.push(t);
	}
	local detached=actor(400,2); detached.OnMap=false; rec.Totems.push(detached);
	check(M.getAliveTotems(b).len()==live.len(),"live mask "+mask);
	local strike = function(s,hp) {
		local hit={ DamageRegular=hp, DamageArmor=0 };
		::Wuxia.ShanHaiBossLaws.onBossBeforeDamage(tr,b,{},a,s,hit,{});
		return hit.DamageRegular;
	};
	strike(null,10); sk.Ranged=true; strike(sk,10); sk.Ranged=false; strike(sk,0);
	check(!tr.m.SwapUsedThisTurn && b.Tile==tiles[0],"invalid swap");
	local expected=live.len()>0 ? live[0].Tile : tiles[0];
	strike(sk,10); strike(sk,10);
	check(tr.m.SwapUsedThisTurn==(mask!=0) && b.Tile==expected,"first live swap "+mask);
	b.Skills.Table["effects.wx_status_regen_seal"]<-{};
	check(strike(sk,500)==500 && !tr.m.NirvanaUsed && M.getAliveTotems(b).len()==live.len(),"seal");
	b.Skills.removeByID("effects.wx_status_regen_seal");
	local damage=strike(sk,500);
	if (mask==0) check(damage==500 && !tr.m.NirvanaUsed,"empty sacrifice");
	else
	{
		check(damage==0 && tr.m.NirvanaUsed && live.top().Dead && b.HP==160,"last live sacrifice");
		check(M.getAliveTotems(b).len()==live.len()-1 && b.m.WX_Duel.Lead==-1,"no phantom or fake credit");
		check(strike(sk,500)==500,"one life only");
	}
	M.onMasterDeath(b);check(M.getRecord(b)==null,"cleanup");
}
local scripts="mod_wuxia/scripts/skills/";
local hooks={buildPropertiesForUse=null};
::Wuxia.HooksMod <- { function hook(path,fn) { if (path=="scripts/skills/skill_container") fn(hooks); } };
dofile(sys+"combat_rules.nut");
delete ::Wuxia.HooksMod;
dofile(sys+"wx_martial_streams.nut");
foreach (s in ["effects/wx_status_opening","effects/wx_stream_combo_state","actives/wx_move_base","actives/wx_sword_combo","special/wx_martial_container"])
	dofile(scripts+s+".nut");
local C=::Wuxia.CombatRules, u=actor(501,1), v=actor(502,2), stab=skill("actives.wx_sword_qinggang");
local opening=::wx_status_opening;
opening.removeSelf <- function() { v.Skills.removeByID("effects.wx_status_opening"); };
local apply = function() { opening.resetDuration(); v.Skills.Table["effects.wx_status_opening"]<-opening; };
local strike = function(s,hp,armor,reapply=false) {
	local p={ DamageReceivedTotalMult=1.0 };
	opening.onBeforeDamageReceived(u,s,info,p);
	if (reapply) apply();
	opening.onDamageReceived(u,hp,armor);
	return p.DamageReceivedTotalMult;
};
apply();
local receipt=C.captureOpening(v);
check(strike(null,10,0)==1.0 && !receipt.Window.Spent,"tick consumed opening");
strike(stab,0,0); check(!receipt.Window.Spent,"no damage spent opening");
check(strike(stab,0,5)>1.14 && receipt.Window.Spent && C.captureOpening(v)==null,"armor opening");
apply();
check(!C.redeemOpening(receipt,u,v,skill("wrong"),true),"wrong move");
check(C.redeemOpening(receipt,u,v,stab,true) && u.Fatigue==7 && v.HP==120,"valid followup");
check(C.captureOpening(v)!=null && !C.redeemOpening(receipt,u,v,stab,true),"don't consume refreshed opening");
receipt=C.captureOpening(v);
strike(stab,6,0,true);
v.HP=11;
check(C.redeemOpening(receipt,u,v,stab,true) && v.HP==11 && u.Fatigue==0 && C.captureOpening(v)!=null,"refresh and low hp");
local props=hooks.buildPropertiesForUse(@(s,t) { DamageDirectAdd=0.38 });
stab.m <- { IsWeaponSkill=true };
check(props.call(u.Skills,stab).DamageDirectAdd>0.37,"ordinary non-mod property");
u.Skills.Table["special.wx_martial_container"]<-{};
check(props.call(u.Skills,stab).DamageDirectAdd==0.25,"final pen cap");
local tagMove=::wx_move_base;
tagMove.getContainer <- @() u.Skills;
u.Skills.getActor <- @() u;
tagMove.m.WX_TagMechanic="detonate_opening";
local p={ DamageDirectAdd=0.23, MeleeSkill=70 };
tagMove.wxApplyTagPreHitProps(v,p); tagMove.wxApplyTagPreHitProps(v,p,true);
check(p.MeleeSkill==82 && p.DamageDirectAdd==0.25,"tag double dip");
local config = "mod_wuxia/mod_wuxia/config/";
dofile(config+"manuals.nut");
dofile(config+"wx_m4_manuals.nut");
local combo = ::wx_sword_combo, st=::wx_stream_combo_state;
combo.wx_move_base <- { create = @() null, isUsable = @() true };
combo.getContainer <- @() u.Skills;
combo.wxGetActiveComboForm <- ::wx_move_base.wxGetActiveComboForm;
foreach(key in ["ID","Name","Description","Icon","IconDisabled","Overlay","SoundOnUse","SoundOnHit","ActionPointCost",
	"IsSerialized","FatigueCost","MinRange","MaxRange","IsDoingForwardMove","RequiredWeaponTypes","DirectDamageMult","WX_ComboForms"])
	combo.m[key] <- null;
combo.create();
combo.isAttack <- @() true;
combo.getID <- function(){ return this.m.ID; };
local landing=occupied(v), nodes=0, connects=true;
combo.attackEntity <- function(a,b) {
	if (connects && b.Skills.hasSkill("effects.wx_status_opening")) strike(combo,1,0);
	return connects;
};
combo.wxApplyStatusToTarget <- function(a,b,c) { apply(); };
::Wuxia.VFX <- { playSkillVfx = @(a,b,c,d) null };
::Wuxia.Streams.spawnSwordNode = function(a,b) { nodes++; };
st.m.ComboStages={}; st.m.PersistStages={};
u.Skills.Table["effects.wx_stream_combo_state"]<-st;
local book = "wx_manual_jichujian", container=::wx_martial_container;
::Wuxia.Slots <- { getPracticedDef = @(c,s) ::Wuxia.Config.Manuals[s.ManualID] };
C.getAggregateFlags = @(c) { QuickHands=false, TerrainCostHalved=false };
container.getContainer <- @() u.Skills;
container.m.Slots=[{ManualID=book,Tier=1}];
::new <- function(path) { if (path=="scripts/skills/actives/wx_sword_combo") return combo; throw path; };
for(local i=1;i<=3;i++)
{
	container.m.Slots[0].Tier=i;
	container.syncGrantedSkills();
	check(combo.m.WX_FormLimit==i && u.Skills.getSkillByID(combo.m.ID)==combo,"same slot tier "+i);
	combo.onTurnStart();
	check(combo.isUsable() && combo.wxGetActiveComboForm().Stage==0,"available");
	combo.onUse(u,landing);
	if (i==1) check(!combo.isUsable(),"starter spam");
	if (i>=2)
	{
		check(combo.wxGetActiveComboForm().Stage==1 && combo.isUsable(),"form 2");
		combo.onUse(u,landing);
		if (i==2) check(!combo.isUsable(),"only two forms");
		else
		{
			st.onTurnEnd(); combo.onTurnStart();
			check(combo.wxGetActiveComboForm().Stage==2,"carry finisher");
			apply(); u.Fatigue=14; combo.onUse(u,landing);
			check(u.Fatigue==6 && combo.wxGetActiveComboForm().Stage==0 && nodes==3,"finisher");
		}
	}
	st.onTurnEnd();
}
connects=false; combo.onUse(u,landing);
check(combo.wxGetActiveComboForm().Stage==0,"miss reset");
::Wuxia.Config.ShanHaiCores <- { test={Affinity="tactics",ExpAmount=100} };
local infuse=::Wuxia.ShanHai;
check(infuse.getCoreInfuseExp("test","wx_manual_juyiling")==200,"tactical resonance");
check(infuse.getCoreInfuseExp("test",book)==100 && infuse.getCoreInfuseExp("test",{ID="stamina",Category="henglian",Levels=[{Flags={}}]})==100,"no blanket resonance");
check(infuse.getCoreInfuseExp("test",{ID="wx_manual_shanhai_x"})==280,"unique resonance priority");

::Wuxia.HooksMod <- {hook=@(p,f)null,hookTree=@(p,f)null};
::Wuxia.SectRelations <- {};
dofile(sys+"wx_sect_sanctum_halls.nut");
local pages={wx_manual_jichujian=2,wx_manual_juyiling=1};
::Wuxia.Library <- {getPageCount=@(k) k in pages ? pages[k] : 0, function setPageCount(k,n){pages[k]=n;}};
local sect=::Wuxia.SectRelations, order="wx_manual_juyiling";
foreach (bad in [null,[],[book],[book,"missing"],[order,order],[book,order,book]])
	check(!sect.turnInSelectedPages(bad).ok && pages[book]==2 && pages[order]==1,"unsafe donation");
check(sect.turnInSelectedPages([book,book]).ok && pages[book]==0 && pages[order]==1,"two copies");
pages[book]=3;
check(sect.turnInSelectedPages([order,book]).ok && pages[book]==2 && pages[order]==0,"mixed pages");
check(!sect.turnInSelectedPages([book,order]).ok && pages[book]==2,"stale offer");
foreach (key in ["previewManualSwitch","canUnequipSlot","equipLearnedManual","unequipSlot","applyScatterPenalty"]) ::Wuxia.Slots[key] <- null;
::Wuxia.Alchemy <- {};
dofile(config+"wx_alchemy.nut");
dofile(sys+"wx_alchemy_system.nut");
dofile(sys+"wx_forge_system.nut");
local F=::Wuxia.Forge;
for(local s=100;s<=255;++s)
{
	local before=F.decodeVariantSeed(355-s);
	foreach(qid, qc in F.QuenchCatalysts)
		foreach(lock in ["","f1","f2"])
		{
			local rolled=F.resolveReforgeRoll(F.decodeVariantSeed(s),before,qid,lock);
			local saved=F.decodeVariantSeed(rolled.Seed);
			check(saved.PerfectionPct==rolled.PerfectionPct && saved.F1==rolled.F1 && saved.F2==rolled.F2
				&& saved.F3==rolled.F3 && saved.Grade==rolled.Grade,"variant mismatch "+s);
			if (lock=="f1") check(saved.F1>=before.F1,"f1 lock "+s);
			if (lock=="f2") check(saved.F2>=before.F2,"f2 lock "+s);
		}
}
local red="trophy:wx_mat_chiling", herb="herb:wx_herb_wutiao", stock={};
stock[red]<-1;
::Wuxia.Config.BeastMaterials <- { wx_mat_chiling={Name="Red"} };
::Wuxia.Alchemy.Cabinet={ getCount=@(key) key in stock?stock[key]:0, getSavedMeta=@(key)null,
	function addCount(key,n) { stock[key]+=n; } };
::Wuxia.Alchemy.getCachedCabinetMeta=@(key,m) { Name=key };
local stash={getItems=@()[]};
check(!F.findQuenchIngredient("flame",stash,1).Found,"double spending");
stock[red]=2;
check(!F.findQuenchIngredient("flame",stash,2).Found && F.findQuenchIngredient("flame",stash,1).Found,"locked price");
stock[herb]<-1;
local reserved=F.findQuenchIngredient("flame",stash,2);
check(reserved.Found && reserved.Key==herb,"choose spare herb");
F.consumeQuenchIngredient("flame",stash,reserved); F.consumeOneCatalyst(stash); F.consumeOneCatalyst(stash);
check(stock[red]==0 && stock[herb]==0,"exact price");
// Compare frontend functions with values from the production Squirrel config.
if (vargv.len() && vargv[0]=="--ui")
{
	local A=::Wuxia.Alchemy, relations=::Wuxia.Config.Alchemy.MeridianRelations;
	foreach (kind,map in relations) foreach(k,values in map) foreach(item in values)
		print("R "+kind+" "+k+" "+item+"\n");
	foreach (mode in ["gentle","balanced","fierce"])
		foreach (mastery in [0,15])
		{
			foreach (harmony in [0,6,8,10,14,20,30])
				for (local surplus=0;surplus<=12;++surplus)
				{
					local chance=A.calcDoubleChance(surplus,harmony,mastery,mode);
					local g=A.calcPillGradeChances(surplus,harmony,mastery,mode);
					print("G "+mode+" "+mastery+" "+harmony+" "+surplus+" "+chance+" "+g[0]+" "+g[1]+" "+g[2]+"\n");
				}
			foreach (j,_ in relations.Generates) foreach (k,_ in relations.Generates) foreach (l,_ in relations.Generates)
				foreach (pot in [1,5])
				{
					local syn=A.evaluateSixMeridianSynergy({Kind="core",Nature=j,Potency=pot},
						[{Kind="herb",Nature=k,Potency=3},{Kind="herb",Nature=l,Potency=3}],mode,mastery);
					print("S "+mode+" "+mastery+" "+j+" "+k+" "+l+" "+pot+" "+syn.PotencyBonus+" "+syn.HarmonyDelta+
						" "+syn.TribulationPct+" "+(syn.ReverseFateReady?1:0)+"\n");
				}
		}
}
print("64 encounters checked, "+checked+" assertions\n");
