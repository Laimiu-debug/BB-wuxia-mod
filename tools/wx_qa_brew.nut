// Included only in the private menu runner. Uses real stash, flags and items.
::Wuxia.WX_Probe.Brew <- function()
{
	local run = ::Wuxia.WX_Probe, A = ::Wuxia.Alchemy, C = A.Cabinet;
	local expect = function(ok, why) { if (!ok) throw "cauldron " + why; };
	local oldAssets = ("Assets" in ::World) ? ::World.Assets : null;
	local oldFlags = ("Flags" in ::World) ? ::World.Flags : null;
	expect(oldAssets == null && oldFlags == null, "refuse campaign");
	local wallet = 6000, bag = null;
	local clear = function() {
		bag = ::new("scripts/items/stash_container");
		bag.setResizable(false);
		bag.resize(3);
		wallet = 6000;
		::World.Flags <- ::new("scripts/tools/tag_collection");
	};
	clear();
	::World.Assets <- {getStash=@() bag, getMoney=@() wallet,
		function addMoney(n){wallet += n;}, getOrigin=@() null};
	local expectStock = function(key,n) { expect(C.getCount(key)==n, "stock "+key+" expected "+n); };
	local stock = function(meta) {
		C.addCount(meta.Key,1,meta.Script,meta.SubID);
	};
	local exercise = function(id,keys,mode,expected,trial) {
		local price = A.quoteBrew(id,keys,mode);
		expect(price.ok, id+" "+mode+" "+("reason" in price ? price.reason : "no price"));
		expect(!("PillID" in price) && !("MatchedID" in price) && price.remedy==trial, "blind quote");
		if (expected > 0) expect(price.silverCost==expected,id+" price "+price.silverCost+" vs "+expected);
		local before = wallet;
		local out = A.redeemBrew(id,keys,mode,price.ticket);
		expect(out.Ok,id+" "+("Reason" in out ? out.Reason : "no product"));
		expect(before-wallet==price.silverCost && out.SilverCost==price.silverCost, "receipt "+id);
		foreach (key in keys) if (key!="") expectStock(key,0);
		expect(!A.redeemBrew(id,keys,mode,price.ticket).Ok && wallet==before-price.silverCost,"replay");
		local lost = ("IsTribulation" in out && out.IsTribulation);
		local count = lost ? 1 : (price.baseYield + (out.IsCrit ? 1 : 0));
		expect(bag.getNumberOfFilledSlots()==count && out.Items.len()==count,"stored count "+id);
		if (lost) expect(price.tribulationPct>0 && out.PillID=="wx_tact_danjiesan","unexpected loss");
		else foreach (p in bag.getItems())
		{
			if (p==null) continue;
			local tier = p.getPillGrade()-1, pct = p.getPotencyPct(), band = price.ranges[tier];
			expect(price.gradeChances[tier]>0 && pct>=band[0] && pct<=band[1], "grade "+id);
		}
		return lost;
	};
	try
	{
		local horn=A.classifyItem(::new("scripts/items/misc/ghoul_horn_item"));
		local silk=A.classifyItem(::new("scripts/items/misc/spider_silk_item"));
		local keys=[horn.Key,silk.Key,""];
		local jc="f_jinchuang";
		stock(horn); stock(silk);
		local p=A.quoteBrew(jc,keys,"gentle");
		expect(p.ok && p.silverCost==72,"gentle fee");
		expect(!A.redeemBrew(jc,keys,"fierce",p.ticket).Ok && wallet==6000,"fire changed");
		p=A.quoteBrew(jc,keys,"gentle");
		stock(horn);
		expect(!A.redeemBrew(jc,keys,"gentle",p.ticket).Ok && wallet==6000,"extra stock");
		expectStock(horn.Key,2); expectStock(silk.Key,1);
		C.setCount(horn.Key,1);
		expect(!A.quoteBrew("free",[silk.Key,silk.Key,""],"gentle").ok,"same silk twice");
		p=A.quoteBrew(jc,keys,"gentle");
		local newer=A.quoteBrew(jc,keys,"balanced");
		expect(!A.redeemBrew(jc,keys,"gentle",p.ticket).Ok && wallet==6000,"late response");
		wallet=79;
		expect(!A.redeemBrew(jc,keys,"balanced",newer.ticket).Ok && wallet==79,"short money");
		wallet=6000;
		exercise("free",keys,"balanced",80,false);
		foreach (fire in ["gentle","balanced","fierce"])
		{
			clear(); stock(silk); stock(silk);
			exercise("free",[silk.Key,silk.Key,""],fire,146,true);
		}
		// One cabinet material and one loose item. Fail while adding product 2.
		foreach (compact in [false,true])
		{
			clear(); stock(horn);
			local original=::new("scripts/items/misc/spider_silk_item");
			if (compact) { bag.resize(0); bag.setResizable(true); }
			bag.add(original);
			local plan={Plan=A.planBrewPayment(keys,{ [horn.Key]={CabinetCount=1,StashIndices=[]},
				[silk.Key]={CabinetCount=0,StashIndices=[0]} },bag), Stash=bag, Preview={SilverCost=80}};
			// The fake receiving side fails after the first successful native insert.
			local calls=0;
			plan.Stash={getItems=@() bag.getItems(),isResizable=@() bag.isResizable(),
				insert=@(p,i) bag.insert(p,i),removeByIndex=@(i) bag.removeByIndex(i),
				function add(p){ ++calls; return calls==1?bag.add(p):null; }};
			local f=::new("scripts/items/misc/ghoul_horn_item");
			expect(!A.deliverBrew(plan,[f,f]),"rollback trigger");
			expect(calls==2 && wallet==6000 && bag.getItems()[0]==original && bag.getNumberOfFilledSlots()==1,"rollback identity");
			expectStock(horn.Key,1);
			exercise(jc,keys,"balanced",80,false);
		}
		run.note("brew stale/fire/stock/funds/replay/rollback ok, 3x146 remedy, fixed and resizable mixed 80");
		clear();
		local pool=[horn,silk], best={}, slots={}, byNature={};
		foreach (hid, def in ::Wuxia.Config.Herbs)
		{
			local herb=::new("scripts/items/misc/wx_herb_base");
			herb.initHerb(hid);
			pool.push(A.classifyItem(herb));
		}
		foreach (cid, def in ::Wuxia.Config.ShanHaiCores)
			pool.push(A.classifyItem(::new("scripts/items/misc/"+cid)));
		foreach (meta in pool)
		{
			meta.TotalCount <- 3;
			slots[meta.Key] <- meta;
			if (!(meta.Nature in best) || best[meta.Nature].Potency<meta.Potency)
				best[meta.Nature] <- meta;
			if (meta.Kind=="core" && (!(meta.Nature in byNature) || byNature[meta.Nature].Potency<meta.Potency))
				byNature[meta.Nature] <- meta;
		}
		local modes=["gentle","balanced","fierce"];
		local total=0, batches=0, losses=0, reversals=0, picked=0;
		local views=A.buildAutoPickSortedViews(pool);
		local mastery=A.getAlchemistMastery();
		local hidden={f_liangyi_niming=["yang","yin"],f_kurong_niepan=["vital","venom"],f_shenmo_bixie=["spirit","venom"]};
		foreach (recipe in ::Wuxia.Config.Alchemy.Formulas)
		{
			local rid=recipe.ID, special=rid in hidden;
			local autoKeys=A.autoPickIngredients(rid,pool,views);
			local test=A.previewBrew(rid,autoKeys,slots,mastery,6000,special?"fierce":"balanced");
			if (test.Ok) picked++;
			else run.note("brew auto missed "+rid+" "+test.Reason);
			if (special)
			{
				autoKeys=[byNature.origin.Key,best[hidden[rid][0]].Key,best[hidden[rid][1]].Key];
				clear();
				foreach (k in autoKeys) stock(slots[k]);
				wallet=recipe.SilverCost-1;
				local offer=A.quoteBrew("free",autoKeys,"fierce");
				expect(!offer.ok && offer.silverCost>recipe.SilverCost && !A.isFormulaDiscovered(rid),"secret underfunded "+rid);
				wallet=6000;
				exercise("free",autoKeys,"fierce",::Math.floor(recipe.SilverCost*1.20),false);
				expect(A.isFormulaDiscovered(rid),"secret not recorded "+rid);
				reversals++;
			}
			if (!test.Ok && !special) continue;
			if (special && test.Ok) autoKeys=A.autoPickIngredients(rid,pool,views);
			foreach (fire in modes)
			{
				clear(); A.discoverFormula(rid);
				foreach (k in autoKeys) if (k!="") stock(slots[k]);
				if (special && fire!="fierce")
				{
					expect(!A.quoteBrew(rid,autoKeys,fire).ok,"secret low heat");
					continue;
				}
				local fee=::Math.max(45,::Math.floor(recipe.SilverCost*::Wuxia.Config.Alchemy.FireModes[fire].CostMult));
				if (exercise(rid,autoKeys,fire,fee,false)) losses++;
				batches++;
			}
			total++;
		}
		run.note("brew recipes="+total+" auto="+picked+" batches="+batches+" tribulations="+losses+" free mutations="+reversals);
		expect(picked==total && total==::Wuxia.Config.Alchemy.Formulas.len() && batches==total*3-6 && reversals==3,"all recipes");
	}
	catch (e)
	{
		::World.Assets = oldAssets;
		::World.Flags = oldFlags;
		run.fail(e);
		throw e;
	}
	::World.Assets = oldAssets;
	::World.Flags = oldFlags;
};
