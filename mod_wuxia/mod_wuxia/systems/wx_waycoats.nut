// Equipment identity stays on the legacy brush. The same painted variant drives
// both inventory sizes and the actor's body, including on loaded and repaired gear.
::Wuxia.Waycoats <- {
	Looks = {
		wx_body_civ_01 = "wx_waycoat_01",
		wx_body_civ_08 = "wx_waycoat_02",
		wx_body_civ_06 = "wx_waycoat_03",
		wx_body_sect_03 = "wx_waycoat_04",
		wx_body_arm_01 = "wx_waycoat_05",
		wx_body_arm_02 = "wx_waycoat_06",
		wx_body_arm_04 = "wx_waycoat_07",
		wx_body_arm_06 = "wx_waycoat_08",
		wx_body_arm_07 = "wx_waycoat_09",
		wx_body_arm_08 = "wx_waycoat_10",
		wx_body_hvy_02 = "wx_waycoat_11",
		wx_body_hvy_06 = "wx_waycoat_12",
		wx_body_hvy_05 = "wx_waycoat_13",
		wx_body_hvy_09 = "wx_waycoat_14",
		wx_body_hvy_10 = "wx_waycoat_15",
		wx_body_sect_01 = "wx_waycoat_16",
		wx_body_sect_10 = "wx_waycoat_17",
		wx_body_sect_09 = "wx_waycoat_18"
	},
	Fallen = {}
};
foreach (originalBrush, look in ::Wuxia.Waycoats.Looks)
{
	::Wuxia.Waycoats.Fallen[look] <- originalBrush;
	::Wuxia.Waycoats.Fallen[look + "_worn"] <- originalBrush;
}

::Wuxia.Waycoats.variant <- function( _item )
{
	if (_item == null || !("WX_BodyBrush" in _item.m) || _item.m.WX_BodyBrush == null
		|| !(_item.m.WX_BodyBrush in this.Looks) || "WX_FixedForgeLook" in _item.m) return null;
	local name = this.Looks[_item.m.WX_BodyBrush];
	local cap = ::Wuxia.hasMember(_item, "getConditionMax") ? _item.getConditionMax() : _item.m.ConditionMax;
	local now = ::Wuxia.hasMember(_item, "getCondition") ? _item.getCondition() : _item.m.Condition;
	return cap > 0 && now * 5 <= cap * 2 ? name + "_worn" : name;
};

::Wuxia.Waycoats.refresh <- function( _item )
{
	local name = this.variant(_item);
	if (name == null) return;
	local small = "armor/" + name + "_70x70.png";
	if (_item.m.Icon == small) return;
	_item.m.Icon = small;
	_item.m.IconLarge = "armor/" + name + ".png";
	_item.m.WX_ExpectedIcon <- small;
};

::Wuxia.Waycoats.mantleKey <- function( _actor )
{
	if (!::Wuxia.hasMember(_actor, "getFlags")) return "";
	local flags = _actor.getFlags();
	return flags != null && flags.has("WX_TravelMantle") ? flags.get("WX_TravelMantle") : "";
};
