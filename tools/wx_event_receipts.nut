// Deterministic offline receipts. Use live Wuxia award functions and an
// isolated economy with the game's visible (whole-unit) capacity rules.
::Math <- {min=@(a,b)a<b?a:b, max=@(a,b)a>b?a:b, abs=@(a)a<0?-a:a, round=@(n)::floor(n+0.5).tointeger()};
::Const <- {Difficulty={MaxResources=[{ArmorParts=50,Medicine=40,Ammo=100}]}};
local a={
    m={ArmorPartsMaxAdditional=2,MedicineMaxAdditional=0,AmmoMaxAdditional=4},
    tools=51, meds=40, ammo=101, fortune=2000, fame=0, moral=99, newbie=true,
    function getEconomicDifficulty(){return 0;},
    function getArmorParts(){return this.tools;},
    function getMedicine(){return this.meds;},
    function getAmmo(){return this.ammo;},
    function addArmorParts(n){this.tools=::Math.max(0,::Math.min(52,this.tools+n));},
    function addMedicine(n){this.meds=::Math.max(0,::Math.min(40,this.meds+n));},
    function addAmmo(n){this.ammo=::Math.max(0,::Math.min(104,this.ammo+n));},
    function getMoney(){return this.fortune;},
    function addMoney(n){this.fortune=::Math.max(0,this.fortune+n);},
    function getOrigin(){local n=this.newbie;return {getID=@()n?"scenario.wx_jianghu_start":"scenario.wx_origin_shaolin_monks"};},
    function getBusinessReputation(){return this.fame;},
    function getMoralReputation(){return this.moral;},
    function addBusinessReputation(n){this.fame+=::ceil(n*1.25).tointeger();},
    function addMoralReputation(n){this.moral=::Math.min(100,::Math.max(0,this.moral+n));}
};
local flag={ data={},function has(id){return id in this.data;},function getAsInt(id){return this.data[id];},
    function set(id,v){this.data[id] <- v;} };
local roster=[];
::World <- {Assets=a,Flags=flag,State={getPlayer=@()true},getPlayerRoster=@(){getAll=@()roster}};
::Wuxia <- {hasMember=@(o,k)o!=null && k in o,Mastery={},SectRelations={},Config={Sects={tangmen={Name="唐门",DefaultRel=0}}}};
local sys="mod_wuxia/mod_wuxia/systems/";
dofile(sys+"sect_relations.nut");
local S=::Wuxia.SectRelations;
S.discoverSect=function(id){};
dofile(sys+"mastery_manager.nut");
dofile(sys+"wx_event_helpers.nut");
local E=::Wuxia.Events, M=::Wuxia.Mastery;
local levels=[{ExpNeeded=0,Flags={}},{ExpNeeded=100,Flags={}},{ExpNeeded=160,Flags={}}];
local def={ID="wx_test",Name="基础剑式",Levels=levels};
::Wuxia.Slots <- {getContainer=@(who)who.c,getPracticedDef=@(c,slot)slot.ManualID=="sealed"?null:def};
local actor=function(tier,exp,bonus=0.0) {
    return {
        isAlive=@()true,getName=@()"跑堂阿九",getSkills=@(){getSkillByID=@(n)null,update=function(){}},
        m={bonus=bonus},c={m={Slots=[{ManualID="wx_test",Tier=tier,Exp=exp,IsFragment=false}]},
            syncSlotToLearned=function(i){},syncGrantedSkills=function(){}}
    };
};
::Wuxia.Traits <- {getMasteryBonusMult=@(who,d)who.m.bonus};
M.checkRequirements=function(who,d){return {Met=false,Missing=["武艺"]};};
local tests=0, errors=0;
local check=function(ok,msg) {
    tests++;
    if(!ok){errors++;print("FAIL "+msg+"\n");}
};
local rows=[];
check(E.supplyQuote(14,8,35)=="（器械+1封顶、伤药已满、弹药+3封顶）","limited preview");
check(E.supplyQuote(0,0,0)=="" && E.supplyQuote(-8,-4,0)=="（器械-8、伤药-4）","debit preview");
check(a.tools==51 && a.meds==40 && a.ammo==101 && a.fortune==2000,"preview stays read only");
E.addSupplies(14,8,35,rows);
check(a.tools==52 && a.meds==40 && a.ammo==104,"native bounds");
check(rows.len()==3 && rows[0].text.find("获得 1 修甲器械")!=null && rows[1].text.find("已满")!=null &&
    rows[2].text.find("获得 3 箭矢弹药")!=null,"over-cap receipt "+rows[0].text+" "+rows[1].text+" "+rows[2].text);
rows.clear();
E.addSectRel("tangmen",10,rows);
check(S.getRelation("tangmen")==11 && rows[0].text.find("+11")!=null,"origin multiplier "+rows[0].text);
flag.set(S.getFlagKey("tangmen"),99);
E.addSectRel("tangmen",10,rows);
check(S.getRelation("tangmen")==100 && rows.top().text.find("+1（")!=null,"sect cap "+rows.top().text);
E.addSectRel("tangmen",10,rows);
check(rows.top().text.find("未变")!=null,"no room "+rows.top().text);
E.addReputation(6,4,rows);
check(a.fame==8 && rows[rows.len()-2].text.find("+8")!=null,"business multiplier "+rows[rows.len()-2].text);
check(a.moral==100 && rows.top().text.find("+1")!=null,"moral limit "+rows.top().text);
local gifted=actor(1,92,0.20), edge=actor(2,158), done=actor(3,0);
E.addMastery(gifted,35,rows);
check(gifted.c.m.Slots[0].Tier==2 && gifted.c.m.Slots[0].Exp==34 && rows.top().text.find("+42")!=null,"breakthrough "+rows.top().text);
E.addMastery(edge,35,rows);
check(edge.c.m.Slots[0].Exp==160 && rows.top().text.find("+2")!=null,"breakthrough gate "+rows.top().text);
E.addMastery(done,35,rows);
check(rows.top().text.find("未增加")!=null && done.c.m.Slots[0].Exp==0,"max level "+rows.top().text);
local ordinary=actor(1,0), sealed=actor(1,0), fragment=actor(1,0);
sealed.c.m.Slots[0].ManualID="sealed";
fragment.c.m.Slots[0].IsFragment=true;
roster.extend([gifted,ordinary,sealed,fragment,done]);
E.addCompanyMastery(35,rows);
check(rows.top().text.find("2 人的 2 门功法共得火候 +77")!=null && gifted.c.m.Slots[0].Exp==76 &&
	ordinary.c.m.Slots[0].Exp==35 && sealed.c.m.Slots[0].Exp==0 && fragment.c.m.Slots[0].Exp==0,"group practice "+rows.top().text);
roster.clear();roster.extend([done,sealed,fragment]);
E.addCompanyMastery(35,rows);
check(rows.top().text.find("未增加")!=null,"no progression");
local split=actor(1,0), graduate=actor(2,158);
split.c.m.Slots.push({ManualID="wx_test2",Tier=2,Exp=158,IsFragment=false});
M.checkRequirements=function(who,d){return {Met=true,Missing=[]};};
E.addMastery(graduate,35,rows);
check(graduate.c.m.Slots[0].Tier==3 && rows.top().text.find("+2")!=null,"graduation "+rows.top().text);
E.addMastery(split,35,rows);
check(rows.top().text.find("2 门功法共得火候 +37")!=null,"mixed "+rows.top().text);
local carry=actor(1,0);
carry.m.WX_TihuMasteryMult <- 1.5;
E.addMastery(carry,40,rows);
check(carry.c.m.Slots[0].Exp==60 && rows.top().text.find("+60")!=null,"boost");
E.addMastery(carry,15);
check(carry.c.m.Slots[0].Exp==75,"one-shot and no list");
check(E.supplyQuote(14,8,35)=="（器械已满、伤药已满、弹药已满）","full preview");
a.tools=2;a.meds=1;a.ammo=0;
check(E.supplyQuote(-10,-5,0)=="（器械-2、伤药-1）" && E.supplyQuote(14,8,35)=="（器械+14、伤药+8、弹药+35）","partial debit");
rows.clear();
E.addSupplies(-10,-5,-20,rows);
check(!a.tools && !a.meds && !a.ammo && rows.len()==3 && rows[0].text.find("消耗 2")!=null &&
	rows[1].text.find("消耗 1")!=null && rows[2].text.find("未扣除")!=null,"supply minimum");
E.addSupplies(24,0,15);
check(a.tools==24 && a.ammo==15,"no list");
E.addMoney(-240,rows);
check(a.fortune==1760 && rows.top().text.find("支出 240 银两")!=null,"silver");
E.addMoney(-1800,rows);
check(a.fortune==0 && rows.top().text.find("支出 1760 银两")!=null,"money limit");
flag.set(S.getFlagKey("tangmen"),-99);
E.addSectRel("tangmen",-8,rows);
check(S.getRelation("tangmen")==-100 && rows.top().text.find("-1（")!=null,"lower bound "+rows.top().text);
::World.Retinue <- {hasFollower=@(name)name=="follower.negotiator"};
E.addSectRel("tangmen",10,rows);
check(S.getRelation("tangmen")==-87 && rows.top().text.find("+13")!=null,"combined bonus "+rows.top().text);
// The same full pack must preserve the original silver amounts while
// telling the player exactly which item was exchanged. No synthetic stock.
local full={hasEmptySlot=@()false};
a.getStash <- @()full;
::Wuxia.Config.Pills <- {wx_test={Name="清心解毒丹",Value=125}};
::Math.floor <- @(v)::floor(v).tointeger();
::new <- function(path) {
	if(path=="missing") return null;
	return {initPill=function(id){},initPages=function(id,n){},initManual=function(id){},
		getName=@()"行囊",getValue=@()400};
};
::Wuxia.Slots.getManualDef <- @(id)def;
E.pickManualIDForReward=function(quality,sect,pages=false){return "wx_test";};
rows.clear();
local credited=function(total,subject,amount) {
	return a.fortune==total && rows.top().text.find(subject)!=null &&
		rows.top().text.find("获得 "+amount+" 银两")!=null;
};
check(!E.giveFood("test","炒粟米",rows) && credited(45,"行囊已满，炒粟米折银",45),"food conversion");
check(!E.givePill("wx_test",rows) && credited(107,"清心解毒丹折银",62),"pill conversion");
check(!E.givePage("common",2,rows) && credited(547,"残页 ×2",440),"page conversion");
check(!E.giveManual("common",rows) && credited(807,"《基础剑式》折银",260),"book conversion");
check(!E.giveItem("test",rows) && credited(967,"行囊折银",160),"gear conversion");
check(!E.giveItem("missing",rows) && credited(1127,"未能交付",160) && rows.len()==6,"missing item fallback");
if(errors>0) throw "incorrect event receipts: "+errors;
print("Event receipts OK, "+tests+" assertions\n");
