// Isolated receipt fixture. Use a real new campaign, its starting roster,
// the original asset caps and actual event screens. Only here do we set
// the near-full quantities or a deliberately empty purse.
visit=function(state)
{
	local world=::World, a=world.Assets, E=::Wuxia.Events, S=::Wuxia.SectRelations;
	local rt=getroottable();
	if(!rt.rawin("updateAchievement")) throw "achievement isolation";
	rt.rawset("updateAchievement",function(...){});
	local caps=::Const.Difficulty.MaxResources[a.getEconomicDifficulty()];
	local tools=caps.ArmorParts+a.m.ArmorPartsMaxAdditional;
	local meds=caps.Medicine+a.m.MedicineMaxAdditional;
	local ammo=caps.Ammo+a.m.AmmoMaxAdditional, funds=a.getMoney();
	a.setArmorParts(tools-1);
	a.setMedicine(meds);
	a.setAmmo(ammo-3);
	local scene=function(event,key){
		foreach(screen in event.m.Screens) if(screen.ID==key)
		{
			screen.start(event);
			return screen;
		}
		throw "missing scene "+key;
	};
	local vendor=null, offer=null, seen=0, shortfall=0;
	foreach(row in [
		["bg_anatomist_venom",1,"SafeRefine","伤药已满",160],
		["camp_tailor_lining",0,"Reinforce","器械+1封顶",120],
		["crisis_sanctum_aid",0,"FullAid","器械-10、伤药-5",350],
		["road_escort_campfire",1,"TradeSupplies","器械+1封顶、弹药+3封顶",60],
		["road_starving_refugees",1,"HireHands","器械+1封顶、伤药已满",50],
		["road_wandering_blacksmith",0,"BuyTools","器械+1封顶、弹药+3封顶",85],
		["sect_tangmen_peddler",0,"BuyKit","器械+1封顶、弹药+3封顶",240]
	])
	{
		local event=::new("scripts/events/events/wx_event_"+row[0]);
		if(row[2]=="BuyKit")
		{
			vendor=event;
			event.m.SectID="shenji";
			local sign=scene(event,"A").Options[0].Text;
			if(sign.find(::Wuxia.Config.Sects.shenji.Name)==null) throw "wrong workshop";
			event.m.SectID="tangmen";
		}
		local screen=scene(event,"A"), option=screen.Options[row[1]];
		if(option.Text.find(row[3])==null || option.Text.find(row[4].tostring())==null ||
			option.getResult(event)!=row[2]) throw "price "+row[0]+" "+option.Text;
		if(row[2]=="BuyKit")
		{
			if(option.Text.find(::Wuxia.Config.Sects.tangmen.Name)==null) throw "wrong vendor";
			offer=option;
		}
		if(row[2]=="TradeSupplies" || row[2]=="BuyTools")
		{
			a.addMoney(-funds);
			local free=scene(event,"A").Options;
			if(free.len()!=1 || free[0].getResult(event)!=(row[2]=="BuyTools"?"ChatOnly":"ShareCamp"))
				throw "poor choice";
			a.addMoney(funds);
			++shortfall;
		}
		++seen;
	}
	if(a.getMoney()!=funds || a.getAmmo()!=ammo-3 || a.getArmorParts()!=tools-1 || a.getMedicine()!=meds)
		throw "offer changed inventory";
	local standing=S.getRelation("tangmen"), receipt=scene(vendor,offer.getResult(vendor)).List;
	local earned=S.getRelation("tangmen")-standing;
	if(a.getMoney()!=funds-240 || a.getArmorParts()!=tools || a.getAmmo()!=ammo || earned!=11 ||
		receipt.len()!=4 || receipt[0].text.find("支出 240 银两")==null ||
		receipt[1].text.find("获得 1 修甲器械")==null || receipt[1].text.find("余下 13 未入库")==null ||
		receipt[2].text.find("获得 3 箭矢弹药")==null || receipt[2].text.find("余下 32 未入库")==null ||
		receipt[3].text.find("+11（")==null) throw "vendor settlement";
	local full=scene(vendor,"A").Options[0].Text;
	if(full.find("器械已满、弹药已满")==null) throw "full kit";
	local count=0, books=0, room=function(){
		local total=0;
		count=0;
		books=0;
		foreach(bro in E.getAliveBros())
		{
			local c=::Wuxia.Slots.getContainer(bro), n=books;
			foreach(slot in c.m.Slots)
			{
				if(slot.ManualID==null || slot.Tier<=0 || slot.IsFragment) continue;
				local def=::Wuxia.Slots.getPracticedDef(c,slot);
				if(def==null) continue;
				local left=::Wuxia.Mastery.remainingLessonExp(slot,def);
				if(left>0) {total+=left; ++books;}
			}
			if(books>n) ++count;
		}
		return total;
	};
	local list=[], before=room(), people=count, eligible=books;
	E.addCompanyMastery(35,list);
	local xp=before-room();
	if(!people || !eligible || xp<=0 || list.len()!=1 ||
		list[0].text.find(people+" 人的 "+eligible+" 门功法共得火候 +"+xp)==null)
		throw "party award";
	plan.note("receipts=ok prices="+seen+" poor="+shortfall+" cost="+(funds-a.getMoney())+
		" tools=1 ammo=3 standing="+earned+" people="+people+" books="+eligible+" exp="+xp);
	plan.inspected=true;
	state.exitGame();
};
