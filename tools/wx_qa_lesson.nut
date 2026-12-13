// An optional town leg for a disposable campaign. Pick from the actual tavern
// directory after recruitment. Check the UI quote, every manual, and retries.
attendLesson=function(panel,fast)
{
	local inn=panel.getTavernDialogModule(), S=::Wuxia.SectRelations;
	local data=inn.onWXGetSectRelations();
	if(!data.ok || !data.inTown || data.inSanctum || data.townSeatedCount<1) throw "empty tavern";
	local seat=null;
	foreach(item in data.sects)
		if(item.isSeatedInTown && item.sparCd==0 && (seat==null || item.id<seat.id)) seat=item;
	if(seat==null) throw "no seated visitor";
	local sid=seat.id, price=data.money, meeting=S.resolveActiveMeeting(sid);
	if(!meeting.Ok || meeting.AtSanctum || inn.WX_queryLessons([sid,"empower"]).ok) throw "wrong venue";
	local menu=inn.WX_queryLessons([sid,"spar"]);
	if(!menu.ok || !menu.students.len()) throw "missing spar candidates";
	local student=menu.students[0];
	foreach(k in menu.students)
		if(fast ? k.chance>student.chance : k.chance<student.chance) student=k;
	local book=student.books.top();
	local target=S.lessonChoices(sid,"spar",meeting,book.ticket);
	if(!target.ok || target.Actor.getName()!=student.name || target.Def.Name!=book.name) throw "quote mismatch";
	local list=[], roster=::World.getPlayerRoster().getAll();
	foreach(bro in roster)
	{
		local c=::Wuxia.Slots.getContainer(bro);
		if(c==null) continue;
		foreach(i,slot in c.m.Slots)
		{
			if(slot==null || slot.ManualID==null || slot.Tier<=0 || slot.IsFragment) continue;
			local amount=slot.Exp, def=::Wuxia.Slots.getManualDef(slot.ManualID);
			for(local j=1;j<slot.Tier;++j) amount+=def.Levels[j].ExpNeeded;
			list.push({bro=bro, i=i, def=def, id=slot.ManualID, was=amount, chosen=bro.getID()==target.Actor.getID() && i==target.Slot});
		}
	}
	local assertChange=function(increase)
	{
		local changed=0;
		foreach(item in list)
		{
			local slot=::Wuxia.Slots.getContainer(item.bro).m.Slots[item.i];
			if(slot.ManualID!=item.id) throw "changed manual";
			local amount=slot.Exp;
			for(local j=1;j<slot.Tier;++j) amount+=item.def.Levels[j].ExpNeeded;
			if(amount!=item.was+(item.chosen ? increase : 0)) throw "wrong student or exp";
			if(item.chosen) ++changed;
		}
		if(changed!=1 || price!=::World.Assets.getMoney()) throw "ambiguous training or fee";
	};
	if(inn.onWXTeaHouseSpar([sid,"spar",book.ticket+"/stale"]).ok || S.getTeaCooldownLeft("spar",sid,5)!=0)
		throw "stale quote redeemed";
	assertChange(0);
	local args=[sid,"spar",book.ticket], result=inn.onWXTeaHouseSpar(args);
	if(!result.ok || !("wxShowcase" in result)) throw "lesson failed";
	local feedback=result.wxShowcase, won=feedback.strongWin;
	local gained=won ? book.winExp : book.studyExp, friendship=won ? menu.winRelation : menu.studyRelation;
	local reported=null;
	foreach(item in result.sects) if(item.id==sid) reported=item;
	if(reported==null || !reported.isSeatedInTown || reported.sparCd!=5 || reported.relation-seat.relation!=friendship ||
		feedback.expGain!=gained || feedback.relGain!=friendship || feedback.broName!=student.name || feedback.manualName!=book.name ||
		(won && student.chance==0) || (!won && student.chance==100))
		throw "tavern receipt";
	assertChange(gained);
	if(inn.onWXTeaHouseSpar(args).ok || S.getRelation(sid)!=reported.relation || S.getTeaCooldownLeft("spar",sid,5)!=5)
		throw "duplicate training";
	assertChange(gained);
	plan.note("lesson=ok seated="+data.townSeatedCount+" eligible="+menu.students.len()+" checked="+list.len()+
		" pick="+(fast?"strong":"weak")+" chance="+student.chance+" won="+won+" exp="+gained+
		" relation="+friendship+" cd="+reported.sparCd+" cost=0 rejected=2");
	inn.onLeaveButtonPressed();
};
