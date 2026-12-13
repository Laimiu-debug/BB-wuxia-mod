// Neutral stops in the travel journal. No defenders, combat parties, or new factions.
this.wx_wayside <- this.inherit("scripts/entity/world/location", {
	m = {},

	function create()
	{
		this.location.create();
		this.m.TypeID = "location.wx_wayside";
		this.m.Name = "山野人家";
		this.m.Description = "有人在这里歇脚，留下些行路的故事。";
		this.m.LocationType = this.Const.World.LocationType.Unique | this.Const.World.LocationType.Passive;
		this.m.IsSpawningDefenders = false;
		this.m.IsDespawningDefenders = false;
		this.m.IsScalingDefenders = false;
		this.m.IsAttackableByAI = false;
		this.m.IsShowingDefenders = false;
		this.m.IsShowingBanner = false;
		this.m.Resources = 0;
		this.m.VisibilityMult = 1.0;
	}

	function WX_PlaceKey()
	{
		return this.getFlags().has("wx_walk_here") ? this.getFlags().get("wx_walk_here") : "";
	}

	function WX_DressSite()
	{
		local k = this.WX_PlaceKey();
		if (!(k in ::Wuxia.Gazetteer.ByKey)) return;
		local def = ::Wuxia.Gazetteer.ByKey[k];
		this.m.Name = def.Place;
		this.m.Description = def.Clue;
		this.getSprite("body").setBrush("wx_way_" + k);
		if (this.hasLabel("name"))
		{
			local label = this.getLabel("name");
			label.Text = def.Place;
			label.Offset = ::createVec(0, 28);
			label.Visible = true;
		}
	}

	function onInit()
	{
		this.location.onInit();
		local b = this.hasSprite("body") ? this.getSprite("body") : this.addSprite("body");
		b.setBrush("wx_way_stage");
		this.WX_DressSite();
	}

	function getDescription()
	{
		return this.m.Description;
	}

	function onEnter()
	{
		if (!this.location.onEnter()) return false;
		local book = ::Wuxia.Gazetteer;
		local k = this.WX_PlaceKey();
		if (!(k in book.ByKey)) return false;
		local screen = this.World.State.getWorldScreen();
		this.World.State.setPause(true);
		local view = book.enter(this, k);
		::Wuxia.UI.playShowcaseSound("wx_place_" + k);
		screen.m.JSHandle.asyncCall("wxOpenWayside", view);
		screen.WX_PushSectQuestTracker();
		return false;
	}

	function getTooltip()
	{
		local ret = this.location.getTooltip(), k = this.WX_PlaceKey(), book = ::Wuxia.Gazetteer;
		if (ret == null || typeof ret != "array" || !(k in book.ByKey)) return ret;
		local d = book.ByKey[k], state = book.num("choice_" + k);
		ret.push({ id = 76, type = "text", icon = "ui/wx_wayside/wx_way_" + k + ".png",
			text = "【" + d.Region + "风物】" + (book.knows(k) ? "已学会「" + d.Skill + "」" :
				(state == 1 ? "可回访求教「" + d.Skill + "」" : "做工得 " + d.Pay + " 银，或学「" + d.Skill + "」")) });
		ret.push({ id = 77, type = "hint", icon = "ui/icons/mouse_right_button.png",
			text = "走到此处拜访" + d.Trade + "，不占委托。" });
		return ret;
	}

	function onDeserialize( _in )
	{
		this.location.onDeserialize(_in);
		this.WX_DressSite();
	}
});
