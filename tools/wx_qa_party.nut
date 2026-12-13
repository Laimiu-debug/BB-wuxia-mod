// Private menu fixture. No world initialization, file-backed roster or save.
::Wuxia.WX_Probe.Party <- function()
{
	local run=::Wuxia.WX_Probe, S=::Wuxia.Slots, R=::Wuxia.ReadyMoves;
	local expect=function(c,why) { if (!c) throw "roster "+why; };
	local oldAssets="Assets" in ::World ? ::World.Assets : null;
	local oldFlags="Flags" in ::World ? ::World.Flags : null;
	expect(oldAssets==null && oldFlags==null && !::Tactical.isActive(),"refuse active session");
	// A menu has no world map. Supply only the alliance query used by
	// player.onInit to orient the bust. Never create a faction.
	local hasManager="FactionManager" in ::World;
	local manager=hasManager?::World.FactionManager:null;
	if (manager==null)
		::World.FactionManager <- {isAlliedWithPlayer=@(f) f==::Const.Faction.Player};
	local allocated=[];
	local cleanup=function(){
		foreach (rid in allocated) ::World.deleteRoster(rid);
		::World.Assets=oldAssets; ::World.Flags=oldFlags;
		if (hasManager) ::World.FactionManager=manager;
		else ::World.rawdelete("FactionManager");
	};
	local roster=function(id){
		::World.createRoster(id);
		allocated.push(id);
		return ::World.getRoster(id);
	};
	local snapshot=function(a)
	{
		local c=S.getContainer(a), result=[];
		result.push(a.getName()); result.push(a.getBackground().getID());
		result.push(a.getLevel()); result.push(a.getPlaceInFormation()); result.push(a.m.PerkPoints);
		foreach (x in a.m.Talents) result.push(x);
		foreach (x in a.m.Attributes) foreach (n in x) result.push(n);
		foreach (slot in c.m.Slots)
		{
			result.push(slot.ManualID); result.push(slot.Tier);
			result.push(slot.Exp); result.push(slot.IsFragment);
		}
		local keys=[];
		foreach (k,v in c.m.LearnedManuals) keys.push(k);
		keys.sort();
		foreach (k in keys)
		{
			local book=c.m.LearnedManuals[k];
			result.push(k);result.push(book.Tier);result.push(book.Exp);result.push(book.IsFragment);
		}
		result.push(c.m.PendingWashChances);result.push(c.m.MarrowWashCount);
		result.push(c.m.FaceIdx);result.push(c.m.HairIdx);result.push(c.m.BeardIdx);result.push(c.m.ScarIdx);
		result.push(c.m.HairToneIdx);result.push(c.m.BackIdx);
		foreach (slot in [::Const.ItemSlot.Mainhand,::Const.ItemSlot.Offhand,::Const.ItemSlot.Head,
			::Const.ItemSlot.Body,::Const.ItemSlot.Ammo])
		{
			local item=a.getItems().getItemAtSlot(slot);
			result.push(item==null?"":item.getID());
			if (item!=null) { result.push(item.getCondition()); if (slot==::Const.ItemSlot.Ammo) result.push(item.getAmmo()); }
		}
		foreach (s in S.getLoadoutPresets(a))
		{
			result.push(s.saved);result.push(s.label);
			foreach (mid in s.manualIDs) result.push(mid);
		}
		result.push(R.preference(a));
		local skills=[];
		foreach (s in a.getSkills().getAllSkillsOfType(::Const.SkillType.Active))
			if (s.getID().find("actives.wx_")==0) skills.push(s.getID());
		skills.sort();
		result.extend(skills);
		return result;
	};
	local mismatches=[];
	local ready=function(a,id)
	{
		local c=S.getContainer(a), role=id+" level="+a.getLevel();
		local active=R.forActor(a);
		expect(c.m.Slots.len()==7 && active.Visible.len()<=9,"init cap "+role);
		expect(c.m.Slots[0].ManualID!=null && c.m.Slots[1].ManualID!=null,"missing starting discipline "+role);
		local seen={};
		foreach (i,sl in c.m.Slots)
		{
			if (sl.ManualID==null) continue;
			local def=S.getPracticedDef(c,sl);
			expect(S.isSlotUnlocked(a,i) && def!=null && S.isCategoryAllowedInSlot(i,def.Category) &&
				!(sl.ManualID in seen),"sealed start "+role+" "+i);
			seen[sl.ManualID]<-true;
		}
		local def=S.getPracticedDef(c,c.m.Slots[1]);
		local held=a.getItems().getItemAtSlot(::Const.ItemSlot.Mainhand);
		expect(held!=null,"empty hand "+role);
		local ammo=a.getItems().getItemAtSlot(::Const.ItemSlot.Ammo);
		local want=held.getAmmoID(), found=(ammo==null?"":ammo.getID());
		if(want!=found || (ammo!=null && ammo.getAmmo()<=0))
		{
			run.note("mismatch supply "+id+" "+held.getID()+" wants "+want+" got "+found);
			mismatches.push(id);
		}
		if (!::Wuxia.CombatRules.matchesWeapon(held,def.WeaponTypes))
		{
			run.note("mismatch "+id+" "+held.getID()+" "+def.ID);
			mismatches.push(id);
		}
		return seen.len();
	};
	local infusions=function(a)
	{
		local I=::Wuxia.Infusion, M=::Wuxia.Mastery, L=::Wuxia.Library, c=S.getContainer(a);
		local bag=::new("scripts/items/stash_container");
		bag.setResizable(false); bag.resize(5);
		::World.Assets.getStash <- @() bag;
		local set=function(index,id,tier,exp) {
			local sl=c.m.Slots[index];
			sl.ManualID="wx_manual_"+id; sl.Tier=tier; sl.Exp=exp; sl.IsFragment=false;
			c.syncSlotToLearned(index);
		};
		local count=0;
		foreach (key,core in ::Wuxia.Config.ShanHaiCores)
		{
			if (!("Affinity" in core) || core.Affinity!="tactics") continue;
			local item=::new("scripts/items/misc/"+key);
			expect(item.m.CoreID==key,"core definition "+key);
			bag.add(item);
			foreach (row in [[3,"juyiling",100],[3,"jinchan",0],[1,"shanhai_chiyou",180]])
			{
				local i=row[0];
				set(i,row[1],1,0);
				local d=S.getManualDef("wx_manual_"+row[1]);
				local effect=I.itemEffect(item,a,i,d);
				expect(effect.Amount==core.ExpAmount+row[2],"core "+key+" "+row[1]);
				local quote=I.quote(a,i,0,bag), bonus=::Wuxia.Traits.getMasteryBonusMult(a,d);
				expect(quote!=null && quote.confirm && quote.amount+quote.unused==M.applyMasteryBonus(effect.Amount,bonus),"core quote "+key);
			}
			set(3,"juyiling",1,0);
			local q=I.quote(a,3,0,bag);
			expect(!I.claim(a,3,0,bag,q.ticket,false).Ok && bag.getItems()[0]==item,"core consent "+key);
			local receipt=I.claim(a,3,0,bag,q.ticket,true);
			expect(receipt.Ok && receipt.ExpAmount==q.amount && bag.getNumberOfFilledSlots()==0,"core payment "+key);
			expect(!I.claim(a,3,0,bag,q.ticket,true).Ok,"core replay "+key);
			++count;
		}
		expect(count==10,"tactics core coverage "+count);
		run.note("affinity=10 command +100, body +0, unique +180, actual credited and paid once");
		local pid="wx_manual_jichujian";
		local max=S.getManualDef(pid).Levels[2].ExpNeeded;
		set(1,"jichujian",2,max-10);
		local pill=::new("scripts/items/misc/wx_pill_item");
		pill.initPillVariant("wx_pill_ningshen",3,148,"yang");
		bag.add(pill);
		local q=I.quote(a,1,0,bag);
		expect(q.amount==10 && q.unused>0 && q.confirm && !I.claim(a,1,0,bag,q.ticket,false).Ok,"capped quote");
		local display=::Wuxia.UI.buildStashPillsData().pills;
		expect(display.len()==1 && display[0].stashKey==q.key,"UI source identity");
		bag.removeByIndex(0);
		local twin=::new("scripts/items/misc/wx_pill_item");
		twin.initPillVariant("wx_pill_ningshen",3,148,"yang");
		bag.add(twin);
		expect(!I.claim(a,1,0,bag,q.ticket,true).Ok && bag.getItems()[0]==twin,"identical items swapped");
		q=I.quote(a,1,0,bag);
		twin.initPillVariant("wx_pill_ningshen",3,147,"yang");
		expect(!I.claim(a,1,0,bag,q.ticket,true).Ok,"potency changed");
		q=I.quote(a,1,0,bag);
		set(1,"qingfeng",2,max-10);
		expect(!I.claim(a,1,0,bag,q.ticket,true).Ok,"manual changed");
		set(1,"jichujian",2,max-10);
		q=I.quote(a,1,0,bag);
		local paid=I.claim(a,1,0,bag,q.ticket,true);
		expect(paid.Ok && paid.ExpAmount==10 && c.m.Slots[1].Exp==0 && c.m.Slots[1].Tier==3 &&
			bag.getNumberOfFilledSlots()==0 && I.quote(a,1,0,bag)==null,"ten to finish");
		pid="wx_manual_qingfeng";
		set(1,"qingfeng",1,9);
		L.setPageCount(pid,1);
		q=I.quote(a,1,pid,null);
		expect(q.note!="" && q.count==1 && q.confirm && !I.claim(a,1,pid,null,q.ticket,false).Ok,"page consent");
		L.addPages(pid,1);
		expect(!I.claim(a,1,pid,null,q.ticket,true).Ok && L.getPageCount(pid)==2,"stale page count");
		q=I.quote(a,1,pid,null);
		local amount=q.amount;
		c.m.Slots[1].Exp=10;
		expect(!I.claim(a,1,pid,null,q.ticket,true).Ok && L.getPageCount(pid)==2,"stale exp");
		q=I.quote(a,1,pid,null);
		paid=I.claim(a,1,pid,null,q.ticket,true);
		expect(paid.Ok && paid.ExpAmount==amount && !I.claim(a,1,pid,null,q.ticket,true).Ok && L.getPageCount(pid)==1,"page replay");
		c.m.Slots[1].IsFragment=true;
		expect(I.quote(a,1,pid,null)==null && I.quote(a,-1,pid,null)==null,"invalid slot");
		local herbCount=0;
		foreach (hid,def in ::Wuxia.Config.Herbs)
		{
			if (def.Kind!="herb_infuse") continue;
			local herb=::new("scripts/items/misc/wx_herb_base"); herb.initHerb(hid);
			bag.add(herb); set(1,"jichujian",1,0);
			q=I.quote(a,1,0,bag);
			paid=I.claim(a,1,0,bag,q.ticket,true);
			expect(paid.Ok && paid.ExpAmount==q.amount && bag.getNumberOfFilledSlots()==0,"herb "+hid);
			++herbCount;
		}
		expect(herbCount>0,"no herbs");
		run.note("infuse=cap 10, twin, potency, page, target, replay, herbs="+herbCount+" ok");
		// A near-complete or craftable stack must not be silently substituted.
		local target="wx_manual_zixia_gong", full="wx_manual_guiyuan", spare="wx_manual_weiyuan", rare="wx_manual_tianwai";
		L.setPageCount(pid,2);
		L.setPageCount(target,2);
		L.setPageCount(full,3);
		L.setPageCount(spare,4);
		L.setPageCount(rare,4);
		local pv=L.previewWildcardCraft(target);
		expect(pv.ok && pv.spareNeeded==2 && pv.candidates.len()==3 && pv.candidates[0].manualID==spare,"wildcard preview");
		local failCases=[null,[],[[pid,2,1]],[[pid,2,2],[full,3,1]],[[pid,2,1],[pid,2,1]],
			[[target,2,2]],[[rare,4,2]],[[pid,3,1],[full,3,1]],[[pid,2,-2]],[[pid,2,0],[full,3,2]]];
		foreach (bad in failCases) expect(!L.craftManual(target,true,2,bad).Ok,"refuse unsafe pages");
		local choose=[[spare,4,1],[pid,2,1]];
		expect(!L.craftManual(target,true,1,choose).Ok && L.getPageCount(target)==2 &&
			L.getPageCount(pid)==2 && L.getPageCount(full)==3 && L.getPageCount(spare)==4 &&
			L.getPageCount(rare)==4 && L.getManualCount(target)==0,"no partial page debits");
		local oldBatch=L.getSummaryCounts().craftTicket;
		expect(L.craftManual(target,true,2,choose).Ok && !L.craftManual(target,true,2,choose).Ok,"confirm pages once");
		expect(L.getPageCount(spare)==3 && L.getPageCount(full)==3 && L.getPageCount(pid)==1 &&
			L.getManualCount(target)==1 && L.getPageCount(target)==0,"chosen stacks only");
		expect(L.craftAllExact(oldBatch).booksCrafted==0 && L.getPageCount(spare)==3,"stale exact snapshot");
		local newBatch=L.getSummaryCounts().craftTicket;
		expect(L.craftAllExact(newBatch).booksCrafted==2 && L.getPageCount(rare)==4 && L.getPageCount(pid)==1 &&
			L.craftAllExact(newBatch).booksCrafted==0,"exact batch once");
		run.note("bind=explicit 2:1, ten invalid, stale targets, exact batch, replay and rare untouched ok");
		L.invalidateCache();
	};
	local legacy=function(c,version)
	{
		// Construct the historical field order without relying on the current
		// serializer. Leave a sentinel to detect misalignment at the next skill.
		local buf=run.MemoryStream();
		buf.writeBool(false); buf.writeU8(version); buf.writeU8(7);
		foreach (i,slot in c.m.Slots)
		{
			buf.writeString(slot.ManualID);
			buf.writeU8(i==6 ? 1 : slot.Tier);
			buf.writeI32(i==6 ? 33 : slot.Exp);
			buf.writeBool(i==6);
		}
		buf.writeU8(2); buf.writeU16(8);
		buf.writeU8(1); buf.writeString("wx_fixture_used");
		if (version>=2) foreach (v in [3,5,7,9]) buf.writeI8(v);
		if (version>=3)
		{
			buf.writeU16(1); buf.writeString("wx_manual_jichujian");
			buf.writeU8(1); buf.writeI32(18); buf.writeBool(false);
		}
		if (version>=4) { buf.writeI8(3); buf.writeI8(12); }
		buf.writeString("wx_next_skill");
		local dst=::new("scripts/skills/special/wx_martial_container");
		dst.onDeserialize(buf);
		expect(buf.readString()=="wx_next_skill" && buf.pos==buf.buf.len(),"schema cursor "+version);
		expect(dst.m.SchemaVersion==4 && dst.m.Slots.len()==7,"schema version");
		expect(dst.m.PendingWashChances==2 && dst.m.MarrowWashCount==8 &&
			("wx_fixture_used" in dst.m.UsedUniqueEffects),"wash/effect history");
		expect(dst.m.FaceIdx==(version>=2?3:0) && dst.m.HairIdx==(version>=2?5:-1) &&
			dst.m.BeardIdx==(version>=2?7:-1) && dst.m.ScarIdx==(version>=2?9:-1),"face migration");
		expect(dst.m.BackIdx==(version>=4?12:-1) && dst.m.HairToneIdx==(version>=4?3:-1),"back migration");
		foreach (i,old in c.m.Slots)
		{
			local now=dst.m.Slots[i], entry=dst.getLearnedEntry(old.ManualID);
			expect(now.ManualID==old.ManualID && now.Tier==(i==6?1:old.Tier) &&
				now.Exp==(i==6?33:old.Exp) && now.IsFragment==(i==6),"migrate slot "+i);
			expect(entry!=null && entry.Tier==now.Tier && entry.Exp==now.Exp && entry.IsFragment==now.IsFragment,"register "+i);
		}
		expect(dst.hasLearnedManual("wx_manual_jichujian")== (version>=3),"legacy library");
		if (version>=3) expect(dst.getLearnedEntry("wx_manual_jichujian").Exp==18,"legacy library exp");
		return dst;
	};
	local checkCopy=function(src,dest,tag)
	{
		local buf=run.MemoryStream();
		src.onSerialize(buf);
		local before=snapshot(src);
		local copy=dest.create("scripts/entity/tactical/player");
		copy.onDeserialize(buf);
		expect(buf.pos==buf.buf.len(),tag+" unread fields");
		local after=snapshot(copy);
		for(local i=0;i<before.len() && i<after.len();++i)
			expect(before[i]==after[i],tag+" field "+i+" "+before[i]+" -> "+after[i]);
		expect(before.len()==after.len(),tag+" different sizes "+before.len()+" "+after.len());
		expect(S.getContainer(copy).m.Slots.len()==7,tag+" extra slot");
		run.note("character "+tag+" typed="+buf.pos+" fields="+before.len());
		return copy;
	};
	try
	{
		::World.Flags <- ::new("scripts/tools/tag_collection");
		local orig=roster(16994411), copies=roster(16994412);
		local origin=::new("scripts/scenarios/world/wx_jianghu_start");
		local players=[], stash=::new("scripts/items/stash_container"), rep=0, foodSync=false;
		stash.setResizable(false); stash.resize(18);
		::World.Assets <- { m={Money=0,RelationDecayGoodMult=1.0}, getOrigin=@() origin,
			getStash=@() stash, function addBusinessReputation(n) { rep+=n; },
			function updateFood() { foodSync=true; } };
		// Run the public entry, including the inventory and purse *after*
		// party creation. Bind only world data to the private roster.
		local rosterProxy={ function create(path) {
			local player=orig.create(path);
			players.push(player);
			return player;
		}};
		local sandbox={ World={getPlayerRoster=@() rosterProxy, Assets=::World.Assets},
			WX_gatherCompanions=@(make) origin.WX_gatherCompanions(make) };
		origin.onInit.call(sandbox);
		origin.onSpawnAssets.call(sandbox);
		expect(players.len()==5,"start count");
		{
			local supplies=::Wuxia.TravelSupplies, pupil=players[1], name=pupil.getName(), pos=pupil.getPlaceInFormation();
			local pair=[players[0],pupil];
			local line=supplies.company(pair,20,12);
			expect(line.find(name+"能使「起剑」")!=null && line.find("上阵 2 / 12")!=null,"first handoff");
			pupil.setPlaceInFormation(18);
			line=supplies.company(pair,20,12);
			expect(line.find("起剑")==null && line.find("候补 1 人")!=null,"reserve suggestion");
			pupil.setPlaceInFormation(pos);
			expect(supplies.company([pupil],20,12).find("起剑")==null,"solo suggestion");
			local first=pupil.getItems().getItemAtSlot(::Const.ItemSlot.Mainhand);
			pupil.getItems().unequip(first);
			pupil.getSkills().update();
			expect(supplies.company(pair,20,12).find("起剑")==null,"unarmed suggestion");
			local c0=S.getContainer(pupil), agg=::Wuxia.CombatRules.getAggregateFlags(c0);
			local wrong=[{unlocked=true, manualID="wx_manual_jichujian",tier=1,isSealed=false,category="waigong",
				matchesWeapon=false,rawName="基础剑式",weaponLabel="剑"}];
			local note=::Wuxia.UI.buildBuildDiagnostics(pupil,c0,agg,wrong,-1);
			expect(note.len()==1 && note[0].short=="兵器不合" && note[0].detail.find("基础剑式")!=null,"no explanation");
			wrong[0].isSealed=true;
			expect(::Wuxia.UI.buildBuildDiagnostics(pupil,c0,agg,wrong,-1).len()==0,"sealed suggestion");
			pupil.getItems().equip(first);
			pupil.getSkills().update();
			expect(supplies.company(pair,20,12).find(name+"能使「起剑」")!=null,"failed to restore handoff");
			run.note("formation=active reserve solo unarmed restore sealed ok");
		}
		local spare=stash.getItemByID("misc.wx_manual_item");
		expect(spare!=null && stash.getNumberOfFilledSlots()==4 && foodSync && rep==100 &&
			::World.Assets.m.Money==2500 && ::World.Assets.m.RelationDecayGoodMult==0.75,"origin supplies");
		local kind=S.getManualDef(spare.getManualID()).Category;
		expect(kind=="qinggong" || kind=="henglian","wrong spare");
		local meds={}, food=0;
		foreach (it in stash.getItems())
		{
			if (it==null) continue;
			if (it.getID()=="misc.wx_pill_item") meds[it.getPillID()]<-true;
			else if (it!=spare) food=it.getAmount();
		}
		expect("wx_pill_jinchuang" in meds && "wx_pill_huxin" in meds && food==25,"start meds/food");
		run.note("start=onSpawnAssets party=5 money=2500 rep=100 food=25 pills=2 spare="+kind);
		foreach (i,src in players)
		{
			local c=S.getContainer(src);
			expect(ready(src,"start."+i)==2,"starter double");
			c.m.Slots[1].Exp=17+i;
			c.syncSlotToLearned(1);
			expect(S.saveLoadoutPreset(src,0,"初走江湖").Ok,"save starter");
			local copy=checkCopy(src,copies,"beginner"+i);
			if (i==1) expect(copy.getSkills().hasSkill("actives.wx_sword_combo"),"missing first form");
		}
		// Same builder and native character class. Restrict the data, not the RNG:
		// every one of the 2^5 combinations should start with usable manuals.
		for(local mask=0;mask<32;++mask)
		{
			local kit=origin.WX_starterKit();
			local r=roster(16994461+mask);
			local team=[];
			foreach(i,entry in kit)
			{
				expect(entry.Wpns.len()==2,"update kit coverage");
				entry.Wpns=[entry.Wpns[(mask>>i)&1]];
			}
			local bound={Const=::Const,Time=::Time,WX_starterKit=@() kit};
			origin.WX_gatherCompanions.call(bound,function(i){
				local bro=r.create("scripts/entity/tactical/player");
				team.push(bro);
				return bro;
			});
			local names={}, places={};
			expect(team.len()==5,"incomplete alternate roster");
			foreach(i,bro in team)
			{
				local id="kit"+mask+"."+i;
				expect(ready(bro,id)==2,"kit books "+id);
				expect(!(bro.getName() in names) && !(bro.getPlaceInFormation() in places),"duplicate "+id);
				names[bro.getName()]<-true; places[bro.getPlaceInFormation()]<-true;
				local selected=kit[i].Wpns[0], items=bro.getItems();
				local wanted=::new("scripts/items/"+selected[0]).getID();
				local off=items.getItemAtSlot(::Const.ItemSlot.Offhand);
				expect(items.getItemAtSlot(::Const.ItemSlot.Mainhand).getID()==wanted,"wrong kit "+id);
				expect(selected[1]==null ? off==null : (off!=null && off.getID()==::new("scripts/items/"+selected[1]).getID()),"offhand "+id);
				if(i==1) expect(bro.getSkills().hasSkill("actives.wx_sword_combo"),"absent form "+id);
			}
			::World.deleteRoster(allocated.pop());
		}
		run.note("kits=32 people=160 mismatches="+mismatches.len());
		local a=players[1], c=S.getContainer(a);
		c.initEmptySlots(); c.syncGrantedSkills(); a.m.Level=11;
		foreach (i,id in ["taixu","tianwai","lingbo","juyiling","taiji_zhenjian","wanjian_guizong","gufeng"])
		{
			expect(S.equipManual(a,i,"wx_manual_"+id).Ok,"prepare "+id);
			c.m.Slots[i].Tier=3;
			c.syncSlotToLearned(i);
		}
		c.m.PendingWashChances=2; c.m.MarrowWashCount=8;
		c.syncGrantedSkills(); a.getSkills().update();
		local plan=R.forActor(a), keys=[];
		expect(plan.Moves.len()>plan.Slots && plan.Slots>0,"crowded bar");
		for(local i=plan.Moves.len()-1;keys.len()<plan.Slots;--i) keys.push(plan.Moves[i]);
		expect(R.set(a,plan.Token,keys).Ok,"set reverse move order");
		expect(!R.set(a,plan.Token,keys).Ok,"old preference ticket");
		expect(S.saveLoadoutPreset(a,1,"渡江").Ok,"save loadout");
		local saved=checkCopy(a,copies,"level11");
		local original=R.preference(saved);
		expect(original!="" && S.getContainer(saved).getLearnedEntry("wx_manual_jichujian").Exp==18,"old book");
		saved.getFlags().set(R.Flag,"");
		local restored=S.applyLoadoutPreset(saved,1);
		expect(restored.Ok && R.preference(saved)==original,"move-only preset restore");
		local sample=checkCopy(saved,copies,"restored");
		expect(R.preference(sample)==original && sample.getFlags().get("wx_preset_moves_1")==original,"move flags");
		local cc=S.getContainer(sample), flags=sample.getFlags();
		for (local v=1;v<=4;++v) legacy(cc,v);
		local old=legacy(cc,3);
		old.m.Slots[5].ManualID="wx_manual_tuna"; old.m.Slots[6].ManualID="wx_manual_guiyuan";
		old.ensureSlotsRegisteredInLearned();
		expect(S.getPracticedDef(old,old.m.Slots[6])==null && old.getLearnedEntry("wx_manual_guiyuan").Exp==33,"suspend extra");
		old.m.Slots[5].ManualID=null;
		expect(S.getPracticedDef(old,old.m.Slots[6])!=null,"reopen extra");
		run.note("schemas=1..4 migrated, 7 slots, fragment, visuals, cursor, learned and old extra limit ok");
		foreach (id in ["tuna","guiyuan","jianbu","shenxing_baibian"])
			if (!cc.hasLearnedManual("wx_manual_"+id))
				expect(S.learnManual(sample,"wx_manual_"+id).Ok,"learn "+id);
		local current=S.currentLoadout(cc);
		flags.set("wx_wangchen_grace",true);
		flags.set("wx_preset_moves_2","");
		local cases=["wx_manual_missing|wx_manual_tianwai","||||||",current+"|wx_manual_tuna",
			"wx_manual_taixu|wx_manual_taixu","wx_manual_jichujian","wx_manual_songtao",
			"wx_manual_taixu|||||wx_manual_tuna|wx_manual_guiyuan",
			"||wx_manual_lingbo|||wx_manual_jianbu|wx_manual_shenxing_baibian"];
		foreach (i,raw in cases)
		{
			flags.set("wx_preset_2",raw);
			local warn=S.getLoadoutPresets(sample)[2].warning;
			expect(warn!="" && !S.applyLoadoutPreset(sample,2,true).Ok,"malformed "+i);
			expect(S.currentLoadout(cc)==current && flags.get("wx_wangchen_grace") && R.preference(sample)==original,"invalid modified "+i);
		}
		players[0].getFlags().set("wx_preset_2","||wx_manual_lingbo");
		expect(!S.applyLoadoutPreset(players[0],2,true).Ok,"locked slot");
		local stale=S.getLoadoutPresets(sample)[2].token;
		flags.set("wx_preset_2","wx_manual_taixu|wx_manual_jichujian");
		expect(!S.saveLoadoutPreset(sample,2,"",stale).Ok && !S.applyLoadoutPreset(sample,2,true,stale).Ok,"stale");
		local token=S.getLoadoutPresets(sample)[2].token;
		local shortPlan=S.applyLoadoutPreset(sample,2,true,token);
		expect(shortPlan.Ok && shortPlan.UsedWangchen && shortPlan.ChangedCount==1 &&
			cc.m.Slots[1].Exp==18 && cc.m.Slots[6].ManualID=="wx_manual_gufeng" && !flags.get("wx_wangchen_grace"),"short plan");
		expect(!S.applyLoadoutPreset(sample,2,true,token).Ok,"replay");
		flags.set("wx_preset_2","wx_manual_taixu|");
		local preview=S.applyLoadoutPreset(sample,2,false);
		expect(!preview.Ok && preview.NeedsConfirm && cc.m.Slots[1].Exp==18,"empty requires confirmation");
		flags.set("wx_wangchen_grace",true);
		expect(S.applyLoadoutPreset(sample,2,true).Ok && cc.m.Slots[1].ManualID==null,"explicit empty");
		flags.set("wx_wangchen_grace",true);
		local addOnly=S.applyLoadoutPreset(sample,1);
		expect(addOnly.Ok && !addOnly.UsedWangchen && flags.get("wx_wangchen_grace") &&
			S.currentLoadout(cc)==current && R.preference(sample)==original,"fill only");
		infusions(sample);
		local casesOrigins=[
			["blood_remnant",3,1900,120,4],["shaolin_monks",3,2000,120,4],
			["wudu_healer",4,2200,100,12],["frontier_veterans",4,2200,150,1],
			["lone_sword",1,0,220,6]
		];
		foreach (index,entry in casesOrigins)
		{
			local id=entry[0];
			origin=::new("scripts/scenarios/world/wx_origin_"+id);
			orig=roster(16994421+2*index);
			local dest=roster(16994422+2*index);
			players=[]; rep=0; foodSync=false;
			::World.Flags=::new("scripts/tools/tag_collection");
			stash=::new("scripts/items/stash_container");
			stash.setResizable(false); stash.resize(27);
			::World.Assets.m={Money=0,ArmorParts=0,Ammo=0,Medicine=0,BrothersMax=20,BuyPriceMult=1.0,
				HitpointsPerHourMult=1.0,DailyWageMult=1.0,RepairSpeedMult=1.0,SellPriceMult=1.0,MoralReputation=50.0};
			::World.Assets.getStash = @() stash;
			local env={Const=::Const,Time=::Time,World=sandbox.World,
				WX_RollStartingTalents=@(t) origin.WX_RollStartingTalents(t),
				WX_RollStartingTiers=@(f,m) origin.WX_RollStartingTiers(f,m)};
			origin.onSpawnAssets.call(env);
			origin.onInit.call(env);
			local initial=::World.Assets.m, saved=clone initial;
			expect(initial.MoralReputation==(id=="shaolin_monks"?72.0:(id=="blood_remnant"?20.0:50.0)),"initial reputation "+id);
			foreach(moral in [0.0,13.5,34.0,59.0,82.5,100.0])
			{
				::World.Assets.m=clone saved;
				::World.Assets.m.MoralReputation=moral;
				origin.onInit.call(env);
				expect(::World.Assets.m.MoralReputation==moral,"restored reputation "+id);
			}
			::World.Assets.m=initial;
			local cash=::World.Assets.m.Money;
			run.note("origin="+id+" party="+players.len()+" money="+cash+" rep="+rep+" stash="+stash.getNumberOfFilledSlots());
			expect(players.len()==entry[1] && rep==entry[3] && foodSync,"origin party "+id);
			expect(entry[2]==0 ? (cash>=2100 && cash<=2500) : cash==entry[2],"origin money "+id);
			expect(stash.getNumberOfFilledSlots()==entry[4],"supply count "+id);
			expect(!::Wuxia.Backgrounds.SuppressAutoAssign,"background leak "+id);
			local names={}, places={};
			foreach (i,src in players)
			{
				expect(!(src.getName() in names) && !(src.getPlaceInFormation() in places),"duplicate name/place "+id);
				names[src.getName()]<-true; places[src.getPlaceInFormation()]<-true;
				local label=id+"."+i;
				expect(ready(src,label)==(id=="lone_sword"?4:2),"manual count "+label);
				checkCopy(src,dest,label);
			}
		}
		expect(mismatches.len()==0,"starting mismatches "+mismatches.len());
		// Unscripted recruits use the normal player hook. Exercise every mapped
		// ID represented by a base script in the installed game and its variants.
		local rows=[], roles=[], info=[0,0,0], issues=[], noHand=0;
		foreach(id,entry in ::Wuxia.Config.Backgrounds)
		{
			local key=id.slice("background.".len());
			if(key=="converted_crusader" || key=="beast_hunter" || key=="oathtaker") continue;
			roles.push(key);
		}
		roles.sort();
		foreach(key in roles)
		{
			if(key=="companion") {foreach(v in ["1h","2h","ranged"]) rows.push([key,key+"_"+v]);}
			else rows.push([key,key=="beast_slayer"?"beast_hunter":key]);
		}
		foreach(key in ["beggar","butcher","caravan_hand","cripple","daytaler","eunuch","executioner","fisherman",
			"gambler","historian","peddler","servant","shepherd","slave","tailor","thief"])
			rows.push([key,key+"_southern"]);
		rows.push(["slave","slave_barbarian"]);
		local bad=function(k,why){ issues.push(k); run.note("recruit conflict "+k+" "+why); };
		local recruits=roster(16994521), saveTo=roster(16994522);
		local configs=::Wuxia.Config.Manuals;
		foreach(id,entry in ::Wuxia.Config.Backgrounds)
			foreach (field,q in {CommonPool="common",SectPool="sect"})
				if(field in entry)
					foreach(mid in entry[field])
						if(!(mid in configs) || configs[mid].Quality!=q || (configs[mid].Category!="waigong" && configs[mid].Category!="neigong"))
							bad(id,field+" "+mid);
		local roundTrips=0;
		foreach(i,row in rows)
		{
			local id="background."+row[0], k=row[1];
			local person=recruits.create("scripts/entity/tactical/player");
			person.setStartValuesEx([k+"_background"]);
			local bg=person.getBackground(), c=S.getContainer(person);
			local expectBG=::Wuxia.Config.Backgrounds[id], tier=expectBG.Tier, count=0, sect=0;
			local held=person.getItems().getItemAtSlot(::Const.ItemSlot.Mainhand);
			if(bg.getID()!=id || bg.getName()!=expectBG.Name) bad(k,"name or id: "+bg.getID()+" "+bg.getName());
			foreach(index,slot in c.m.Slots)
			{
				if(slot.ManualID==null) continue;
				local book=S.getPracticedDef(c,slot);
				if(book==null || slot.Tier!=1 || slot.Exp!=0 || !(slot.ManualID in c.m.LearnedManuals) ||
					!S.isCategoryAllowedInSlot(index,book.Category) || index>1)
				{bad(k,"slot "+index+" "+slot.ManualID); continue;}
				count++;
				if(book.Quality=="sect") sect++;
				else if(book.Quality!="common") bad(k,"wrong quality "+book.ID);
				if(book.Category=="waigong" && held!=null && !::Wuxia.CombatRules.matchesWeapon(held,book.WeaponTypes))
					bad(k,"mismatch "+held.getID()+" "+book.ID);
				if(book.Category=="waigong" && held==null) {
					run.note("unarmed recruit "+k+" "+book.ID);
					if(tier==1) bad(k,"unarmed common");
					++noHand;
				}
				if(bg.m.Description.find("《"+book.Name+"》")==null) bad(k,"missing bio "+book.ID);
			}
			if(count!=tier || sect!=(tier==2?1:0)) bad(k,"wanted "+tier+" got "+count+" sect "+sect);
			if(::Wuxia.Backgrounds.assignStarterManuals(person).len()!=0) bad(k,"double grant");
			if(info[tier]<2)
			{
				local restored=checkCopy(person,saveTo,"hire."+k);
				if(restored.getBackground().getID()!=id) bad(k,"restored ID");
				++roundTrips;
			}
			info[tier]++;
		}
		run.note("recruits="+rows.len()+" ids="+roles.len()+" tiers="+info[0]+"/"+info[1]+"/"+info[2]+" empty="+noHand+" restored="+roundTrips+" issues="+issues.len());
		// Deterministically replay bad pool rows introduced by earlier releases.
		foreach(row in [["anatomist","xiushou",3],["belly_dancer","jianbu",2],["belly_dancer","xiushou",3]])
		{
			local key=row[0], mid="wx_manual_"+row[1], idx=row[2];
			local config=::Wuxia.Config.Backgrounds["background."+key], old=config.CommonPool;
			local person=recruits.create("scripts/entity/tactical/player");
			config.CommonPool=[mid];
			try { person.setStartValuesEx([key+"_background"]); }
			catch(err) {config.CommonPool=old; throw err;}
			config.CommonPool=old;
			local group=S.getContainer(person);
			if(group.m.Slots[1].ManualID!=null || group.m.Slots[0].ManualID==null ||
				!S.isCategoryAllowedInSlot(0,S.getManualDef(group.m.Slots[0].ManualID).Category))
				bad(key,"old pool allowed "+mid);
			foreach(mode in ["locked","free","taken","same"])
			{
				person.m.Level=mode=="locked"?1:5;
				group.initEmptySlots(); group.m.LearnedManuals={};
				local slot=group.m.Slots[1];
				slot.ManualID=mid; slot.Tier=2; slot.Exp=41;
				group.syncSlotToLearned(1);
				local alt=idx==2?"wx_manual_lingbo":"wx_manual_tiebushan";
				if(mode=="taken" || mode=="same")
				{
					local occupied=group.m.Slots[idx];
					occupied.ManualID=mode=="same"?mid:alt; occupied.Tier=1; occupied.Exp=16;
				}
				group.syncGrantedSkills(); person.getSkills().update();
				local saved=run.MemoryStream();
				person.onSerialize(saved);
				local restored=saveTo.create("scripts/entity/tactical/player");
				restored.onDeserialize(saved);
				local rc=S.getContainer(restored), entry=rc.getLearnedEntry(mid), correct=rc.m.Slots[idx];
				if(rc.m.Slots[1].ManualID!=null || entry==null || entry.Tier!=2 || entry.Exp!=41 ||
					((mode=="free" || mode=="same") && (correct.ManualID!=mid || correct.Tier!=2 || correct.Exp!=41)) ||
					(mode=="taken" && (correct.ManualID!=alt || correct.Exp!=16)) || (mode=="locked" && correct.ManualID!=null))
					bad(key,"old slot "+mode+" "+mid);
				else checkCopy(restored,recruits,"migrate."+key+"."+row[1]+"."+mode);
			}
		}
		run.note("repair old pools=3 save cases=12 issues="+issues.len());
		expect(issues.len()==0,"recruit errors "+issues.len());
		run.note("origins=6 starters=20 inventory and full character round trips ok");
		origin=::new("scripts/scenarios/world/wx_jianghu_start");
		local study=recruits.create("scripts/entity/tactical/player");
		study.setStartValuesEx(["farmhand_background"],false);
		study.m.Level=11;
		local b=S.getContainer(study), teach=::Wuxia.Mastery;
		::Wuxia.Backgrounds.fitOriginKit(study,"weapons/shortsword");
		foreach(pos,id in {[0]="tuna",[1]="jichujian",[4]="luohan",[5]="xingqi"})
			expect(S.equipManual(study,pos,"wx_manual_"+id).Ok,"learn "+id);
		for(local idx=1;idx<=6;++idx)
		{
			local id="wx_travel_coat_"+idx;
			study.m.WX_TrialCoat <- idx;
			::Wuxia.Appearance.refreshActorSprites(study);
			expect(study.getSprite("body").getBrush().Name==id && ::Wuxia.Appearance.brushExists(id+"_dead"),"travel coat "+idx);
			study.setHitpointsPct(0.2);
			local injury=study.getSprite("injury_body");
			expect(injury.HasBrush && injury.getBrush().Name==id+"_injured","travel injury "+idx);
			study.setHitpointsPct(1.0);
			expect(!injury.Visible,"travel healed "+idx);
		}
		delete study.m.WX_TrialCoat;
		::Wuxia.Appearance.refreshActorSprites(study);
		for(local i=49;i<=57;++i)
			foreach(suffix in ["", "_injured", "_dead"])
				expect(::Wuxia.Appearance.brushExists("wx_head_"+i+suffix),"face "+i+suffix);
		run.note("coats=6 faces=9 healthy, 20% HP, healed and fallen ok");
		local baseXP=teach.computeBaseBattleExp(study);
		teach.resetBattleSkillUses(study);
		teach.recordSkillUse(study,"actives.wx_meditate");
		teach.recordSkillUse(study,"actives.wx_sword_combo");
		teach.awardPostBattleExp(study);
		run.note("practice baseXP="+baseXP+" inner="+b.m.Slots[0].Exp+" sword="+b.m.Slots[1].Exp+" inactive="+b.m.Slots[4].Exp+" shared="+b.m.Slots[5].Exp);
		expect(b.m.Slots[0].Exp==baseXP+12 && b.m.Slots[1].Exp==baseXP+12 &&
			b.m.Slots[4].Exp==0 && b.m.Slots[5].Exp==baseXP,"practice mismatch or double credit");
		local last=@(i) teach.lastPractice(study,b.m.Slots[i].ManualID);
		expect(last(0).find("含出招加成")!=null && last(1).find("+"+(baseXP+12))!=null &&
			last(4).find("未得")!=null && last(5).find("粗浅吐纳")!=null,"practice receipt");
		teach.awardPostBattleExp(study);
		expect(b.m.Slots[0].Exp==baseXP+12 && b.m.Slots[5].Exp==baseXP,"duplicate result");
		teach.resetBattleSkillUses(study);
		::Wuxia.Backgrounds.fitOriginKit(study,"weapons/wx_fist_wraps");
		teach.recordSkillUse(study,"actives.punch",true);
		::Wuxia.Backgrounds.fitOriginKit(study,"weapons/shortsword");
		teach.awardPostBattleExp(study);
		expect(b.m.Slots[4].Exp==baseXP,"used then switched");
		teach.resetBattleSkillUses(study);
		::Wuxia.Backgrounds.fitOriginKit(study,"weapons/wx_fist_wraps");
		teach.recordSkillUse(study,"actives.wx_meditate");
		teach.awardPostBattleExp(study);
		expect(b.m.Slots[4].Exp==baseXP,"late unevidenced swap");
		run.note("practice shared once, result once, real switch and idle switch ok");
		run.note("party=5 first skill, learned book, two presets, 7 slots, move-only, 9 invalid, stale, short, grace ok");
	}
	catch(e)
	{
		cleanup();
		run.fail(e);
		throw e;
	}
	cleanup();
};
