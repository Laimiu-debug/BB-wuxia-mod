// Run from repo root using Squirrel 3.0.x. No BB install, real saves or archives required.
// Load production catalogs and handlers. Only the BB engine boundary is simulated.
if (vargv.len() && vargv[0]=="--compile")
{
	for (local i=1; i<vargv.len(); ++i) loadfile(vargv[i]);
	print("Compiled " + (vargv.len()-1) + "\n");
	return;
}
if (vargv.len() && vargv[0]=="--receipts")
{
	dofile("tools/wx_event_receipts.nut");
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
{
	dofile(sys+"wx_travel_supplies.nut");
	::Const.UI <- { Color={NegativeValue="#C10"} };
	local t=::Wuxia.TravelSupplies;
	check(t.describe("assets.Food")==null,"no campaign");
	check(t.pay(0,0).find("无人")!=null && t.pay(40,45).find("差 5 两")!=null,"zero wages and shortfall");
	check(t.pay(2500,66).find("37 天")!=null && t.pay(2500,66).find("2434 两")!=null,"wage reserve");
	check(t.rations(25,10).find("2.5 天")!=null && t.rations(25,12.5).find("2 天")!=null,"food and terrain");
	check(t.rations(0,10).find("断粮")!=null && t.rations(0,0).find("无需")!=null,"no rations");
	check(t.rations(19,20).find("不足一天")!=null && t.rations(39,20).find("1.9 天")!=null,"do not round up");
	local kit=t.repairs(1,50,{Hours=4,ArmorParts=3});
	check(kit.find("4 小时")!=null && kit.find("缺 2 份")!=null && kit.find("1 / 50")!=null,"repair shortfall");
	local heal={MedicineMin=3,MedicineMax=7,DaysMin=2,DaysMax=4};
	check(t.medical(1,30,heal).find("至少还缺 2")!=null && t.medical(5,30,heal).find("最多还需 2")!=null,"healing bounds");
	check(t.medical(7,30,heal).find("color=")==null && t.rangeText(7,7)=="7","healing enough");
	local here={getDistanceTo=@(other)other};
	local city=@(name,dist,known,open) {isAlive=@()true,isDiscovered=@()known,isEnterable=@()open,
		getTile=@()dist,getName=@()name};
	local towns=[null,city("fog",1,false,true),city("enemy",2,true,false)];
	check(t.nearby(here,towns)=="","do not reveal hidden settlement");
	towns.push(city("far",9,true,true)); towns.push(city("market",4,true,true));
	check(t.nearby(here,towns).find("market")!=null,"nearest known open town");
	delete ::Const.UI;
}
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
	s.getContainer <- @() {getActor=@() a};
	t.getContainer <- @() {getActor=@() c};
	check(D.prepare(b,a,s,{DamageRegular=0,DamageArmor=0})==null,id+" zero incoming");
	D.preview(b,tr,s);
	check(!b.m.WX_Duel.Won && b.m.WX_Duel.Lead==-1,id+" preview changed state");
	local lead = function(){
		if (r.Start=="serpent") D.part(b,a,"sever");
		else if (["anchor","sever","cautery"].find(r.Start)!=null) D.part(b,a,r.Start);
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
	check(D.preview(b,tr,s).find("需换人")!=null,id+" same attacker preview");
	check(D.preview(b,tr,t)!="" && !b.m.WX_Duel.Won,id+" second preview");
	c.Side=3;check(D.prepare(b,c,t,info)==null,id+" wrong team");c.Side=1;
	local second=D.prepare(b,c,t,info);check(second!=null,id+" second cue");
	b.HP--;D.resolve(b,c,second); D.resolve(b,c,second);
	check(b.m.WX_Duel.Won && move.m.Cooldown==2,id+" one award");
	D.onTurnStart(b);check(D.prepare(b,a,s,info)==null,id+" repeated award");
	if (id=="boss_jiuwei") check(tr.m.SwapUsedThisTurn,"swap not suppressed");
	if (id=="boss_zhuyin") check(!tr.m.WindCharged && !tr.m.IsInhalingWind,"wind not stopped");
	if (id=="boss_taotie") check(tr.m.LawStacks==3,"hunger");
	if (id=="boss_bashe") check(tr.m.LawStacks==0,"bone purge");
	if (id=="boss_xingtian") check(tr.m.WX_KeepExposed,"belly closed");
}
// All eight lantern subsets, including a dead last entry and a detached anchor.
local navigator = { function switchEntities(a,b,cb,args,speed) { local t=a.Tile; a.Tile=b.Tile; b.Tile=t; } };
::Tactical.getNavigator <- @() navigator;
local tiles = {};
for (local mask=0; mask<8; mask++)
{
	local b=actor(100+mask,2), a=actor(200,1), sk=skill("actives.hit");
	local tr={ m={ BossKey="jiuwei", InternalBroken=false, InternalBreakMax=0, SwapUsedThisTurn=false,
		IsChargingOmen=false, NirvanaUsed=false } };
	D.begin(b,"boss_jiuwei");
	b.Skills.Table[catalogs.boss_jiuwei.TraitID]<-tr;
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
	foreach(i,lamp in live)
	{
		local labels=[];
		D.lampTooltip(lamp,b,labels);
		check((labels[0].text.find("移形落点")!=null)==(i==0),"wrong swap label");
		check((labels[0].text.find("优先替命")!=null)==(i==live.len()-1),"wrong sacrifice label");
	}
	b.CanDie <- true;
	b.isAbleToDie <- function(){return this.CanDie;};
	b.setIsAbleToDie <- function(flag){this.CanDie=flag;};
	local strike = function(s,hp,loss=0) {
		local hit={ DamageRegular=hp, DamageArmor=0 };
		local frame={Prior=null,Life=false,Swap=null};
		b.m.WX_FoxHit <- frame;
		::Wuxia.ShanHaiBossLaws.onBossBeforeDamage(tr,b,{},a,s,hit,{});
		check(hit.DamageRegular==hp,"raw damage changed before mitigation");
		D.guardFox(b,tr,loss);
		if(frame.Life){check(!b.CanDie,"no lethal guard"); b.HP=1;}
		D.closeFoxHit(b,frame,true);
		check(b.CanDie && !("WX_FoxHit" in b.m),"lingering immunity");
		return frame.Life ? 0 : hit.DamageRegular;
	};
	strike(null,10); sk.Ranged=true; strike(sk,10); sk.Ranged=false; strike(sk,0);
	check(!tr.m.SwapUsedThisTurn && b.Tile==tiles[0],"invalid swap");
	local expected=live.len()>0 ? live[0].Tile : tiles[0];
	strike(sk,10); strike(sk,10);
	check(tr.m.SwapUsedThisTurn==(mask!=0) && b.Tile==expected,"first live swap "+mask);
	check(strike(sk,500,b.HP-1)==500 && !tr.m.NirvanaUsed,"mitigated damage ate lamp");
	b.Skills.Table["effects.wx_status_regen_seal"]<-{};
	check(strike(sk,500,500)==500 && !tr.m.NirvanaUsed && M.getAliveTotems(b).len()==live.len(),"seal");
	b.Skills.removeByID("effects.wx_status_regen_seal");
	D.breakLight(b,tr,"foxlamp_3");
	check(D.foxSealed(b) && strike(sk,500,500)==500 && !tr.m.NirvanaUsed,"knot suppresses one window");
	D.onTurnStart(b);
	check(!D.foxSealed(b),"knot expired");
	tr.m.SwapUsedThisTurn=false;
	D.breakLight(b,tr,"foxlamp_1");
	local fixed=b.Tile;
	strike(sk,8);
	check(b.Tile==fixed && tr.m.SwapUsedThisTurn,"moon cancels passive swap");
	local damage=strike(sk,500,500);
	if (mask==0) check(damage==500 && !tr.m.NirvanaUsed,"empty sacrifice");
	else
	{
		check(damage==0 && tr.m.NirvanaUsed && live.top().Dead && b.HP==160,"last live sacrifice");
		check(M.getAliveTotems(b).len()==live.len()-1 && b.m.WX_Duel.Lead==-1,"no phantom or fake credit");
		check(strike(sk,500,500)==500,"one life only");
	}
	M.onMasterDeath(b);check(M.getRecord(b)==null,"cleanup");
}
local scripts="mod_wuxia/scripts/skills/";
local hooks={buildPropertiesForUse=null};
::Wuxia.HooksMod <- { function hook(path,fn) { if (path=="scripts/skills/skill_container") fn(hooks); } };
dofile(sys+"combat_rules.nut");
delete ::Wuxia.HooksMod;
dofile(sys+"wx_martial_streams.nut");
dofile(sys+"wx_breathing.nut");
dofile(sys+"wx_apprentice.nut");
dofile(sys+"wx_old_friends.nut");
dofile(sys+"wx_shared_wishes.nut");
// Early combat fixtures have neither a campaign nor a roster.
::Wuxia.Events <- {isWorldReady=@()false};
dofile(sys+"wx_wayfarers.nut");
foreach (s in ["effects/wx_status_opening","effects/wx_stream_combo_state","actives/wx_move_base","actives/wx_sword_combo","special/wx_martial_container"])
	dofile(scripts+s+".nut");
// A martial artist need not have moved or used a combo yet. Check the
// cap from a clean deployment and again after the regular turn reset.
{
	local streams=::Wuxia.Streams;
	foreach (kind in ["effects.bleeding","effects.wx_status_poison_dart","harmony","yang","yin"])
	{
		local a=actor(807,1), t=actor(808,2);
		local c=clone ::wx_martial_container;
		c.m=clone c.m;
		c.getContainer <- @() {getActor=@()a};
		a.Skills.Table["special.wx_martial_container"] <- c;
		c.onCombatStarted();
		a.Fatigue=40;
		a.Element=kind.find("effects.")==0 ? "evil" : kind;
		local amount=kind=="harmony"?3:(kind=="yin"?6:5);
		local proc=function(hit)
		{
			if(kind=="yang") t.Tile.Field="abyss_frost";
			if(kind=="yin") t.Tile.Field="drought_scorch";
			return streams.triggerFourMeridianReaction(a,t,t.Tile,hit);
		};
		local old=::Wuxia.TileField;
		old.removeField <- function(tile) { tile.Field=""; };
		if(a.Element=="evil") check(proc(true)=="" && a.Fatigue==40,"no siphon before an injury");
		t.Skills.Table[kind] <- {};
		if(a.Element=="evil" || a.Element=="harmony") check(proc(false)=="" && a.Fatigue==40,"no refund on miss");
		local stance={isAttack=@()false, wxResolveTagMechanic=@()""};
		::wx_move_base.wxTriggerTagPostMechanic.call(stance,a,a,a.Tile,true);
		check(a.Fatigue==40 && c.m.WX_MeridianUses==0,"stances are not hits");
		check(streams.meridianHint(a).find("2 次")!=null && c.m.WX_MeridianUses==0,"preview without side effects");
		check(proc(true)!="" && proc(true)!="" && proc(true)=="" && a.Fatigue==40-2*amount,"two reactions while stationary "+kind);
		check(streams.getState(a)==null && c.m.WX_MeridianUses==2 && streams.meridianHint(a).find("已用尽")!=null,"no combo state required "+kind);
		c.onNewRound();
		check(proc(true)!="" && a.Fatigue==40-3*amount && c.m.WX_MeridianUses==1,"ordinary reset "+kind);
		c.onCombatFinished();
		check(c.m.WX_MeridianUses==0,"no cross-battle reaction count");
		delete old.removeField;
	}
}
local C=::Wuxia.CombatRules, u=actor(501,1), v=actor(502,2), stab=skill("actives.wx_sword_qinggang");
local opening=::wx_status_opening;
opening.getContainer <- @() {getActor=@()v};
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
opening.m.WX_Window.Spent=true;
local staleMark={ DamageDirectAdd=0.12, MeleeSkill=70 };
tagMove.wxApplyTagPreHitProps(v,staleMark);
check(staleMark.MeleeSkill==70 && staleMark.DamageDirectAdd<0.121,"spent mark preview");
apply();
local config = "mod_wuxia/mod_wuxia/config/";
dofile(config+"manuals.nut");
dofile(config+"wx_m4_manuals.nut");
dofile(config+"manuals/wx_manuals_neigong.nut");
dofile(config+"manuals/wx_manuals_sword_saber.nut");
dofile(config+"manuals/wx_manuals_pole_fist.nut");
dofile(config+"manuals/wx_manuals_heavy_odd_ranged.nut");
dofile(sys+"wx_teamwork.nut");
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
::Wuxia.Mastery <- {};
dofile(sys+"sect_relations.nut");
dofile(sys+"wx_sect_sanctum_halls.nut");
local pages={wx_manual_jichujian=2,wx_manual_juyiling=1};
::Wuxia.Library <- {getPageCount=@(k) k in pages ? pages[k] : 0, function setPageCount(k,n){pages[k]=n;}};
local sect=::Wuxia.SectRelations, order="wx_manual_juyiling";
foreach (bad in [null,[],[book],[book,"missing"],[order,order],[book,order,book]])
	check(!sect.turnInSelectedPages(bad).ok && pages[book]==2 && pages[order]==1,"unsafe donation");
check(!sect.turnInSelectedPages([book,book],[3,3]).ok && pages[book]==2,"stale counts still sufficient");
check(!sect.turnInSelectedPages([book,order],[2,2]).ok && pages[book]==2 && pages[order]==1,"no partial spend");
check(sect.turnInSelectedPages([book,book],[2,2]).ok && pages[book]==0 && pages[order]==1,"two copies");
pages[book]=3;
check(sect.turnInSelectedPages([order,book]).ok && pages[book]==2 && pages[order]==0,"mixed pages");
check(!sect.turnInSelectedPages([book,order]).ok && pages[book]==2,"stale offer");
// Exercise the real accept/preview/claim methods, including old overlapping bounties.
{
	local flags={}, silver=0, rep=0, relations={}, ids=["river","mountain","valley"];
	::Wuxia.Config.Sects <- {};
	foreach (id in ids) { ::Wuxia.Config.Sects[id] <- {Name=id,ShopManuals=[]}; relations[id]<-0; }
	local worldFlags={ getAsInt=@(k) k in flags ? flags[k]:0, get=@(k) k in flags?flags[k]:null,has=@(k) k in flags,
		function set(k,v){flags[k]<-v;}, function increment(k){this.set(k,this.getAsInt(k)+1);} };
	::World <- { Flags=worldFlags,getTime=@(){Days=30},Assets={function addMoney(n){silver+=n;},function addBusinessReputation(n){rep+=n;}} };
	::Wuxia.WorldVisuals <- {hashString=@(id)0};
	local liveRelations={getRelation=sect.getRelation,addRelation=sect.addRelation,getTeaCooldownLeft=sect.getTeaCooldownLeft};
sect.getTeaCooldownLeft <- @(what,id,days) ("wx_tea_"+what+"_"+id) in flags ? days : 0;
	sect.getSanctumBannerUIPath <- @(id)"";
	sect.resolveActiveMeeting <- @(id){Ok=true,AtSanctum=true,PlaceName=id};
	sect.getRelation <- @(id)relations[id];
	sect.addRelation <- function(id,n){return relations[id]+=n;};
	local S=sect, count="wx_sq_enemies_slain";
	foreach (id in ids) check(S.sanctumHandleQuest(id).ok,"accept "+id);
	check(flags.wx_sq_target_river==6 && flags.wx_sq_target_mountain==12 && flags.wx_sq_target_valley==18,"FIFO");
	::Wuxia.hasWorldField <- @(k) k in ::World && ::World[k]!=null;
	::World.State <- {};
	::Const.FactionType <- {Bandits=1,OrientalBandits=2};
	::World.FactionManager <- {getFaction=@(key){getType=@()key}};
	local party=@(f){getFlags=@()null,getFaction=@()f};
	local hall=@(k,t){getFlags=@()null,getSectID=@()k,WX_GetBattleMode=@()t};
	::Wuxia.Config.Sects.river.Alignment <- "outlaw";
	::Wuxia.Config.Sects.valley.Alignment <- "neutral";
	S.onCombatActorSlain(null,false);
	S.onCombatActorSlain(hall("river","trial"),false);
	S.onCombatActorSlain(hall("valley","raid"),false);
	S.onCombatActorSlain(party(3),false);
	check(!(count in flags),"non-eligible casualties");
	for(local k=0;k<5;++k)
	{
		S.onCombatActorSlain(party(1+k%2),false);
		check(!S.getSanctumQuestInfo("river").canComplete && !S.getSanctumQuestInfo("mountain").canComplete,"premature bounty");
	}
	S.onCombatActorSlain(hall("river","raid"),false);
	check(flags[count]==6,"outlaw and both bandit factions");
	check(!S.sanctumHandleQuest("mountain").ok && S.sanctumHandleQuest("river").ok,"claim once");
	check(!S.sanctumHandleQuest("river").ok && !S.sanctumHandleQuest("valley").ok && silver==420 && rep==45,"six give one reward");
	for(local k=7;k<=18;++k)
	{
		S.onCombatActorSlain(party(2),false);
		check(S.getSanctumQuestInfo("mountain").canComplete==(k>=12) &&
			S.getSanctumQuestInfo("valley").canComplete==(k>=18),"consecutive credit "+k);
	}
	delete ::World.State;
	delete ::World.FactionManager;
	delete ::Const.FactionType;
	check(S.sanctumHandleQuest("valley").ok && S.sanctumHandleQuest("mountain").ok && silver==1260 && rep==135,"claim in any order");
	flags.clear();
	flags[count]<-106;
	foreach (id in ids) {flags["wx_sq_type_"+id]<-1;flags["wx_sq_target_"+id]<-106;}
	check(!S.getSanctumQuestInfo("river").canComplete && flags.wx_sq_target_river==106,"read-only legacy");
	check(S.sanctumHandleQuest("mountain").ok && flags.wx_sq_target_river==112 && flags.wx_sq_target_valley==118,"legacy rebased");
	check(!S.sanctumHandleQuest("river").ok && !S.sanctumHandleQuest("valley").ok && silver==1680,"legacy double pay");
	flags.clear();
	local rareID="wx_manual_babao_liangyinqiang", spare="wx_manual_baima_lianzhugong";
	pages.clear(); pages[rareID]<-4;pages[spare]<-3;
	::Wuxia.Library.getOwnedMaps <- @(){Pages=pages};
	::Wuxia.Text <- {Qualities={sect="Sect",secret="Secret"}};
	flags.wx_sq_type_river<-3;
	local view=S.getSanctumQuestInfo("river",true);
	check(view.pageSerial==0 && view.pageChoices.len()==2 && view.pageChoices[1].id==rareID
		&& view.pageChoices[1].rare && view.pageChoices[1].need==5,"old quest shows rare 4/5");
	local donate=@(serial) S.sanctumHandleQuest("river",[spare,spare],[3,3],serial);
	check(!donate(1).ok && !S.sanctumHandleQuest("river").ok && pages[spare]==3,"old or empty quote");
	check(donate(0).ok && !donate(0).ok && pages[spare]==1 && pages[rareID]==4,"spare only, one reward");
	// An accept must never become a turn-in on a second click. A stale
	// request must not switch payment from cabinet to inventory, or vice versa.
	{
		flags.clear();
		local cash=silver, standing=rep, stored=1, carried=1, locked=false;
		local herb="wx_marrow_herb";
		local cabinet={getCount=@(k) k=="herb:"+herb ? stored : 0,
			function addCount(k,n) { if(!locked)stored+=n; return stored; }};
		local packet={getID=@()"misc."+herb};
		local stash={getItems=@()carried>0?[packet]:[],
			function removeByID(k){if(locked || carried==0 || k!=packet.getID())return null; --carried; return packet;}};
		::Wuxia.Alchemy <- {Cabinet=cabinet};
		::World.Assets.getStash <- @()stash;
		local prior=S.getSectApothecaryCatalog;
		S.getSectApothecaryCatalog=@(id){common=[herb]};
		::Wuxia.WorldVisuals.hashString=@(id)1;
		::Math.rand <- @(a,b)a;
		local preview=@() S.getSanctumQuestInfo("river");
		local use=@(ticket) S.sanctumHandleQuest("river",null,null,ticket);
		local accept=preview().ticket;
		check(use(accept).ok && flags.wx_sq_type_river==2 && !use(accept).ok &&
			silver==cash && stored==1 && carried==1,"double accept must not pay");
		local first=preview().ticket;
		stored=0;
		check(!use(first).ok && carried==1 && flags.wx_sq_type_river==2,"never substitute inventory");
		local second=preview().ticket;
		locked=true;
		check(!use(second).ok && carried==1 && silver==cash && rep==standing,"inventory payment failure");
		stored=1;
		check(!use(first).ok && stored==1 && silver==cash && rep==standing,"cabinet payment failure");
		locked=false;
		check(use(first).ok && !use(first).ok && stored==0 && carried==1 && silver==cash+420 && rep==standing+45,"only one herb from cabinet");
		delete flags.wx_tea_quest_river;
		check(use(preview().ticket).ok && !use(second).ok && carried==1,"prior order cannot spend a new herb");
		check(use(preview().ticket).ok && carried==0 && silver==cash+840 && rep==standing+90,"pay one item from inventory");
		flags.wx_sq_type_river=4;
		check(!preview().canComplete && !S.sanctumHandleQuest("river").ok && silver==cash+840,"unknown order protected");
		S.getSectApothecaryCatalog=prior;
		::Wuxia.WorldVisuals.hashString=@(id)0;
		delete ::Wuxia.Alchemy;
		delete ::World.Assets.getStash;
		delete ::Math.rand;
		flags.clear();
	}
	// The only fakes are engine actors/roster and world state. Use the real
	// slot eligibility, XP, advancement, meeting payout and cooldown logic.
	dofile(sys+"mastery_manager.nut");
	::Wuxia.Slots.getContainer <- @(a)a.Container;
	::Wuxia.Slots.getManualDef <- @(id)id in ::Wuxia.Config.Manuals ? ::Wuxia.Config.Manuals[id] : null;
	::Wuxia.Appearance <- {hasMember=::Wuxia.hasMember};
	::Wuxia.Text.TierNames <- { [1]="one", [2]="two", [3]="three" };
	::Wuxia.UI <- {buildManualShowcaseCard=@(id,note=null) null};
	::Math.rand <- @(lo,hi)lo;
	::World.Assets.getMoney <- @() silver;
	local student=function(id,skill){
		local fields={Slots=[
			{ManualID=book, Tier=1, Exp=0, IsFragment=false},
			{ManualID=order,Tier=1, Exp=0, IsFragment=false},
			{ManualID=rareID,Tier=1, Exp=0, IsFragment=true},
			{ManualID=spare,Tier=3, Exp=0, IsFragment=false}
		], UsedUniqueEffects={}};
		local c={m=fields,syncSlotToLearned=@(i)null,syncGrantedSkills=@()null};
		return {Container=c,getID=@()id,isAlive=@()true,getName=@()("student"+id),
			getBaseProperties=@(){MeleeSkill=skill,Initiative=50,Bravery=20},
			getCurrentProperties=@(){getMeleeSkill=@()skill,getBravery=@()20},
			getSkills=@(){update=@()null}};
	};
	local skilled=student(1,90), novice=student(2,49);
	::World.getPlayerRoster <- @(){getAll=@()[skilled,novice]};
	local options=@(id,mode)S.lessonChoices(id,mode,S.resolveActiveMeeting(id));
	local students=options("river","spar").students;
	check(students.len()==2 && students[1].books.len()==2 && students[1].chance==0 && students[0].chance==100,"trainee options");
	local choice=students[1].books[1], slots=novice.Container.m.Slots;
	slots[1].Exp=1;
	check(!S.teaHouseSpar("river","spar",choice.ticket).ok && !("wx_tea_spar_river" in flags),"stale training");
	slots[1].Exp=0;
	local lesson=S.teaHouseSpar("river","spar",choice.ticket);
	check(lesson.ok && lesson.showcase.expGain==85 && lesson.showcase.relGain==10 && slots[0].Exp==0 && slots[1].Exp==85 && skilled.Container.m.Slots[1].Exp==0,"train one manual on novice");
	check(!S.teaHouseSpar("river","spar",choice.ticket).ok && !S.teaHouseSpar("river","spar").ok,"no repeat");
	local win=S.teaHouseSpar("mountain","spar",options("mountain","spar").students[0].books[0].ticket);
	check(win.ok && win.showcase.expGain==60 && win.showcase.relGain==15,"reputation on win");
	relations.river=45;
	local cashBefore=silver;
	local paid=options("river","empower").students[1].books[0].ticket;
	check(!S.sanctumElderEmpower("river",choice.ticket).ok && silver==cashBefore,"wrong venue ticket");
	local lesson2=S.sanctumElderEmpower("river",paid);
	check(lesson2.ok && silver==cashBefore-450 && lesson2.showcase.expAmount==160 && slots[1].Exp==85 && slots[0].Tier>=2,"chosen empowerment");
	check(!S.sanctumElderEmpower("river",paid).ok && silver==cashBefore-450,"no second charge");
	// Hold venue and budget fixed. Use real cooldowns, breakthroughs, standing and
// per-use gains with a deterministic encounter calendar. No loot or running costs.
local showRoutes=(vargv.len() && vargv[0]=="--routes");
local routeCheck = function()
{
	foreach (key,fn in liveRelations) S[key]=fn;
	local W=::World, M=::Wuxia.Mastery, cfg=::Wuxia.Config;
	cfg.Sects.river.DefaultRel <- 30;
	cfg.Sects.river.Alignment <- "neutral";
	::Wuxia.hasWorldField <- @(k) k in W && W[k]!=null;
	W.Assets.getOrigin <- @(){ getID=@()"scenario.wx_jianghu_start" };
	::Tactical.Entities <- {};
	::Tactical.State <- {m={StrategicProperties={Party={getStrength=@()120}}}};
	{
		local opener={getID=@()4}, fellow={getID=@()5,getName=@()"乙",isPlayerControlled=@()true}, target={getName=@()"山贼", getID=@()401};
		local selfHit={SourceID=5,SourceName="乙",Spent=true};
		local given={SourceID=4,SourceName="甲",Spent=false};
		M.recordHandoff(selfHit,fellow,target);
		M.recordHandoff(given,fellow,target);
		M.recordHandoff({Spent=true},fellow,target);
		check(M.openingReport()==null,"no team credit for self, unspent or unknown opener");
		given.Spent=true;
		M.recordHandoff(given,fellow,target);
		M.recordHandoff(given,fellow,target);
		check(M.openingReport().Total==1 && M.openingReport().First=="甲留破绽，乙接招","one claim per pair");
		check(M.handoffLines(opener)[0].find("乙")!=null && M.handoffLines(fellow)[0].find("甲")!=null &&
			M.handoffLines({getID=@()6}).len()==0,"participants only");
		M.recordHandoff({SourceID=4,SourceName="甲",Spent=true},fellow,{getName=@()"后敌",getID=@()402});
		local lines=M.handoffLines(fellow);
		check(lines.len()==1 && lines[0].find("2 次")!=null && lines[0].find("山贼")!=null &&
			lines[0].find("后敌")==null,"retain first example without unbounded logs");
		opener.m <- {}; fellow.m <- {CombatStats={Kills=2}};
		local receipt={}, paid={};
		M.recordHandoff({SourceID=5, SourceName="乙", Spent=true}, {getID=@()4,getName=@()"甲",isPlayerControlled=@()true},target);
		check(M.computeBaseBattleExp(opener,receipt)==42 && receipt.Team==10,"help on two different targets, no repeat by swapping roles");
		check(M.computeBaseBattleExp(fellow,paid)==42 && !("Team" in paid),"same cap as solo credit, never stack");
		check(M.foughtBeforeRetreat(opener),"a real assist counts on a fighting retreat");
		foreach (id in [403,404,405]) M.creditPartner(M.openingReport(),4,id);
		check(M.computeBaseBattleExp(opener)==50,"support credit <= 18");
		::Tactical.State.m.WX_SharedOpenings=null;
		check(M.handoffLines(fellow).len()==0 && lines[0].find("甲")!=null,"rollover with independent receipt");
	}
	local firstContact=::Tactical.State.m.StrategicProperties;
	local mobile=function(id,v,friend=false) {return {getID=@()id, getStrength=@()v, isAlliedWithPlayer=@()friend};};
	local recruit={m={}};
	foreach (str,expected in { ["0"]=28, ["1"]=24, ["89"]=24, ["90"]=32, ["159"]=32, ["160"]=40,
		["279"]=40, ["280"]=52, ["419"]=52, ["420"]=68 })
	{
		local enemy=mobile(5,str.tointeger());
		local sp={Parties=[null,enemy,mobile(5,str.tointeger()),mobile(6,520,true)],Party=mobile(7,600)};
		::Tactical.State.m.StrategicProperties=sp;
		check(M.computeBaseBattleExp(recruit)==expected,"distinct foes before casualties "+str);
	}
	local allied=mobile(1,740,true);
	foreach(sp in [{Parties=[]},{Parties=[allied]},{Party=allied},{Parties=[{},null]},{Parties=[{getStrength=@()900}]}])
	{
		::Tactical.State.m.StrategicProperties=sp;
		check(M.computeBaseBattleExp(recruit)==28,"no accidental ally or unknown award");
	}
	local pair={Parties=[mobile(2,80.0),mobile(3,80.5),allied]};
	::Tactical.State.m.StrategicProperties=pair;
	check(M.computeBaseBattleExp(recruit)==40,"two parties, one side");
	::Tactical.State.m.WX_EnemyStrength <- M.contactStrength(pair);
	pair.Parties.clear();
	check(M.computeBaseBattleExp(recruit)==40,"retain deployment difficulty through casualty removal");
	pair.LocationTemplate <- {};
	check(M.computeBaseBattleExp(recruit)==48,"location");
	recruit.m.CombatStats <- {Kills=8, DamageDealtHitpoints=200, DamageReceivedHitpoints=32};
	check(M.computeBaseBattleExp(recruit)==66,"personal award capped");
	::Tactical.State.m.WX_EnemyStrength=430;
	pair.IsBossFight <- true;
	check(M.computeBaseBattleExp(recruit)==95,"base cap through all sources");
	delete ::Tactical.State.m.WX_EnemyStrength;
	::Tactical.State.m.StrategicProperties=firstContact;

	local date=1, learner=null;
	W.getTime=@(){Days=date};
	W.getPlayerRoster=@(){getAll=@()[learner]};
	local fresh=function(skill){
		flags.clear();
		silver=1350; date=1;
		learner=student(4,skill);
		learner.m <- {};
		local sword={getID=@()"weapon.shortsword",m={Categories="Sword"}};
		learner.getItems <- @(){getItemAtSlot=@(idx)sword};
		learner.getSkills=@(){update=@()null, hasSkill=@(id)false, getSkillByID=@(id)null};
		local slots=learner.Container.m.Slots;
		slots.resize(2);
		slots[0].ManualID="wx_manual_tuna"; slots[1].ManualID=book;
		return slots;
	};
	foreach (contact in ["early","miss","stance","Kills","XPGained","DamageReceivedHitpoints","DamageReceivedArmor","DamageDealtHitpoints","DamageDealtArmor"])
	{
		local slots=fresh(49);
		M.resetBattleSkillUses(learner);
		learner.m.CombatStats <- {};
		if (contact=="miss") M.recordSkillUse(learner,"actives.strike",true);
		else if(contact=="stance") M.recordSkillUse(learner,"actives.wx_meditate");
		else if(contact!="early") learner.m.CombatStats[contact] <- 1;
		local credit=contact!="early" && contact!="stance";
		M.awardPostBattleExp(learner,true);
		check((slots[0].Exp>0)==credit && (slots[1].Exp>0)==credit,"retreat "+contact);
		check((M.lastPractice(learner,book).find("未交手")!=null)==!credit,"retreat receipt "+contact);
		M.awardPostBattleExp(learner);
		check(slots[0].Exp==(credit ? (contact=="Kills"?37:32) : 0),"cannot re-credit withdrawal "+contact);
		learner.m.CombatStats.clear();
		M.resetBattleSkillUses(learner);
		check(!M.foughtBeforeRetreat(learner),"attack resets on next battle "+contact);
		M.awardPostBattleExp(learner);
		check(slots[1].Exp>0,"ordinary participation after withdrawal");
	}

	foreach (uses,expected in [0,12,16,18,18,18])
	{
		local slots=fresh(49);
		M.resetBattleSkillUses(learner);
		for (local i=0;i<uses;++i) M.recordSkillUse(learner,"actives.wx_sword_combo",true);
		M.recordSkillUse(learner,"actives.wx_unlearned",true);
		M.awardPostBattleExp(learner);
		check(slots[0].Exp==32 && slots[1].Exp==32+expected,"practice curve "+uses);
		M.recordSkillUse(learner,"actives.wx_meditate");
		M.awardPostBattleExp(learner);
		check(slots[0].Exp==32 && slots[1].Exp==32+expected,"no credit after payout "+uses);
	}
	foreach (tier in [1,2,3])
	{
		local slots=fresh(49);
		slots[0].Tier=tier;
		slots[1].ManualID="wx_manual_xingqi";
		M.resetBattleSkillUses(learner);
		M.recordSkillUse(learner,"actives.wx_meditate");
		M.awardPostBattleExp(learner);
		local second=M.lastPractice(learner,slots[1].ManualID);
		check(slots[0].Exp==(tier==3?0:44) && slots[1].Exp==(tier==3?44:32),"meditation first training slot "+tier);
		check((second.find("共用招式")!=null)==(tier<3) && (second.find("含出招加成")!=null)==(tier==3),"practice credit receipt "+tier);
	}
	local one=fresh(90);
	W.Retinue <- {hasFollower=@(id)id=="follower.negotiator"};
	local boosted=options("river","spar");
	check(boosted.winRelation==20 && boosted.studyRelation==13,"negotiator plus origin preview");
	flags.wx_sect_rel_river <- 97;
	check(!S.teaHouseSpar("river","spar",boosted.students[0].books[1].ticket).ok,"standing changed");
	local limited=options("river","spar");
	local capped=S.teaHouseSpar("river","spar",limited.students[0].books[1].ticket);
	check(limited.winRelation==3 && limited.studyRelation==3 && capped.showcase.relGain==3 && S.getRelation("river")==100,"standing cap");
	check(S.getTeaCooldownLeft("spar","river",5)==4,"negotiator cooldown");
	delete W.Retinue;
	one=fresh(49);
	one[1].Tier=2; one[1].Exp=178;
	local tail=options("river","empower").students[0].books[1];
	check(tail.limited && tail.winExp==2,"near limit");
	local near=S.sanctumElderEmpower("river",tail.ticket);
	check(near.ok && near.showcase.expAmount==2 && one[1].Exp==0 && one[1].Tier==3 && silver==900,"paid overflow");
	one=fresh(49);
	local def=cfg.Manuals[book];
	local need=def.Requirements;
	def.Requirements={MeleeSkill=70};
	one[1].Tier=2; one[1].Exp=173;
	local gate=options("river","spar").students[0].books[1];
	local blocked=S.teaHouseSpar("river","spar",gate.ticket);
	check(gate.limited && gate.studyExp==7 && gate.gateHint!="" && blocked.showcase.expGain==7 && one[1].Tier==2
		&& options("river","empower").students[0].books.len()==1,"held at gate");
	def.Requirements=need;
	local run=function(kind,skill)
	{
		local slots=fresh(skill), events=0, first=0, finalDay=0;
		for (date=1; date<=15; ++date)
		{
			if (kind=="combat" || kind=="slow")
			{
				if ((kind=="combat"?[2,4,7,9,12,14]:[4,9,14]).find(date)!=null)
				{
					M.resetBattleSkillUses(learner);
					M.recordSkillUse(learner,"actives.wx_sword_combo");
					check(M.computeBaseBattleExp(learner)==32,"encounter strength");
					M.awardPostBattleExp(learner); ++events;
				}
			}
			else if (slots[1].Tier<3)
			{
				local pick=options("river",kind).students[0].books[1];
				local result=(kind=="spar") ? S.teaHouseSpar("river","spar",pick.ticket)
					: S.sanctumElderEmpower("river",pick.ticket);
				check(result.ok==((date-1)%5==0),"cooldown "+kind+" day "+date);
				if (result.ok) ++events;
			}
			if (slots[1].Tier>=2 && !first) first=date;
			if (slots[1].Tier==3 && !finalDay) finalDay=date;
		}
		local points=function(s){
			local n=s.Tier==3?0:s.Exp;
			for (local i=1;i<s.Tier;++i) n+=cfg.Manuals[s.ManualID].Levels[i].ExpNeeded;
			return n;
		};
		local result=[events,points(slots[1]),points(slots[0]),S.getRelation("river")-30,1350-silver,first,finalDay];
		if (showRoutes)
		{
			local row="route="+kind+" skill="+skill;
			foreach(v in result) row+=" "+v;
			print(row+"\n");
		}
		return result;
	};
	foreach (sample in [
		["combat",49,[6,260,192,0,0,4,14]],
		["slow",49,[3,132,96,0,0,9,0]],
		["spar",49,[3,255,0,33,0,1,0]],
		["spar",90,[3,180,0,51,0,6,0]],
		["empower",49,[2,260,0,0,900,1,6]]
	])
	{
		local actual=run(sample[0],sample[1]);
		foreach(i,x in sample[2]) check(x==actual[i],sample[0]+" column="+i+" expected "+x+" got "+actual[i]);
	}
	delete ::Tactical.State;
	delete ::Tactical.Entities;
};
routeCheck();
delete ::World;
}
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
	function addCount(key,n) { return stock[key]+=n; }, function setCount(key,n) {stock[key]=n;} };
::Wuxia.Alchemy.getCachedCabinetMeta=@(key,m) { Name=key };
local stash={getItems=@()[]};
check(!F.findQuenchIngredient("flame",stash,1).Found,"double spending");
stock[red]=2;
check(!F.findQuenchIngredient("flame",stash,2).Found && F.findQuenchIngredient("flame",stash,1).Found,"locked price");
stock[herb]<-1;
local reserved=F.findQuenchIngredient("flame",stash,2);
check(reserved.Found && reserved.Key==herb,"choose spare herb");
local bill=F.planReforge(stash,"flame",2);
check(bill.Ok && bill.Cabinet[herb]==1 && bill.Cabinet[red]==2,"one bill");
stock[red]=1;
check(!F.payReforge(stash,bill) && stock[herb]==1 && stock[red]==1,"stale price");
stock[red]=2;
check(F.payReforge(stash,bill) && !F.payReforge(stash,bill),"bill twice");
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
					local buckets=[0,0,0];
			for (local r=1;r<=100;++r) buckets[A.gradeFromRoll(g,r)-1]+=1;
			check(buckets[0]==g[0] && buckets[1]==g[1] && buckets[2]==g[2],"dice buckets");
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
// The review's 35 paths include nine adversarial cases where a spent effect
// is deliberately left visible. Native getSkillByID normally hides garbage.
local skillHook={onUse=null};
::Wuxia.qHas <- @(q,k,w=false) k in q;
::Wuxia.HooksMod <- {hook=@(path,fn)null, function hookTree(path,fn){fn(skillHook);} };
dofile(sys+"wx_kinetic_vfx.nut");
delete ::Wuxia.HooksMod;
::Wuxia.Streams.triggerFourMeridianReaction=function(...) {};
::Wuxia.VFX.playTriggerVfx <- function(...) {};
::Wuxia.VFX.logOnce <- function(k,msg){throw msg;};
tagMove.isAttack <- @()true;
tagMove.m.ID <- stab.ID;
tagMove.getID <- function(){return this.m.ID;};
local branches=0, showOpenings=(vargv.len() && vargv[0]=="--openings");
foreach (has in [false,true]) foreach (hit in [false,true]) foreach (hp in [0,1,11,12,40])
	foreach (removed in [false,true]) foreach (fresh in [false,true])
	{
		if ((!hit && hp==0) || (removed && (!has || !hit)) || (fresh && (!hit || hp==0))) continue;
		v.Dead=false;v.HP=hit?hp+1:hp;u.Fatigue=18;
		v.Skills.removeByID("effects.wx_status_opening");
		if (has) apply();
		local before={DamageDirectAdd=0.12,MeleeSkill=70}, mult=1.0;
		tagMove.wxApplyTagPreHitProps(v,before);
		tagMove.wxApplyTagPreHitProps(v,before,true);
		check(before.MeleeSkill==(has?82:70) && ::Math.abs(before.DamageDirectAdd-(has?0.18:0.12))<0.001,"tag applied once "+branches);
		local old=opening.m.WX_Window;
		opening.removeSelf=function(){ if (removed) v.Skills.removeByID("effects.wx_status_opening"); };
		local exec=skillHook.onUse(function(user,t){
			if (!hit) return false;
			if (has) mult=strike(stab,1,0);
			v.HP=hp;
			v.Dead=(hp==0);
			if (fresh) apply();
			return true;
		});
		check(exec.call(tagMove,u,landing)==hit,"hit result");
		local award=has && hit && hp>0;
		check(u.Fatigue==(award?10:18) && v.HP==(award && hp>11?hp-10:hp),"opening payout "+branches);
		if (has && hit && opening.m.WX_Window==old) v.Skills.removeByID("effects.wx_status_opening");
		check(v.Skills.hasSkill("effects.wx_status_opening")==((has && !hit) || fresh),"opening carry "+branches);
		check(::Math.abs(mult-(has && hit?1.15:1.0))<0.001,"incoming multiplier "+branches);
		if (showOpenings) print((has?"1":"0")+" "+(hit?"1":"0")+" "+hp+" "+(removed?"1":"0")+" "+(fresh?"1":"0")
			+" "+(before.MeleeSkill-70)+" "+::Math.round(before.DamageDirectAdd*100).tointeger()
			+" "+::Math.round(mult*100).tointeger()+" "+(18-u.Fatigue)+" "+(hp-v.HP)
			+" "+(C.captureOpening(v)!=null?"1":"0")+"\n");
		branches++;
	}
check(branches==35,"incomplete opening matrix");

// Stress actual pending-cast bookkeeping. Timers and rendering are mocked;
// this intentionally does not simulate the native turn scheduler or an AI.
local K=::Wuxia.KineticVFX, V=::Wuxia.VFX;
K.Profiles <- { wx_probe = {kind="melee",isFootwork=false,isAoe=false,impactMs=180,releaseMs=330,totalMs=480} };
V.isVfxEnabled <- @() true;
V.isMotionEnabled <- @() false;
V.queueKineticProfile <- @(f) false;
V.getMotionSpeedScale <- @(a) 1.0;
V.getDirVec <- @(x,y,z) {X=1,Y=0};
V.shouldFlipLeft <- @(d,a) false;
V.logOnce <- function(k,e) { throw k+" "+e; };
K.atan2Deg = @(y,x) 0;
K.getBehindTile = @(a,b) null;
K.pushCombatStageCue = function(...) {};
K.playWindupAndExecution = function(...) { return false; };
K.playImpactClimax = function(...) {};
local queue=[],hits=0;
::TimeUnit <- {Virtual=1};
::Time <- {function scheduleEvent(unit,t,fn,tag) {queue.push({delay=t,run=fn,cast=tag});}};
local cast = function(a,b) {
	local sk={m={},isTargeted=@() true,onVerifyTarget=@(src,dst)true};
	a.Tile.ID<-a.ID; b.Tile.ID<-b.ID;
	b.Tile.IsOccupiedByActor=true;
	b.Tile.getEntity<-@() b;
	a.Tile.IsVisibleForPlayer=true;
	return K.executeSkill(sk,a,b.Tile,"wx_probe",function(x,y){hits++;return true;});
};
local drain = function() {
	local batch=queue;queue=[];
	batch.sort(@(a,b) a.delay <=> b.delay);
	foreach(job in batch) job.run(job.cast);
};
local cohort=[];
for(local k=0;k<40;k++) cohort.push(actor(800+k,k<20?1:2));
foreach (k,bro in cohort) check(cast(bro,cohort[(k+20)%40]) && K.isCasting(bro),"queue");
cohort[0].Dead=true;
cohort[1].OnMap=false;
cohort[22].Tile.IsOccupiedByActor=false;
K.releaseActorBusy(cohort[3]);
drain();
check(hits==35 && !K.PendingCasts.len(),"20v20 invalidated casts");
local survivor=cohort[5], last=cohort[25];
cast(survivor,last); last.Dead=true;drain();
check(hits==35 && !K.isCasting(survivor),"last enemy");
last.Dead=false;cast(survivor,last); K.clearAll(); cast(survivor,last);
check(K.PendingCasts.len()==1,"new fight");
drain();
check(hits==36 && !K.PendingCasts.len(),"stale callback");

dofile(sys+"wx_battle_sound.nut");
local sfx=::Wuxia.BattleSound;
check(sfx.admit("wx_a",1.0) && !sfx.admit("wx_a",1.015) && sfx.admit("wx_b",1.02),"distinct cues");
check(!sfx.admit("wx_c",1.06) && sfx.admit("wx_answer",1.06,true) && !sfx.admit("wx_answer",1.21,true),"voice cap");
check(sfx.admit("wx_open",1.065) && !sfx.admit("wx_open",1.087) && sfx.admit("wx_follow",1.093)
	&& !sfx.admit("wx_follow",1.097),"opening and one distinct response in a crowded burst");
check(sfx.admit("wx_b",1.21) && sfx.admit("wx_b",0.01),"clock reset");
sfx.reset();
check(sfx.admit("wx_b",0.02) && sfx.Epoch==1,"new sound scene");
local qty=0;
for(local j=0;j<30;++j) { local n=K.limitSparks(60,1.0+0.002*j);check(n<=19 && n>=0,"burst cap"); qty+=n; }
check(qty==48 && K.limitSparks(22,1.121)==19,"refresh spark budget");
local fake=actor(6002,2), sw=actor(6010,1), fl=actor(6011,2), side=actor(6013,1);
fake.Tile.Near=[occupied(sw),occupied(fl),occupied(side)];
local swing={m={MoveKey="wx_boss_xingtian_ganqi_whirl", GeoKind="ring_quake_6", FieldKind=""}, landed=0, rolls=0,
	function attackEntity(a,b){ this.rolls++;return b.ID==6013; },
	function wxInflictPostEffects(a,b,t){ if (b.ID!=6013) throw "miss applied effects";this.landed++; }};
local guard={m={BellyExposed=false}};
fake.Skills.Table["special.wx_boss_trait_xingtian"]<-guard;
local laws=::Wuxia.ShanHaiBossLaws;
laws.executeBossMove(swing,fake,fake.Tile,null);
check(swing.landed==1 && swing.rolls==2 && guard.m.BellyExposed,"one miss, one hit, one ally");
guard.m.BellyExposed=false;
fake.Tile.Near=[occupied(sw)];
laws.executeBossMove(swing,fake,fake.Tile,null);
check(swing.landed==1 && swing.rolls==3 && guard.m.BellyExposed,"all dodge");
// The same selection must reach the native keyboard handler and the mouse HUD.
{
	dofile(sys+"slot_manager.nut");
	dofile(sys+"wx_ready_moves.nut");
	::Const.SkillType <- {Active=1};
	::Wuxia.CraftBridge <- {MaxActiveHudSkills=9};
	local R=::Wuxia.ReadyMoves, all=[], data={}, live=false;
	::Tactical.isActive=function(){return live;};
	local saved={has=@(k)k in data, get=@(k)data[k], function set(k,v){data[k]<-v;}};
	local bag={getFlags=@()saved, getSkills=@(){getAllSkillsOfType=@(n)all}};
	local add=function(id){
		all.push({getID=@()id,isGarbage=@()false,isHidden=@()false,isActive=@()true});
	};
	foreach (id in ["slash","riposte","recover","wx_item_bag_gadget","wx_item_tactical_powder",
		"wx_sword_dugu","wx_sword_qinggang","wx_sword_tianwai","wx_qinggong_lingbo","wx_neigong_guiyuan","wx_rally_command","wx_sword_taiji"])
		add("actives."+id);
	local p=R.forActor(bag);
	check(p.Visible.len()==9 && p.Moves.len()==7 && p.Slots==4 && p.Fixed==5,"nine battle slots");
	foreach (i in [0,1,2,3,4,5,8,9,10]) check(all[i].getID() in p.Selected,"missing default "+i);
	local chosen=[all[11].getID(),all[8].getID(),all[7].getID(),all[6].getID()];
	check(!R.set(bag,p.Token,[chosen[0],chosen[0],chosen[1],chosen[2]]).Ok,"duplicate priority");
	check(!R.set(bag,p.Token,[chosen[0],chosen[1],chosen[2],all[3].getID()]).Ok,"cannot replace gadget");
	check(!R.set(bag,p.Token,[]).Ok && data.len()==0,"incomplete priority");
	check(R.set(bag,p.Token,chosen).Ok,"ready choice");
	local q=R.forActor(bag);
	check(!R.set(bag,p.Token,chosen).Ok && q.Token!=p.Token,"stale order");
	foreach (i,id in chosen) check(q.Visible[i+5].getID()==id,"priority ordering");
	live=true;
	check(!R.set(bag,q.Token,chosen).Ok,"combat lock");
	local stored=R.preference(bag);
	all.remove(3);
	local after=R.forActor(bag);
	check(after.Slots==5 && after.Visible.len()==9 && after.Moves.len()==7,"reuse empty bag place");
	add("actives.break_free");
	check("actives.break_free" in R.forActor(bag).Selected && R.preference(bag)==stored,"restrained action");
}
// One rescued newcomer can take a lesson and use the same art next battle.
{
	dofile(config+"slots.nut");
	local person = function(id, mark) {
		local a=actor(id,1), c=clone ::wx_martial_container, marks={wx_lesson_pair=mark,wx_lesson_scene="cover"};
		local flags={has=@(k)k in marks,get=@(k)marks[k],getAsInt=@(k)marks[k],function set(k,v){marks[k]<-v;}};
		a.getFlags <- @()flags;
		a.isGuest <- @()false;
		a.isPlayerControlled <- @()true;
		a.getLevel <- @()6;
		a.getMoraleState <- @()3;
		a.Skills.update <- @()null;
		c.getContainer <- @(){getActor=@()a};
		c.m=clone c.m;
		c.m.LearnedManuals={};
		c.initEmptySlots();
		c.syncGrantedSkills=@()null;
		a.Skills.Table["special.wx_martial_container"] <- c;
		return a;
	};
	local elder=person(701,7), junior=person(702,-7), path=::Wuxia.Breathing, learn=::Wuxia.Apprentice;
	::Wuxia.Events <- {getAliveBros=@()[elder,junior], isWorldReady=@()false};
	::Wuxia.UI.playShowcaseSound <- @(cue)null;
	local teacher=::Wuxia.Slots.getContainer(elder), pupil=::Wuxia.Slots.getContainer(junior);
	// A three-hex line does not clear every opponent around the withdrawing
	// pupil. Only a real attempted interception spends the guard's help.
	{
		local team=::Wuxia.Teamwork, M=::Wuxia.Mastery, foe=actor(708,2), other=actor(709,2);
		local hold=elder.Tile, landing=tile(), middle=foe.Tile, far=junior.Tile;
		::Const.Direction <- {COUNT=6}; ::Const.MoraleState <- {Fleeing=0};
		::Tactical.State <- {m={}}; ::Tactical.EventLog <- null;
		local oldFx=::Wuxia.VFX.isVfxEnabled; ::Wuxia.VFX.isVfxEnabled=@()false;
		local cells=[hold,landing,middle,far];
		foreach(i,t in cells) {
			t.ID<-710+i; t.IsVisibleForPlayer=true; t.IsOccupiedByActor=i>1; t.IsEmpty<-i==1; t.IsDiscovered<-true;
			t.Near=[tile(),tile(),tile(),tile(),tile(),tile()];
		}
		middle.getEntity<-@()foe; far.getEntity<-@()junior; landing.getEntity<-@()elder;
		hold.Near[0]=middle; hold.Near[1]=landing; landing.Near[5]=middle; middle.Near[5]=far;
		far.Near[2]=middle; middle.Near[2]=landing;
		local line=team.flank(elder,hold,landing);
		check(line!=null && line.Mate==junior && line.Foe==foe,"diagonal flank on six-way grid");
		middle.IsVisibleForPlayer=false;
		check(team.flank(elder,hold,landing)==null,"no blind support");
		middle.IsVisibleForPlayer=true; middle.Level=2;
		check(team.flank(elder,hold,landing)==null,"no cliff cover");
		middle.Level=0;
		team.offerExit(line);
		check(team.exitLine(junior)==null && M.openingReport()==null,"guard has not landed");
		elder.Tile=landing; landing.IsOccupiedByActor=true; landing.IsEmpty=false;
		check(team.exitLine(junior)!=null && !team.screenExit(junior,other),"a second foe still intercepts");
		elder.Skills.Table["effects.stunned"]<-true;
		check(!team.screenExit(junior,foe),"stunned escort cannot help");
		delete elder.Skills.Table["effects.stunned"];
		check(team.screenExit(junior,foe) && !team.screenExit(junior,foe),"one exit only");
		check(M.teamCredit(elder)==5 && M.teamCredit(junior)==0 && M.openingReport().Total==1,"guard alone earns credit");
		team.offerExit(line); pupil.onTurnEnd();
		check(team.exitLine(junior)==null,"end of the protected turn");
		::Wuxia.VFX.isVfxEnabled=oldFx;
		delete ::Tactical.State;
		elder.Tile=hold;
	}
	local slot=teacher.m.Slots[0];
	slot.ManualID="wx_manual_tuna"; slot.Tier=2; slot.Exp=57;
	local offers=learn.offers();
	::World <- {Flags={}};
	::Wuxia.hasWorldField=@(k)k in ::World;
	check(learn.inCompany(junior).len()==0,"teaching cannot happen in battle");
	::Tactical.isActive=@()false;
	check(learn.inCompany(junior).len()==1 && learn.inCompany(junior)[0].ticket==offers[0].ticket,"slot and inn spend the same lesson");
	check(learn.inCompany(elder).len()==0,"pupil only");
	check(offers.len()==1 && offers[0].equip && offers[0].pupil==702,"teach the untrained partner");
	check(learn.teach(learn.inCompany(junior),offers[0].ticket,null).ok && learn.offers().len()==0,"teach from the empty slot");
	check(!learn.teach(learn.offers(),offers[0].ticket,{getName=@()"渡口"}).ok,"a lesson spent in camp cannot be replayed");
	delete ::World;
	check(slot.Exp==57 && pupil.m.Slots[0].Tier==1 && pupil.m.Slots[0].ManualID==slot.ManualID,"teacher keeps skill, pupil learns first tier");
	::Tactical.isActive=@()false;
	check(path.choose(junior,"wx_breath_heart")!=null && path.choose(junior,"wx_breath_rush")==null,"level six style");
	::Const.MoraleState <- {Fleeing=0};
	::Tactical.isActive=@()true;
	pupil.onCombatStarted();
	local use=pupil.m.WX_Breath, foe=actor(703,2), move=skill("actives.slash");
	use.Start=tile(); junior.Tile.Dist=2; junior.Fatigue=26;
	path.strike(use,junior,foe,move,3);
	path.strike(use,junior,foe,move,0);
	check(junior.Fatigue==21 && use.Left==1,"charge caps the existing refund and spends one use");
	pupil.onNewRound(); path.strike(use,junior,foe,move,0);
	pupil.onNewRound(); path.strike(use,junior,foe,move,0);
	check(junior.Fatigue==13 && use.Left==0,"two charges per battle");
}
// No new errands. A letter already in transit still allows a personal referral.
{
	dofile(sys+"wx_street_life.nut");
	dofile(sys+"wx_goods.nut");
	dofile(sys+"wx_courier.nut");
	local post=::Wuxia.Courier, inn=::Wuxia.Wayfarers, data={}, start=inn.ByKey.escort.Origin;
	local flags={has=@(k)k in data,get=@(k)data[k],getAsInt=@(k)data[k],function set(k,v){data[k]<-v;}};
	local town=function(id,name){
		local t={getDistanceTo=@(other)9,getDirection8To=@(other)1};
		return {getName=@()name,getID=@()id,isDiscovered=@()true,isEnterable=@()true,isAlive=@()true,getTile=@()t,
			isMilitary=@()id==12,isSouthern=@()false,hasBuilding=@(b)b=="building.marketplace",WX_ComputeArchProfile=@(){NamePool="village"}};
	};
	local home=town(7,"白沙渡"), ferry=town(12,"青石镇");
	::World <- {Flags=flags,EntityManager={getSettlements=@()[home,ferry]},getTime=@(){Days=5},
		Assets={getStash=@(){getItems=@()[]},getOrigin=@(){getID=function(){return start;}}}};
	::Wuxia.hasWorldField=@(k)k in ::World;
	::Wuxia.Events={getAliveBros=@()[],supplyQuote=@(a,b,c)"器械+4"};
	foreach (g in inn.Rows) {
		start=g.Origin;
		foreach (l in post.Letters) {
			local friend=post.contact(l);
			check(friend!=null && inn.ByKey[friend.key].Origin!=start,"outside party contact for "+l.Key);
		}
	}
	start=inn.ByKey.escort.Origin;
	check(post.signboard(home).state=="idle" && post.open(home).state=="idle" &&
		post.act(home,["take",7,"ferry",12])==null,"no new side trips");
	data.wx_post_story<-"ferry"; data.wx_post_contact<-"monk"; data.wx_post_dest<-12;
	data.wx_post_home<-7; data.wx_post_fare<-54; data.wx_post_address<-"青石镇"; data.wx_post_start<-4;
	check(post.signboard(home).state=="road" && post.signboard(ferry).state=="arrive","finish existing delivery");
	check(post.open(ferry).letter.contact.name=="行舟" && post.act(ferry,["refer",12,"ferry",12,"guard"])==null,"same introduction on arrival");
	local slip=post.act(ferry,["refer",12,"ferry",12,"monk"]);
	check(slip!=null && post.trip()==null && post.archive(null)[0].seal=="引见行舟","record the favour");
	check(inn.count(inn.ByKey.monk,"trust")==2 && inn.sponsor(inn.ByKey.monk)=="茶铺许婆婆" && inn.count(inn.ByKey.monk,"deal")==0,"invite without moving supplies");
	delete ::World;
}
print("64 encounters checked, "+checked+" assertions\n");
