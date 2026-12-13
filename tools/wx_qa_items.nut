// Private, standalone fixture. Typed stream calls the real item/flags codecs,
// including parent classes and post-read hooks. Never touches a player save.
::Wuxia.WX_Probe.Items <- function(){
local run=::Wuxia.WX_Probe, F=::Wuxia.Forge;
local expect=function(c,label) { if (!c) throw label; };
local archive=function(){
	return {
		buf=[], pos=0,
		function getMetaData() { return {function getVersion(){return ::Const.Serialization.Version;}}; },
		function put(k,v) {this.buf.push([k,v]);},
		function take(k) {
			if (this.pos>=this.buf.len()) throw "short stream "+k;
			local pair=this.buf[this.pos++];
			if (pair[0]!=k) throw "stream "+this.pos+": "+pair[0]+" wanted "+k;
			return pair[1];
		},
		function writeBool(v) {this.put("u8",v?1:0);},
		function writeU8(v) {if(v<0||v>255)throw "u8";this.put("u8",v);},
		function writeI8(v) {if(v< -128||v>127)throw "i8";this.put("i8",v);},
		function writeU16(v) {if(v<0||v>65535)throw "u16"; this.put("u16",v);},
		function writeI16(v) {if(v< -32768||v>32767)throw "i16";this.put("i16",v);},
		function writeI32(v) {this.put("i32",v);},
		function writeU32(v) {this.put("u32",v);},
		function writeF32(v) {this.put("f32",v.tofloat());},
		function writeString(v) {this.put("str",v);},
		function readBool() {return this.take("u8")!=0;},
		function readU8() {return this.take("u8");},
		function readI8() {return this.take("i8");},
		function readU16() {return this.take("u16");},
		function readI16() {return this.take("i16");},
		function readI32() {return this.take("i32");},
		function readU32() {return this.take("u32");},
		function readF32() {return this.take("f32");},
		function readString() {return this.take("str");}
	};
};
run.MemoryStream <- archive;
local make=function(k,seed) {
	local it=::new("scripts/items/"+k);
	if (!F.applySeedToItem(it,F.decodeVariantSeed(seed),false)) throw "cannot forge "+k;
	return it;
};
local save=function(it) {
	local buf=archive(); it.onSerialize(buf); return buf;
};
local load=function(k,buf) {
	local other=::new("scripts/items/"+k); buf.pos=0; other.onDeserialize(buf);
	expect(buf.pos==buf.buf.len(),"excess bytes "+k);
	F.syncExtendedMeta(other);
	return other;
};
local encode=function(buf) {
	local text="";
	foreach (pair in buf.buf)
	{
		local key=pair[0], v=pair[1];
		text+=key+"=";
		if (key=="str")
		{
			for(local i=0;i<v.len();++i) text+=::format("%02x",v[i]&255);
		}
		else text+=key=="f32" ? ::format("%.9f",v) : v.tostring();
		text+=",";
	}
	return text;
};
local look=function(it) {
	local bits="";
	if (!("WX_FixedForgeLook" in it.m)) return bits;
	foreach (field in ["WX_FixedForgeLook","Sprite","SpriteDamaged","SpriteCorpse","ShieldDecal","WX_BodyBrush",
		"WX_HatFrontBrush","WX_HatBackBrush","WX_ShieldBrush","Icon","IconLarge"])
	{
		if (!::Wuxia.hasMember(it.m,field) || it.m[field]==null) continue;
		local val=it.m[field].tostring();
		for(local i=0;i<val.len();i++) bits+=::format("%02x",val[i]&255);
		bits+=":";
	}
	return bits;
};
local snapshot=function(it) {
	local s="";
	foreach (field in ["Variant","Name","WX_ForgeGrade","WX_PerfectionPct","Condition","ConditionMax","StaminaModifier",
		"RegularDamage","RegularDamageMax","DirectDamageMult","DirectDamageAdd","ArmorDamageMult","FatigueOnSkillUse",
		"MeleeDefense","RangedDefense","Value","WX_QuenchID","WX_WeaponModID","ConditionModifier"])
	{
		if (!::Wuxia.hasMember(it.m,field)) continue;
		local v=it.m[field];
		if (typeof v=="string")
		{
			for (local i=0;i<v.len();++i) s+=::format("%02x",v[i]&255);
		}
		else if (v!=null) s+=::format("%.5f",v.tofloat());
		s+=":";
	}
	return s+look(it);
};
local failures=0;
local compare=function(k,original,other) {
	foreach (field in ["Variant","Name","WX_ForgeGrade","WX_PerfectionPct","Condition","ConditionMax","StaminaModifier","RegularDamage",
		"RegularDamageMax","DirectDamageMult","DirectDamageAdd","ArmorDamageMult","FatigueOnSkillUse","MeleeDefense",
		"RangedDefense","Value","WX_QuenchID","WX_WeaponModID","ConditionModifier","RolledInitBonus","RolledBraveryBonus"])
	{
		if (!::Wuxia.hasMember(original.m,field)) continue;
		local a=original.m[field], b=::Wuxia.hasMember(other.m,field) ? other.m[field] : null;
		if (a == b) continue;
		if (++failures<46) run.note("drift "+k+" v="+original.m.Variant+" "+field+" "+a+" -> "+b);
	}
};
local relic="weapons/named/wx_relic_ganjiang", ordinary="weapons/wx_beast_sword";
local priorAssets="Assets" in ::World ? ::World.Assets : null;
local activeFlags="Flags" in ::World ? ::World.Flags : null;
if (activeFlags!=null || priorAssets!=null) throw "expected no campaign";
::World.Flags <- ::new("scripts/tools/tag_collection");
try
{
	// Replay an earlier copied-client process's typed stream *before* constructing
	// the local reference items, so caches cannot supply their old roll.
	local replay=[]; // WX_REPLAY
	foreach (record in replay)
	{
		local s=archive(); s.buf=record[1];
		local item=load(record[0],s);
		expect(snapshot(item)==record[2],"process replay "+record[0]+" "+item.getVariant());
	}
	if (replay.len()>0) run.note("independent process restored "+replay.len()+" snapshots");
	local a=make(relic,136), b=make(relic,136);
	local legacy=F.buildExtMetaFlagKey(a);
	a.getFlags().remove("wx_forge_direct_v1");
	local oldStream=save(a);
	expect(F.applyWeaponAttachment(a,"wx_wmod_sword_tassel").Ok,"attach");
	a.m.WX_QuenchID <- "flame";
	b.m.WX_QuenchID <- "frost";
	F.saveExtendedMeta(a);
	F.saveExtendedMeta(b);
	expect(!::World.Flags.has(legacy),"shared write");
	::World.Flags.set(legacy,"thunder");
	local old=load(relic,oldStream);
	expect(old.m.DirectDamageMult==a.m.DirectDamageMult,"lost legacy penetration");
	expect(old.getFlags().has(F.MetaTag) && old.m.WX_QuenchID=="thunder","legacy import");
	local c=make(relic,136);
	F.syncExtendedMeta(c);
	expect(!("WX_QuenchID" in c.m) || c.m.WX_QuenchID=="none","new twin inherited metadata");
	local b1=load(relic,save(b)), a1=load(relic,save(a)), c1=load(relic,save(c));
	expect(a1.m.WX_QuenchID=="flame" && a1.m.WX_WeaponModID=="wx_wmod_sword_tassel","twin a");
	expect(b1.m.WX_QuenchID=="frost" && b1.m.WX_WeaponModID=="","twin b");
	expect(c1.m.WX_QuenchID=="none" && c1.m.WX_WeaponModID=="","empty twin");
	::World.Flags.set(legacy,"blood");
	expect(load(relic,save(old)).m.WX_QuenchID=="thunder","migration not durable");
	run.note("3 twins, 1 legacy quench, unchanged shared key, second load ok");
	local checkedSeeds=0, artChecked=0;
	foreach (k in [ordinary,relic,"weapons/wx_beast_fist","shields/wx_beast_shield","armor/wx_beast_armor_med","helmets/wx_beast_helm_light","armor/named/wx_armor_zhuyin",
		"helmets/named/wx_helm_bashe","shields/named/wx_shd_fangfeng","accessory/wx_acc_baize","armor_upgrades/wx_up_chiling",
		"armor/wx_beast_armor_light","armor/wx_beast_armor_heavy","helmets/wx_beast_helm_heavy",
		"armor/named/wx_armor_baize","armor/named/wx_armor_chiyou","armor/named/wx_armor_luwu","helmets/named/wx_helm_chiyou"])
	{
		local wearable=k.find("armor/")==0 || k.find("helmets/")==0 || k.find("shields/")==0;
		if (wearable)
		{
			local fresh=::new("scripts/items/"+k), freshLook=look(fresh);
			local plain=load(k,save(fresh));
			expect(freshLook!="" && look(plain)==freshLook && plain.getVariant()==0 && !("WX_ForgeGrade" in plain.m),
				"native visual treated as forge roll "+k);
		}
		for (local v=100;v<=255;++v)
		{
			local before=make(k,v);
			if (v==136) run.note(k+" max="+before.m.ConditionMax+" value="+before.m.Value+" seed="+before.getVariant());
			if (before.m.ConditionMax>0) before.m.Condition=v==100 ? 0 : ::Math.maxf(0.0,before.m.ConditionMax-7.0);
			if (v==136 || v==255)
			{
				before.m.WX_QuenchID <- v==136 ? "flame" : "thunder";
				if (k==relic) before.m.WX_WeaponModID <- "wx_wmod_sword_tassel";
				else before.m.WX_WeaponModID <- "";
				F.saveExtendedMeta(before);
				local out=save(before);
				if (!replay.len()) ::logInfo("[WX-STREAM] "+k+"|"+encode(out)+"|"+snapshot(before));
			}
			local after=load(k,save(before));
			if (v==136) after=load(k,save(after));
			if (wearable)
			{
				local draft=look(before);
				if (v==139 || v==164 || v==255)
				{
					after.updateVariant();
					if (k=="helmets/wx_beast_helm_heavy") after.onPaint(::Const.Items.Paint.Red);
					if (k.find("shields/")==0) after.setVariant(12);
					after=load(k,save(after));
				}
				expect(draft!="" && after.m.Sprite!=null && after.m.Sprite!="" && draft==look(after),
					"look "+k+" roll="+v+" was="+before.m.Sprite+" now="+after.m.Sprite);
				++artChecked;
			}
			compare(k,before,after);
			++checkedSeeds;
		}
		run.note("codec "+k+" drift="+failures);
	}
	expect(checkedSeeds==18*156 && artChecked==13*156,"variant coverage");
	run.note("variants="+checkedSeeds+" scripts=18 seeds=100..255 drift="+failures+" looks="+artChecked);
	local body="armor/wx_beast_armor_med";
	local suit=make(body,136);
	local upgrade=make("armor_upgrades/wx_up_chiling",175);
	suit.setUpgrade(upgrade);
	local bare=make(body,216);
	F.applySeedToItem(suit,F.decodeVariantSeed(216),false);
	expect(suit.m.ConditionMax==bare.m.ConditionMax+upgrade.m.ConditionModifier,"fitting lost in forge");
	suit.m.Condition-=3;
	local reloaded=load(body,save(suit));
	compare(body+"+upgrade",suit,reloaded);
	reloaded.setUpgrade(null);
	expect(reloaded.m.ConditionMax==bare.m.ConditionMax && reloaded.m.StaminaModifier==bare.m.StaminaModifier,"detached to old seed");
	run.note("fitted armor reforge, load, detach ok");
	local bag=::new("scripts/items/stash_container");
	bag.resize(12);
	local cab=::Wuxia.Alchemy.Cabinet;
	local red="trophy:wx_mat_chiling";
	local cash=6000;
	::World.Assets <- {getStash=@()bag,getMoney=@()cash,function addMoney(n){cash+=n;}};
	local target=make(ordinary,136);
	local amount=function() {return F.countTotalBeastMats(bag);};
	bag.add(target);
	local quote=function(lock){
		local card=F.buildReforgeEntry(target,"st:0","试铸",false);
		local plan=F.planReforge(bag,"flame",lock=="" ? 1 : 2);
		return {Card=card,Plan=plan,Lock=lock};
	};
	local spend=function(q){return F.executeReforge("st:0","flame",q.Lock,q.Card.ticket,q.Plan.Signature);};
	cab.setCount(red,1);
	local one=quote("");
	expect(!one.Plan.Ok && !spend(one).Ok && amount()==1 && target.getVariant()==136 && cash==6000,"single chiling");
	cab.setCount(red,2);
	expect(!spend(quote("f1")).Ok && amount()==2 && cash==6000,"lock needs third");
	local both=quote("");
	expect(both.Plan.Ok && amount()==2 && cash==6000,"preview mutated stock");
	bag.removeByIndex(0);
	bag.insert(make(ordinary,136),0);
	expect(!spend(both).Ok && amount()==2 && cash==6000,"stale target");
	bag.removeByIndex(0);
	bag.insert(target,0);
	local res=spend(both);
	if (!res.Ok) throw "double red "+res.Reason;
	expect(amount()==0 && cash==5650 && target.m.WX_QuenchID=="flame","both red");
	cab.setCount(red,2);
	expect(!spend(both).Ok && amount()==2 && cash==5650,"repeated request");
	local pre=F.decodeVariantSeed(target.getVariant());
	bag.add(::new("scripts/items/misc/wx_mat_chiling"));
	local locked=quote("f1");
	expect(locked.Card.lockCost==525 && locked.Plan.Ok && amount()==3,"cabinet and stash");
	cash=524;
	expect(!spend(locked).Ok && cash==524 && amount()==3,"insufficient silver");
	cash=5650;
	local next=spend(locked);
	if (!next.Ok) throw "lock "+next.Reason;
	expect(cash==5125 && amount()==0 && F.decodeVariantSeed(target.getVariant()).F1>=pre.F1,"lock stage");
	compare(ordinary,target,load(ordinary,save(target)));
	foreach (compact in [false,true])
	{
		bag.setResizable(compact);
		for (local j=0;j<3;++j) bag.add(::new("scripts/items/misc/wx_mat_chiling"));
		local plan=F.planReforge(bag,"flame",2);
		local cap=bag.getCapacity();
		expect(plan.Ok && plan.Stash.len()==3 && F.payReforge(bag,plan) && !amount(),"stash allocation");
		F.refundReforge(bag,plan);
		expect(amount()==3 && bag.getCapacity()==cap && bag.getItems()[0]==target,"stash refund");
		expect(spend(quote("f2")).Ok && !amount(),"stash transaction");
	}
	run.note("1/2/3 red, 350/525, stale, duplicate, refund, fixed and resizable stashes ok");
	::World.Assets = priorAssets;
	expect(failures==0,"item field drift "+failures);
}
catch (e)
{
	::World.Assets = priorAssets;
	::World.Flags = activeFlags;
	run.fail(e);
	throw e;
}
::World.Flags = activeFlags;

};
