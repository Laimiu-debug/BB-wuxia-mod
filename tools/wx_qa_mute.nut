	// Keep the in-game master channel silent before the first menu opens.
	// This allows the sound manager to handle world transitions. Do not
	// change system or endpoint volume, or persist any setting.
	q.onInit = @(__original) function()
	{
		::Settings.setSoundVolume(::Const.Sound.Channel.Master,0.0);
		::Sound.update();
		if(::Settings.getSoundVolume(::Const.Sound.Channel.Master)>0.0)
		{
			plan.fail("game channel not muted");
			return;
		}
		plan.note("audio=game_master_zero");
		return __original();
	};
