this.wx_goods_item <- this.inherit("scripts/items/item", {
	m = { WX_Ware = "hamlet" },

	function create()
	{
		this.item.create();
		this.m.SlotType = ::Const.ItemSlot.None;
		this.m.ItemType = ::Const.Items.ItemType.TradeGood | ::Const.Items.ItemType.Usable;
		this.m.IsUsable = true;
		this.m.IsDroppedAsLoot = true;
		this.WX_setOrigin("hamlet");
	}

	function WX_setOrigin( _key )
	{
		local d = ::Wuxia.Goods.Rows[_key];
		this.m.WX_Ware = _key;
		this.m.ID = "misc.wx_goods_" + _key;
		this.m.Name = d.Name;
		this.m.Description = d.Story;
		this.m.Icon = "misc/wx_goods_" + _key + ".png";
		this.m.IconLarge = "misc/wx_goods_" + _key + "_large.png";
		this.m.Value = d.Cost;
	}

	function getBuyPrice() { return this.m.Value; }
	function getSellPrice() { return this.m.Value; }

	function getTooltip()
	{
		local r = this.item.getTooltip(), d = ::Wuxia.Goods.Rows[this.m.WX_Ware];
		r.push({ id = 371, type = "text", icon = "ui/icons/asset_money.png",
			text = "各地商铺均可按原价折银，计 " + d.Cost + " 两。" });
		r.push({ id = 373, type = "text", text = "[color=#764218]战外行囊右键拆用[/color]　" + d.Use });
		return r;
	}

	function onUse( _actor, _item = null )
	{
		if (!::Wuxia.Goods.open(this.m.WX_Ware,_actor)) return false;
		::Wuxia.UI.playShowcaseSound("wx_open_pack");
		return true;
	}

	function onSerialize( _out )
	{
		this.item.onSerialize(_out);
		_out.writeString(this.m.WX_Ware);
	}

	function onDeserialize( _in )
	{
		this.item.onDeserialize(_in);
		this.WX_setOrigin(_in.readString());
	}
});
