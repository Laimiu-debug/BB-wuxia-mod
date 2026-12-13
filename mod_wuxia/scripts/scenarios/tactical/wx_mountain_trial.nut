// A short, repeatable fight with a temporary roster. Uses the same actors,
// skill containers, martial rules, terrain effects and AI as a campaign.
this.wx_mountain_trial <- this.inherit("scripts/scenarios/tactical/scenario_template", {
	m = { WX_Fight = null },

	function generate()
	{
		local f = this.m.WX_Fight;
		this.createStash();
		this.Stash.clear();
		this.Stash.resize(63);
		this.Stash.setLocked(true);
		local map = this.MapGen.get("tactical." + f.Terrain);
		local w = this.Math.max(28, map.getMinX()), h = this.Math.max(26, map.getMinY());
		this.Tactical.resizeScene(w, h);
		map.fill({ X = 0, Y = 0, W = w, H = h }, null);
		local cx = w / 2, cy = h / 2;
		this.WX_ground(f.ID, cx, cy);

		local party = [
			["沈青", "arming_sword", "jichujian", "jinchan", 0, 0, "tuna"],
			["燕回", "hunting_bow", "baima_lianzhugong", "jinchan", -2, -1, "tuna"],
			["石敢", "fighting_axe", "pishan_fu", "tiebushan", 0, -1, "junwu_nei"],
			["程雪", "billhook", "hebei_cuijia", "juyiling", -1, 1, "tuna"],
			["顾禅", "wx_fist_iron", "taihe_mianzhang", "tiebushan", 0, 1, "chanzong_zuo"],
			["卢霜", "hunting_bow", "mobei_diaoling_gong", "jinchan", -2, 1, "tuna"],
			["季平", "boar_spear", "liuheqiang", "tiebushan", -1, -1, "junwu_nei"]
		];
		for (local i = 0; i < f.Count; ++i)
			this.WX_challenger(i, party[i], cx - 3 + party[i][4], cy + party[i][5]);

		local cfg = ::Wuxia.Config.ShanHaiBosses[f.ID];
		local tile = this.Tactical.getTileSquare(cx + 2, cy);
		local boss = this.Tactical.spawnEntity(cfg.Script, tile.Coords);
		boss.m.WX_Trial <- true;
		boss.setFaction(this.Const.Faction.Beasts);
		boss.getSkills().update();
		this.m.Music = [::Wuxia.Config.Music.DetectedPrefix + ::Wuxia.Config.Music.Tracks.Beasts];
		this.Tactical.CameraDirector.addJumpToTileEvent(0, this.Tactical.getTileSquare(cx, cy), 1, null, null, 0, 100);
		if (::Wuxia.Debug) ::logInfo("[WX-TRIAL] " + f.ID + " ready, roster " + this.World.getPlayerRoster().getSize());
	}

	function WX_ground( _id, _cx, _cy )
	{
		// Leave outside cover intact. The centre always has room for a multipart boss.
		for (local dx = -6; dx <= 6; ++dx) for (local dy = -5; dy <= 5; ++dy)
		{
			local t = this.Tactical.getTileSquare(_cx + dx, _cy + dy);
			local edge = this.Math.abs(dy);
			if (edge <= 2 || (dx >= -1 && dx <= 5 && edge <= 4)) t.removeObject();
			local hill = false;
			switch (_id)
			{
				case "boss_gonggong": hill = dx >= -3 && dx <= 2 && edge >= 2 && edge <= 3; break;
				case "boss_zhuyin": hill = dx == -1 && edge >= 2; break;
				case "boss_jiuwei": hill = dx >= -3 && dx <= -1 && edge == 3; break;
				case "boss_xingtian": hill = dx >= 1 && dx <= 3 && dy == 0; break;
				case "boss_baize": hill = dx == 0 && (dy == -1 || dy == 2); break;
				case "boss_xiangliuwang": hill = dx >= -4 && dx <= 0 && edge == 2; break;
			}
			t.Level = hill ? 1 : 0;
			// These ground motifs have no collision. Avoid actors and hazards.
			if ((hill && dx == -2) || (dx == 1 && dy == 3) || (dx == 3 && dy == -3) ||
				(dx == -1 && dy == -2))
			{
				local mark = _id == "boss_gonggong" ? "wx_trace_xingtian" : "wx_trace_" + _id.slice(5);
				if (t.IsEmpty && ::Wuxia.Appearance.brushExists(mark))
					t.spawnDetail(mark, 0, dy < 0, false);
			}
		}
	}

	function WX_challenger( _index, _p, _x, _y )
	{
		local a = this.Tactical.spawnEntity("scripts/entity/tactical/player", this.Tactical.getTileSquare(_x, _y).Coords);
		this.World.getPlayerRoster().add(a);
		a.m.WX_Trial <- true;
		a.setFaction(this.Const.Faction.Player);
		a.setScenarioValues();
		a.setName(_p[0]);
		if (::Wuxia.hasMember(a, "setTitle")) a.setTitle("");
		a.m.Level = 7;
		local ranged = _p[1] == "hunting_bow";
		local b = a.m.BaseProperties;
		b.MeleeSkill = ranged ? 57 : 81;
		b.RangedSkill = ranged ? 79 : 48;
		b.MeleeDefense = ranged ? 13 : 24;
		b.RangedDefense = 14;
		b.Hitpoints = ranged ? 68 : 82;
		b.Bravery = _p[3] == "juyiling" ? 78 : 58;
		local items = a.getItems();
		items.equip(this.new("scripts/items/armor/" + (_p[3] == "tiebushan" ? "basic_mail_shirt" : "padded_surcoat")));
		if (_index == 2 || _index == 6) items.equip(this.new("scripts/items/helmets/nasal_helmet"));
		else if (_index == 5) items.equip(this.new("scripts/items/helmets/hood"));
		items.equip(this.new("scripts/items/weapons/" + _p[1]));
		if (ranged) items.equip(this.new("scripts/items/ammo/quiver_of_arrows"));
		if (_p[1] == "boar_spear" || _p[1] == "fighting_axe") items.equip(this.new("scripts/items/shields/wooden_shield"));

		local c = ::Wuxia.Slots.getContainer(a);
		local face = [[49,1,0,0,1], [50,11,0,0,2], [51,8,1,4,3], [52,17,0,0,4],
			[53,0,3,0,5], [54,7,0,3,6], [57,16,2,7,3]][_index];
		c.m.FaceIdx = face[0];
		c.m.HairIdx = face[1];
		c.m.HairToneIdx = face[2];
		c.m.BeardIdx = face[3];
		c.m.ScarIdx = 0;
		c.m.BackIdx = 0;
		a.m.WX_TrialCoat <- face[4];
		foreach (index, id in [_p[6], _p[2], "taxue", _p[3]])
		{
			local result = ::Wuxia.Slots.equipManual(a, index, "wx_manual_" + id);
			if (!result.Ok) throw "Invalid practice manual " + id + " " + result.Reason;
			c.m.Slots[index].Tier = 2;
			c.syncSlotToLearned(index);
		}
		c.syncGrantedSkills();
		a.getSkills().update();
		a.setHitpoints(a.getHitpointsMax());
		::Wuxia.Appearance.refreshActorSprites(a);
	}
});
