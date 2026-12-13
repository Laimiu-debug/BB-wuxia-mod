// Retained for parcels in existing stashes. No new stock or route logic.
::Wuxia.Goods <- {
	Regions = { hamlet = "乡里", river = "水乡", fort = "军镇", peak = "山门", oasis = "绿洲", city = "州府" },
	Rows = {
		hamlet = { Name = "槐花蜜饼", Cost = 56, Margin = 25, To = ["fort","peak"],
			Story = "箬叶还带着露水。揭开红绳，一包恰好两块。", Use = "选中一名同伴吃饼，若已结伴，两人共享好心情。" },
		river = { Name = "乌篷鱼脯", Cost = 72, Margin = 32, To = ["peak","oasis"],
			Story = "船家晒在篷顶的鱼，银鳞里透着一层薄盐。", Use = "取出一篮鱼干作口粮。行囊需留一格。" },
		fort = { Name = "羊绒毡卷", Cost = 86, Margin = 38, To = ["river","city"],
			Story = "边军裁毡垫甲，剩下的整料卷起来，缝在旧甲里也服帖。", Use = "给当前同伴补缀身甲，最多修复 25 点耐久。" },
		peak = { Name = "松花药囊", Cost = 94, Margin = 43, To = ["fort","hamlet"],
			Story = "药农把干花碾碎，细粉从绣线间簌簌落下。", Use = "为当前同伴恢复至多 18 点气血，不能治愈伤势。" },
		oasis = { Name = "紫瓮葡萄酒", Cost = 92, Margin = 42, To = ["city","river"],
			Story = "封泥上印着商队的半枚指印。开了瓮，便得趁夜喝完。", Use = "请心情最低的至多三名同伴喝酒，略振心情。" },
		city = { Name = "云锦针线", Cost = 110, Margin = 49, To = ["oasis","hamlet"],
			Story = "大绸庄的锦片裹着线轴，里头还藏了一排细针。", Use = "拆出 6 份修甲器械，库里需留足空位。" }
	}
};
local goods = ::Wuxia.Goods;

goods.open <- function( _k, _who )
{
	if (::Wuxia.ReadyMoves.inBattle() || !::Wuxia.Events.isWorldReady() || !::Wuxia.OldFriends.eligible(_who)) return false;
	local a = ::World.Assets;
	switch (_k)
	{
		case "hamlet":
			local pals = ::Wuxia.OldFriends, other = pals.partner(_who,pals.all());
			local sweet = function( p, reason )
			{
				if (p == null || (::Wuxia.hasMember(p,"getMood") ? p.getMood() : p.getMoodState()) >= 5.0) return false;
				::Wuxia.Events.addMood(p,0.65,reason);
				return true;
			};
			local shared = sweet(_who, other == null ? "吃了槐花蜜饼" : "和" + other.getName() + "分了一包蜜饼");
			return sweet(other, _who.getName() + "分来一块槐花蜜饼") || shared;
		case "river":
			local bag = a.getStash();
			if (!bag.hasEmptySlot() || bag.add(::new("scripts/items/supplies/dried_fish_item")) == null) return false;
			a.updateFood();
			return true;
		case "fort":
			local body = _who.getItems().getItemAtSlot(::Const.ItemSlot.Body);
			if (body == null || body.getCondition() >= body.getConditionMax()) return false;
			body.setCondition(::Math.min(body.getConditionMax(),body.getCondition() + 25));
			::Wuxia.Armory.syncActorHandheldAndArmor(_who);
			return true;
		case "peak":
			if (_who.getHitpoints() >= _who.getHitpointsMax()) return false;
			_who.setHitpoints(::Math.min(_who.getHitpointsMax(),_who.getHitpoints() + 18));
			return true;
		case "oasis":
			local guests = ::Wuxia.Trailcraft.cast();
			foreach (g in guests) ::Wuxia.Events.addMood(g.who,0.48,"分饮了一瓮葡萄酒");
			return guests.len() > 0;
		case "city":
			local cap = ::Const.Difficulty.MaxResources[a.getEconomicDifficulty()].ArmorParts + a.m.ArmorPartsMaxAdditional;
			if (a.getArmorParts() + 6 > cap) return false;
			a.addArmorParts(6);
			return true;
	}
	return false;
};
