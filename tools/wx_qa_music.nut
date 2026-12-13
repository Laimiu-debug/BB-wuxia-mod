// Only present when explicitly testing the optional soundtrack with the
// game's master channel muted. Playback requests do not judge a mix.
visit=function(state)
{
	local prefix=::Wuxia.Config.Music.DetectedPrefix, songs=[prefix+"wx_wanren.ogg",prefix+"wx_dujiang.ogg"];
	local cues=[
		"wx_jian_flick_1","wx_jian_flick_2","wx_jian_return_1","wx_jian_return_2",
		"wx_dao_arc_1","wx_dao_arc_2","wx_dao_weight_1","wx_dao_weight_2",
		"wx_quan_sleeve_1","wx_quan_sleeve_2","wx_quan_pulse_1","wx_quan_pulse_2",
		"wx_step_rise","wx_step_glide","wx_step_land","wx_pole_knock","wx_shield_roll",
		"wx_evade","wx_block","wx_mail_split","wx_open","wx_follow","wx_ward",
		"wx_answer","wx_nightfall","wx_empty_page","wx_feather_stop","wx_river",
		"wx_serpent","wx_sunrise","wx_fox_crack","wx_fox_life","wx_fox_swap","wx_fox_veil"
	];
	local index=0, next=null;
	local selected=0;
	next=function(s)
	{
		try
		{
			if(plan.failed || plan.inspected) return;
			if(::Settings.getSoundVolume(::Const.Sound.Channel.Master)>0.0 || !s.m.IsGamePaused) throw "soundcheck isolation";
			if(index==0 || index==17)
			{
				local track=songs[selected], found=false;
				foreach(name,list in ::Const.Music)
					if(typeof list=="array" && list.find(track)!=null) { found=true; break; }
				if(!found) throw "unlinked song";
				::Music.setTrackList([track],0.4,false);
				++selected;
				plan.note("selected="+track);
			}
			if(index==cues.len())
			{
				s.setWorldmapMusic(false);
				plan.note("soundcheck="+selected+" cues="+index+" master=0 restoredList=1");
				checkLegacy(::World.Assets);
				plan.inspected=true;
				s.exitGame();
				return;
			}
			::Sound.play("sounds/wx_combat/"+cues[index]+".wav",::Const.Sound.Volume.Skill*0.5);
			++index;
			::Time.scheduleEvent(::TimeUnit.Real,500,next,s);
		}
		catch(e){plan.fail("music "+e);}
	};
	::Time.scheduleEvent(::TimeUnit.Real,500,next,state);
};
