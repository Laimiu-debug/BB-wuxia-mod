// BB Wuxia Mod - Instrumental Wuxia OST catalog
// Non-destructive: stores wx_*.ogg under mod_wuxia/music/ and remaps ::Const.Music at load time.

::Wuxia.Config.Music <- {
	// Relative filenames inside music/ (strictly instrumental, zero vocals)
	Tracks = {
		Title = "wx_title_01.ogg",

		// Original journey score and the regional campaign tracks
		Tianfeng = "wx_tianfeng.ogg", // 天风过九州
		Yunhai = "wx_yunhai.ogg", // 云海同舟
		Worldmap1 = "wx_worldmap_01.ogg", // 山河万里行 (Iron March)
		Worldmap2 = "wx_worldmap_02.ogg", // 孤鸿泣霜雪 (Dying Dynasty Elegy)
		Worldmap3 = "wx_worldmap_03.ogg", // 边关风起时 (Winds Over The Frontier)
		Worldmap4 = "wx_worldmap_04.ogg", // 残阳照古关 (Sunset Over Ancient Pass)
		Worldmap5 = "wx_worldmap_05.ogg", // 山雨欲来·雷霆篇 (Gathering Storm Crisis A)
		Worldmap6 = "wx_worldmap_06.ogg", // 山雨欲来·古关篇 (Gathering Storm Crisis B)

		Wanjia = "wx_wanjia.ogg", // 万家灯火
		Settlement1 = "wx_settlement_01.ogg",
		Settlement2 = "wx_settlement_02.ogg",

		RiverPass = "wx_river_pass.ogg", // 风起渡头
		Bandits1 = "wx_bandits_01.ogg",
		Bandits2 = "wx_bandits_02.ogg",

		Qianqi = "wx_qianqi.ogg", // 千骑过关
		Noble1 = "wx_noble_01.ogg",
		Noble2 = "wx_noble_02.ogg",

		Barbarians = "wx_barbarians_02.ogg",
		Beasts = "wx_beasts_02.ogg",
		Undead = "wx_undead_02.ogg",

		Victory = "wx_victory_01.ogg",
		Defeat = "wx_defeat_01.ogg",
		ReturnCrane = "wx_return_crane.ogg",
		ReturnHome = "wx_return_home.ogg",
		ReturnLight = "wx_return_light.ogg",
		ReturnRain = "wx_return_rain.ogg"
	},

	// Maps vanilla ::Const.Music array keys to rotating pure-instrumental Wuxia playlists
	PlaylistMap = {
		// Title / Menu
		IntroTracks = ["Title"],
		SouthernIntroTracks = ["Title"],
		TitleTracks = ["Title"],
		MenuTracks = ["Title"],

		// Worldmap / Overworld (regional and crisis playlists)
		WorldmapTracks = ["Tianfeng", "Worldmap1", "Yunhai", "Worldmap2", "Worldmap3", "Worldmap4"],
		WorldmapTracksSouth = ["Worldmap4", "Tianfeng", "Worldmap3", "Yunhai", "Worldmap1", "Worldmap2"],
		WorldmapTracksGreaterEvil = ["Worldmap5", "Worldmap6", "Worldmap2", "Worldmap1"],
		WorldmapTracksGreaterEvilSouth = ["Worldmap6", "Worldmap5", "Worldmap4", "Worldmap3"],
		OverworldTracks = ["Tianfeng", "Worldmap1", "Yunhai", "Worldmap2", "Worldmap3", "Worldmap4"],

		// Settlements / Cities / Villages / Strongholds / Inns (3 rotating folk-wuxia themes)
		CityStateTracks = ["Wanjia", "Settlement1", "Settlement2"],
		OrientalCityStateTracks = ["Settlement2", "Wanjia", "Settlement1"],
		SettlementTracks = ["Wanjia", "Settlement1", "Settlement2"],
		CityTracks = ["Wanjia", "Settlement1", "Settlement2"],
		VillageTracks = ["Settlement2", "Wanjia", "Settlement1"],
		StrongholdTracks = ["Wanjia", "Settlement1", "Settlement2"],
		TownTracks = ["Wanjia", "Settlement1", "Settlement2"],
		GildedTracks = ["Settlement2", "Wanjia", "Settlement1"],

		// Combat: Greenwood Bandits / Outlaws / Nomads / Civilians / Arena
		BanditTracks = ["RiverPass", "Bandits1", "Bandits2"],
		BanditsTracks = ["RiverPass", "Bandits1", "Bandits2"],
		OrientalBanditTracks = ["Bandits2", "RiverPass", "Bandits1"],
		BrigandTracks = ["RiverPass", "Bandits1", "Bandits2"],
		CiviliansTracks = ["Bandits1", "Bandits2"],
		CivilianTracks = ["Bandits1", "Bandits2"],
		ArenaTracks = ["Bandits2", "Barbarians", "Bandits1"],

		// Combat: Provincial Warlords / Imperial Heavy Phalanx
		NobleTracks = ["Qianqi", "Noble1", "Noble2"],
		NoblesTracks = ["Qianqi", "Noble1", "Noble2"],
		OrientalTracks = ["Noble2", "Qianqi", "Noble1"],

		// Combat: Northern Frontier Cavalry / Alchemical Hulks (pure instrumental)
		BarbarianTracks = ["Barbarians"],
		BarbariansTracks = ["Barbarians"],
		OrcsTracks = ["Barbarians"],
		OrcTracks = ["Barbarians"],

		// Combat: Five Poisons Cult / Shanhai Mythic Beasts (pure instrumental)
		BeastsTracks = ["Beasts"],
		BeastsTracksSouth = ["Beasts"],
		BeastTracks = ["Beasts"],
		GoblinsTracks = ["Beasts"],
		GoblinTracks = ["Beasts"],

		// Combat: Xiangxi Corpse Puppets / Ancient Tomb Automatons (pure instrumental)
		UndeadTracks = ["Undead"],
		AncientDeadTracks = ["Undead"],

		// Battle Outcome Stings (pure instrumental)
		VictoryTracks = ["Victory"],
		DefeatTracks = ["Defeat"]
	},

	// Runtime diagnostics filled by wx_music_hook.nut
	AppliedKeys = [],
	VanillaBackup = {},
	DetectedPrefix = "music/"
};
