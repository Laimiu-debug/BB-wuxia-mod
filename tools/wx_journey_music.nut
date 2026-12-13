// Optional companion. No files in the main mod are replaced and no save data is used.
local wxJourney = ::Hooks.register("mod_wx_journey_music", "1.0.0", "山海武侠 · 山河行旅配乐");
wxJourney.require(["mod_wuxia"]);
wxJourney.queue(">mod_wuxia", function()
{
	local lists = ::Const.Music;
	local cfg = ::Wuxia.Config.Music;
	local head = cfg.DetectedPrefix;
	local clouds = head + "wx_wanren.ogg";
	local river = head + "wx_dujiang.ogg";
	local insertOnce = function( tracks, path )
	{
		if (typeof tracks != "array" || tracks.len() == 0 || tracks.find(path) != null) return;
		tracks.insert(0, path);
	};
	local maps = 0, battles = 0, linked = 0;
	foreach (key in ["WorldmapTracks", "WorldmapTracksSouth", "OverworldTracks"])
	{
		if (!(key in lists) || typeof lists[key] != "array") continue;
		insertOnce(lists[key], clouds);
		if (lists[key].find(clouds) != null) ++maps;
	}
	foreach (key in ["BanditTracks", "BanditsTracks", "OrientalBanditTracks", "BrigandTracks"])
	{
		if (!(key in lists) || typeof lists[key] != "array") continue;
		insertOnce(lists[key], river);
		if (lists[key].find(river) != null) ++battles;
	}
	// Some versions expose independent nested arrays. Match the original
	// greenwood lists only. Do not change title, city or outcome music.
	if ("BattleTracks" in lists && typeof lists.BattleTracks == "array")
	{
		foreach (tracks in lists.BattleTracks)
		{
			if (typeof tracks != "array") continue;
			local greenwood = tracks.len() == 2 || (tracks.len() == 3 && "RiverPass" in cfg.Tracks
				&& tracks.find(head + cfg.Tracks.RiverPass) != null);
			if (greenwood && tracks.find(head + cfg.Tracks.Bandits1) != null
				&& tracks.find(head + cfg.Tracks.Bandits2) != null) insertOnce(tracks, river);
			if (tracks.find(river) != null) ++linked;
		}
	}
	::logInfo("[wx_journey_music] maps="+maps+" combat="+battles+" linked="+linked+" prefix="+head);
});
