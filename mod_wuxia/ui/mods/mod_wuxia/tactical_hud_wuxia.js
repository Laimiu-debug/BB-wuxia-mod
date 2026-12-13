/* ============================================================================
 * BB Wuxia Mod - Tactical Combat HUD Synchronization (v2 Vanilla-Isomorphic)
 * Dynamic AP Cells (9/10/11 + Gold Burst), Positive Qi Conversion on Vanilla
 * Fatigue Bar, and Clean AP Cost Micro-Label on Tactical Skill Slots.
 * Strictly ES3-compatible (no let/const/=>/template literals/class).
 * ============================================================================ */
(function () {
	'use strict';

	if (typeof TacticalScreenTurnSequenceBarModule === 'undefined') return;

	// 1. Dynamic AP Bar Marks & Positive Internal Qi Conversion
	var origUpdateStats = TacticalScreenTurnSequenceBarModule.prototype.updateStatsPanel;
	TacticalScreenTurnSequenceBarModule.prototype.updateStatsPanel = function (data) {
		if (!data || data.isEnemy) return origUpdateStats.call(this, data);
		var display = $.extend({}, data);
		var keys = ProgressbarValueIdentifier;
		var previewAP = keys.ActionPointsPreview in data && keys.ActionPointsMaxPreview in data;
		if (keys.ActionPoints in data && keys.ActionPointsMax in data) {
			this.mWXPermanentAP = 'wxPermanentAP' in data ? data.wxPermanentAP : data[keys.ActionPointsMax];
			this.mWXCurrentAP = data[keys.ActionPoints];
		}

		var current = previewAP ? data[keys.ActionPointsPreview] : this.mWXCurrentAP;
		var permanent = this.mWXPermanentAP;
		var cells = Math.max(permanent, this.mWXCurrentAP, current);
		var hasAP = (keys.ActionPoints in data || previewAP) && cells > 0;
		if (hasAP) {
			if (keys.ActionPointsMax in data) display[keys.ActionPointsMax] = cells;
			if (previewAP) display[keys.ActionPointsMaxPreview] = cells;
			display[keys.ActionPointsLabel] = current + ' / ' + permanent;
		}

		if (keys.Fatigue in data && keys.FatigueMax in data) {
			display[keys.Fatigue] = Math.max(0, data[keys.FatigueMax] - data[keys.Fatigue]);
			display[keys.FatigueLabel] = '内息 ' + display[keys.Fatigue] + ' / ' + data[keys.FatigueMax];
		}
		if (keys.FatiguePreview in data && keys.FatigueMaxPreview in data) {
			display[keys.FatiguePreview] = Math.max(0, data[keys.FatigueMaxPreview] - data[keys.FatiguePreview]);
			display[keys.FatigueLabel] = '内息 ' + display[keys.FatiguePreview] + ' / ' + data[keys.FatigueMaxPreview];
		}
		origUpdateStats.call(this, display);
		if (!hasAP || !this.mLeftStatsRows || !this.mLeftStatsRows.ActionPoints) return;

		var parent = this.mLeftStatsRows.ActionPoints.Progressbar.parent();
		var marks = parent.children('.wx-ap-marks');
		if (!marks.length) marks = $('<div class="wx-ap-marks"></div>').appendTo(parent);
		if (marks.children().length !== cells) {
			marks.empty();
			for (var i = 0; i < cells; i++) {
				$('<span></span>').css({ left: (i * 100 / cells) + '%', width: (100 / cells) + '%' }).appendTo(marks);
			}
		}
		marks.children().each(function (index) {
			$(this).toggleClass('wx-ap-burst', index >= permanent && index < current);
		});
	};

	// 2. Clean AP·Qi Micro-Label, Lineage Accent & Hotkey/Wheel Paging on Tactical Skill Slots
	var skillsPerPage = 9;
	var activeTurnBarRef = null;
	var keybound = false;

	function ensurePagerInputBindings(bar) {
		activeTurnBarRef = bar;
		if (bar && bar.mSkillsContainer && !bar.mWXWheelBound) {
			bar.mWXWheelBound = true;
			bar.mSkillsContainer.on('mousewheel DOMMouseScroll', function (_evt) {
				var slots = bar.mSkillsContainer.children('.l-skill');
				var pages = Math.ceil(slots.length / skillsPerPage);
				if (pages <= 1) return;
				var oe = _evt.originalEvent;
				var delta = oe ? (oe.wheelDelta || -oe.detail || 0) : 0;
				var dir = delta < 0 ? 1 : -1;
				showSkillPage(bar, ((bar.mWXSkillPage || 0) + dir + pages) % pages);
				_evt.preventDefault();
				_evt.stopPropagation();
				return false;
			});
		}
		if (!keybound) {
			keybound = true;
			$(document).on('keydown.wxSkillPager', function (_e) {
				if (!activeTurnBarRef || !activeTurnBarRef.mSkillsContainer || !activeTurnBarRef.mSkillsContainer.is(':visible')) return;
				var tag = (_e.target && _e.target.tagName) ? _e.target.tagName.toUpperCase() : '';
				if (tag === 'INPUT' || tag === 'TEXTAREA') return;
				// Backtick (`) or [ / ] cycles active martial skill bar pages!
				if (_e.keyCode === 192 || _e.keyCode === 219 || _e.keyCode === 221) {
					var slots = activeTurnBarRef.mSkillsContainer.children('.l-skill');
					var pages = Math.ceil(slots.length / skillsPerPage);
					if (pages > 1) {
						var step = (_e.keyCode === 219) ? -1 : 1;
						showSkillPage(activeTurnBarRef, ((activeTurnBarRef.mWXSkillPage || 0) + step + pages) % pages);
						_e.stopPropagation();
						return false;
					}
				}
			});
		}
	}

	function showSkillPage(bar, page) {
		ensurePagerInputBindings(bar);
		var slots = bar.mSkillsContainer.children('.l-skill');
		var pages = Math.ceil(slots.length / skillsPerPage);
		var pager = bar.mSkillsContainer.children('.wx-skill-page');
		bar.mWXSkillPage = Math.max(0, Math.min(page, pages - 1));
		slots.each(function (i) {
			$(this).toggle(Math.floor(i / skillsPerPage) === bar.mWXSkillPage);
		});
		if (pages <= 1) {
			pager.remove();
			return;
		}
		if (!pager.length) {
			pager = $('<button type="button" class="wx-skill-page" title="切换招式页（快捷键 ` 或 [ ]，亦可在技能栏滚轮翻页）"></button>').appendTo(bar.mSkillsContainer);
			pager.on('click', function () { showSkillPage(bar, (bar.mWXSkillPage + 1) % pages); });
		}
		pager.text('换页[`] ' + (bar.mWXSkillPage + 1) + '/' + pages);
	}

	if (TacticalScreenTurnSequenceBarModule.prototype.addSkillToList) {
		var origAddSkill = TacticalScreenTurnSequenceBarModule.prototype.addSkillToList;
		TacticalScreenTurnSequenceBarModule.prototype.addSkillToList = function (_entity, _skill, _label) {
			origAddSkill.call(this, _entity, _skill, _label);
			if (!this.mSkillsContainer || !_skill) return;

			var skillLayout = this.mSkillsContainer.children('.l-skill:last');
			if (!skillLayout.length) return;
			if (this.mWXSkillEntity !== _entity.id) {
				this.mWXSkillEntity = _entity.id;
				this.mWXSkillPage = 0;
			}
			if (_label > skillsPerPage) {
				var pos = this.mSkillsContainer.children('.l-skill').eq((_label - 1) % skillsPerPage)[0].style;
				skillLayout.css({ left: pos.left, bottom: pos.bottom });
			}

			var skillBox = skillLayout.children('.skill:first');
			if (skillBox.length) {
				if (_skill.wxLineage && _skill.wxLineage !== 'basic') {
					skillBox.addClass('wx-lin-' + _skill.wxLineage);
				}
				if (typeof _skill.wxAp === 'number' && _skill.wxAp > 0 && !skillBox.children('.wx-tac-skill-cost').length) {
					var lackAp = (typeof _skill.wxAvailAp === 'number') && (_skill.wxAvailAp < _skill.wxAp);
					var lackQi = (typeof _skill.wxQi === 'number' && _skill.wxQi > 0 && typeof _skill.wxAvailQi === 'number') && (_skill.wxAvailQi < _skill.wxQi);
					var apCls = lackAp ? ' is-lack' : '';
					var qiHtml = '';
					if (_skill.wxLineage && _skill.wxLineage !== 'basic' && typeof _skill.wxQi === 'number' && _skill.wxQi > 0) {
						qiHtml = '<span class="wx-qi-sub' + (lackQi ? ' is-lack' : '') + '">·' + String(_skill.wxQi) + '</span>';
					}
					skillBox.append('<div class="wx-tac-skill-cost' + apCls + '">' + String(_skill.wxAp) + qiHtml + '</div>');
				}
			}
		};
	}

	var origShowSkills = TacticalScreenTurnSequenceBarModule.prototype.showEntitySkillbar;
	TacticalScreenTurnSequenceBarModule.prototype.showEntitySkillbar = function (show) {
		if (show && this.mSkillsContainer) showSkillPage(this, this.mWXSkillPage || 0);
		return origShowSkills.call(this, show);
	};

	var origSelectSkill = TacticalScreenTurnSequenceBarModule.prototype.selectSkill;
	TacticalScreenTurnSequenceBarModule.prototype.selectSkill = function (skill) {
		var result = origSelectSkill.call(this, skill);
		if (skill && skill.select && this.mSkillsContainer) {
			var selected = this.searchSkillDIV(skill);
			if (selected) showSkillPage(this, Math.floor(selected.index / skillsPerPage));
		}
		return result;
	};

	var turnBar = TacticalScreenTurnSequenceBarModule.prototype;
	var enableFirstSelection = turnBar.enableFirstEntitySelection;
	turnBar.enableFirstEntitySelection = function (enable) {
		if (!enable) return enableFirstSelection.call(this, false);
		if (this.mFirstEntitySelectionTimer !== null) return;
		var bar = this;
		var normalWidth = this.mFirstSlotNormalSizeEntityTemplate.outerWidth(true);
		var fullWidth = this.mFirstSlotFullSizeEntityTemplate.outerWidth(true);
		this.mFirstEntitySelectionTimer = setInterval(function () {
			var slot = bar.mEntitySliderContainer.children('.l-entity:not([in-removal])').first();
			if (!slot.length) return;
			var previousHidden = slot.prev().attr('is-hidden-to-player') === 'true';
			var left = slot.position().left;
			if (left < 0 || left >= (previousHidden ? normalWidth / 2 : fullWidth)) return;
			enableFirstSelection.call(bar, false);
			bar.selectFirstEntity(slot.data('entity'), slot, previousHidden);
		}, this.mFirstEntitySelectionTimerInterval);
	};

	// The same actor may have a new portrait after waiting or changing rounds.
	var notifyFirstSlot = turnBar.notifyBackendEntityEntersFirstSlot;
	turnBar.notifyBackendEntityEntersFirstSlot = function (id, callback) {
		var bar = this;
		var slot = this.mEntitySliderContainer.children('.l-entity:not([in-removal])').first();
		return notifyFirstSlot.call(this, id, function (data) {
			var entity = slot.data('entity');
			if (bar.mEntitySliderContainer && slot.parent()[0] === bar.mEntitySliderContainer[0] &&
				!slot.is('[in-removal]') && entity && entity.id === id) callback(data);
		});
	};

	// Velocity keeps running after jQuery.empty() discards the image and its placeholder.
	function stopTurnAnimations(bar) {
		bar.enableFirstEntitySelection(false);
		if (bar.mEntitySliderContainer) {
			bar.mEntitySliderContainer.find('.l-entity .image-layer img').each(function () {
				cancelTurnPortrait($(this));
			});
			bar.mEntitySliderContainer.find('.entity-slider, .l-entity, .l-entity img').velocity('stop', true);
		}
	}
	var clearTurnBar = turnBar.clear;
	turnBar.clear = function () {
		stopTurnAnimations(this);
		return clearTurnBar.apply(this, arguments);
	};
	var destroyTurnBar = turnBar.destroyDIV;
	turnBar.destroyDIV = function () {
		stopTurnAnimations(this);
		return destroyTurnBar.apply(this, arguments);
	};

	// The first-slot animation can finish after a death or a second wait.
	// A pending procedural path must never enter its unconditional newImage cache.
	function cancelTurnPortrait(img) {
		var pending = img.data('wxPortrait');
		if (pending && pending.timer) clearTimeout(pending.timer);
		img.removeData('wxPortrait');
	}
	var origUpdateEntityImage = turnBar.updateEntityImage;
	// A new ContentID alone is not a reason to re-render an identical portrait.
	// Keep this on the image, never on the actor or across different turn slots.
	function sameTurnFrame(img, data) {
		var shown = img.data('wxFrame');
		return shown && data.wxPortraitFrame && shown.id === data.id &&
			shown.key === data.wxPortraitFrame && shown.src === img.attr('src') &&
			shown.x === data.imageOffsetX && shown.y === data.imageOffsetY;
	}
	function paintTurnFrame(bar, img, data, div) {
		img.off('error.wxFrame').removeData('wxFrame');
		origUpdateEntityImage.call(bar, data, div);
		if (data.imagePath && data.wxPortraitFrame && img.attr('src') === Path.PROCEDURAL + data.imagePath) {
			img.data('wxFrame', { id: data.id, key: data.wxPortraitFrame, src: img.attr('src'),
				x: data.imageOffsetX, y: data.imageOffsetY });
			img.one('error.wxFrame', function () { img.removeData('wxFrame'); });
		}
	}
	turnBar.updateEntityImage = function (data, div) {
		if (!data || !div || !div.length || div.is('[in-removal]') || !div.parent().length) return;
		var bar = this, img = div.find('.image-layer:first img:first');
		if (!img.length || !img.data('placeholder')) return;
		cancelTurnPortrait(img);
		var current = img.attr('src'), uri = data.imagePath ? Path.PROCEDURAL + data.imagePath : '';
		if (data.hitpoints !== undefined && data.hitpoints <= 0) return;
		if (!uri || !current || uri.indexOf(Path.PROCEDURAL + 'tacticalentity(') !== 0) {
			return paintTurnFrame(bar, img, data, div);
		}
		// A newer appearance supersedes any queued fog-of-war placeholder.
		img.data('newImage', false);
		if (current === uri || sameTurnFrame(img, data)) return;
		var pending = { timer: null, waits: 0 };
		img.data('wxPortrait', pending);
		function attached() {
			var actor = div.data('entity');
			return img.data('wxPortrait') === pending && actor && actor.id === data.id &&
				!div.is('[in-removal]') && bar.mEntitySliderContainer &&
				div.parent()[0] === bar.mEntitySliderContainer[0] && img.data('placeholder') && img.parent().length;
		}
		function refresh() {
			if (!attached()) return;
			// Keep the old visible frame during the tween. If the animation
			// has been cancelled, let the next HUD event drive the refresh.
			if (img.data('is-scaling')) {
				if (++pending.waits <= 20) pending.timer = setTimeout(refresh, 40);
				else cancelTurnPortrait(img);
				return;
			}
			// Request the current turn entry only once per coalesced change.
			// It may already have disappeared, died, or returned to fog.
			bar.notifyBackendQueryEntity(data.id, function (live) {
				if (!attached()) return;
				cancelTurnPortrait(img);
				if (!live || live.id !== data.id || live.hitpoints <= 0 || img.data('is-scaling')) return;
				if (!live.imagePath && !live.imagePathFoW) return;
				if (!sameTurnFrame(img, live)) paintTurnFrame(bar, img, live, div);
			});
		}
		pending.timer = setTimeout(refresh, 55);
	};
})();

/* The battle card is a child of the tactical screen. It disappears with the
 * parent when the inventory or results open. Text never contains raw HTML. */
(function () {
    'use strict';
    if (typeof TacticalScreen === 'undefined') return;
    var root = 'coui://gfx/ui/';
    var css =
        '.wx-bguide{position:absolute;right:1.2rem;top:8.6rem;width:38rem;max-width:33%;z-index:3;'+
        'font-family:"Microsoft YaHei","SimHei",sans-serif;font-size:1.65rem;line-height:2.3rem;'+
        'color:#eee1c0;pointer-events:none;background:#211e1a;background:rgba(25,25,23,.94);'+
        'border:.1rem solid #94784e;box-shadow:0 .25rem .75rem rgba(0,0,0,.55);text-align:left;}'+
        '.wx-bguide *{box-sizing:border-box;}'+
        '.wx-bguide .wx-btitle{display:block;position:relative;color:#f2dcac;font-size:2rem;line-height:3.1rem;'+
        'margin:0;padding:.35rem 4rem .35rem 1.3rem;white-space:nowrap;text-shadow:0 .1rem .15rem #120e08;'+
        'background:-webkit-linear-gradient(left,#60342a,#30211c 77%,#28211b);border-bottom:.1rem solid #7a6345;}'+
        '.wx-bguide .wx-bname{display:block;overflow:hidden;text-overflow:ellipsis;margin-right:12rem;}'+
        '.wx-bguide .wx-bswitch{position:absolute;right:.35rem;top:.25rem;display:block;pointer-events:auto;'+
        'text-align:center;color:#eacb93;cursor:pointer;border:.1rem solid #816749;font-size:1.45rem;'+
        'line-height:2.8rem;width:3.1rem;height:3rem;background:#322824;}'+
        '.wx-bguide .wx-bswitch:hover,.wx-bguide .wx-bswitch:focus{color:#fff1c0;background:#5c4231;}'+
        '.wx-bguide .wx-bstate{position:absolute;right:4.6rem;top:.25rem;font-size:1.68rem;color:#ffda91;}'+
        '.wx-bguide .wx-bbody{padding:1rem 1.15rem 1.1rem 1.15rem;}'+
        '.wx-bguide .wx-bview{position:relative;min-height:6.35rem;}'+
        '.wx-bguide .wx-bimage{position:absolute;top:0;left:0;width:6rem;height:6rem;border:.1rem solid #ad8951;}'+
        '.wx-bguide .wx-bcopy{margin-left:7.1rem;}'+
        '.wx-bguide .wx-bsub{color:#c3b598;font-size:1.45rem;line-height:1.95rem;overflow:hidden;white-space:nowrap;text-overflow:ellipsis;}'+
        '.wx-bguide .wx-bdesc{color:#f4e7c9;line-height:2.2rem;word-wrap:break-word;max-height:6.6rem;overflow:hidden;}'+
        '.wx-bguide .wx-brow{display:table;width:100%;margin-top:.7rem;border-collapse:collapse;}'+
        '.wx-bguide .wx-blamp{display:table-cell;width:33.33%;position:relative;vertical-align:middle;padding:.4rem .1rem .4rem 4.4rem;'+
        'font-size:1.5rem;line-height:1.95rem;background:rgba(215,181,119,.09);border-right:.2rem solid #241e17;}'+
        '.wx-blamp img{position:absolute;left:.25rem;top:.4rem;width:3.9rem;height:3.9rem;}'+
        '.wx-blamp small{display:block;color:#efc27b;font-size:1.35rem;white-space:nowrap;}'+
        '.wx-blamp.wx-out{opacity:.59;}.wx-blamp.wx-out img{opacity:.27;}'+
        '.wx-blamp.wx-out small{color:#d0c9bb;}.wx-blamp.wx-low small{color:#ff9b78;}'+
        '.wx-bguide .wx-bnote{margin-top:.9rem;padding:.65rem .25rem 0 0;border-top:.1rem solid #685238;line-height:2.2rem;color:#fcdda2;word-break:break-all;}'+
        '.wx-bguide.wx-follow .wx-bnote{color:#9de9d2;}.wx-bguide.wx-follow .wx-btitle{background:#27423e;}'+
        '.wx-bguide.wx-won .wx-bnote{color:#aed2b2;}'+
        '.wx-bguide.wx-fold .wx-bbody,.wx-bguide.wx-plain .wx-bimage,.wx-bguide .wx-brow.wx-none{display:none;}'+
        '.wx-bguide.wx-fold{width:28rem;}.wx-bguide.wx-plain .wx-bcopy{margin-left:0;}'+
        '.wx-bguide.wx-plain .wx-bview{min-height:0;}'+
        '@media (max-width:1450px),(max-height:840px){.wx-bguide{font-size:1.5rem;width:34rem;top:8.1rem;right:.8rem;}'+
        '.wx-bguide .wx-bbody{padding:.65rem .9rem;}.wx-bguide .wx-bcopy{margin-left:6.3rem;}'+
        '.wx-bguide .wx-bimage{width:5.6rem;height:5.6rem;}.wx-bguide .wx-blamp{padding-left:3.9rem;}'+
        '.wx-blamp img{width:3.4rem;height:3.4rem;top:.55rem;}.wx-bguide .wx-bnote{margin-top:.55rem;padding-top:.45rem;}}';
    function element(tag, name, parent) {
        return $('<' + tag + '/>').addClass(name).appendTo(parent);
    }
    function make(host) {
        if (!document.getElementById('wx-bguide-css')) {
            var style = document.createElement('style');
            style.id = 'wx-bguide-css';
            style.type = 'text/css';
            style.appendChild(document.createTextNode(css));
            document.getElementsByTagName('head')[0].appendChild(style);
        }
        var g = {};
        g.panel = element('div', 'wx-bguide', host).attr('role','region').attr('aria-label','首领战况');
        var header = element('div', 'wx-btitle', g.panel);
        g.name = element('span', 'wx-bname', header);
        g.state = element('span', 'wx-bstate', header);
        g.toggle = element('div','wx-bswitch',header).attr('role','button').attr('tabindex',0);
        g.body = element('div','wx-bbody',g.panel);
        var view = element('div','wx-bview',g.body);
        g.icon = element('img','wx-bimage',view).attr('alt','');
        var copy = element('div','wx-bcopy',view);
        g.meta = element('div','wx-bsub',copy);
        g.detail = element('div','wx-bdesc',copy);
        g.row = element('div','wx-brow',g.body);
        g.lamps = [];
        for (var i = 0; i < 3; i++) {
            var item = element('div','wx-blamp',g.row);
            g.lamps.push({cell:item,img:element('img','wx-bart',item).attr('alt',''),
                name:element('span','wx-btag',item), status:element('small','wx-brole',item)});
        }
        g.note = element('div','wx-bnote',g.body).attr('aria-live','polite');
        function fold(on) {
            g.panel.toggleClass('wx-fold',on);
            g.toggle.text(on ? '展' : '收').attr('aria-expanded',on ? 'false' : 'true')
                .attr('aria-label',on ? '展开首领战况' : '收起首领战况');
        }
        g.toggle.on('mousedown mouseup',function(e){ e.stopPropagation(); });
        g.toggle.on('click keydown',function(e){
            if (e.type === 'keydown' && e.which !== 13 && e.which !== 32) return;
            e.preventDefault();
            e.stopPropagation();
            fold(!g.panel.hasClass('wx-fold'));
        });
        fold(false);
        return g;
    }
    function show(d) {
        var g = this.mWXBossGuide;
        if (!d || d.hidden === true) {
            if (g) g.panel.remove();
            this.mWXBossGuide = null;
            return;
        }
        if (!this.mContainer || !this.mContainer.length) return;
        if (!g || g.panel.parent()[0] !== this.mContainer[0]) g = this.mWXBossGuide = make(this.mContainer);
        g.panel.toggleClass('wx-follow', d.mode === 'follow').toggleClass('wx-won', d.mode === 'won')
            .toggleClass('wx-plain', !d.key);
        if (d.key && g.key !== d.key) g.icon.attr('src',root+'events/wx_omen_'+d.key+'.png');
        g.key = d.key;
        g.name.text(d.title);
        g.state.text(d.state);
        g.meta.text(d.time + (d.cooldown > 0 && d.mode !== 'won' ? '   ·   冷却 ' + d.cooldown : ''));
        g.detail.text(d.detail);
        g.note.text(d.prompt);
        var lamps = d.lamps || [];
        g.row.toggleClass('wx-none', lamps.length !== 3);
        for (var i=0; i<lamps.length && i<3; i++) {
            var lamp = lamps[i], el = g.lamps[i];
            el.cell.toggleClass('wx-out',!lamp.lit).toggleClass('wx-low',!!lamp.low);
            if (el.last !== lamp.icon) el.img.attr('src',root+'icons/wx_fox_'+lamp.icon+'.png');
            el.last = lamp.icon;
            el.name.text(lamp.label + (lamp.health < 0 ? '' : ' ' + lamp.health));
            el.status.text(lamp.role);
        }
    }
    var proto = TacticalScreen.prototype;
    proto.wxBossGuide = show;
    var release = proto.destroyDIV;
    if (release) proto.destroyDIV = function () {
        show.call(this, null);
        return release.apply(this,arguments);
    };
    if (typeof Screens !== 'undefined' && Screens['TacticalScreen']) Screens['TacticalScreen'].wxBossGuide = show;
})();
