// 1000-Faces Modular Wuxia Character & Enemy Appearance System (`wx_busts_0.brush` + `wx_beasts_0.brush`)
// Renders 8-layer registered `104x142` (`ox=0, oy=35`) paperdoll busts:
//   1. `body`               -> `wx_body_*` / `wx_char_*` (robes, light/medium/heavy armors)
//   2. `surcoat`            -> `wx_back_01..16` (armor upgrade cloak/pelt OR personal back sword-box/gourd/banner)
//   3. `armor_upgrade_back` -> `wx_hat_*_back` / `wx_helm_*_back` (boolean-split rear brim/hood strictly behind `head`!)
//   4. `head`               -> `wx_head_01..48` (`01..32` male + `33..48` female heroines)
//   5. `tattoo_head`        -> `wx_scar_01..12` (scars, eyepatches, spectacles, cinnabar marks & permanent injuries)
//   6. `beard`              -> `wx_beard_01..24` + multi-tone (`""`, `"_brown"`, `"_grey"`, `"_white"`)
//   7. `hair`               -> `wx_hair_01..24` vs `wx_hair_01..24_tucked` + multi-tone
//   8. `helmet`             -> `wx_hat_*_front` / `wx_helm_*_front` (boolean-split front crown/brim)

local _appCfg = ::Wuxia.Config.Appearance;

::Wuxia.Appearance <- {
	FaceLabels      = _appCfg.FaceLabels,
	HairLabels      = _appCfg.HairLabels,
	HairTones       = _appCfg.HairTones,
	BeardLabels     = _appCfg.BeardLabels,
	ScarLabels      = _appCfg.ScarLabels,
	BackLabels      = _appCfg.BackLabels,
	OpenCrownHats    = _appCfg.OpenCrownHats,
	HideHairHats     = _appCfg.HideHairHats,
	HideBeardHats    = _appCfg.HideBeardHats,
	EntityTypeNames  = null,
	BrushExistsCache = {}
};

::Wuxia.Appearance.pad2 <- function( _n )
{
	return _n < 10 ? ("0" + _n) : ("" + _n);
};

::Wuxia.Appearance.hasMember <- function( _obj, _k )
{
	if (_obj == null) return false;
	if (_k in _obj) return true;
	try { local _ = _obj[_k]; return true; } catch (_e) { return false; }
};

::Wuxia.Appearance.brushExists <- function( _brushName )
{
	if (_brushName == null || typeof _brushName != "string" || _brushName == "") return false;
	local cache = ::Wuxia.Appearance.BrushExistsCache;
	if (_brushName in cache) return cache[_brushName];
	local ok = ("doesBrushExist" in getroottable()) ? ::doesBrushExist(_brushName) : true;
	cache[_brushName] <- ok;
	return ok;
};

::Wuxia.Appearance.resolveEntityTypeKey <- function( _actor )
{
	if (_actor == null || !::Wuxia.Appearance.hasMember(_actor, "m") || !::Wuxia.Appearance.hasMember(_actor.m, "Type")) return "";
	if (::Wuxia.Appearance.EntityTypeNames == null && ("Const" in getroottable()) && ("EntityType" in ::Const))
	{
		::Wuxia.Appearance.EntityTypeNames = {};
		foreach (k, v in ::Const.EntityType)
		{
			if (typeof v == "integer")
				::Wuxia.Appearance.EntityTypeNames[v] <- k;
		}
	}
	if (::Wuxia.Appearance.EntityTypeNames != null && (_actor.m.Type in ::Wuxia.Appearance.EntityTypeNames))
		return ::Wuxia.Appearance.EntityTypeNames[_actor.m.Type];
	return "";
};

::Wuxia.Appearance.computeActorSeed <- function( _actor )
{
	local h = ::Wuxia.Appearance.hasMember(_actor, "getID") ? (_actor.getID() * 1103515245 + 12345) : ::Math.rand(1, 999999);
	if (::Wuxia.Appearance.hasMember(_actor, "getNameOnly"))
	{
		local nm = _actor.getNameOnly();
		if (nm != null)
		{
			for (local i = 0; i < nm.len(); i = ++i)
				h = (h * 33 + nm[i]) & 0x3FFFFFFF;
		}
	}
	if (h < 0) h = -h;
	return h & 0x3FFFFFFF;
};

// IDs 1..48 stay stable in every save. Appended portraits fit the existing I8.
::Wuxia.Appearance.isFemaleFace <- function( _idx )
{
	return (_idx >= 33 && _idx <= 48) || _idx == 50 || _idx == 52 || _idx == 56;
};

::Wuxia.Appearance.travelFace <- function( _original, _seed )
{
	if ((_seed / 257) % 5 != 0) return _original;
	switch (_original)
	{
		case 1: case 5: case 22: return 49;
		case 33: case 34: case 35: case 48: return 50;
		case 2: case 6: case 27: return 51;
		case 36: case 37: case 43: return 52;
		case 8: case 9: case 16: return 53;
		case 7: case 13: case 31: return 54;
		case 4: case 15: case 32: return 55;
		case 40: case 44: return 56;
		case 3: case 21: return 57;
	}
	return _original;
};

// Only the visual layer changes. The item, wear, stats and trade value stay put.
::Wuxia.Appearance.travelCoat <- function( _actor, _original )
{
	if (_actor != null && "WX_TrialCoat" in _actor.m) return _actor.m.WX_TrialCoat;
	switch (_original)
	{
		case "wx_char_robe_swordsman": return 1;
		case "wx_body_arm_02": return 2;
		case "wx_body_hvy_03": return 3;
		case "wx_body_sect_05": return 4;
		case "wx_char_robe_monk": return 5;
		case "wx_body_hvy_01": return 6;
	}
	return 0;
};

::Wuxia.Appearance.seedFromPreset <- function( _preset, _seed )
{
	local faces  = ("Faces" in _preset && _preset.Faces.len() > 0) ? _preset.Faces : [1];
	local hairs  = ("Hairs" in _preset && _preset.Hairs.len() > 0) ? _preset.Hairs : [1];
	local tones  = ("Tones" in _preset && _preset.Tones.len() > 0) ? _preset.Tones : [0];
	local beards = ("Beards" in _preset && _preset.Beards.len() > 0) ? _preset.Beards : [0];
	local scars  = ("Scars" in _preset && _preset.Scars.len() > 0) ? _preset.Scars : [0];
	local backs  = ("Backs" in _preset && _preset.Backs.len() > 0) ? _preset.Backs : [0];

	local faceIdx = ::Wuxia.Appearance.travelFace(faces[_seed % faces.len()], _seed);
	local isFem   = ::Wuxia.Appearance.isFemaleFace(faceIdx);
	local hairIdx = hairs[(_seed / 7) % hairs.len()];
	if (isFem && hairIdx == 0 && faceIdx != 40 && faceIdx != 56)
		hairIdx = 9 + ((_seed / 13) % 4); // Non-nun heroines keep hair
	local toneIdx  = tones[(_seed / 19) % tones.len()];
	local beardIdx = isFem ? 0 : beards[(_seed / 31) % beards.len()];
	local scarIdx  = scars[(_seed / 67) % scars.len()];
	local backIdx  = 0; // Jianghu back ornaments disabled on character busts

	return {
		FaceIdx     = faceIdx,
		HairIdx     = hairIdx,
		HairToneIdx = toneIdx,
		BeardIdx    = beardIdx,
		ScarIdx     = scarIdx,
		BackIdx     = backIdx
	};
};

::Wuxia.Appearance.seedValuesFromActor <- function( _actor )
{
	local seed = ::Wuxia.Appearance.computeActorSeed(_actor);
	local cfg  = ::Wuxia.Config.Appearance;

	local bgID = "";
	if (::Wuxia.Appearance.hasMember(_actor, "getBackground") && _actor.getBackground() != null)
		bgID = _actor.getBackground().getID();

	if (bgID != "" && (bgID in cfg.BackgroundPresets))
		return ::Wuxia.Appearance.seedFromPreset(cfg.BackgroundPresets[bgID], seed);

	local entityKey = ::Wuxia.Appearance.resolveEntityTypeKey(_actor);
	if (entityKey != "" && (entityKey in cfg.HumanEntityPresets))
		return ::Wuxia.Appearance.seedFromPreset(cfg.HumanEntityPresets[entityKey], seed);

	local faceIdx = 1;
	local hairIdx = 1;
	local toneIdx = 0;
	local beardIdx = 0;
	local scarIdx = 0;
	local backIdx = 0;

	local noFemBg = (bgID == "background.brawler" || bgID == "background.butcher" || bgID == "background.blacksmith"
		|| bgID == "background.lumberjack" || bgID == "background.miner" || bgID == "background.mason" || bgID == "background.eunuch");

	if (!noFemBg && (seed % 7 == 6))
	{
		local femHairs = [1, 9, 10, 11, 12, 17, 20, 23];
		faceIdx  = ::Wuxia.Appearance.travelFace(33 + (seed % 16), seed);
		hairIdx  = femHairs[(seed / 13) % femHairs.len()];
		toneIdx  = (faceIdx == 40 || faceIdx == 56) ? 2 : ((faceIdx == 47) ? 1 : 0);
		beardIdx = 0;
		scarIdx  = ((seed / 83) % 6 == 0) ? 8 : 0;
		backIdx  = 0;
	}
	else
	{
		faceIdx = ::Wuxia.Appearance.travelFace(1 + (seed % 32), seed);
		hairIdx = 1 + ((seed / 37) % 24);
		if (faceIdx == 4 || faceIdx == 8 || faceIdx == 9 || faceIdx == 16 || faceIdx == 53 || faceIdx == 55)
			toneIdx = ((seed / 43) % 2 == 0) ? 2 : 3;
		else if ((seed / 43) % 4 == 0)
			toneIdx = 1;

		local youngClean = (faceIdx == 1 || faceIdx == 49 || faceIdx == 5 || faceIdx == 17 || faceIdx == 22 || faceIdx == 24);
		if (youngClean && ((seed / 53) % 3 != 0))
			beardIdx = 0;
		else if ((seed / 53) % 5 == 0)
			beardIdx = 0;
		else
			beardIdx = 1 + ((seed / 61) % 24);

		if ((seed / 89) % 3 == 0)
			scarIdx = 1 + ((seed / 101) % 12);

		backIdx = 0;
	}

	return {
		FaceIdx     = faceIdx,
		HairIdx     = hairIdx,
		HairToneIdx = toneIdx,
		BeardIdx    = beardIdx,
		ScarIdx     = scarIdx,
		BackIdx     = backIdx
	};
};

::Wuxia.Appearance.getOrInitState <- function( _actor )
{
	if (_actor == null) return null;
	local c = ::Wuxia.Appearance.hasMember(_actor, "getSkills") ? ::Wuxia.Slots.getContainer(_actor, false) : null;
	if (c != null)
	{
		if (!(::Wuxia.hasMember(c.m, "HairToneIdx"))) c.m.HairToneIdx <- -1;
		if (!(::Wuxia.hasMember(c.m, "BackIdx")))     c.m.BackIdx <- -1;

		if (c.m.FaceIdx <= 0 || c.m.FaceIdx >= ::Wuxia.Appearance.FaceLabels.len() || c.m.HairIdx < 0 || c.m.HairToneIdx < 0 || c.m.BeardIdx < 0 || c.m.ScarIdx < 0 || c.m.BackIdx < 0)
		{
			local seeded = ::Wuxia.Appearance.seedValuesFromActor(_actor);
			if (c.m.FaceIdx <= 0 || c.m.FaceIdx >= ::Wuxia.Appearance.FaceLabels.len())    c.m.FaceIdx     = seeded.FaceIdx;
			if (c.m.HairIdx < 0 || c.m.HairIdx > 24)     c.m.HairIdx     = seeded.HairIdx;
			if (c.m.HairToneIdx < 0 || c.m.HairToneIdx > 3) c.m.HairToneIdx = seeded.HairToneIdx;
			if (c.m.BeardIdx < 0 || c.m.BeardIdx > 24)   c.m.BeardIdx    = (::Wuxia.Appearance.isFemaleFace(c.m.FaceIdx)) ? 0 : seeded.BeardIdx;
			if (c.m.ScarIdx < 0 || c.m.ScarIdx > 12)     c.m.ScarIdx     = seeded.ScarIdx;
			if (c.m.BackIdx < 0 || c.m.BackIdx > 16)     c.m.BackIdx     = seeded.BackIdx;
		}
		if (::Wuxia.Appearance.isFemaleFace(c.m.FaceIdx) && c.m.BeardIdx > 0)
			c.m.BeardIdx = 0;
		return c.m;
	}

	if (!::Wuxia.Appearance.hasMember(_actor, "m")) return null;
	if (!("WX_TempAppearance" in _actor.m) || _actor.m.WX_TempAppearance == null)
	{
		_actor.m.WX_TempAppearance <- ::Wuxia.Appearance.seedValuesFromActor(_actor);
	}
	return _actor.m.WX_TempAppearance;
};

// Synchronize newly generated female Jianghu heroine recruit names (`FaceIdx >= 33`) on first hire/spawn
::Wuxia.Appearance.syncHeroineNameIfNeeded <- function( _actor )
{
	if (_actor == null || !::Wuxia.Appearance.hasMember(_actor, "m")) return;
	if ("WX_HeroineNameChecked" in _actor.m && _actor.m.WX_HeroineNameChecked) return;
	_actor.m.WX_HeroineNameChecked <- true;

	local st = ::Wuxia.Appearance.getOrInitState(_actor);
	if (st == null || !::Wuxia.Appearance.isFemaleFace(st.FaceIdx)) return;

	local bgID = (::Wuxia.Appearance.hasMember(_actor, "getBackground") && _actor.getBackground() != null)
		? _actor.getBackground().getID()
		: "";
	if (bgID == "background.belly_dancer") return; // Already uses curated `dancer` female names

	local pool = ::Wuxia.Config.Appearance.FemaleHeroineNames;
	if (pool.len() > 0 && ::Wuxia.Appearance.hasMember(_actor, "setName"))
	{
		local pick = pool[::Math.rand(0, pool.len() - 1)];
		_actor.setName(pick);
	}
};

local wxScarOrder = {};
foreach (i, pair in _appCfg.PermanentInjuryScarMap) wxScarOrder[pair[0]] <- i;
::Wuxia.Appearance.resolveEffectiveScarIdx <- function( _actor, _st )
{
	if (_st != null && _st.ScarIdx > 0 && _st.ScarIdx <= 12)
		return _st.ScarIdx;
	if (_actor != null && ::Wuxia.Appearance.hasMember(_actor, "getSkills"))
	{
		local skills = _actor.getSkills();
		if (skills != null && ::Wuxia.Appearance.hasMember(skills, "hasSkill"))
		{
			if ("m" in skills && "Skills" in skills.m && typeof skills.m.Skills == "array")
			{
				local first = null;
				foreach (skill in skills.m.Skills)
				{
					local id = skill.getID();
					if (id in wxScarOrder && (first == null || wxScarOrder[id] < first) && !skill.isGarbage())
						first = wxScarOrder[id];
				}
				return first == null ? 0 : _appCfg.PermanentInjuryScarMap[first][1];
			}
			foreach (pair in ::Wuxia.Config.Appearance.PermanentInjuryScarMap)
			{
				if (skills.hasSkill(pair[0]))
					return pair[1];
			}
		}
	}
	return 0;
};

::Wuxia.Appearance.resolveUnarmoredBodyBrush <- function( _actor )
{
	if (_actor != null)
	{
		local cfg = ::Wuxia.Config.Appearance;
		if (::Wuxia.Appearance.hasMember(_actor, "getBackground") && _actor.getBackground() != null)
		{
			local bgID = _actor.getBackground().getID();
			if ((bgID in cfg.BackgroundPresets) && ("UnarmoredBody" in cfg.BackgroundPresets[bgID]))
				return cfg.BackgroundPresets[bgID].UnarmoredBody;
		}
		local eKey = ::Wuxia.Appearance.resolveEntityTypeKey(_actor);
		if (eKey != "" && (eKey in cfg.HumanEntityPresets) && ("UnarmoredBody" in cfg.HumanEntityPresets[eKey]))
			return cfg.HumanEntityPresets[eKey].UnarmoredBody;
	}
	return "wx_char_cloth_short";
};

::Wuxia.Appearance.resolveEquippedUpgradeBack <- function( _actor )
{
	if (_actor == null || !::Wuxia.Appearance.hasMember(_actor, "getItems")) return null;
	local items = _actor.getItems();
	if (items == null) return null;
	local bodyItem = items.getItemAtSlot(::Const.ItemSlot.Body);
	if (bodyItem == null || !::Wuxia.Appearance.hasMember(bodyItem, "m")) return null;
	local bodyCond = ::Wuxia.Appearance.hasMember(bodyItem, "getCondition") ? bodyItem.getCondition() : (::Wuxia.Appearance.hasMember(bodyItem.m, "Condition") ? bodyItem.m.Condition : 0);
	if (bodyCond <= 0) return null;

	local upg = ::Wuxia.Appearance.hasMember(bodyItem.m, "Upgrade") ? bodyItem.m.Upgrade : null;
	if (upg != null && ("Armory" in ::Wuxia) && ("ensureUpgradeMapped" in ::Wuxia.Armory))
	{
		::Wuxia.Armory.ensureUpgradeMapped(upg);
		if (::Wuxia.Appearance.hasMember(upg, "m") && ("WX_BackBrush" in upg.m) && upg.m.WX_BackBrush != null)
		{
			return {
				Brush = upg.m.WX_BackBrush,
				Name  = ::Wuxia.Appearance.hasMember(upg, "getName") ? upg.getName() : (::Wuxia.Appearance.hasMember(upg.m, "Name") ? upg.m.Name : "")
			};
		}
	}
	return null;
};

::Wuxia.Appearance.getLabelsForState <- function( _st, _actor = null )
{
	local tones = ::Wuxia.Appearance.HairTones;
	if (_st == null)
	{
		return {
			faceIdx          = 1,
			faceLabel        = ::Wuxia.Appearance.FaceLabels[1],
			isFemale         = false,
			hairIdx          = 1,
			hairLabel        = ::Wuxia.Appearance.HairLabels[1],
			toneIdx          = 0,
			toneLabel        = tones[0].Name,
			beardIdx         = 0,
			beardLabel       = ::Wuxia.Appearance.BeardLabels[0],
			scarIdx          = 0,
			scarLabel        = ::Wuxia.Appearance.ScarLabels[0],
			backIdx          = 0,
			backLabel        = ::Wuxia.Appearance.BackLabels[0],
			upgradeBackLabel = ""
		};
	}
	local fi  = ::Math.max(1, ::Math.min(::Wuxia.Appearance.FaceLabels.len() - 1, _st.FaceIdx));
	local hi  = ::Math.max(0, ::Math.min(24, _st.HairIdx));
	local ti  = ("HairToneIdx" in _st && _st.HairToneIdx >= 0) ? ::Math.max(0, ::Math.min(3, _st.HairToneIdx)) : 0;
	local bi  = ::Wuxia.Appearance.isFemaleFace(fi) ? 0 : ::Math.max(0, ::Math.min(24, _st.BeardIdx));
	local si  = ::Math.max(0, ::Math.min(12, _st.ScarIdx));
	local bki = ("BackIdx" in _st && _st.BackIdx >= 0) ? ::Math.max(0, ::Math.min(16, _st.BackIdx)) : 0;
	local upg = ::Wuxia.Appearance.resolveEquippedUpgradeBack(_actor);

	return {
		faceIdx          = fi,
		faceLabel        = ::Wuxia.Appearance.FaceLabels[fi],
		isFemale         = ::Wuxia.Appearance.isFemaleFace(fi),
		hairIdx          = hi,
		hairLabel        = ::Wuxia.Appearance.HairLabels[hi],
		toneIdx          = ti,
		toneLabel        = tones[ti].Name,
		beardIdx         = bi,
		beardLabel       = ::Wuxia.Appearance.isFemaleFace(fi) ? "女侠净面" : ::Wuxia.Appearance.BeardLabels[bi],
		scarIdx          = si,
		scarLabel        = ::Wuxia.Appearance.ScarLabels[si],
		backIdx          = bki,
		backLabel        = ::Wuxia.Appearance.BackLabels[bki],
		upgradeBackLabel = (upg != null ? upg.Name : "")
	};
};

::Wuxia.Appearance.saveOriginalVanillaBrushes <- function( _actor )
{
	if (_actor == null || !::Wuxia.Appearance.hasMember(_actor, "m") || !::Wuxia.Appearance.hasMember(_actor, "hasSprite")) return;
	if (!("WX_OrigBodyBrush" in _actor.m) && _actor.hasSprite("body"))
	{
		local sb = _actor.getSprite("body");
		if (sb != null && sb.HasBrush)
		{
			local bn = sb.getBrush().Name;
			if (bn.find("wx_") == null)
				_actor.m.WX_OrigBodyBrush <- bn;
		}
	}
	if (!("WX_OrigHeadBrush" in _actor.m) && _actor.hasSprite("head"))
	{
		local sh = _actor.getSprite("head");
		if (sh != null && sh.HasBrush)
		{
			local hn = sh.getBrush().Name;
			if (hn.find("wx_") == null)
				_actor.m.WX_OrigHeadBrush <- hn;
		}
	}
};

// Capture active `wx_*` visual layers before `onDeath` so fallen tactical corpses render authentic Wuxia robes, faces, hair & hats!
::Wuxia.Appearance.captureDeathLayers <- function( _actor )
{
	if (_actor == null || !::Wuxia.Appearance.hasMember(_actor, "hasSprite")) return null;
	local snap = {
		isFlipped    = false,
		isSingleBust = false,
		bodyDead     = null,
		backDead     = null,
		hatBackDead  = null,
		headDead     = null,
		scarDead     = null,
		beardDead    = null,
		hairDead     = null,
		hatFrontDead = null
	};

	local stripStateSuffix = function( _bn )
	{
		if (_bn == null) return null;
		if (_bn.len() > 8 && _bn.slice(_bn.len() - 8) == "_injured")
			return _bn.slice(0, _bn.len() - 8);
		if (_bn.len() > 8 && _bn.slice(_bn.len() - 8) == "_damaged")
			return _bn.slice(0, _bn.len() - 8);
		return _bn;
	};

	local getDeadBrush = function( _sprName )
	{
		if (!_actor.hasSprite(_sprName)) return null;
		local sp = _actor.getSprite(_sprName);
		if (sp == null || !sp.Visible || !sp.HasBrush) return null;
		local bn = stripStateSuffix(sp.getBrush().Name);
		if (bn == null || bn.find("wx_") != 0) return null;
		// Use the matching fallen pose until a dedicated painted pose is available.
		if (bn.find("wx_roadface_") == 0)
		{
			local ix = bn.slice(12).tointeger() - 1;
			if (ix >= 0 && ix < ::Wuxia.LineLore.Fallen.len()) bn = "wx_head_" + ::Wuxia.LineLore.Fallen[ix];
		}
		if (bn in ::Wuxia.Waycoats.Fallen) bn = ::Wuxia.Waycoats.Fallen[bn];
		if (bn.find("wx_travel_coat_") == 0)
		{
			local ix = bn.slice(15).tointeger() - 1;
			if (ix >= 0 && ix < 6) bn = ["wx_char_robe_swordsman", "wx_body_arm_02", "wx_body_hvy_03", "wx_body_sect_05", "wx_char_robe_monk", "wx_body_hvy_01"][ix];
		}
		if (bn.find("wx_head_") == 0 && bn.len() == 10)
		{
			local ix = bn.slice(8).tointeger() - 49;
			if (ix >= 0 && ix < 9) bn = "wx_head_" + ["01","35","27","37","08","31","32","40","03"][ix];
		}
		local cand = bn + "_dead";
		return ::Wuxia.Appearance.brushExists(cand) ? cand : null;
	};

	if (_actor.hasSprite("body"))
	{
		local sb = _actor.getSprite("body");
		if (sb != null)
		{
			snap.isFlipped = sb.isFlippedHorizontally();
			if (sb.HasBrush)
			{
				local bn = stripStateSuffix(sb.getBrush().Name);
				if (bn != null && (bn.find("wx_enemy_") == 0 || bn.find("wx_char_enemy_") == 0 || bn.find("wx_beast_") == 0 || bn.find("wx_boss_") == 0 || bn.find("wx_tail_") == 0))
					snap.isSingleBust = true;
			}
		}
	}

	snap.bodyDead = getDeadBrush("body");
	if (snap.bodyDead == null && ::Wuxia.Appearance.hasMember(_actor, "m") && ("WX_CustomEnemyBust" in _actor.m) && _actor.m.WX_CustomEnemyBust != null)
	{
		local cb = stripStateSuffix(_actor.m.WX_CustomEnemyBust);
		if (cb != null && ::Wuxia.Appearance.brushExists(cb + "_dead"))
		{
			snap.bodyDead = cb + "_dead";
			snap.isSingleBust = true;
		}
	}
	if (snap.bodyDead == null) return null;

	if (!snap.isSingleBust)
	{
		snap.backDead     = getDeadBrush("surcoat");
		snap.hatBackDead  = getDeadBrush("armor_upgrade_back");
		snap.headDead     = getDeadBrush("head");
		snap.scarDead     = getDeadBrush("tattoo_head");
		snap.beardDead    = getDeadBrush("beard");
		snap.hairDead     = getDeadBrush("hair");
		snap.hatFrontDead = getDeadBrush("helmet");
	}
	return snap;
};

// Replace spawned vanilla European corpse decals on `_tile` with our registered `wx_*_dead` fallen Wuxia decals!
::Wuxia.Appearance.applyWuxiaCorpseDecals <- function( _actor, _tile, _fatalityType, _snap )
{
	if (_snap == null || _snap.bodyDead == null) return;
	local tile = _tile;
	if (tile == null && _actor != null && ::Wuxia.Appearance.hasMember(_actor, "m") && (::Wuxia.hasMember(_actor.m, "CorpseTile")))
		tile = _actor.m.CorpseTile;
	if (tile == null) return;

	local corpseFlag = ::Const.Tactical.DetailFlag.Corpse;
	local corpseOffset = ("Combat" in ::Const && "HumanCorpseOffset" in ::Const.Combat) ? ::Const.Combat.HumanCorpseOffset : 0;
	local flip = _snap.isFlipped;

	// Clear vanilla European body/armor/head/hair/helmet corpse decals while leaving blood pools (`Effects` / `0`) intact!
	tile.clear(corpseFlag);

	local spawnDead = function( _targetTile, _brushName )
	{
		if (_targetTile == null || _brushName == null) return;
		local d = _targetTile.spawnDetail(_brushName, corpseFlag, flip, false, corpseOffset);
		if (d != null)
		{
			d.Scale = 1.0;
		}
	};

	spawnDead(tile, _snap.bodyDead);
	local isSmashed = ("FatalityType" in ::Const) && (_fatalityType == ::Const.FatalityType.Smashed);
	local isDecap   = ("FatalityType" in ::Const) && (_fatalityType == ::Const.FatalityType.Decapitated);

	local candidateHeadTiles = [];
	if (isDecap)
	{
		for (local i = 0; i < 6; i = ++i)
		{
			if (tile.hasNextTile(i))
			{
				local nt = tile.getNextTile(i);
				if (nt != null && nt.IsEmpty && !nt.Properties.has("Corpse") && !nt.Properties.has("WX_DecapHead"))
				{
					nt.clear(corpseFlag);
					candidateHeadTiles.push(nt);
				}
			}
		}
	}

	if (_snap.isSingleBust)
	{
		if (isDecap && candidateHeadTiles.len() > 0 && ::Wuxia.Appearance.brushExists("wx_head_01_dead"))
		{
			local st = candidateHeadTiles[::Math.rand(0, candidateHeadTiles.len() - 1)];
			spawnDead(st, "wx_head_01_dead");
			st.Properties.add("WX_DecapHead");
		}
		return;
	}

	spawnDead(tile, _snap.backDead);

	if (isSmashed)
		return;

	local headTile = tile;
	if (isDecap && candidateHeadTiles.len() > 0)
	{
		headTile = candidateHeadTiles[::Math.rand(0, candidateHeadTiles.len() - 1)];
		headTile.Properties.add("WX_DecapHead");
	}

	spawnDead(headTile, _snap.hatBackDead);
	spawnDead(headTile, _snap.headDead != null ? _snap.headDead : "wx_head_01_dead");
	spawnDead(headTile, _snap.scarDead);
	spawnDead(headTile, _snap.beardDead);
	spawnDead(headTile, _snap.hairDead);
	spawnDead(headTile, _snap.hatFrontDead);
};

// Retain a visible body while the statistics collector can still read the actor.
// Pending turn-bar images have a separate lifetime from this sprite.
::Wuxia.Appearance.ensurePostDeathPortraitSprite <- function( _actor )
{
	if (_actor == null || !::Wuxia.Appearance.hasMember(_actor, "hasSprite") || !_actor.hasSprite("body")) return;
	local sb = _actor.getSprite("body");
	if (sb == null) return;
	local customBust = (::Wuxia.hasMember(_actor.m, "WX_CustomEnemyBust") && _actor.m.WX_CustomEnemyBust != null)
		? _actor.m.WX_CustomEnemyBust
		: ((::Wuxia.hasMember(_actor, "getFlags") && _actor.getFlags() != null && _actor.getFlags().has("WX_CustomEnemyBust")) ? _actor.getFlags().get("WX_CustomEnemyBust") : null);
	if (customBust != null && customBust != "" && ::Wuxia.Appearance.brushExists(customBust))
	{
		sb.setBrush(customBust);
		sb.Visible = true;
		return;
	}
	local hasVisHead = _actor.hasSprite("head") && _actor.getSprite("head").Visible && _actor.getSprite("head").HasBrush;
	if ((!sb.Visible || !sb.HasBrush) && !hasVisHead)
	{
		local bName = sb.HasBrush ? sb.getBrush().Name : ((::Wuxia.hasMember(_actor.m, "WX_OrigBodyBrush") && _actor.m.WX_OrigBodyBrush != null) ? _actor.m.WX_OrigBodyBrush : "bust_naked_body_01");
		if (bName != null && ::Wuxia.Appearance.brushExists(bName))
		{
			sb.setBrush(bName);
			sb.Visible = true;
		}
	}
};

// Safely prepare actor brushes right before vanilla `human.onDeath`!
// When `_fatalityType == Decapitated`, keep verified Wuxia `wx_*` head/hair/beard/scar & `HelmetCorpse` brushes
// so vanilla's `Tactical.spawnHeadEffect` launches the exact Wuxia head mid-air instead of European `bust_head_01`!
::Wuxia.Appearance.restoreVanillaBrushesForDeath <- function( _actor, _fatalityType = 0, _snap = null )
{
	if (_actor == null || !::Wuxia.Appearance.hasMember(_actor, "hasSprite")) return;
	local isDecap = ("FatalityType" in ::Const) && (_fatalityType == ::Const.FatalityType.Decapitated);

	if (_actor.hasSprite("body"))
	{
		local sb = _actor.getSprite("body");
		if (sb != null && sb.HasBrush && sb.getBrush().Name.find("wx_") == 0)
		{
			local origB = (::Wuxia.Appearance.hasMember(_actor, "m") && "WX_OrigBodyBrush" in _actor.m && _actor.m.WX_OrigBodyBrush != null && _actor.m.WX_OrigBodyBrush.find("wx_") == null)
				? _actor.m.WX_OrigBodyBrush
				: "bust_naked_body_01";
			if (::Wuxia.Appearance.brushExists(origB))
				sb.setBrush(origB);
		}
	}

	if (isDecap)
	{
		local applyDecapSub = function( _sprName, _deadBrush, _fallbackBase = null )
		{
			if (!_actor.hasSprite(_sprName)) return;
			local sp = _actor.getSprite(_sprName);
			if (sp == null) return;
			local baseName = (_deadBrush != null && _deadBrush.len() > 5 && _deadBrush.slice(-5) == "_dead")
				? _deadBrush.slice(0, -5)
				: _fallbackBase;
			if (baseName != null && ::Wuxia.Appearance.brushExists(baseName) && ::Wuxia.Appearance.brushExists(baseName + "_dead"))
			{
				sp.setBrush(baseName);
				sp.Visible = true;
			}
			else
			{
				sp.resetBrush();
				sp.Visible = false;
			}
		};

		applyDecapSub("head", (_snap != null ? _snap.headDead : null), "wx_head_01");
		applyDecapSub("hair", (_snap != null ? _snap.hairDead : null), null);
		applyDecapSub("beard", (_snap != null ? _snap.beardDead : null), null);
		applyDecapSub("tattoo_head", (_snap != null ? _snap.scarDead : null), null);

		foreach (subHide in ["beard_top", "tattoo_body", "surcoat", "armor_upgrade_back", "armor_upgrade_front", "helmet", "helmet_damage"])
		{
			if (_actor.hasSprite(subHide))
			{
				local spH = _actor.getSprite(subHide);
				if (spH != null)
				{
					spH.resetBrush();
					spH.Visible = false;
				}
			}
		}

		if (::Wuxia.Appearance.hasMember(_actor, "getItems") && _actor.getItems() != null && ::Wuxia.Appearance.hasMember(_actor.getItems(), "getAppearance"))
		{
			local app = _actor.getItems().getAppearance();
			if (app != null && ("HelmetCorpse" in app))
				app.HelmetCorpse = (_snap != null && _snap.hatFrontDead != null && ::Wuxia.Appearance.brushExists(_snap.hatFrontDead)) ? _snap.hatFrontDead : "";
		}
		return;
	}

	if (_actor.hasSprite("head"))
	{
		local sh = _actor.getSprite("head");
		if (sh != null && sh.HasBrush && sh.getBrush().Name.find("wx_") == 0)
		{
			local origH = (::Wuxia.Appearance.hasMember(_actor, "m") && "WX_OrigHeadBrush" in _actor.m && _actor.m.WX_OrigHeadBrush != null && _actor.m.WX_OrigHeadBrush.find("wx_") == null)
				? _actor.m.WX_OrigHeadBrush
				: "bust_head_01";
			if (::Wuxia.Appearance.brushExists(origH))
				sh.setBrush(origH);
		}
	}

	foreach (sub in ["hair", "beard", "beard_top", "tattoo_head", "tattoo_body", "surcoat", "armor_upgrade_back", "armor_upgrade_front", "helmet", "helmet_damage"])
	{
		if (_actor.hasSprite(sub))
		{
			local sp = _actor.getSprite(sub);
			if (sp != null && sp.HasBrush && sp.getBrush().Name.find("wx_") == 0)
			{
				sp.resetBrush();
				sp.Visible = false;
			}
		}
	}
};

::Wuxia.Appearance.isEligibleHumanActor <- function( _actor )
{
	if (_actor == null || !::Wuxia.Appearance.hasMember(_actor, "hasSprite")) return false;
	if (::Wuxia.Appearance.hasMember(_actor, "isAlive") && !_actor.isAlive()) return false;
	if (::Wuxia.Appearance.hasMember(_actor, "m"))
	{
		if ("WX_CustomEnemyBust" in _actor.m && _actor.m.WX_CustomEnemyBust != null) return false;
		if ("WX_BossID" in _actor.m && _actor.m.WX_BossID != null) return false;
	}
	if (::Wuxia.CombatRules.isUndeadOrConstruct(_actor)) return false;
	if (!_actor.hasSprite("head") || !_actor.hasSprite("body") || !_actor.hasSprite("hair")) return false;

	local headSpr = _actor.getSprite("head");
	if (headSpr != null && headSpr.HasBrush)
	{
		local bName = headSpr.getBrush().Name;
		if (bName.find("orc") != null || bName.find("goblin") != null || bName.find("skeleton") != null || bName.find("zombie") != null || bName.find("vampire") != null || bName.find("ghoul") != null)
			return false;
	}
	return true;
};

::Wuxia.Appearance.WhiteColor <- null;

::Wuxia.Appearance.getWhiteColor <- function()
{
	if (::Wuxia.Appearance.WhiteColor == null)
		::Wuxia.Appearance.WhiteColor = ::createColor("#ffffff");
	return ::Wuxia.Appearance.WhiteColor;
};

::Wuxia.Appearance.applySpriteIfChanged <- function( _spr, _brushName, _white )
{
	if (_spr == null || _brushName == null || _brushName == "") return false;
	local curBrush = (_spr.HasBrush) ? _spr.getBrush().Name : "";
	if (curBrush == _brushName && _spr.Visible)
		return false;
	if (curBrush != _brushName)
		_spr.setBrush(_brushName);
	_spr.Color = _white;
	_spr.Visible = true;
	return true;
};

::Wuxia.Appearance.hideSpriteIfVisible <- function( _actor, _name )
{
	if (!_actor.hasSprite(_name)) return false;
	local sp = _actor.getSprite(_name);
	if (sp != null && sp.Visible)
	{
		sp.Visible = false;
		return true;
	}
	return false;
};

::Wuxia.Appearance.setFlipIfChanged <- function( _spr, _flip )
{
	if (_spr == null) return false;
	if (::Wuxia.Appearance.hasMember(_spr, "isFlippedHorizontally") && _spr.isFlippedHorizontally() == _flip)
		return false;
	_spr.setHorizontalFlipping(_flip);
	return true;
};

// Allied units look right, enemies left. Read the actual frame after a
// spawn, equipment refresh or revival. In wx_beasts_0 the copper corpse
// has its nose on the LEFT, unlike the iron jiangshi in the same spawn pool.
::Wuxia.Appearance.enforceWuxiaFacing <- function( _actor )
{
	if (_actor == null || !::Wuxia.Appearance.hasMember(_actor, "hasSprite") || !::Wuxia.Appearance.hasMember(_actor, "isAlliedWithPlayer"))
		return false;
	if (::Wuxia.Appearance.hasMember(_actor, "m") && ("WX_Motion" in _actor.m) && _actor.m.WX_Motion != null && _actor.m.WX_Motion.flippedTemp)
		return false;

	local flip = !_actor.isAlliedWithPlayer();
	local hasCustom = (::Wuxia.Appearance.hasMember(_actor, "m") && ("WX_CustomEnemyBust" in _actor.m) && _actor.m.WX_CustomEnemyBust != null);
	local bn = "";
	if (_actor.hasSprite("body"))
	{
		local sb = _actor.getSprite("body");
		if (sb != null && sb.HasBrush) bn = sb.getBrush().Name;
	}

	if (hasCustom || bn.find("wx_boss_") == 0 || bn.find("wx_beast_") == 0 || bn.find("wx_tail_") == 0 || bn.find("wx_part_") == 0 || bn.find("wx_totem_") == 0 || bn.find("wx_enemy_") == 0 || bn.find("wx_char_enemy_") == 0)
	{
		if (bn == "wx_char_enemy_corpse" || bn == "wx_char_enemy_corpse_injured")
			flip = !flip;
		if (_actor.hasSprite("body"))
			return ::Wuxia.Appearance.setFlipIfChanged(_actor.getSprite("body"), flip);
		return false;
	}

	local hasModularWx = (bn.find("wx_") == 0);
	if (!hasModularWx && _actor.hasSprite("head"))
	{
		local sh = _actor.getSprite("head");
		if (sh != null && sh.HasBrush && sh.getBrush().Name.find("wx_") == 0)
			hasModularWx = true;
	}
	if (!hasModularWx)
		return false;

	local changed = false;
	foreach (lyr in ["body", "surcoat", "tattoo_body", "armor_upgrade_front", "armor_upgrade_back", "head", "tattoo_head", "beard", "hair", "helmet", "arms_icon", "shield_icon"])
	{
		if (_actor.hasSprite(lyr))
		{
			if (::Wuxia.Appearance.setFlipIfChanged(_actor.getSprite(lyr), flip))
				changed = true;
		}
	}
	return changed;
};

// Use the same fit for portraits, tactical actors and the party leader.
// Substitute the visible hair only. Neither the stored haircut nor the item changes.
::Wuxia.Appearance.fitHeadwear <- function( _st, _item, _bare = false, _world = false )
{
	local worn = !_bare && _item != null && (::Wuxia.hasMember(_item, "getCondition") ? _item.getCondition() : _item.m.Condition) > 0;
	local prefix = _world ? "wm_" : "";
	local front = worn && "WX_HatFrontBrush" in _item.m ? _item.m.WX_HatFrontBrush : null;
	local id = front != null && "WX_HatID" in _item.m ? _item.m.WX_HatID : null;
	if (id == null && front != null && front.len() > 6 && front.slice(front.len() - 6) == "_front")
		id = front.slice(0, front.len() - 6);
	local back = null;
	// Open crowns have a transparent placeholder back in both atlases.
	if (front != null && (id == null || !(id in this.OpenCrownHats)))
	{
		if ("WX_HatBackBrush" in _item.m) back = _item.m.WX_HatBackBrush;
		if (back == null && id != null) back = id + "_back";
		if (back != null && !this.brushExists(prefix + back)) back = null;
	}

	local cfg = ::Wuxia.Config.Appearance;
	local ti = "HairToneIdx" in _st ? ::Math.max(0, ::Math.min(3, _st.HairToneIdx)) : 0;
	local tone = this.HairTones[ti].Suffix;
	local beard = null, hair = null;
	if (_st.BeardIdx > 0 && _st.BeardIdx <= 24 && !this.isFemaleFace(_st.FaceIdx)
		&& (id == null || !(id in this.HideBeardHats)))
	{
		beard = "wx_beard_" + this.pad2(_st.BeardIdx);
		if (tone != "" && this.brushExists(prefix + beard + tone)) beard += tone;
	}

	local n = _st.HairIdx;
	local pinned = id != null && id in cfg.PinnedHats;
	local open = id != null && id in this.OpenCrownHats;
	if ((pinned || id == "wx_helm_bashe" || id == "wx_hat_15") && (n <= 0 || n == 4 || n == 13))
		hair = "wx_hat_05_front";
	else if (n > 0 && n <= 24 && (id == null || !(id in this.HideHairHats)) && !(worn && n == 4 && id != "wx_hat_17"))
	{
		// Tuck away built-in hair bands so they cannot poke through the new one.
		if (pinned && !(n in cfg.TiedHair)) n = 7;
		else if (open && id != "wx_hat_17" && (n == 15 || n == 16 || n == 21 || n == 24)) n = 1;
		else if (worn && !open && (n == 15 || n == 16 || n == 23)) n = 1;
		hair = "wx_hair_" + this.pad2(n) + (worn && !open ? "_tucked" : "");
		if (tone != "" && this.brushExists(prefix + hair + tone)) hair += tone;
	}
	return { Worn = worn, Front = front, Back = back, Hair = hair, Beard = beard };
};

::Wuxia.Appearance.refreshActorSprites <- function( _actor, _deferDirty = false )
{
	if (!::Wuxia.Appearance.isEligibleHumanActor(_actor)) return false;

	local st = ::Wuxia.Appearance.getOrInitState(_actor);
	if (st == null) return false;

	::Wuxia.Appearance.saveOriginalVanillaBrushes(_actor);

	local white = ::Wuxia.Appearance.getWhiteColor();
	local changed = false;
	local items = ::Wuxia.Appearance.hasMember(_actor, "getItems") ? _actor.getItems() : null;
	local bodyItem = (items != null) ? items.getItemAtSlot(::Const.ItemSlot.Body) : null;
	local headItem = (items != null) ? items.getItemAtSlot(::Const.ItemSlot.Head) : null;

	local bodyCond = (bodyItem != null) ? ((::Wuxia.hasMember(bodyItem, "getCondition")) ? bodyItem.getCondition() : bodyItem.m.Condition) : 0;
	local hasWuxiaBody = (bodyItem != null && ("WX_BodyBrush" in bodyItem.m) && bodyItem.m.WX_BodyBrush != null && bodyCond > 0);
	local bodyBrush = hasWuxiaBody ? bodyItem.m.WX_BodyBrush : ::Wuxia.Appearance.resolveUnarmoredBodyBrush(_actor);
	local coat = ::Wuxia.Appearance.travelCoat(_actor, bodyBrush);
	local painted = hasWuxiaBody && !("WX_TrialCoat" in _actor.m) ? ::Wuxia.Waycoats.variant(bodyItem) : null;
	if (painted != null && ::Wuxia.Appearance.brushExists(painted))
		bodyBrush = painted;
	else if (coat > 0 && ::Wuxia.Appearance.brushExists("wx_travel_coat_" + coat))
		bodyBrush = "wx_travel_coat_" + coat;

	local previewBare = ("WX_PreviewBareHead" in _actor.m) && _actor.m.WX_PreviewBareHead;
	if (previewBare && ("Tactical" in getroottable()) && ::Tactical != null && ::Tactical.isActive())
	{
		_actor.m.WX_PreviewBareHead = false;
		previewBare = false;
	}

	local fit = ::Wuxia.Appearance.fitHeadwear(st, headItem, previewBare);
	local hadRearHat = "WX_HatBackActive" in _actor.m && _actor.m.WX_HatBackActive;
	_actor.m.WX_HatBackActive <- fit.Back != null;

	// 1. Registered Wuxia Torso / Robe / Armor (`104x142`, `oy=35` on `body`)
	local sprBody = _actor.getSprite("body");
	if (bodyItem == null || bodyCond <= 0 || hasWuxiaBody)
	{
		if (::Wuxia.Appearance.applySpriteIfChanged(sprBody, bodyBrush, white)) changed = true;
		if (::Wuxia.Appearance.hideSpriteIfVisible(_actor, "armor")) changed = true;
		// The upgrade artwork lives on surcoat. Keep the previously free front
		// layer for a low sash, independent of the mantle and friendship clasp.
		local sash = ::Wuxia.Regalia.brush(_actor);
		if (sash != "" && _actor.hasSprite("armor_upgrade_front") && ::Wuxia.Appearance.brushExists(sash))
		{
			if (::Wuxia.Appearance.applySpriteIfChanged(_actor.getSprite("armor_upgrade_front"),sash,white)) changed = true;
		}
		else if (::Wuxia.Appearance.hideSpriteIfVisible(_actor,"armor_upgrade_front")) changed = true;
	}
	if (::Wuxia.Appearance.hideSpriteIfVisible(_actor, "injury_body")) changed = true;
	if (::Wuxia.Appearance.hideSpriteIfVisible(_actor, "dirt")) changed = true;

	// 2. Render bespoke Baigong armor upgrades (`wx_up_*`) on `surcoat` (`z > body, z < head`) while suppressing generic `wx_back_*` props
	local upgBack = ::Wuxia.Appearance.resolveEquippedUpgradeBack(_actor);
	if (_actor.hasSprite("surcoat"))
	{
		local sprSur = _actor.getSprite("surcoat");
		if (upgBack != null && upgBack.Brush != null && upgBack.Brush.find("wx_up_") == 0 && ::Wuxia.Appearance.brushExists(upgBack.Brush))
		{
			if (::Wuxia.Appearance.applySpriteIfChanged(sprSur, upgBack.Brush, white)) changed = true;
		}
		else if (sprSur.Visible)
		{
			sprSur.Visible = false;
			changed = true;
		}
	}
	// Commemorative shoulder cloth above the torso, behind hair and headgear.
	local wrap = ::Wuxia.Waycoats.mantleKey(_actor);
	local cloth = "WX_LineSign" in _actor.m ? "wx_livery_" + _actor.m.WX_LineSign
		: (wrap != "" ? "wx_wrap_" + wrap : ::Wuxia.OldFriends.clasp(_actor));
	if (cloth != "" && _actor.hasSprite("tattoo_body") && ::Wuxia.Appearance.brushExists(cloth))
	{
		if (::Wuxia.Appearance.applySpriteIfChanged(_actor.getSprite("tattoo_body"), cloth, white)) changed = true;
	}
	else if (::Wuxia.Appearance.hideSpriteIfVisible(_actor, "tattoo_body")) changed = true;

	// 3. Boolean-Split Rear Hat Brim / Hood / Neck-Guard (`wx_hat_*_back` on `armor_upgrade_back`, `z > surcoat` & strictly `z < head`!)
	if (_actor.hasSprite("armor_upgrade_back"))
	{
		local sprHatBack = _actor.getSprite("armor_upgrade_back");
		if (fit.Back != null)
		{
			if (::Wuxia.Appearance.applySpriteIfChanged(sprHatBack, fit.Back, white)) changed = true;
		}
		else if ((hadRearHat || previewBare || bodyItem == null || bodyCond <= 0 || hasWuxiaBody || upgBack != null) && sprHatBack.Visible)
		{
			sprHatBack.Visible = false;
			changed = true;
		}
	}

	// 4. Registered Wuxia Head (`wx_head_01..48`) & suppress misaligned vanilla European facial injury overlays
	local fi = ::Math.max(1, ::Math.min(::Wuxia.Appearance.FaceLabels.len() - 1, st.FaceIdx));
	local sprHead = _actor.getSprite("head");
	local headBrush = "WX_LineSign" in _actor.m ? ::Wuxia.LineLore.face(_actor, fi) : "wx_head_" + ::Wuxia.Appearance.pad2(fi);
	if (::Wuxia.Appearance.applySpriteIfChanged(sprHead, headBrush, white)) changed = true;
	foreach (vInj in ["injury", "permanent_injury_1", "permanent_injury_2", "permanent_injury_3", "permanent_injury_4"])
	{
		if (::Wuxia.Appearance.hideSpriteIfVisible(_actor, vInj)) changed = true;
	}

	// 5. Scar / Facial Mark / Permanent Injury Eyepatch (`wx_scar_01..12` on `tattoo_head`)
	local effScar = ::Wuxia.Appearance.resolveEffectiveScarIdx(_actor, st);
	if (_actor.hasSprite("tattoo_head"))
	{
		local sprScar = _actor.getSprite("tattoo_head");
		if (effScar > 0 && effScar <= 12)
		{
			if (::Wuxia.Appearance.applySpriteIfChanged(sprScar, "wx_scar_" + ::Wuxia.Appearance.pad2(effScar), white)) changed = true;
		}
		else if (sprScar.Visible)
		{
			sprScar.Visible = false;
			changed = true;
		}
	}

	// 6–7. Beard and fitted hair are resolved together with both halves of the hat.
	if (::Wuxia.Appearance.hideSpriteIfVisible(_actor, "beard_top")) changed = true;
	if (fit.Beard != null && _actor.hasSprite("beard"))
	{
		if (::Wuxia.Appearance.applySpriteIfChanged(_actor.getSprite("beard"), fit.Beard, white)) changed = true;
	}
	else if (::Wuxia.Appearance.hideSpriteIfVisible(_actor, "beard")) changed = true;
	if (fit.Hair != null && _actor.hasSprite("hair"))
	{
		if (::Wuxia.Appearance.applySpriteIfChanged(_actor.getSprite("hair"), fit.Hair, white)) changed = true;
	}
	else if (::Wuxia.Appearance.hideSpriteIfVisible(_actor, "hair")) changed = true;

	// 8. Boolean-Split Wuxia Hat / Helmet Front (`wx_hat_01..32_front` / `wx_char_hat_*_front` / `wx_helm_*_front`)
	if (_actor.hasSprite("helmet"))
	{
		if (fit.Front != null)
		{
			local sprHelm = _actor.getSprite("helmet");
			if (::Wuxia.Appearance.applySpriteIfChanged(sprHelm, fit.Front, white)) changed = true;
			foreach (hSub in ["helmet_damage", "helmet_bottom", "helmet_top", "helmet_vanity", "helmet_lower"])
			{
				if (::Wuxia.Appearance.hideSpriteIfVisible(_actor, hSub)) changed = true;
			}
		}
		else if (!fit.Worn)
		{
			foreach (hSub2 in ["helmet", "helmet_damage", "helmet_bottom", "helmet_top", "helmet_vanity", "helmet_lower"])
			{
				if (::Wuxia.Appearance.hideSpriteIfVisible(_actor, hSub2)) changed = true;
			}
		}
	}

	// Sync tactical faction facing (`flip = !_actor.isAlliedWithPlayer()`), respecting active spin choreography!
	local inSpinFlip = (::Wuxia.Appearance.hasMember(_actor, "m") && ("WX_Motion" in _actor.m) && _actor.m.WX_Motion != null && _actor.m.WX_Motion.flippedTemp);
	if (!inSpinFlip && "Tactical" in getroottable() && ::Tactical != null && ::Tactical.isActive() && ::Wuxia.Appearance.hasMember(_actor, "isAlliedWithPlayer"))
	{
		local flip = !_actor.isAlliedWithPlayer();
		foreach (lyr in ["body", "surcoat", "tattoo_body", "armor_upgrade_front", "armor_upgrade_back", "head", "tattoo_head", "beard", "hair", "helmet"])
		{
			if (_actor.hasSprite(lyr))
			{
				if (::Wuxia.Appearance.setFlipIfChanged(_actor.getSprite(lyr), flip)) changed = true;
			}
		}
	}

	if (changed && !_deferDirty && ::Wuxia.Appearance.hasMember(_actor, "setDirty")) _actor.setDirty(true);
	return changed;
};

::Wuxia.Appearance.applyCustomEnemyBust <- function( _actor, _enemyBrush, _deferDirty = false )
{
	if (_actor == null || _enemyBrush == null || _enemyBrush == "" || !::Wuxia.Appearance.hasMember(_actor, "hasSprite")) return false;
	if (!_actor.hasSprite("body") || !::Wuxia.Appearance.brushExists(_enemyBrush)) return false;

	::Wuxia.Appearance.saveOriginalVanillaBrushes(_actor);
	local changed = false;
	if (!("WX_CustomEnemyBust" in _actor.m) || _actor.m.WX_CustomEnemyBust != _enemyBrush)
	{
		_actor.m.WX_CustomEnemyBust <- _enemyBrush;
		changed = true;
	}
	if (::Wuxia.hasMember(_actor, "getFlags") && _actor.getFlags() != null)
	{
		if (!_actor.getFlags().has("WX_CustomEnemyBust") || _actor.getFlags().get("WX_CustomEnemyBust") != _enemyBrush)
			_actor.getFlags().set("WX_CustomEnemyBust", _enemyBrush);
	}

	local sprBody = _actor.getSprite("body");
	if (::Wuxia.Appearance.applySpriteIfChanged(sprBody, _enemyBrush, ::Wuxia.Appearance.getWhiteColor())) changed = true;

	if (::Wuxia.Appearance.enforceWuxiaFacing(_actor)) changed = true;

	if (_enemyBrush.find("wx_beast_") == 0 && !("WX_BossID" in _actor.m) && ("Appearance" in ::Wuxia.Config) && ("BeastBustNames" in ::Wuxia.Config.Appearance) && (_enemyBrush in ::Wuxia.Config.Appearance.BeastBustNames))
	{
		if (::Wuxia.Appearance.hasMember(_actor, "setName"))
		{
			local wantName = ::Wuxia.Config.Appearance.BeastBustNames[_enemyBrush];
			if (!::Wuxia.Appearance.hasMember(_actor, "getNameOnly") || _actor.getNameOnly() != wantName)
				_actor.setName(wantName);
		}
	}

	// Hide all vanilla composite sub-layers so our bespoke hand-painted enemy/beast bust displays cleanly
	foreach (sub in [
		"quiver", "tattoo_body", "injury_body", "body_hurt", "armor", "surcoat", "armor_upgrade_back", "armor_upgrade_front",
		"head", "head_frenzy", "head_hurt", "closed_eyes", "eye_rings", "tattoo_head", "injury",
		"permanent_injury_1", "permanent_injury_2", "permanent_injury_3", "permanent_injury_4",
		"beard", "beard_top", "hair", "helmet", "helmet_damage", "body_blood", "dirt",
		"arms_icon", "shield_icon", "legs_back", "legs_front", "tail", "wings", "charm_body", "tentacle"
	])
	{
		if (::Wuxia.Appearance.hideSpriteIfVisible(_actor, sub)) changed = true;
	}
	if (changed && !_deferDirty && ::Wuxia.Appearance.hasMember(_actor, "setDirty")) _actor.setDirty(true);
	if (changed) ::Wuxia.Appearance.syncLindwurmTail(_actor);
	return changed;
};

// Synchronize multi-tile `lindwurm_tail` sprite & Chinese name to match its parent Shan Hai Boss or wild Feiyi body!
::Wuxia.Appearance.syncLindwurmTail <- function( _actor )
{
	if (_actor == null || !::Wuxia.Appearance.hasMember(_actor, "m")) return;

	// Allow calling with EITHER the parent `lindwurm` body OR the `lindwurm_tail` itself
	// Note: human.m.Body is an integer (0..3), so strictly verify table/instance before treating as an actor reference!
	local tail = null;
	local body = null;
	if (::Wuxia.hasMember(_actor.m, "Tail") && _actor.m.Tail != null && (typeof _actor.m.Tail == "table" || typeof _actor.m.Tail == "instance"))
	{
		body = _actor;
		tail = _actor.m.Tail;
	}
	else if (::Wuxia.hasMember(_actor.m, "Body") && _actor.m.Body != null && (typeof _actor.m.Body == "table" || typeof _actor.m.Body == "instance"))
	{
		tail = _actor;
		body = _actor.m.Body;
	}
	if (tail == null || body == null || !::Wuxia.hasMember(body, "m") || !::Wuxia.Appearance.hasMember(tail, "hasSprite")) return;

	local tailBrush = "wx_tail_feiyi_wild";
	local tailName = "太华肥遗·盘尾";
	if ("WX_BossID" in body.m && body.m.WX_BossID != null)
	{
		local bid = body.m.WX_BossID;
		local bkey = (bid.find("boss_") == 0) ? bid.slice(5) : bid;
		local cand = "wx_tail_" + bkey;
		if (::Wuxia.Appearance.brushExists(cand))
			tailBrush = cand;
		if ("ShanHaiBosses" in ::Wuxia.Config && (bid in ::Wuxia.Config.ShanHaiBosses))
			tailName = ::Wuxia.Config.ShanHaiBosses[bid].Name + "·盘尾";
	}
	if (!::Wuxia.Appearance.brushExists(tailBrush)) return;

	::Wuxia.Appearance.saveOriginalVanillaBrushes(tail);
	tail.m.WX_CustomEnemyBust <- tailBrush;
	if (::Wuxia.Appearance.hasMember(tail, "setName"))
		tail.setName(tailName);

	if (tail.hasSprite("body"))
	{
		local sb = tail.getSprite("body");
		sb.setBrush(tailBrush);
		sb.Color = ::createColor("#ffffff");
		sb.Visible = true;
		if ("Tactical" in getroottable() && ::Tactical != null && ::Tactical.isActive() && ::Wuxia.Appearance.hasMember(tail, "isAlliedWithPlayer"))
			sb.setHorizontalFlipping(!tail.isAlliedWithPlayer());
	}
	foreach (sub in ["head", "head_hurt", "body_hurt", "body_blood", "injury", "injury_body", "armor", "helmet", "dirt"])
	{
		if (tail.hasSprite(sub)) tail.getSprite(sub).Visible = false;
	}
	if (::Wuxia.Appearance.hasMember(tail, "setDirty")) tail.setDirty(true);
};

::Wuxia.Appearance.applyShanHaiEntityStrings <- function()
{
	if (!("Const" in getroottable()) || !("EntityType" in ::Const) || !("Strings" in ::Const) || ::Const.Strings == null) return;
	if (!("Appearance" in ::Wuxia.Config) || !("ShanHaiEntityStrings" in ::Wuxia.Config.Appearance)) return;

	local map = ::Wuxia.Config.Appearance.ShanHaiEntityStrings;
	local en = ("EntityName" in ::Const.Strings) ? ::Const.Strings.EntityName : null;
	local enp = ("EntityNamePlural" in ::Const.Strings) ? ::Const.Strings.EntityNamePlural : null;
	foreach (eKey, zhLabel in map)
	{
		if (!(eKey in ::Const.EntityType)) continue;
		local idx = ::Const.EntityType[eKey];
		if (en != null && idx >= 0 && idx < en.len())
			en[idx] = zhLabel;
		if (enp != null && idx >= 0 && idx < enp.len())
			enp[idx] = zhLabel;
	}
};
::Wuxia.Appearance.applyShanHaiEntityStrings();

// Resolve bespoke `wx_enemy_*` / `wx_char_enemy_*` bust for non-player enemy/boss entities if not already set
::Wuxia.Appearance.resolveAutoEnemyBust <- function( _actor )
{
	if (_actor == null || !::Wuxia.Appearance.hasMember(_actor, "m")) return null;
	if (::Wuxia.Appearance.hasMember(_actor, "isPlayerControlled") && _actor.isPlayerControlled()) return null;
	if ("WX_BossID" in _actor.m && _actor.m.WX_BossID != null) return null;
	if ("WX_CustomEnemyBust" in _actor.m && _actor.m.WX_CustomEnemyBust != null) return _actor.m.WX_CustomEnemyBust;

	// Never override civilian/gentry contract employers (`councilman`, `noble`, `envoy`, `vizier`) with combat general busts!
	local cls = (::Wuxia.hasMember(_actor, "ClassName") && typeof _actor.ClassName == "string") ? _actor.ClassName : "";
	if (cls == "councilman" || cls == "noble" || cls == "envoy" || cls == "vizier" || cls == "first_born" || (::Wuxia.hasMember(_actor.m, "IsGuest") && _actor.m.IsGuest))
		return null;

	local eKey = ::Wuxia.Appearance.resolveEntityTypeKey(_actor);
	if (eKey != "" && (eKey in ::Wuxia.Config.Appearance.EnemyEntityBustMap))
	{
		local pool = ::Wuxia.Config.Appearance.EnemyEntityBustMap[eKey];
		if (pool.len() > 0)
		{
			local seed = ::Wuxia.Appearance.computeActorSeed(_actor);
			return pool[seed % pool.len()];
		}
	}
	return null;
};

::Wuxia.Appearance.stepAppearance <- function( _actor, _part, _dir )
{
	local st = ::Wuxia.Appearance.getOrInitState(_actor);
	if (st == null) return null;

	if (!("HairToneIdx" in st) || st.HairToneIdx < 0) st.HairToneIdx <- 0;
	if (!("BackIdx" in st) || st.BackIdx < 0)         st.BackIdx <- 0;

	local stepWrap = function( _val, _minV, _maxV, _d )
	{
		local span = _maxV - _minV + 1;
		local rel = (_val - _minV + _d) % span;
		if (rel < 0) rel += span;
		return _minV + rel;
	};

	if (_part == "face")
	{
		st.FaceIdx = stepWrap(st.FaceIdx, 1, ::Wuxia.Appearance.FaceLabels.len() - 1, _dir);
		if (::Wuxia.Appearance.isFemaleFace(st.FaceIdx) && st.BeardIdx > 0)
			st.BeardIdx = 0;
	}
	else if (_part == "hair")
	{
		st.HairIdx = stepWrap(st.HairIdx, 0, 24, _dir);
	}
	else if (_part == "tone")
	{
		st.HairToneIdx = stepWrap(st.HairToneIdx, 0, 3, _dir);
	}
	else if (_part == "beard")
	{
		st.BeardIdx = (::Wuxia.Appearance.isFemaleFace(st.FaceIdx)) ? 0 : stepWrap(st.BeardIdx, 0, 24, _dir);
	}
	else if (_part == "scar")
	{
		st.ScarIdx = stepWrap(st.ScarIdx, 0, 12, _dir);
	}
	else if (_part == "back")
	{
		st.BackIdx = 0;
	}
	else if (_part == "random")
	{
		st.FaceIdx     = ::Wuxia.Appearance.travelFace(::Math.rand(1, 32), ::Math.rand(1, 99999));
		st.HairIdx     = ::Math.rand(0, 24);
		st.HairToneIdx = (::Math.rand(1, 100) <= 65) ? 0 : ::Math.rand(1, 3);
		st.BeardIdx    = (::Math.rand(1, 100) <= 28) ? 0 : ::Math.rand(1, 24);
		st.ScarIdx     = (::Math.rand(1, 100) <= 32) ? ::Math.rand(1, 12) : 0;
		st.BackIdx     = 0;
	}
	else if (_part == "random_fem")
	{
		local femHairs = [1, 9, 10, 11, 12, 17, 20, 23];
		st.FaceIdx     = ::Wuxia.Appearance.travelFace(::Math.rand(33, 48), ::Math.rand(1, 99999));
		st.HairIdx     = (st.FaceIdx == 40 && ::Math.rand(1, 100) <= 50) ? 0 : femHairs[::Math.rand(0, femHairs.len() - 1)];
		st.HairToneIdx = (st.FaceIdx == 40) ? ::Math.rand(2, 3) : ((::Math.rand(1, 100) <= 80) ? 0 : 1);
		st.BeardIdx    = 0;
		st.ScarIdx     = (::Math.rand(1, 100) <= 22) ? 8 : 0;
		st.BackIdx     = 0;
	}
	else if (_part == "reset_bg")
	{
		local seeded   = ::Wuxia.Appearance.seedValuesFromActor(_actor);
		st.FaceIdx     = seeded.FaceIdx;
		st.HairIdx     = seeded.HairIdx;
		st.HairToneIdx = seeded.HairToneIdx;
		st.BeardIdx    = seeded.BeardIdx;
		st.ScarIdx     = seeded.ScarIdx;
		st.BackIdx     = seeded.BackIdx;
	}

	::Wuxia.Appearance.refreshActorSprites(_actor);
	return ::Wuxia.Appearance.getLabelsForState(st, _actor);
};
