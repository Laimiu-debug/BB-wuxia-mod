// Keep the serialized event ID for older campaigns. No new draws.
this.wx_event_crossroads <- this.inherit("scripts/events/event", {
	m = {},
	function create()
	{
		this.m.ID = "event.wx_crossroads";
		this.m.Title = "萍水相逢";
	}
	function onUpdateScore() { this.m.Score = 0; }
});
