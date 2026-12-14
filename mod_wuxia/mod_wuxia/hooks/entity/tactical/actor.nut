// The engine clamps current AP to this getter on every skill refresh.

::Wuxia.HooksMod.hook("scripts/entity/tactical/actor", function( q )
{
	if (::Wuxia.qHas(q, "getName"))
	{
		q.getName = @(__original) function()
		{
			local raw = __original();
			if ("Purify" in ::Wuxia && "formatLocatedActorName" in ::Wuxia.Purify && ("Name" in this.m) && ("Title" in this.m))
			{
				local fixed = ::Wuxia.Purify.formatLocatedActorName(this.m.Name, this.m.Title);
				if (fixed != null) return fixed;
			}
			return raw;
		};
	}

	q.checkMorale = @(__original) function( _change, _difficulty, _type = 0, _showIconBeforeMoraleIcon = "", _noNewLine = false )
	{
		if (_change < 0 && this.getSkills() != null)
		{
			local stance = this.getSkills().getSkillByID("actives.wx_neigong_junwu");
			if (stance != null && stance.m.ActiveBuff) return false;
		}
		local ret = __original(_change, _difficulty, _type, _showIconBeforeMoraleIcon, _noNewLine);
		if (ret && ("CombatRules" in ::Wuxia) && ("bumpTacticalAuraEpoch" in ::Wuxia.CombatRules))
			::Wuxia.CombatRules.bumpTacticalAuraEpoch();
		return ret;
	};

	q.onAttackOfOpportunity = @(__original) function( _entity, _isOnEnter )
	{
		if (!_isOnEnter && ::Wuxia.hasMember(_entity, "m") && _entity.m != null
			&& ("WX_FreeDisengageRound" in _entity.m) && ("CraftBridge" in ::Wuxia)
			&& _entity.m.WX_FreeDisengageRound == ::Wuxia.CraftBridge.getCurrentRound())
		{
			return false;
		}
		if (!_isOnEnter && ::Wuxia.Teamwork.screenExit(_entity, this)) return false;
		local c = this.getSkills().getSkillByID("special.wx_martial_container");
		this.m.WX_IsIntercepting <- true;
		if (c != null) c.m.IsIntercepting = true;
		local hit;
		try { hit = __original(_entity, _isOnEnter); }
		catch (error)
		{
			this.m.WX_IsIntercepting = false;
			if (c != null) c.m.IsIntercepting = false;
			throw error;
		}
		this.m.WX_IsIntercepting = false;
		if (c != null) c.m.IsIntercepting = false;
		return hit;
	};

	q.getActionPointsMax = @(__original) function()
	{
		local baseMax = __original();
		local skills = this.getSkills();
		local container = skills == null ? null : skills.getSkillByID("special.wx_martial_container");
		if (container == null) return baseMax;
		local permanent = ::Math.min(::Wuxia.Config.Constants.MaxPermanentAP, baseMax + container.getPermanentAPBonus());
		return ::Math.min(::Wuxia.Config.Constants.MaxTemporaryAP, permanent + container.m.TemporaryAPOverflow);
	};

	q.onDeath = @(__original) function( _killer, _skill, _tile, _fatalityType )
	{
		if ("VFX" in ::Wuxia && "clearActorMotion" in ::Wuxia.VFX)
			::Wuxia.VFX.clearActorMotion(this);
		if ("KineticVFX" in ::Wuxia && "releaseActorBusy" in ::Wuxia.KineticVFX)
			::Wuxia.KineticVFX.releaseActorBusy(this);
		local isHandled = ("WX_DeathHandled" in this.m) && this.m.WX_DeathHandled;
		local wxSnap = isHandled ? null : ::Wuxia.Appearance.captureDeathLayers(this);
		local canDropBeast = (!("WX_Trial" in this.m) && !this.isPlayerControlled() && !(("WX_IsBossSubEntity" in this.m) && this.m.WX_IsBossSubEntity) && _tile != null && _killer != null && _killer.isPlayerControlled() && !this.isAlliedWith(_killer));
		if (!isHandled && wxSnap != null)
			::Wuxia.Appearance.restoreVanillaBrushesForDeath(this, _fatalityType, wxSnap);
		__original(_killer, _skill, _tile, _fatalityType);
		if ("CombatRules" in ::Wuxia && "bumpTacticalAuraEpoch" in ::Wuxia.CombatRules)
			::Wuxia.CombatRules.bumpTacticalAuraEpoch();
		if (!isHandled && wxSnap != null)
			::Wuxia.Appearance.applyWuxiaCorpseDecals(this, _tile, _fatalityType, wxSnap);
		::Wuxia.Appearance.ensurePostDeathPortraitSprite(this);
		if ("WX_Duel" in this.m || "WX_Master" in this.m) ::Wuxia.BossGuide.update();
		if (canDropBeast && ("ShanHai" in ::Wuxia) && ("tryDropWildBeastLoot" in ::Wuxia.ShanHai))
			::Wuxia.ShanHai.tryDropWildBeastLoot(this, _tile);
		if (canDropBeast && ("BeastCraft" in ::Wuxia))
			::Wuxia.BeastCraft.tryDropWildBeastMaterial(this, _killer, _tile);
		if (("WX_GuHost" in this.m) && this.m.WX_GuHost && _tile != null && ("CraftBridge" in ::Wuxia))
		{
			this.m.WX_GuHost = false;
			::Wuxia.CraftBridge.triggerChildGuContagion(this, _tile);
		}
	};

	if (::Wuxia.qHas(q, "onRender"))
	{
		q.onRender = @(__original) function()
		{
			__original();
			if (("WX_Motion" in this.m) && this.m.WX_Motion != null && ("VFX" in ::Wuxia) && ("tickActorMotion" in ::Wuxia.VFX))
			{
				::Wuxia.VFX.tickActorMotion(this);
			}
		};
	}
	else
	{
		q.onRender <- function()
		{
			if (("WX_Motion" in this.m) && this.m.WX_Motion != null && ("VFX" in ::Wuxia) && ("tickActorMotion" in ::Wuxia.VFX))
			{
				::Wuxia.VFX.tickActorMotion(this);
			}
		};
	}

	if (::Wuxia.qHas(q, "onMovementStart"))
	{
		q.onMovementStart = @(__original) function( _tile, _numTiles )
		{
			this.m.WX_PreMoveTile <- this.isPlacedOnMap() ? this.getTile() : _tile;
			if (("WX_Motion" in this.m) && this.m.WX_Motion != null && ("VFX" in ::Wuxia) && ("clearActorMotion" in ::Wuxia.VFX))
				::Wuxia.VFX.clearActorMotion(this);
			return __original(_tile, _numTiles);
		};
	}

	if (::Wuxia.qHas(q, "onMovementFinish"))
	{
		q.onMovementFinish = @(__original) function( _tile )
		{
			local prevT = ("WX_PreMoveTile" in this.m) ? this.m.WX_PreMoveTile : null;
			if ("CombatRules" in ::Wuxia && "bumpTacticalAuraEpoch" in ::Wuxia.CombatRules)
				::Wuxia.CombatRules.bumpTacticalAuraEpoch();
			local ret = __original(_tile);
			if ("CombatRules" in ::Wuxia && "bumpTacticalAuraEpoch" in ::Wuxia.CombatRules)
				::Wuxia.CombatRules.bumpTacticalAuraEpoch();
			if (this.isAlive() && _tile != null)
			{
				if ("ShanHaiMultiBody" in ::Wuxia)
					::Wuxia.ShanHaiMultiBody.onMasterMoved(this, prevT, _tile);
				if ("TileField" in ::Wuxia)
					::Wuxia.TileField.onActorTileTick(this, _tile, false);
				::Wuxia.BossGuide.update(this);
				if (("Streams" in ::Wuxia) && this.getSkills() != null && this.getSkills().hasSkill("special.wx_martial_container"))
				{
					local st = ::Wuxia.Streams.getOrCreateState(this);
					if (st != null) st.addWindSteps(1);
				}
			}
			return ret;
		};
	}

	if (::Wuxia.qHas(q, "onDamageReceived"))
	{
		q.onDamageReceived = @(__original) function( _attacker, _skill, _hitInfo )
		{
			local link = _hitInfo == null ? null : ::Wuxia.Teamwork.returnTarget(_attacker, _skill, this);
			local canRead = _hitInfo != null && link == null && "WX_LineSign" in this.m && ::Wuxia.LineLore.matches(this, _attacker, _skill);
			local hpBefore = link != null || canRead ? this.getHitpoints() : 0;
			local armorTile = null;
			if (_hitInfo != null && _attacker != null && _skill != null && _hitInfo.DamageArmor > 0
				&& ::Wuxia.isOnMap(this) && this.getTile().IsVisibleForPlayer && this.getArmor(_hitInfo.BodyPart) > 0)
				armorTile = this.getTile();
			local duet = ("WX_Duel" in this.m) ? ::Wuxia.BossDuels.prepare(this, _attacker, _skill, _hitInfo) : null;
			local ret = null;
			if ("WX_Duel" in this.m && (this.m.WX_Duel.ID == "boss_jiuwei" || this.m.WX_Duel.ID == "boss_dijiang"))
			{
				local frame = { Prior = ("WX_FoxHit" in this.m ? this.m.WX_FoxHit : null), Swap = null, Life = false };
				this.m.WX_FoxHit <- frame;
				try { ret = __original(_attacker, _skill, _hitInfo); }
				catch (e) { ::Wuxia.BossDuels.closeFoxHit(this, frame, false); throw e; }
				::Wuxia.BossDuels.closeFoxHit(this, frame, true);
			}
			else ret = __original(_attacker, _skill, _hitInfo);
			if (armorTile != null && _hitInfo.DamageInflictedArmor > 0 && this.isAlive() && this.getArmor(_hitInfo.BodyPart) <= 0)
			{
				::Wuxia.BattleSound.at(armorTile, "wx_mail_split", 0.68);
				::Wuxia.RiverForms.response(armorTile, "split", _attacker);
			}
			if ((link != null || canRead) && (_hitInfo.DamageInflictedArmor > 0 || this.getHitpoints() < hpBefore))
			{
				if (link != null) ::Wuxia.Teamwork.returnStrike(link, _attacker, this);
				else ::Wuxia.LineLore.reveal(this, _attacker);
			}
			if (duet != null) ::Wuxia.BossDuels.resolve(this, _attacker, duet);
			if ("WX_Duel" in this.m || "WX_Master" in this.m) ::Wuxia.BossGuide.update(this);
			if (this.isAlive() && ("TileField" in ::Wuxia))
				::Wuxia.TileField.onActorDamagedOnTile(this);
			return ret;
		};
	}

	if (::Wuxia.qHas(q, "onPlacedOnMap"))
	{
		q.onPlacedOnMap = @(__original) function()
		{
			__original();
			if ("CombatRules" in ::Wuxia && "bumpTacticalAuraEpoch" in ::Wuxia.CombatRules)
				::Wuxia.CombatRules.bumpTacticalAuraEpoch();
			if ("ShanHai" in ::Wuxia && "ensureWildBeastTrait" in ::Wuxia.ShanHai)
				::Wuxia.ShanHai.ensureWildBeastTrait(this);
			if ("CombatRules" in ::Wuxia && "applyDynamicEnemyScaling" in ::Wuxia.CombatRules)
				::Wuxia.CombatRules.applyDynamicEnemyScaling(this);
		};
	}

	if (::Wuxia.qHas(q, "onTurnStart"))
	{
		q.onTurnStart = @(__original) function()
		{
			if ("WX_Duel" in this.m) ::Wuxia.BossDuels.onTurnStart(this);
			if ("WX_LineMissed" in this.m) this.m.WX_LineMissed = false;
			if ("CombatRules" in ::Wuxia && "bumpTacticalAuraEpoch" in ::Wuxia.CombatRules)
				::Wuxia.CombatRules.bumpTacticalAuraEpoch();
			__original();
			if ("VFX" in ::Wuxia && "ensureActorSpritesVisible" in ::Wuxia.VFX)
				::Wuxia.VFX.ensureActorSpritesVisible(this);
			if (this.isAlive() && this.isPlacedOnMap() && ("TileField" in ::Wuxia))
				::Wuxia.TileField.onActorTileTick(this, this.getTile(), true);
			if (this.isAlive() && this.isPlacedOnMap() && this.isPlayerControlled()) ::Wuxia.OldFriends.guard(this);
			::Wuxia.BossGuide.update(this);
		};
	}

	if (::Wuxia.qHas(q, "onCombatFinished"))
	{
		q.onCombatFinished = @(__original) function()
		{
			if ("WX_Duel" in this.m) delete this.m.WX_Duel;
			if ("CombatRules" in ::Wuxia && "bumpTacticalAuraEpoch" in ::Wuxia.CombatRules)
				::Wuxia.CombatRules.bumpTacticalAuraEpoch();
			if (("WX_Motion" in this.m) && this.m.WX_Motion != null && ("VFX" in ::Wuxia) && ("clearActorMotion" in ::Wuxia.VFX))
				::Wuxia.VFX.clearActorMotion(this);
			return __original();
		};
	}

	q.getTooltip = @(__original) function( _targetedWithSkill = null )
	{
		local ret = __original(_targetedWithSkill);
		if (ret == null || typeof ret != "array") return ret;
		local skills = this.getSkills();
		if (skills == null) return ret;

		if ("WX_Master" in this.m && this.m.WX_Master != null && "WX_PartKey" in this.m
			&& this.m.WX_PartKey != null && this.m.WX_PartKey.find("foxlamp_") == 0)
			::Wuxia.BossDuels.lampTooltip(this, this.m.WX_Master, ret);
		local hovered = (typeof _targetedWithSkill == "table" || typeof _targetedWithSkill == "instance") ? _targetedWithSkill : null;
		local opening = ::Wuxia.CombatRules.captureOpening(this);
		if (opening != null)
		{
			local detonate = hovered != null && ::Wuxia.hasMember(hovered, "wxResolveTagMechanic")
				&& hovered.wxResolveTagMechanic() == "detonate_opening";
			local source = "SourceName" in opening.Window ? opening.Window.SourceName + "留下破绽。" : "";
			ret.push({ id = 336, type = "text", icon = "ui/icons/direct_damage.png",
				text = "【破绽】" + source + "此人回合结束前可接招，下一击伤害 +15%。伤甲也算，落空保留。" });
			if (detonate)
				ret.push({ id = 337, type = "text", icon = "ui/icons/fatigue.png",
					text = "【可引爆】武艺 +12，穿甲至多 +6%。耗掉破绽且敌人存活，至多回气 8 点。" });
		}

		if ("WX_LineSign" in this.m) ::Wuxia.LineLore.tip(this, hovered, ret);
		if (this.isPlayerControlled())
		{
			::Wuxia.OldFriends.tooltip(this,ret);
			local exit = ::Wuxia.Teamwork.exitLine(this);
			if (exit != null)
				ret.push({ id = 339, type = "text", icon = "ui/skills/wx_team_step.png",
					text = "【掩退】" + exit.Guard.getName() + "正牵住" + exit.Foe.getName()
						+ "。本次行动结束前，三人原位不变，离开时免受此人一次截击。其他敌人照常截击。" });
		}
		local pathTip = ::Wuxia.Breathing.peek(this, hovered);
		if (pathTip != null) ret.push(pathTip);
		local handoff = ::Wuxia.Teamwork.preview(this, hovered, opening != null);
		if (handoff != null) ret.push({ id = 338, type = "text", icon = "ui/icons/special.png", text = handoff });

		local shTrait = ("ShanHai" in ::Wuxia && "findBossTrait" in ::Wuxia.ShanHai) ? ::Wuxia.ShanHai.findBossTrait(skills) : skills.getSkillByID("special.wx_shanhai_boss_trait");
		if (shTrait != null)
		{
			if ("WX_Duel" in this.m) ::Wuxia.BossDuels.tooltip(this, shTrait, ret, hovered);
			ret.push({
				id = 97,
				type = "text",
				icon = shTrait.getIcon(),
				text = "[color=#721010]【山海凶威】" + shTrait.getName() + "[/color]"
			});
			if (("m" in shTrait) && ("IsCharging" in shTrait.m) && shTrait.m.IsCharging)
			{
				local remBrk = ::Math.max(0, 3 - shTrait.m.BreakProgress);
				ret.push({
					id = 99,
					type = "text",
					icon = "ui/icons/warning.png",
					text = "[color=#c9382b]【凶煞蓄势中】需 " + remBrk + " 点破招值（锤/杖/拳掌/点穴计2，普攻计1）打断反噬！[/color]"
				});
			}
			else if (("m" in shTrait) && ("IsChargingApocalypse" in shTrait.m) && shTrait.m.IsChargingApocalypse)
			{
				ret.push({
					id = 99,
					type = "text",
					icon = "ui/icons/warning.png",
					text = "[color=#c9382b]【十日同炙蓄咒中】速射落空中任意一轮『汤谷炙魂日冕』破咒反噬！[/color]"
				});
			}
			else if (("m" in shTrait) && ("IsInhalingWind" in shTrait.m) && shTrait.m.IsInhalingWind)
			{
				local remW = ::Math.max(0, 3 - shTrait.m.WindBreakProgress);
				ret.push({
					id = 99,
					type = "text",
					icon = "ui/icons/warning.png",
					text = "[color=#5c7cfa]【烛阴瞑夜吞风中】再以点穴/纯阳/破气击中 " + remW + " 点破招值即可截断朔风！[/color]"
				});
			}
		}

		if ("TileField" in ::Wuxia)
		{
			local tfTip = ::Wuxia.TileField.getActorStandingTooltip(this);
			if (tfTip != null)
			{
				ret.push({
					id = 93,
					type = "text",
					icon = "ui/icons/special.png",
					text = "[color=#125e48]" + tfTip + "[/color]"
				});
			}
		}

		local wbTrait = skills.getSkillByID("special.wx_wild_beast_trait");
		if (wbTrait != null)
		{
			ret.push({
				id = 95,
				type = "text",
				icon = wbTrait.getIcon(),
				text = "[color=#6e3b12]【荒兽异禀】" + wbTrait.getName() + "[/color]"
			});
		}

		local setRes = skills.getSkillByID("special.wx_shanhai_set_resonance");
		if (setRes != null && !setRes.isHidden())
		{
			ret.push({
				id = 98,
				type = "text",
				icon = setRes.getIcon(),
				text = "[color=#5e2c00]【" + setRes.getName() + "】[/color]"
			});
		}

		local c = skills.getSkillByID("special.wx_martial_container");
		if (c != null)
		{
			local cnt = 0;
			for (local i = 0; i < c.m.Slots.len(); i = ++i)
			{
				if (c.m.Slots[i].ManualID != null && c.m.Slots[i].Tier > 0) cnt += 1;
			}
			if (cnt > 0)
			{
				if (c.m.WX_Breath != null) ret.push(::Wuxia.Breathing.describe(c.m.WX_Breath));
				local elTxt = "外家把式";
				if (c.m.Slots[0].ManualID != null)
				{
					local mdef = ::Wuxia.Slots.getManualDef(c.m.Slots[0].ManualID);
					if (mdef != null && mdef.Element != null && (mdef.Element in ::Wuxia.Text.Elements))
						elTxt = ::Wuxia.Text.Elements[mdef.Element] + "内息";
				}
				local apBonus = c.getPermanentAPBonus();
				local apNote = apBonus > 0 ? (" · 破境 " + (9 + apBonus) + " AP") : "";
				ret.push({
					id = 96,
					type = "text",
					icon = "ui/wx_icons/wx_icon_qi.png",
					text = "[color=#094039]【武学气象】" + elTxt + " · 身怀 " + cnt + " 门功法" + apNote + "[/color]"
				});
			}
		}

		if (("WX_DynEra" in this.m) && this.m.WX_DynEra >= 1)
		{
			local eraLbl = ("WX_DynLabel" in this.m) ? this.m.WX_DynLabel : "江湖历战";
			ret.push({
				id = 94,
				type = "text",
				icon = "ui/icons/xp_received.png",
				text = "[color=#5e2c00]【江湖演进 · " + eraLbl + "】第 " + this.m.WX_DynEra + " 阶历战强敌[/color]"
			});
		}
		// Skill entries are relative to ui/, actor tooltip rows to gfx/.
		foreach (row in ret)
			if (row != null && "icon" in row && typeof row.icon == "string" && row.icon.find("skills/wx_") == 0)
				row.icon = "ui/" + row.icon;
		return ret;
	};
});
