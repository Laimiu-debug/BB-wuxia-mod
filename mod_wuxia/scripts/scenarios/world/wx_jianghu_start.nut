// M3 Formal Starting Origin: 「初走江湖」
// 5 varied-background martial companions, no bound main character (anyone can die, anyone can become the star).

this.wx_jianghu_start <- this.inherit("scripts/scenarios/world/starting_scenario", {
	m = {},

	function create()
	{
		this.m.ID = "scenario.wx_jianghu_start";
		this.m.Name = "初走江湖 · 威远散镖队";
		this.m.Description = "[p=c][img]gfx/ui/events/wx_origin_escort.png[/img][/p][p]五人凑了一面旧镖旗，谁也没先坐头把交椅。剑客能留破绽，后排也能望隙传声。趁对方没收势，叫同伴合势破阵。有人被围，就换位接阵，或揽敌护友。谁都能当家，谁都可能回不来。[/p][p][color=#bcad8c]• 开局阵容：五人各学一内一外。大地图悬停人数看分工。趁破绽再打，下一击伤害提高 15%。\n• 起始资财：2,500 两纹银，附金疮散、护心丹与随机轻功或横练一本\n• 四海皆友：州府友好度衰减减缓 25%，主动结交宗门多得 10% 交情（至少多 1 点，至多 100），无门派禁令[/color][/p]";
		this.m.Difficulty = 2;
		this.m.Order = 1;
	}

	function onInit()
	{
		if ("RelationDecayGoodMult" in this.World.Assets.m)
			this.World.Assets.m.RelationDecayGoodMult *= 0.75;
	}

	function WX_starterKit()
	{
		return [
			{ Pool = "jianghu", Bg = "caravan_hand_background", Form = "cover", Wpns = [["weapons/boar_spear", "shields/wooden_shield"], ["weapons/hooked_blade", null]], Place = 2 },
			{ Pool = "jianghu", Bg = "squire_background", Form = "sword",       Wpns = [["weapons/shortsword", null], ["weapons/arming_sword", null]],                        Place = 3 },
			{ Pool = "jianghu", Bg = "brawler_background", Form = "press",      Wpns = [["weapons/falchion", "shields/buckler_shield"], ["weapons/hand_axe", "shields/wooden_shield"]], Place = 4 },
			{ Pool = "folk",    Bg = "militia_background", Form = "challenge",      Wpns = [["weapons/wx_fist_wraps", null], ["weapons/wooden_stick", null]],                      Place = 5 },
			{ Pool = "jianghu", Bg = "poacher_background", Form = "signal",      Wpns = [["weapons/short_bow", null], ["weapons/light_crossbow", null]],                        Place = 11 }
		];
	}

	// The world roster and isolated tactical checks use the same five starters.
	function WX_gatherCompanions( _create )
	{
		local starters = this.WX_starterKit();
		local usedNames = {};
		local usedManuals = {};

		local previous = ::Wuxia.Backgrounds.SuppressAutoAssign;
		::Wuxia.Backgrounds.SuppressAutoAssign = true;
		try
		{
			for (local i = 0; i < starters.len(); i = ++i)
			{
				local st = starters[i];
				local bro = _create(i);
				bro.setStartValuesEx([st.Bg]);
				::Wuxia.Backgrounds.rollUniqueActorName(bro, usedNames, st.Pool);
				bro.setPlaceInFormation(st.Place);
				bro.m.HireTime = this.Time.getVirtualTimeF();
				bro.m.PerkPoints = 0;

				local loadout = st.Wpns[::Math.rand(0, st.Wpns.len() - 1)];
				local mainWpn = ::Wuxia.Backgrounds.fitOriginKit(bro, loadout[0], loadout[1]);

				local neiID = ::Wuxia.Backgrounds.pickCatalogManual("neigong", "common", null, usedManuals, "wx_manual_tuna");
				local waiID = ::Wuxia.Teamwork.startingBook(st.Form, mainWpn, usedManuals);
				local grantedNames = [];
				if (neiID != null)
				{
					::Wuxia.Slots.equipManual(bro, 0, neiID, false);
					grantedNames.push(::Wuxia.Slots.getManualDef(neiID).Name);
				}
				if (waiID != null)
				{
					::Wuxia.Slots.equipManual(bro, 1, waiID, false);
					grantedNames.push(::Wuxia.Slots.getManualDef(waiID).Name);
				}
				if (bro.getBackground() != null && ::Wuxia.hasMember(bro.getBackground(), "WX_RefreshStarterNote"))
					bro.getBackground().WX_RefreshStarterNote(grantedNames);
				bro.getSkills().update();
			}
		}
		catch (err)
		{
			::Wuxia.Backgrounds.SuppressAutoAssign = previous;
			throw err;
		}
		::Wuxia.Backgrounds.SuppressAutoAssign = previous;
		return usedManuals;
	}

	function onSpawnAssets()
	{
		local roster = this.World.getPlayerRoster();
		local usedManuals = this.WX_gatherCompanions(function(_i) { return roster.create("scripts/entity/tactical/player"); });

		// Starter medical pills + 1 randomized spare common Qinggong/Henglian manual
		local stash = this.World.Assets.getStash();
		local p1 = ::new("scripts/items/misc/wx_pill_item");
		p1.initPill("wx_pill_jinchuang");
		stash.add(p1);

		local p2 = ::new("scripts/items/misc/wx_pill_item");
		p2.initPill("wx_pill_huxin");
		stash.add(p2);

		local spareCat = (::Math.rand(1, 100) <= 65) ? "qinggong" : "henglian";
		local spareID = ::Wuxia.Backgrounds.pickCatalogManual(spareCat, "common", null, usedManuals, "wx_manual_jianbu");
		local spareManual = ::new("scripts/items/misc/wx_manual_item");
		spareManual.initManual(spareID);
		stash.add(spareManual);

		this.World.Assets.m.Money = 2500;
		this.World.Assets.addBusinessReputation(100);

		local food = ::new("scripts/items/supplies/ground_grains_item");
		food.setAmount(25);
		stash.add(food);
		this.World.Assets.updateFood();
	}

	function onSpawnPlayer()
	{
		::Wuxia.spawnPlayerNearSettlement();
	}
});
