/* ============================================================================
 * BB Wuxia Mod - Global System UI Synchronization & Overhaul Bus (v2)
 * Vanilla-Isomorphic Architecture: Uses 100% vanilla UI textures, fonts, and
 * palette (#dda21f / #d7b174 / #bd9d71 / #CD2626 / #d6dbe9), while delivering
 * Positive Qi bar, Wuxia silver/supply icons, Town Shop signboards, Vault slot
 * highlights, and a Vanilla-skinned 44-Sect Relations Dialog.
 * Strictly ES3-compliant (zero let/const/arrow/template-literals/class).
 * ============================================================================ */

(function () {
	'use strict';

	// Retain the authored column widths. Measure in the host's own coordinate
	// system so the game's root UI scaling is not applied a second time.
	function wxFitDialog(_backdrop) {
		var host = _backdrop && _backdrop[0];
		if (!host || !host.clientWidth || !host.clientHeight) return;
		var dlg = _backdrop.children('.wx-sect-dialog, .wx-sanctum-dialog, .wx-alc-dialog, .wx-gmb-dialog, .wx-ready-dialog')[0];
		if (!dlg) return;
		var css = dlg.style;
		css.maxWidth = 'none';
		css.maxHeight = 'none';
		var width = dlg.offsetWidth, height = dlg.offsetHeight;
		if (!width || !height) return;
		var scale = Math.min(1, (host.clientWidth - 12) / width, (host.clientHeight - 12) / height);
		if (scale <= 0) return;
		css.margin = '0';
		css.right = 'auto';
		css.bottom = 'auto';
		css.left = Math.floor((host.clientWidth - width * scale) / 2) + 'px';
		css.top = Math.floor((host.clientHeight - height * scale) / 2) + 'px';
		css.webkitTransformOrigin = css.transformOrigin = '0 0';
		css.webkitTransform = css.transform = scale < 1 ? 'scale(' + scale + ')' : 'none';
	}

	window.WX_fitDialog = wxFitDialog;
	$(window).off('resize.wxDialog').on('resize.wxDialog', function () {
		$('.wx-sect-backdrop, .wx-sanctum-backdrop, .wx-alc-backdrop, .wx-gmb-backdrop').each(function () {
			wxFitDialog($(this));
		});
	});

	function wxEsc(_s) {
		if (_s === null || typeof _s === 'undefined') return '';
		return String(_s)
			.split('&').join('&amp;')
			.split('<').join('&lt;')
			.split('>').join('&gt;')
			.split('"').join('&quot;');
	}

	function wxShowFloatingBanner(_host, _msg, _isErr) {
		if (!_msg) return;
		if (window.WX_Showcase && window.WX_Showcase.plaque) {
			var isBarber = (_host && _host.find && _host.find('.wx-disguise-root').length > 0);
			window.WX_Showcase.plaque({
				title: _isErr ? '未能成行' : (isBarber ? '铜镜易容阁' : '江湖传讯'),
				message: _msg,
				icon: _isErr
					? 'ui/wx_icons/wx_seal_cinnabar.png'
					: (isBarber ? 'ui/wx_icons/wx_glyph_mirror.png' : 'ui/wx_icons/wx_glyph_sect_token.png'),
				isError: !!_isErr
			});
			return;
		}
		if (!_host || !_host.length) return;
		var banner = _host.children('.wx-screen-banner');
		if (!banner.length) {
			banner = $('<div class="wx-screen-banner" style="display:none;"></div>');
			_host.append(banner);
		}
		if (banner.data('wxTimer')) {
			clearTimeout(banner.data('wxTimer'));
		}
		banner
			.removeClass('is-ok is-err')
			.addClass(_isErr ? 'is-err' : 'is-ok')
			.text(_msg)
			.stop(true, true)
			.show();
		var tid = setTimeout(function () {
			banner.fadeOut(240);
		}, 3200);
		banner.data('wxTimer', tid);
	}

	// ------------------------------------------------------------------------
	// 1. O(1) Economy & Jianghu Asset Icon Mapping (Vanilla stat/slot icons kept!)
	// ------------------------------------------------------------------------
	var WX_ICON_MAP = {
		'ui/icons/asset_money.png':       'ui/wx_icons/wx_asset_money.png',
		'ui/icons/asset_daily_money.png': 'ui/wx_icons/wx_asset_money.png',
		'ui/icons/money.png':             'ui/wx_icons/wx_icon_money.png',
		'ui/tooltips/money.png':          'ui/wx_icons/wx_icon_money_small.png',
		'ui/icons/asset_food.png':        'ui/wx_icons/wx_asset_food.png',
		'ui/icons/asset_daily_food.png':  'ui/wx_icons/wx_asset_food.png',
		'ui/icons/asset_supplies.png':    'ui/wx_icons/wx_asset_supplies.png',
		'ui/icons/asset_ammo.png':        'ui/wx_icons/wx_asset_ammo.png',
		'ui/icons/asset_medicine.png':    'ui/wx_icons/wx_asset_medicine.png',
		'ui/icons/relations.png':         'ui/wx_icons/wx_glyph_sect_token.png'
	};

	if (typeof Asset !== 'undefined') {
		Asset.ICON_ASSET_MONEY       = 'ui/wx_icons/wx_asset_money.png';
		Asset.ICON_ASSET_DAILY_MONEY = 'ui/wx_icons/wx_asset_money.png';
		Asset.ICON_MONEY             = 'ui/wx_icons/wx_icon_money.png';
		Asset.ICON_MONEY_SMALL       = 'ui/wx_icons/wx_icon_money_small.png';
		Asset.ICON_ASSET_FOOD        = 'ui/wx_icons/wx_asset_food.png';
		Asset.ICON_ASSET_DAILY_FOOD  = 'ui/wx_icons/wx_asset_food.png';
		Asset.ICON_ASSET_SUPPLIES    = 'ui/wx_icons/wx_asset_supplies.png';
		Asset.ICON_ASSET_AMMO        = 'ui/wx_icons/wx_asset_ammo.png';
		Asset.ICON_ASSET_MEDICINE    = 'ui/wx_icons/wx_asset_medicine.png';
		Asset.ICON_RELATIONS         = 'ui/wx_icons/wx_glyph_sect_token.png';
		Asset.HEADER_TACTICAL_COMBAT_DIALOG        = 'ui/wx_skin/wx_header_jianghu.png';
		Asset.HEADER_COMBAT_RESULT_DIALOG          = 'ui/wx_skin/wx_header_jianghu_large.png';
		Asset.HEADER_WORLD_TOWN_SCREEN_MAIN_DIALOG = 'ui/wx_skin/wx_header_jianghu_large.png';
		Asset.HEADER_EVENT_POPUP                   = 'ui/wx_skin/wx_header_jianghu.png';
		Asset.HEADER_EVENT_POPUP_LARGE             = 'ui/wx_skin/wx_header_jianghu_large.png';
	}

	function wxUpgradeImagesIn(_root) {
		if (!_root || !_root.length) return;
		var gfxPrefix = (typeof Path !== 'undefined' && Path.GFX) ? Path.GFX : 'coui://gfx/';
		_root.find('img').each(function () {
			var src = this.getAttribute('src') || '';
			if (!src || src.indexOf('wx_') !== -1) return;
			var gIdx = src.indexOf('gfx/');
			var rel = (gIdx !== -1) ? src.substring(gIdx + 4) : src;
			if (WX_ICON_MAP.hasOwnProperty(rel)) {
				this.setAttribute('src', gfxPrefix + WX_ICON_MAP[rel]);
			}
		});
	}

	wxUpgradeImagesIn($(document.body));

	// ------------------------------------------------------------------------
	// 2. Vanilla-Isomorphic Item Slot Ownership Tags & Orange Highlight Glow
	// ------------------------------------------------------------------------
	function wxClearItemSlotBadge(_slot) {
		if (!_slot || !_slot.length) return;
		_slot.children('.wx-item-slot-badge, .wx-item-slot-hl').remove();
	}

	function wxDecorateItemSlot(_slot, _item) {
		if (!_slot || !_slot.length) return;
		wxClearItemSlotBadge(_slot);
		if (!_item || typeof _item !== 'object' || !_item.wxItemKind) return;

		if (_item.wxItemKind === 'manual') {
			var vBooks = _item.wxVaultBooks || 0;
			var lCnt = _item.wxLearnedCnt || 0;
			if (vBooks <= 0 && lCnt <= 0) {
				_slot.append('<div class="wx-item-slot-badge is-new">新</div>');
			}
		} else if (_item.wxItemKind === 'page') {
			var totalP = (_item.wxVaultPages || 0) + (_item.wxStackPages || 1);
			var reqP = _item.wxPagesReq || 3;
			if (totalP >= reqP) {
				_slot.prepend('<div class="wx-item-slot-hl"></div>');
			}
			_slot.append('<div class="wx-item-slot-badge is-page">' + totalP + '/' + reqP + '</div>');
		}
	}

	if ($.fn && $.fn.assignListItemImage) {
		var origAssignListItemImg = $.fn.assignListItemImage;
		$.fn.assignListItemImage = function (_imagePath) {
			if (!_imagePath) {
				wxClearItemSlotBadge(this);
			}
			return origAssignListItemImg.apply(this, arguments);
		};
	}

	// ------------------------------------------------------------------------
	// 3. Character Screen Left Panel: Positive Qi Bar, 8 Stats & Level-Up
	// ------------------------------------------------------------------------
	var WX_STAT_ROW_LABELS = {
		hitpoints:    '气血',
		fatigue:      '内息',
		bravery:      '定力',
		initiative:   '身法',
		meleeSkill:   '武艺',
		rangeSkill:   '射艺',
		meleeDefense: '招架',
		rangeDefense: '避暗'
	};

	var WX_SLOT_MILESTONES = {
		3:  '3 级贯通轻功身法穴',
		5:  '5 级贯通横练杂学穴',
		7:  '7 级贯通进阶专精穴，可配外功或横练杂学',
		9:  '9 级贯通自由穴，可辅修第二门内功',
		11: '11 级贯通宗师穴'
	};
	var WX_BREATH_MILESTONES = {
		2: ['雁行', 'pair', '独当', 'lone'],
		4: ['借力', 'turn', '守望', 'guard'],
		6: ['奔袭', 'rush', '回澜', 'tide'],
		8: ['定心', 'heart', '封脉', 'cloth']
	};

	if (typeof CharacterScreenStatsModule !== 'undefined') {
		var origSetProgressbarValues = CharacterScreenStatsModule.prototype.setProgressbarValues;
		CharacterScreenStatsModule.prototype.setProgressbarValues = function (_data) {
			if (!_data || typeof ProgressbarValueIdentifier === 'undefined') {
				return origSetProgressbarValues.call(this, _data);
			}
			var d = $.extend({}, _data);
			var k = ProgressbarValueIdentifier;

			if ((k.Fatigue in d) && (k.FatigueMax in d) && d[k.FatigueMax] !== null) {
				var availQi = Math.max(0, d[k.FatigueMax] - d[k.Fatigue]);
				d[k.Fatigue] = availQi;
				d[k.FatigueLabel] = availQi + ' / ' + d[k.FatigueMax];
			}

			origSetProgressbarValues.call(this, d);
		};
	}

	if (typeof CharacterScreenLeftPanelHeaderModule !== 'undefined') {
		if (CharacterScreenLeftPanelHeaderModule.prototype.setLevelUpDialogContentProgressbarValue) {
			var origSetLvlBarVal = CharacterScreenLeftPanelHeaderModule.prototype.setLevelUpDialogContentProgressbarValue;
			CharacterScreenLeftPanelHeaderModule.prototype.setLevelUpDialogContentProgressbarValue = function (_progressbarDiv, _data, _valueKey, _valueMaxKey) {
				origSetLvlBarVal.call(this, _progressbarDiv, _data, _valueKey, _valueMaxKey);
				if (_progressbarDiv && (_valueKey in _data) && _data[_valueKey] !== null && (_valueKey in WX_STAT_ROW_LABELS)) {
					_progressbarDiv.changeProgressbarLabel(WX_STAT_ROW_LABELS[_valueKey] + ' ' + _data[_valueKey]);
				}
			};
		}

		if (CharacterScreenLeftPanelHeaderModule.prototype.createLevelUpDialogSubHeader) {
			var origCreateLvlSub = CharacterScreenLeftPanelHeaderModule.prototype.createLevelUpDialogSubHeader;
			CharacterScreenLeftPanelHeaderModule.prototype.createLevelUpDialogSubHeader = function () {
				var res = origCreateLvlSub.call(this);
				if (res && this.mDataSource && this.mDataSource.getSelectedBrother) {
					var sel = this.mDataSource.getSelectedBrother();
					var ch = (sel && typeof CharacterScreenIdentifier !== 'undefined' && (CharacterScreenIdentifier.Entity.Character.Key in sel))
						? sel[CharacterScreenIdentifier.Entity.Character.Key]
						: null;
					var curLv = (ch && (CharacterScreenIdentifier.Entity.Character.Level in ch)) ? ch[CharacterScreenIdentifier.Entity.Character.Level] : 0;
					var pendingUps = (ch && ('levelUp' in ch) && ch.levelUp && typeof ch.levelUp === 'object' && ('length' in ch.levelUp)) ? ch.levelUp.length : 1;
					var milestoneLv = (pendingUps > 1) ? (curLv - pendingUps + 1) : curLv;
					if (milestoneLv in WX_SLOT_MILESTONES) {
						res.append('<div class="wx-lvlup-slot-banner">' + WX_SLOT_MILESTONES[milestoneLv] + '</div>');
					} else if (milestoneLv in WX_BREATH_MILESTONES) {
						var pair = WX_BREATH_MILESTONES[milestoneLv];
						res.append('<div class="wx-lvlup-slot-banner" title="在武学修为页点主修内功旁的铜章，战前可换行功法。">' +
							'主修内功可习　<img alt="" src="coui://gfx/ui/perks/wx_breath_' + pair[1] + '.png"/>' + pair[0] +
							'　<img alt="" src="coui://gfx/ui/perks/wx_breath_' + pair[3] + '.png"/>' + pair[2] + '</div>');
					}
				}
				return res;
			};
		}

		if (CharacterScreenLeftPanelHeaderModule.prototype.createDismissDialogContent) {
			var origCreateDismiss = CharacterScreenLeftPanelHeaderModule.prototype.createDismissDialogContent;
			CharacterScreenLeftPanelHeaderModule.prototype.createDismissDialogContent = function (_dialog) {
				var res = origCreateDismiss.call(this, _dialog);
				if (res) {
					wxUpgradeImagesIn(res);
					var desc = res.find('.font-color-description:first');
					if (desc.length) {
						desc.html(desc.html().split('战团').join('江湖义社').split('克朗').join('两纹银'));
					}
					var comp = res.find('label.blub:first');
					if (comp.length) {
						comp.html(comp.html().split('补偿金').join('遣散盘缠').split('赔偿金').join('遣散盘缠').split('克朗').join('两纹银'));
					}
				}
				return res;
			};
		}
	}

	if (typeof CharacterScreenInventoryListModule !== 'undefined' && CharacterScreenInventoryListModule.prototype.assignItemToSlot) {
		var origCharAssignSlot = CharacterScreenInventoryListModule.prototype.assignItemToSlot;
		CharacterScreenInventoryListModule.prototype.assignItemToSlot = function (_entityId, _owner, _slot, _item) {
			origCharAssignSlot.call(this, _entityId, _owner, _slot, _item);
			wxDecorateItemSlot(_slot, _item);
		};
	}

	// ------------------------------------------------------------------------
	// 4. Town Interior Screen: Leather Plaque Signboards (`wx-town-shop-sign`)
	// ------------------------------------------------------------------------
	var WX_BLDG_SIGN_LABELS = {
		'wx_bldg_crowd':         '招贤茶摊',
		'wx_bldg_marketplace':   '百货集市',
		'wx_bldg_tavern':        '迎客酒肆',
		'wx_bldg_temple':        '济世禅祠',
		'wx_bldg_weaponsmith':   '百炼铸剑坊',
		'wx_bldg_armorsmith':    '甲胄制革局',
		'wx_bldg_fletcher':      '神臂弓弩坊',
		'wx_bldg_training_hall': '讲武演武馆',
		'wx_bldg_taxidermist':   '百工丹坊',
		'wx_bldg_alchemist':     '火器奇珍局',
		'wx_bldg_arena':         '生死演武擂',
		'wx_bldg_port':          '漕运官渡口',
		'wx_bldg_barber':        '江湖易容阁',
		'wx_bldg_kennel':        '塞外驯犬坊'
	};

	function wxSetLocalSigns(_box, _names) {
		if (!_names) return;
		_box.find('.wx-town-shop-sign').each(function () {
			var plaque = $(this), src = plaque.attr('data-wx-shop') || '';
			for (var file in _names) {
				if (_names.hasOwnProperty(file) && src.indexOf(file) !== -1) {
					plaque.text(_names[file]);
					return;
				}
			}
		});
	}

	function wxResolveBuildingSign(_src) {
		if (!_src || typeof _src !== 'string') return '';
		for (var stem in WX_BLDG_SIGN_LABELS) {
			if (WX_BLDG_SIGN_LABELS.hasOwnProperty(stem) && _src.indexOf(stem) !== -1) {
				return WX_BLDG_SIGN_LABELS[stem];
			}
		}
		return '';
	}

	function wxSyncTownPlaquePosition(_settlementBox, _el, _plaque) {
		if (!_settlementBox || !_settlementBox.length || !_el || !_el.length || !_plaque || !_plaque.length) return;
		var domEl = _el[0];
		var domBox = _settlementBox[0];
		if (!domEl || !domBox) return;

		var elW = domEl.offsetWidth || _el.outerWidth() || 0;
		var elH = domEl.offsetHeight || _el.outerHeight() || 0;
		if (elW < 10 || elH < 10) return;

		var elLeft = domEl.offsetLeft;
		var elTop = domEl.offsetTop;
		var boxW = domBox.clientWidth || _settlementBox.innerWidth() || 1024;
		var boxH = domBox.clientHeight || _settlementBox.innerHeight() || 600;
		var pW = _plaque[0].offsetWidth || _plaque.outerWidth() || 112;
		var pH = _plaque[0].offsetHeight || _plaque.outerHeight() || 26;

		var leftPx = Math.round(elLeft + (elW - pW) * 0.5);
		var inset = _el.hasClass('slot0') ? 0.15 : (_el.hasClass('slot1') ? 0.1 : 0);
		var topPx = Math.round(elTop + elH * (1 - inset) - pH * 0.48);
		if (leftPx < 6) leftPx = 6;
		if (leftPx + pW > boxW - 6) leftPx = Math.max(6, boxW - pW - 6);
		if (topPx < 6) topPx = 6;
		if (topPx + pH > boxH - 4) topPx = Math.max(6, boxH - pH - 4);

		_plaque.css({
			left: leftPx + 'px',
			top: topPx + 'px',
			right: 'auto',
			bottom: 'auto'
		});
	}

	// Old campaigns can finish or hand off the letter already in transit.
	function wxPostCounter(mod, sheet) {
		var dlg = mod.mDialogContainer, bar = dlg.findDialogFooterContainer();
		bar.find('.wx-post-counter').remove();
		if (!sheet || !sheet.ok || !sheet.letter) return;
		var at = sheet.state === 'arrive';
		var label = at ? '交给' + sheet.letter.recipient : '送往' + sheet.letter.address;
		var btn = $('<button type="button" class="wx-post-counter"></button>').appendTo(bar);
		$('<img alt=""/>').attr('src','coui://gfx/ui/wx_icons/wx_seal_cinnabar.png').appendTo(btn);
		$('<span></span>').text(label).appendTo(btn);
		btn.toggleClass('is-arrived',at).attr('title',label + ' · ' + sheet.letter.title);
		btn.on('click',function (e) {
			e.stopPropagation();
			if (dlg.find('.wx-post-cover, .wx-walk-cover').length) return;
			btn.prop('disabled',true);
			SQ.call(mod.mSQHandle,'WX_postHouse',['open'],function (data) {
				btn.prop('disabled',false);
				if (data && data.ok && btn.parent().length) wxPostHouse(mod,data);
			});
		});
	}

	function wxPostHouse(mod, sheet) {
		var busy = false, reading = false;
		var cover = $('<div class="wx-choice-cover wx-post-cover"></div>').appendTo(mod.mDialogContainer);
		var box = $('<div class="wx-journey wx-post-box" role="dialog" aria-label="顺路捎信"></div>').appendTo(cover);
		var head = $('<div class="wx-jy-head"></div>').appendTo(box);
		$('<img class="wx-jy-banner" src="coui://gfx/ui/wx_icons/wx_seal_cinnabar.png" alt=""/>').appendTo(head);
		var title = line(head,'wx-jy-title','顺路捎信');
		var sub = line(head,'wx-jy-sub','');
		var top = $('<div class="wx-ls-tabs"></div>').appendTo(box);
		var job = button(top,'wx-ls-mode','随身书信',function () { show(false); });
		var album = button(top,'wx-ls-mode','信笺簿',function () { show(true); });
		var view = $('<div class="wx-ls-view wx-post-view"></div>').appendTo(box);
		var landmark = line(view,'wx-ls-title','');
		var direction = line(view,'wx-ls-verse','');
		var desk = $('<div class="wx-post-desk"></div>').appendTo(box);
		var rack = $('<div class="wx-jy-panel wx-post-rack"></div>').appendTo(desk);
		var label = $('<h4></h4>').appendTo(rack);
		var picks = $('<div class="wx-ls-list"></div>').appendTo(rack);
		var frame = $('<div class="wx-jy-panel wx-post-frame"></div>').appendTo(desk);
		var page = $('<div class="wx-post-paper"></div>').appendTo(frame);
		var foot = $('<div class="wx-ls-foot"></div>').appendTo(box);
		var note = line(foot,'wx-ls-note','');
		var go = button(foot,'wx-ls-ok','收下这封信',close);
		button(head,'wx-jy-close','',close).attr('title','收起信笺').attr('aria-label','关闭')
			.append('<img src="coui://gfx/ui/skin/icon_cross.png" alt=""/>');
		cover.on('mousedown click mousewheel DOMMouseScroll',function (e) { e.stopPropagation(); });
		cover.on('keydown',function (e) {
			if (e.which === 27) { e.preventDefault(); e.stopPropagation(); close(); }
		});
		function close() { if (!busy) cover.remove(); }
		function line(host, style, text) {
			return $('<div></div>').addClass(style).text(text).appendTo(host);
		}
		function button(host, style, name, fn) {
			return $('<button type="button"></button>').addClass(style).text(name).on('click',fn).appendTo(host);
		}
		function action(text, fn) {
			go.prop('disabled',false).text(text).off('click').on('click',fn);
		}
		function letter(heading, words, quote, mark) {
			page.empty().scrollTop(0);
			line(page,'wx-post-subject',heading);
			line(page,'wx-post-script',words);
			if (quote) line(page,'wx-post-quote',quote);
			if (mark) line(page,'wx-post-mark',mark);
		}
		function scene(home, what, where, key) {
			view.find('.wx-post-hand').remove();
			view.css('background-image','').removeClass('wx-street-view with-bearer').toggleClass('is-return', home).attr('data-story',key || 'ferry');
			page.removeClass('is-leaf');
			landmark.text(what);
			direction.text(where);
		}
		function select(name, info, value, fn, first, disabled) {
			var b = button(picks,'wx-jy-row','',function () {
				if (busy) return;
				picks.children().removeClass('is-selected');
				b.addClass('is-selected');
				fn();
			}).prop('disabled',!!disabled);
			line(b,'wx-ls-cut',name).attr('title',name);
			if (info) line(b,'wx-ls-subline',info).attr('title',info);
			if (value) line(b,'wx-post-price',value);
			if (first) { b.addClass('is-selected'); fn(); }
			return b;
		}
		function portrait(row, guest) {
			if (!guest) return;
			var title = guest.name + '　' + guest.role + '　安家银 ' + guest.price + ' 两';
			row.addClass('wx-post-contact').attr('title', title);
			$('<img alt=""/>').attr('src','coui://gfx/' + guest.portrait).prependTo(row);
		}
		function act(which, item) {
			if (busy) return;
			busy = true;
			go.prop('disabled',true);
			var args = [which,sheet.here,item.key,item.dest];
			if (which === 'refer') args.push(item.contact.key);
			SQ.call(mod.mSQHandle,'WX_postHouse',args,function (res) {
				busy = false;
				if (!res || !res.ok) { note.text((res && res.reason) || '暂时无法交信。'); action('收起',close); return; }
				if (res.assets) mod.updateAssets(res.assets);
				sheet = res;
				wxPostCounter(mod,sheet);
				if (res.slip) {
					title.text(res.slip.title);
					sub.text(sheet.town + '　·　第 ' + sheet.day + ' 日');
					job.hide();
					album.text('信笺簿 (' + sheet.archive.length + ')');
					picks.empty();
					label.text('这一程');
					scene(which !== 'pass',item.title,sheet.town,item.key);
					letter(res.slip.title,res.slip.words,res.slip.gain,which === 'pass' ? '转交' : '已达');
					note.text('此信已了。');
					if (which === 'refer') note.text('到酒肆点「四海来客」，找画像上有「荐帖」二字的人。');
					action('收起信笺',close);
				} else { show(false); note.text(res.reason || '请再看一眼签条。'); }
			});
		}
		function inHand(l) {
			scene(false,l.title + (l.reply ? ' · 回信' : ''),'送往' + l.address + '　·　' + l.direction,l.key);
			label.text(l.who || '随身书信');
			line(picks,'wx-post-prompt',l.recipient + ' 收');
			line(picks,'wx-post-hold','脚钱 ' + l.fare + ' 两　·　在途 ' + l.days + ' 日');
			if (l.contact) line(picks,'wx-post-hold','可请收信人引见' + l.contact.name);
			var pass = button(picks,'wx-jy-btn wx-post-pass','转托驿人',function () {
				letter('把信托给驿人',l.reply ? '驿人替你带回音，两程脚钱都留给他。' : '这段路由驿人接着走。你不收这趟的脚钱。',l.reply ?
					'家书已经送到，回程的故事就留给他们了。' : '后面的路，交给驿人。','转交');
				note.text('不想转托，点上方「随身书信」即可回去。');
				action('交给驿人',function () { act('pass',l); });
				pass.hide();
			});
			letter(l.reply ? '回时带句话' : '随身的家书',l.words,l.reply ? '等你带回音的是' + l.recipient + '。' : l.note,l.sender);
			note.text('到' + l.address + '后，点城镇下方交信。悬停干粮可看方位。');
			action('继续赶路',close);
		}
		function receive(l) {
			label.text('如何作答');
			scene(!l.reply,l.title + (l.reply ? ' · 回音' : ''),sheet.town + '　·　' + l.recipient + ' 收',l.key);
			if (l.speaker) {
				view.addClass('with-bearer');
				var aside = $('<div class="wx-post-hand is-aside"></div>').appendTo(view);
				var person = $('<div class="wx-post-person"></div>').appendTo(aside);
				$('<img alt=""/>').attr('src',wxToProceduralUrl(l.speaker.portrait)).appendTo(person);
				line(person,'wx-ls-cut',l.speaker.name).attr('title',l.speaker.name);
				line(person,'wx-ls-subline','「' + l.speaker.text + '」');
			}
			var g = l.contact;
			var compact = !!(g && !l.reply && l.canReply);
			picks.toggleClass('wx-post-four', compact);
			function normal() {
				letter(l.reply ? '回音已到' : '见字如面',l.words,'',l.recipient);
			}
			select('收下脚钱','银两 +' + l.fare,l.reply ? '两程结清' : (compact ? '' : '交信后告辞'),function () {
				normal();
				note.text(l.reply ? '两程脚钱一起付清，往来的故事会记入信笺簿。' : '收下脚钱，这趟便到此为止。');
				action('收 ' + l.fare + ' 两',function () { act('silver',l); });
			},true);
			if (l.reply) return;
			select('换点行装',l.room ? l.supply : '已经装满',compact ? '' : '抵作脚钱',function () {
				normal();
				note.text('收下补给' + l.supply + '，不另收银两。这趟到此为止。');
				action('收下补给',function () { act('goods',l); });
			},false,!l.room);
			if (g) {
				var row = select('引见' + g.name,g.role + '　安家银 ' + g.price + ' 两',compact ? '' : '以荐帖代脚钱',function () {
					letter('一封荐帖　·　' + g.name,g.words,'凭帖可在任意酒肆「四海来客」邀他同行。安家银 ' + g.price + ' 两，等攒够了再去也不迟。',l.recipient);
					note.text('取荐帖便不再收钱或领补给。眼下不扣银两。');
					action('收下荐帖',function () { act('refer',l); });
				});
				portrait(row,g);
			}
		}
		function archive() {
			label.text('往来信笺');
			title.text('信笺簿');
			if (!sheet.archive.length) {
				scene(false,'见字如面','行囊再小，也放得下一封家书。');
				letter('尚无来信','你头一回替人捎信的那天，这一页才算开了头。','','');
				line(picks,'wx-post-hold','亲手送到一封信后，此处就会留下那一程的故事。');
			}
			$.each(sheet.archive,function (i,r) {
				select(r.title,r.route,r.seal,function () {
					var caption = r.route + (r.who ? '　·　' + r.who + '携信' : '');
					function leaf(second) {
						scene(!second,r.title,caption,r.key);
						page.toggleClass('is-leaf',true);
						if (second) letter('回音　·　' + r.recipient + ' 致 ' + r.sender,r.answer,r.ending,r.seal);
						else letter('去信　·　' + r.sender + ' 致 ' + r.recipient,r.words,r.note,r.answer ? '' : r.seal);
						if (r.answer) {
							var b = button(page,'wx-jy-btn wx-post-turn',second ? '翻回去信' : '翻看回音',function () { SQ.call(mod.mSQHandle,'WX_turnLetter',null); leaf(!second); });
							if (second) b.insertBefore(page.find('.wx-post-mark'));
						}
					}
					leaf(false);
				},!i);
			});
			note.text(sheet.letter ? '尚有书信要送到' + sheet.letter.address + '。' : '旧信留底，收好便可出发。');
			if (sheet.letter) action('查看手里的信',function () { show(false); });
		}
		function show(book) {
			if (busy) return;
			reading = book;
			note.removeAttr('title');
			picks.empty().removeClass('wx-post-four').scrollTop(0);
			action('收起信笺',close);
			title.text(sheet.state === 'arrive' ? '有人候信' : '随身书信');
			sub.text(sheet.town + '　·　第 ' + sheet.day + ' 日');
			job.toggleClass('is-active',!reading).text(sheet.state === 'arrive' ? '交信' : '随身书信');
			album.toggleClass('is-active',reading).text('信笺簿 (' + sheet.archive.length + ')');
			if (reading) archive();
			else if (sheet.state === 'road') inHand(sheet.letter);
			else if (sheet.state === 'arrive') receive(sheet.letter);
		}
		show(reading);
	}

	function wxSquareName(box) {
		var path = box.children('img.background').first().attr('src') || '';
		var match = /wx_square_([a-z]+)(_night)?[.]jpg/.exec(path);
		return match ? match[1] + (match[2] || '') : '';
	}

	// The cutouts share the original 1024x588 artboard. Keep them in the
	// background layer, clear of the shop signs and portrait at the stairs.
	function wxStreetLife(box, day) {
		var name = wxSquareName(box);
		if (!name) return;
		var key = name.split('_')[0], odd = day % 2;
		var groups = {
			hamlet: ['hamlet','donkey','peak'], river: ['river','city','donkey'],
			fort: ['fort','donkey','hamlet'], peak: ['peak','hamlet','donkey'],
			oasis: ['oasis','fort','donkey'], city: ['city','fort','hamlet'],
			harbor: ['river','oasis','city'], snow: ['fort','peak','donkey']
		};
		var actors = groups[key], bg = box.children('img.background').first();
		if (!actors) return;
		box.children('.wx-lane').remove();
		function place(id, x, base, size) {
			$('<img class="wx-lane no-pointer-events" alt="" aria-hidden="true"/>')
				.attr('src','coui://gfx/ui/wx_fengchen/wx_walker_' + id + '.png')
				.css({left:x+'rem',top:(base-size)+'rem',width:size+'rem',height:size+'rem'}).insertAfter(bg);
		}
		if (name.indexOf('_night') !== -1) {
			place('watch',odd ? 74 : 27,odd ? 36 : 40,6.6);
			place('lantern',odd ? 28 : 74,odd ? 41 : 36,5.5);
		} else {
			place(actors[0],odd ? 73 : 27.5,odd ? 37 : 41,7.6);
			place(actors[1],odd ? 28 : 74,odd ? 40 : 36,6.2);
		place(actors[2],46,21.4,4.7);
		}
	}

	function wxRefreshTownBuildingPlaques(_mod) {
		if (!_mod || !_mod.mContainer) return;
		wxUpgradeImagesIn(_mod.mContainer);

		var settlementBox = _mod.mContainer.find('.settlement-container:first');
		if (!settlementBox.length) return;
		settlementBox.find('.wx-town-shop-sign').remove();
		settlementBox.find('.wx-town-teahouse-btn').remove();
		var dialog = _mod.mDialogContainer;
		if (dialog && _mod.mSQHandle) {
			dialog.find('.wx-post-cover, .wx-post-counter').remove();
			SQ.call(_mod.mSQHandle,'WX_postHouse',null,function (sheet) {
				if (_mod.mDialogContainer === dialog && dialog.find('.settlement-container:first')[0] === settlementBox[0])
				{
					wxPostCounter(_mod,sheet);
					if (sheet) wxSetLocalSigns(settlementBox,sheet.plaques);
					wxStreetLife(settlementBox,sheet ? sheet.marketDay : 0);
				}
			});
		}

		for (var sIdx = 0; sIdx <= 5; sIdx++) {
			(function (_idx) {
				var slotImgs = settlementBox.children('img.slot' + _idx).not('.no-pointer-events');
				if (!slotImgs.length) return;
				var el = slotImgs.first();
				var src = el.attr('src') || '';
				if (src.indexOf('wx_bldg_') === -1) return;
				var label = wxResolveBuildingSign(src);
				if (!label) return;
				var plaque = $('<div class="wx-town-shop-sign for-slot' + _idx + '">' + label + '</div>');
				plaque.attr('data-wx-shop',src);
				settlementBox.append(plaque);
				wxSyncTownPlaquePosition(settlementBox, el, plaque);
				el.off('.wxSignLoad').one('load.wxSignLoad', function () {
					wxSyncTownPlaquePosition(settlementBox, el, plaque);
				});
				setTimeout(function () {
					wxSyncTownPlaquePosition(settlementBox, el, plaque);
				}, 45);
				el.off('.wxSign').on('mouseenter.wxSign', function () {
					plaque.addClass('is-hovered');
				}).on('mouseleave.wxSign', function () {
					plaque.removeClass('is-hovered');
				});
			})(sIdx);
		}
	}

	if (typeof WorldTownScreenMainDialogModule !== 'undefined' && WorldTownScreenMainDialogModule.prototype.loadFromData) {
		var origTownMainLoad = WorldTownScreenMainDialogModule.prototype.loadFromData;
		WorldTownScreenMainDialogModule.prototype.loadFromData = function (_data) {
			origTownMainLoad.call(this, _data);
			wxRefreshTownBuildingPlaques(this);
		};
		if (typeof Screens !== 'undefined' && Screens['WorldTownScreen'] && Screens['WorldTownScreen'].mMainDialogModule) {
			Screens['WorldTownScreen'].mMainDialogModule.loadFromData = WorldTownScreenMainDialogModule.prototype.loadFromData;
		}
	}

	// ------------------------------------------------------------------------
	// 4B. Town Disguise Pavilion (`铜镜江湖易容阁` — WorldTownScreenBarberDialogModule)
	// ------------------------------------------------------------------------
	var WX_TRANSPARENT_PX = 'data:image/gif;base64,R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7';

	function wxToProceduralUrl(_imgPath) {
		if (!_imgPath) return '';
		var prefix = (typeof Path !== 'undefined' && Path.PROCEDURAL) ? Path.PROCEDURAL : 'coui://';
		return (_imgPath.indexOf('coui://') === 0 || _imgPath.indexOf('procedural://') === 0) ? _imgPath : (prefix + _imgPath);
	}

	function wxRefreshBarberListThumb(_entryEl, _imgPath, _forceRefresh) {
		if (!_entryEl || !_entryEl.length || !_imgPath) return;
		var listImg = _entryEl.find('.column.is-left img:first');
		if (!listImg.length) return;
		var fullSrc = wxToProceduralUrl(_imgPath);
		var entryData = _entryEl.data('entry') || {};
		entryData.ImagePath = _imgPath;
		var ox = ('ImageOffsetX' in entryData && entryData.ImageOffsetX !== null) ? entryData.ImageOffsetX : 0;
		var oy = ('ImageOffsetY' in entryData && entryData.ImageOffsetY !== null) ? entryData.ImageOffsetY : 0;
		if (!_forceRefresh && listImg.attr('src') === fullSrc) {
			listImg.removeClass('opacity-none');
			return;
		}
		listImg.attr('src', WX_TRANSPARENT_PX);
		setTimeout(function () {
			listImg.attr('src', fullSrc);
			if (typeof listImg.centerImageWithinParent === 'function') {
				listImg.centerImageWithinParent(ox, oy, 0.64);
			}
			listImg.removeClass('opacity-none');
		}, 24);
	}

	function wxReloadDisguisePortrait(_mod, _imgPath, _forceRefresh) {
		if (!_mod || !_mod.mContainer || !_imgPath) return;
		var fullSrc = wxToProceduralUrl(_imgPath);

		// 1. Update our dedicated CSS-centered bronze mirror <img> (immune to vanilla centerImageWithinParent clipping & stuck opacity-none!)
		var dCont = (_mod.mDetailsPanel && _mod.mDetailsPanel.Container && _mod.mDetailsPanel.Container.length)
			? _mod.mDetailsPanel.Container
			: _mod.mContainer.find('.details-container:first');
		var pBox = dCont.find('.column.is-character-portrait-container:first');
		if (_mod.mDetailsPanel && _mod.mDetailsPanel.CharacterImage && _mod.mDetailsPanel.CharacterImage.length) {
			_mod.mDetailsPanel.CharacterImage.hide();
		}
		if (pBox.length) {
			var mirrorImg = pBox.children('img.wx-barber-mirror-img');
			if (!mirrorImg.length) {
				mirrorImg = $('<img class="wx-barber-mirror-img" alt=""/>');
				pBox.append(mirrorImg);
			}
			var selected = _mod.mSelectedEntry;
			clearTimeout(_mod.mWXMirrorTimer);
			if (_forceRefresh || mirrorImg.attr('src') === fullSrc) {
				// Force CoherentUI to drop cached procedural:// bitmap via transparent 1x1 gif without flashing an icon or hiding opacity
				mirrorImg.attr('src', WX_TRANSPARENT_PX);
				_mod.mWXMirrorTimer = setTimeout(function () {
					if (_mod.mSelectedEntry !== selected) return;
					mirrorImg.attr('src', fullSrc);
				}, 24);
			} else {
				mirrorImg.attr('src', fullSrc);
			}
		}

		// 2. Sync the selected brother's left-roster thumbnail (only cache-bust when appearance actually changed!)
		var selEntry = (_mod.mSelectedEntry && _mod.mSelectedEntry.length)
			? _mod.mSelectedEntry
			: _mod.mContainer.find('.list-entry.is-selected:first');
		if (selEntry && selEntry.length && _forceRefresh) {
			wxRefreshBarberListThumb(selEntry, _imgPath, true);
		}

	}

	function wxRefreshRestoredBarberThumbs(_mod, _restoredBros) {
		if (!_restoredBros || !_restoredBros.length || !_mod.mContainer) return;
		var entries = _mod.mContainer.find('.list-entry').not(_mod.mSelectedEntry);
		for (var i = 0; i < _restoredBros.length; i++) {
			var restored = _restoredBros[i];
			if (!restored || !restored.imagePath) continue;
			entries.each(function () {
				var row = $(this);
				var data = row.data('entry');
				if (data && String(data.ID) === String(restored.broId)) {
					wxRefreshBarberListThumb(row, restored.imagePath, true);
				}
			});
		}
	}

	function wxEnsureDisguisePanel(_mod) {
		if (!_mod || !_mod.mContainer) return null;
		if (_mod.mDialogContainer) {
			_mod.mDialogContainer.find('.header:first .title:first').text('铜镜江湖易容阁');
			_mod.mDialogContainer.find('.header:first .sub-title:first').text('千面修容改换冠发名号 · 敛息潜踪消解江湖恩怨');
		}

		var dCont = (_mod.mDetailsPanel && _mod.mDetailsPanel.Container && _mod.mDetailsPanel.Container.length)
			? _mod.mDetailsPanel.Container
			: _mod.mContainer.find('.details-container:first');
		if (!dCont || !dCont.length) return null;
		dCont.addClass('wx-barber-details');

		// Hide vanilla European barber arrow rows & Accept button while keeping top Character portrait + name row intact
		dCont.children().each(function () {
			var ch = $(this);
			if (ch.hasClass('wx-disguise-root') || ch.hasClass('is-character-container')) return;
			ch.hide();
		});
		if (_mod.mDetailsPanel && _mod.mDetailsPanel.CharacterImage && _mod.mDetailsPanel.CharacterImage.length) {
			_mod.mDetailsPanel.CharacterImage.hide();
		}

		var root = dCont.children('.wx-disguise-root');
		if (!root.length) {
			root = $('<div class="wx-disguise-root"></div>');
			dCont.append(root);
		}
		return root;
	}

	function wxRenderDisguisePanel(_mod, _res, _opts) {
		if (!_mod || !_res || !_res.ok) return;
		var opts = _opts || {};
		// An earlier selection can be the only response carrying a restored roster portrait.
		wxRefreshRestoredBarberThumbs(_mod, _res.restoredBros);
		if (typeof opts.selectionSeq === 'number' && opts.selectionSeq !== _mod.mWXBarberReqSeq) return;
		var selected = (_mod.mSelectedEntry && _mod.mSelectedEntry.length) ? _mod.mSelectedEntry.data('entry') : null;
		if (selected && String(selected.ID) !== String(_res.broId)) return;
		var root = wxEnsureDisguisePanel(_mod);
		if (!root || !root.length) return;

		var switchedBro = (String(_mod.mWXCurrentBroID || '') !== String(_res.broId));
		_mod.mWXCurrentBroID = _res.broId;

		var dCont = (_mod.mDetailsPanel && _mod.mDetailsPanel.Container && _mod.mDetailsPanel.Container.length)
			? _mod.mDetailsPanel.Container
			: _mod.mContainer.find('.details-container:first');
		dCont.removeClass('display-none').addClass('display-block');

		if (_mod.mDetailsPanel && _mod.mDetailsPanel.CharacterName && _mod.mDetailsPanel.CharacterName.length) {
			_mod.mDetailsPanel.CharacterName.html(wxEsc(_res.fullName));
		}
		var selEntry = (_mod.mSelectedEntry && _mod.mSelectedEntry.length)
			? _mod.mSelectedEntry
			: _mod.mContainer.find('.list-entry.is-selected:first');
		if (selEntry && selEntry.length) {
			var entryData = selEntry.data('entry');
			if (entryData && String(entryData.ID) === String(_res.broId)) {
				entryData.Name = _res.fullName;
				var nmNode = selEntry.find('.name:first');
				if (nmNode.length) nmNode.html(wxEsc(_res.fullName));
			}
		}

		if (opts.refreshPortrait !== false) {
			wxReloadDisguisePortrait(_mod, _res.imagePath, !!opts.forcePortrait);
		}
		if (_res.assets && _mod.mAssets && typeof _mod.mAssets.loadFromData === 'function') {
			try { _mod.mAssets.loadFromData(_res.assets); } catch (_eBA) {}
		}
		if (typeof _res.money === 'number') {
			wxSyncWorldAndTownMoney(_res.money);
		}

		// Mirror bare-head toggle badge inside bronze mirror frame when brother wears headgear
		var pBox = dCont.find('.column.is-character-portrait-container:first');
		if (pBox.length) {
			pBox.children('.wx-barber-hat-pill').remove();
			if (_res.hasHeadgear) {
				var hatLbl = _res.previewBareHead ? '镜中摘帽' : '镜中戴帽';
				var hatTip = _res.previewBareHead
					? '当前在镜中暂摘冠胄以明晰发髻面容（离阁自动复戴），点击可切回戴帽预览'
					: '当前显示实际穿戴冠胄效果，点击可在镜中暂摘冠胄查看发髻胡须';
				var hatPill = $('<span class="wx-barber-hat-pill' + (_res.previewBareHead ? ' is-bare' : '') + '" title="' + wxEsc(hatTip) + '">' + hatLbl + '</span>');
				hatPill.on('click', function () {
					if (!_mod.mSQHandle) return;
					SQ.call(_mod.mSQHandle, 'onWXBarberToggleHat', [_mod.mWXCurrentBroID], function (_r) {
						if (_r && _r.ok) {
							wxRenderDisguisePanel(_mod, _r, { forcePortrait: true, keepInputs: true });
						}
					});
				});
				pBox.append(hatPill);
			}
		}

		// Render roomy 2-row Rename panel cleanly beside the top-left bronze mirror portrait
		// (Preserves unsaved typed text when stepping face/hair/beard!)
		var renameHost = dCont.find('.is-character-container .column.is-character-background-container > .row.is-bottom:first');
		if (renameHost.length) {
			var curBox = renameHost.children('.wx-disguise-rename-box');
			if (!curBox.length) {
				renameHost.html(
					'<div class="wx-disguise-rename-box">' +
						'<div class="wx-disguise-sec-hdr" style="margin-bottom:0.35rem;">改换字号 · 隐姓埋名</div>' +
						'<div class="wx-disguise-inp-row">' +
							'<span class="wx-disguise-inp-lbl">本名</span>' +
							'<input type="text" class="wx-disguise-inp" data-dinp="name" maxlength="16" value="' + wxEsc(_res.name || '') + '" placeholder="侠客本名" />' +
							'<span class="wx-disguise-btn wx-disguise-rename-btn" data-dact="rename">改换名号</span>' +
						'</div>' +
						'<div class="wx-disguise-inp-row is-last">' +
							'<span class="wx-disguise-inp-lbl">绰号</span>' +
							'<input type="text" class="wx-disguise-inp" data-dinp="title" maxlength="16" value="' + wxEsc(_res.title || '') + '" placeholder="江湖绰号(可留空)" />' +
							'<span class="wx-disguise-rename-tip">不费纹银</span>' +
						'</div>' +
					'</div>'
				);
				var doRename = function () {
					if (!_mod.mSQHandle) return;
					var nm = renameHost.find('[data-dinp="name"]').val() || '';
					var tt = renameHost.find('[data-dinp="title"]').val() || '';
					SQ.call(_mod.mSQHandle, 'onWXBarberRename', [_mod.mWXCurrentBroID, nm, tt], function (_r) {
						if (!_r) return;
						if (!_r.ok) {
							wxShowFloatingBanner(_mod.mContainer, _r.reason || '改换名号失败。', true);
							return;
						}
						wxRenderDisguisePanel(_mod, _r, { refreshPortrait: false, syncInputs: true });
						if (window.WX_Showcase && window.WX_Showcase.sweepFx) {
							var nmHost = (_mod.mDetailsPanel && _mod.mDetailsPanel.CharacterName && _mod.mDetailsPanel.CharacterName.length)
								? _mod.mDetailsPanel.CharacterName.parent()
								: renameHost;
							window.WX_Showcase.sweepFx(nmHost, {
								theme: 'gold',
								icon: 'ui/wx_icons/wx_glyph_mirror.png',
								floatText: '易名：' + (_r.fullName || ''),
								sqHandle: _mod.mSQHandle,
								soundCue: 'disguise_smoke'
							});
						} else if (_r.actionMessage) {
							wxShowFloatingBanner(_mod.mContainer, _r.actionMessage, false);
						}
					});
				};
				renameHost.find('input').on('keydown', function (_e) {
					if (_e.keyCode === 13) {
						$(this).blur();
						doRename();
						_e.preventDefault();
						_e.stopPropagation();
						return false;
					}
					if (_e.keyCode === 27) {
						$(this).blur();
						_e.stopPropagation();
						return false;
					}
					_e.stopPropagation();
				}).on('keyup keypress', function (_e) {
					_e.stopPropagation();
				});
				renameHost.find('[data-dact="rename"]').on('click', doRename);
			} else if (switchedBro || opts.syncInputs || !opts.keepInputs) {
				renameHost.find('[data-dinp="name"]').val(_res.name || '');
				renameHost.find('[data-dinp="title"]').val(_res.title || '');
			}
		}

		var lb = _res.labels || {};
		var isFem = !!lb.isFemale;
		var parts = [
			{ key: 'face',  title: '面容相貌', val: lb.faceLabel || '',  dis: false },
			{ key: 'hair',  title: '发髻冠式', val: lb.hairLabel || '',  dis: false },
			{ key: 'tone',  title: '鬓发色泽', val: lb.toneLabel || '',  dis: false },
			{ key: 'beard', title: '胡须风仪', val: isFem ? '女侠无须' : (lb.beardLabel || ''), dis: isFem },
			{ key: 'scar',  title: '战痕面饰', val: lb.scarLabel || '',  dis: false }
		];

		var rowsHtml = '';
		for (var i = 0; i < parts.length; i++) {
			var p = parts[i];
			var dCls = p.dis ? ' is-disabled' : '';
			rowsHtml +=
				'<div class="wx-disguise-step-row">' +
					'<span class="wx-disguise-step-lbl">' + wxEsc(p.title) + '</span>' +
					'<span class="wx-disguise-arr is-prev' + dCls + '" data-dstep="' + p.key + '" data-ddir="-1">&lsaquo;</span>' +
					'<span class="wx-disguise-step-val">' + wxEsc(p.val) + '</span>' +
					'<span class="wx-disguise-arr is-next' + dCls + '" data-dstep="' + p.key + '" data-ddir="1">&rsaquo;</span>' +
				'</div>';
		}

		var curMoney = (typeof _res.money === 'number') ? _res.money : 0;
		var hostCnt = _res.hostileSectCount || 0;
		var vendCnt = _res.vendettaCount || 0;
		var coldFacCnt = _res.coldFactionCount || 0;
		var dCd = _res.disguiseCd || 0;
		var oCd = _res.officialCd || 0;

		var statusParts = [];
		if (hostCnt > 0) {
			statusParts.push('恶交宗门 ' + hostCnt + ' 派' + (vendCnt > 0 ? ('（寻仇追杀 ' + vendCnt + '）') : ''));
		} else {
			statusParts.push('九州各派暂无追杀恶交');
		}
		if (coldFacCnt > 0) {
			statusParts.push('盘查冷淡：' + wxEsc(_res.coldFactionName || (coldFacCnt + ' 镇')));
		}

		var vendCost = _res.vendettaCost || 600;
		var clrDis = (dCd > 0 || hostCnt <= 0 || curMoney < vendCost) ? ' is-disabled' : '';
		var clrLbl = dCd > 0
			? ('易容消解追杀 (隔' + dCd + '日)')
			: ('易容消解追杀 (' + vendCost + '两)');
		var facDis = (oCd > 0 || coldFacCnt <= 0 || curMoney < 800) ? ' is-disabled' : '';
		var facLbl = oCd > 0
			? ('伪造官凭路引 (隔' + oCd + '日)')
			: '伪造官凭路引 (800两)';

		root.html(
			'<div class="wx-disguise-sec-hdr">千面修容 · 四十八相男女面谱</div>' +
			rowsHtml +
			'<div class="wx-disguise-mini-bar">' +
				'<span class="wx-disguise-btn" data-drnd="random">随机男侠</span>' +
				'<span class="wx-disguise-btn" data-drnd="random_fem">随机女侠</span>' +
				'<span class="wx-disguise-btn" data-drnd="reset_bg">归复本相</span>' +
			'</div>' +
			'<div class="wx-sect-gold-line"></div>' +
			'<div class="wx-disguise-sec-hdr">秘术敛息 · 消解追缉与官凭</div>' +
			'<div class="wx-disguise-status">' + statusParts.join(' · ') + '</div>' +
			'<div class="wx-disguise-secret-bar">' +
				'<span class="wx-disguise-btn is-wide' + clrDis + '" data-dact="vendetta" title="耗银 ' + vendCost + ' 两改换形貌暗记，大幅缓和至多两家恶交/寻仇宗门敌意（+22）并甩脱城外追杀队">' + wxEsc(clrLbl) + '</span>' +
				'<span class="wx-disguise-btn is-wide is-last' + facDis + '" data-dact="faction" title="耗银 800 两托驿馆暗桩换发官凭路引，缓和关系最低的地方藩镇/都护府盘查敌意（+12）">' + wxEsc(facLbl) + '</span>' +
				'<div class="clear-both"></div>' +
			'</div>'
		);

		root.find('[data-dstep]').on('click', function () {
			if (!_mod.mSQHandle || $(this).hasClass('is-disabled')) return;
			var part = $(this).attr('data-dstep');
			var dir = parseInt($(this).attr('data-ddir'), 10) || 1;
			SQ.call(_mod.mSQHandle, 'onWXBarberStepPart', [_mod.mWXCurrentBroID, part, dir], function (_r) {
				if (_r && _r.ok) wxRenderDisguisePanel(_mod, _r, { forcePortrait: true, keepInputs: true });
			});
		});

		root.find('[data-drnd]').on('click', function () {
			if (!_mod.mSQHandle) return;
			var mode = $(this).attr('data-drnd');
			SQ.call(_mod.mSQHandle, 'onWXBarberStepPart', [_mod.mWXCurrentBroID, mode, 1], function (_r) {
				if (_r && _r.ok) wxRenderDisguisePanel(_mod, _r, { forcePortrait: true, keepInputs: true });
			});
		});

		root.find('[data-dact="vendetta"]').on('click', function () {
			if (!_mod.mSQHandle || $(this).hasClass('is-disabled')) return;
			SQ.call(_mod.mSQHandle, 'onWXBarberClearVendetta', [_mod.mWXCurrentBroID], function (_r) {
				if (!_r) return;
				if (!_r.ok) {
					wxShowFloatingBanner(_mod.mContainer, _r.reason || '无法执行秘术易容。', true);
					return;
				}
				wxRenderDisguisePanel(_mod, _r, { refreshPortrait: false, keepInputs: true });
				if (_r.wxShowcase && window.WX_Showcase) {
					window.WX_Showcase.play(_r.wxShowcase, { sqHandle: _mod.mSQHandle });
				} else if (_r.actionMessage) {
					wxShowFloatingBanner(_mod.mContainer, _r.actionMessage, false);
				}
			});
		});

		root.find('[data-dact="faction"]').on('click', function () {
			if (!_mod.mSQHandle || $(this).hasClass('is-disabled')) return;
			SQ.call(_mod.mSQHandle, 'onWXBarberEaseFaction', [_mod.mWXCurrentBroID], function (_r) {
				if (!_r) return;
				if (!_r.ok) {
					wxShowFloatingBanner(_mod.mContainer, _r.reason || '无法打点官凭。', true);
					return;
				}
				wxRenderDisguisePanel(_mod, _r, { refreshPortrait: false, keepInputs: true });
				if (_r.wxShowcase && window.WX_Showcase) {
					window.WX_Showcase.play(_r.wxShowcase, { sqHandle: _mod.mSQHandle });
				} else if (_r.actionMessage) {
					wxShowFloatingBanner(_mod.mContainer, _r.actionMessage, false);
				}
			});
		});
	}

	function wxQueryDisguiseForSelected(_mod, _element) {
		if (!_mod || !_mod.mSQHandle) return;
		var el = (_element && _element.length)
			? _element
			: ((_mod.mSelectedEntry && _mod.mSelectedEntry.length) ? _mod.mSelectedEntry : (_mod.mContainer ? _mod.mContainer.find('.list-entry.is-selected:first') : null));
		var entry = (el && el.length) ? el.data('entry') : null;
		var broId = (entry && typeof entry.ID !== 'undefined') ? entry.ID : 0;
		var seq = (_mod.mWXBarberReqSeq || 0) + 1;
		_mod.mWXBarberReqSeq = seq;
		SQ.call(_mod.mSQHandle, 'onWXBarberGetState', [broId], function (_res) {
			wxRenderDisguisePanel(_mod, _res, { forcePortrait: true, syncInputs: true, selectionSeq: seq });
		});
	}

	if (typeof WorldTownScreenBarberDialogModule !== 'undefined') {
		if (WorldTownScreenBarberDialogModule.prototype.createDIV) {
			var origBarberCreateDIV = WorldTownScreenBarberDialogModule.prototype.createDIV;
			WorldTownScreenBarberDialogModule.prototype.createDIV = function (_parentDiv) {
				origBarberCreateDIV.call(this, _parentDiv);
				wxUpgradeImagesIn(this.mContainer);
				wxEnsureDisguisePanel(this);
			};
		}
		if (WorldTownScreenBarberDialogModule.prototype.loadFromData) {
			var origBarberLoad = WorldTownScreenBarberDialogModule.prototype.loadFromData;
			WorldTownScreenBarberDialogModule.prototype.loadFromData = function (_data) {
				this.mWXCurrentBroID = null;
				origBarberLoad.call(this, _data);
				wxUpgradeImagesIn(this.mContainer);
				wxEnsureDisguisePanel(this);
			};
		}
		if (WorldTownScreenBarberDialogModule.prototype.updateDetailsPanel) {
			var origBarberUpdateDetails = WorldTownScreenBarberDialogModule.prototype.updateDetailsPanel;
			WorldTownScreenBarberDialogModule.prototype.updateDetailsPanel = function (_element) {
				var self = this;
				origBarberUpdateDetails.call(this, _element);
				wxEnsureDisguisePanel(this);
				if (_element && _element.length) {
					wxQueryDisguiseForSelected(self, _element);
				}
			};
		}
		if (typeof Screens !== 'undefined' && Screens['WorldTownScreen'] && Screens['WorldTownScreen'].mBarberDialogModule) {
			var liveBarber = Screens['WorldTownScreen'].mBarberDialogModule;
			liveBarber.loadFromData = WorldTownScreenBarberDialogModule.prototype.loadFromData;
			liveBarber.updateDetailsPanel = WorldTownScreenBarberDialogModule.prototype.updateDetailsPanel;
			wxEnsureDisguisePanel(liveBarber);
		}
	}

	// ------------------------------------------------------------------------
	// 5. World Event Scroll: Jianghu Header Banner & Cinnabar Chapter Seal
	// ------------------------------------------------------------------------
	function wxClassifyEventChapter(_title) {
		var t = String(_title || '');
		if (t.indexOf('茶') !== -1 || t.indexOf('择席') !== -1 || t.indexOf('请教') !== -1 || t.indexOf('拜师') !== -1) {
			return '江湖茶肆 · 宗门择席';
		}
		if (t.indexOf('鬼市') !== -1 || t.indexOf('拍卖') !== -1 || t.indexOf('竞拍') !== -1) {
			return '无常鬼市 · 暗拍秘宝';
		}
		if (t.indexOf('山海') !== -1 || t.indexOf('猎妖') !== -1 || t.indexOf('图志') !== -1 || t.indexOf('凶兽') !== -1) {
			return '大荒异志 · 山海秘闻';
		}
		if (t.indexOf('武林大会') !== -1 || t.indexOf('擂台') !== -1) {
			return '天下英雄 · 武林盛会';
		}
		if (t.indexOf('寻仇') !== -1 || t.indexOf('追缉') !== -1) {
			return '江湖恩怨 · 宗门寻仇';
		}
		if (t.indexOf('玄宫') !== -1 || t.indexOf('魔窟') !== -1 || t.indexOf('禁地') !== -1 || t.indexOf('秘境') !== -1) {
			return '凶险绝地 · 武林秘境';
		}
		return '江湖行旅 · 奇遇卷宗';
	}

	if (typeof WorldEventScreen !== 'undefined') {
		var origEvUpdateHeader = WorldEventScreen.prototype.updateHeader;
		WorldEventScreen.prototype.updateHeader = function (_data) {
			if (_data && typeof _data.title === 'string') {
				_data.title = wxHarmonizeTooltipText(_data.title);
			}
			origEvUpdateHeader.call(this, _data);
			if (this.mDialogContainer) {
				var hdrImg = this.mDialogContainer.findDialogHeaderImage();
				if (hdrImg && hdrImg.length) {
					var cur = hdrImg.attr('src') || '';
					if (cur.indexOf('wx_') === -1) {
						hdrImg.attr('src', 'coui://gfx/ui/wx_skin/wx_header_jianghu.png');
					}
				}
			}
			this.mWXCurrentEventTitle = (_data && _data.title) ? _data.title : '';
		};

		var origEvRenderContent = WorldEventScreen.prototype.renderContent;
		WorldEventScreen.prototype.renderContent = function (_data) {
			if (_data && jQuery.isArray(_data)) {
				for (var ci = 0; ci < _data.length; ci++) {
					var entry = _data[ci];
					if (!entry || typeof entry !== 'object') continue;
					if (typeof entry.text === 'string') {
						entry.text = wxHarmonizeTooltipText(entry.text);
					}
					if (typeof entry.title === 'string') {
						entry.title = wxHarmonizeTooltipText(entry.title);
					}
					if (entry.items && jQuery.isArray(entry.items)) {
						for (var ii = 0; ii < entry.items.length; ii++) {
							if (entry.items[ii] && typeof entry.items[ii].text === 'string') {
								entry.items[ii].text = wxHarmonizeTooltipText(entry.items[ii].text);
							}
						}
					}
				}
			} else if (_data && typeof _data === 'object') {
				if (typeof _data.text === 'string') {
					_data.text = wxHarmonizeTooltipText(_data.text);
				}
				if (_data.list && jQuery.isArray(_data.list)) {
					for (var li = 0; li < _data.list.length; li++) {
						if (_data.list[li] && typeof _data.list[li].text === 'string') {
							_data.list[li].text = wxHarmonizeTooltipText(_data.list[li].text);
						}
					}
				}
			}
			origEvRenderContent.call(this, _data);
			if (this.mContentContainer) {
				wxUpgradeImagesIn(this.mContentContainer);
				var chapter = wxClassifyEventChapter(this.mWXCurrentEventTitle);
				var seal = $(
					'<div class="wx-event-chapter-seal">' +
						'<img src="coui://gfx/ui/wx_icons/wx_seal_cinnabar.png" alt="" />' +
						wxEsc(chapter) +
					'</div>'
				);
				this.mContentContainer.prepend(seal);
			}
		};

		if (WorldEventScreen.prototype.renderButtons) {
			var origEvRenderBtns = WorldEventScreen.prototype.renderButtons;
			WorldEventScreen.prototype.renderButtons = function (_data, _hasBigButtons) {
				var btnList = jQuery.isArray(_data) ? _data : ((_data && jQuery.isArray(_data.buttons)) ? _data.buttons : null);
				if (btnList) {
					for (var bi = 0; bi < btnList.length; bi++) {
						if (btnList[bi] && typeof btnList[bi].text === 'string') {
							btnList[bi].text = wxHarmonizeTooltipText(btnList[bi].text);
						}
						if (btnList[bi] && typeof btnList[bi].tooltip === 'string') {
							btnList[bi].tooltip = wxHarmonizeTooltipText(btnList[bi].tooltip);
						}
					}
				}
				origEvRenderBtns.call(this, _data, _hasBigButtons);
			};
		}
	}

	// ------------------------------------------------------------------------
	// 6. Town Shop (市集/书肆/铁匠铺): Ownership Tags + Quick Sweep to 藏经阁
	// ------------------------------------------------------------------------
	if (typeof WorldTownScreenShopDialogModule !== 'undefined') {
		var origShopCreateDIV = WorldTownScreenShopDialogModule.prototype.createDIV;
		WorldTownScreenShopDialogModule.prototype.createDIV = function (_parentDiv) {
			var self = this;
			origShopCreateDIV.call(this, _parentDiv);
			wxUpgradeImagesIn(this.mContainer);

			var rightHdr = this.mContainer ? this.mContainer.find('.column.is-right > .row.is-header:first') : null;
			if (rightHdr && rightHdr.length) {
				rightHdr.text('商肆货架');
			}

			var midBtnBox = this.mContainer ? this.mContainer.find('.column.is-middle .button-container:first') : null;
			if (midBtnBox && midBtnBox.length && !midBtnBox.find('.wx-shop-sweep-btn').length) {
				var sweepBtn = $('<div class="wx-shop-sweep-btn" title="将仓库内购得或存留的秘籍与残页一键收入藏经阁">典籍入阁</div>');
				sweepBtn.on('click', function () {
					if (!self.mSQHandle) return;
					SQ.call(self.mSQHandle, 'onWXSweepShopManuals', null, function (_res) {
						if (_res && _res.ok) {
							if ('StashSpaceUsed' in _res) self.mStashSpaceUsed = _res.StashSpaceUsed;
							if ('StashSpaceMax' in _res)  self.mStashSpaceMax  = _res.StashSpaceMax;
							if ('Stash' in _res && _res.Stash !== null) {
								self.loadStashData(_res.Stash);
							}
							if (self.mShopSlots && self.mShopList) {
								self.assignItems(WorldTownScreenShop.ItemOwner.Shop, self.mShopList, self.mShopSlots, self.mShopListScrollContainer);
							}
							if (_res.movedCount > 0 && _res.sweepSummary && window.WX_Showcase && window.WX_Showcase.sweepFx) {
								window.WX_Showcase.sweepFx(sweepBtn, {
									theme: 'gold',
									icon: 'ui/items/misc/wx_book_waigong_sect.png',
									floatText: _res.sweepSummary,
									sqHandle: self.mSQHandle,
									soundCue: 'sweep_whoosh'
								});
							} else {
								wxShowFloatingBanner(self.mDialogContainer, _res.actionMessage, _res.movedCount === 0);
							}
						}
					});
				});
				midBtnBox.append(sweepBtn);
			}
		};

		var origShopAssignSlot = WorldTownScreenShopDialogModule.prototype.assignItemToSlot;
		WorldTownScreenShopDialogModule.prototype.assignItemToSlot = function (_owner, _slot, _item) {
			origShopAssignSlot.call(this, _owner, _slot, _item);
			wxDecorateItemSlot(_slot, _item);
		};
	}

	// ------------------------------------------------------------------------
	// 7. Town Taxidermist (百工丹坊 · 炼丹铸宝): Vanilla Button Category Filters
	// ------------------------------------------------------------------------
	function wxClassifyBlueprint(_bp) {
		var id = (_bp && _bp.ID) ? String(_bp.ID) : '';
		var nm = (_bp && _bp.Name) ? String(_bp.Name) : '';
		if (id.indexOf('shanhai') !== -1 ||
			id.indexOf('wx_bp_armor_') !== -1 || id.indexOf('wx_bp_helm_') !== -1 || id.indexOf('wx_bp_shd_') !== -1 || id.indexOf('wx_bp_acc_') !== -1 || id.indexOf('wx_bp_relic_') !== -1 ||
			id.indexOf('wx_armor_') !== -1 || id.indexOf('wx_helm_') !== -1 || id.indexOf('wx_shd_') !== -1 || id.indexOf('wx_acc_') !== -1 || id.indexOf('wx_relic_') !== -1) {
			return 'shanhai';
		}
		if (id.indexOf('wx_bp_beast_') !== -1 || id.indexOf('wx_bp_up_') !== -1 || id.indexOf('wx_beast_') !== -1 || id.indexOf('wx_up_') !== -1) {
			return 'craft';
		}
		if (id.indexOf('pill') !== -1 || nm.indexOf('丹') !== -1 || nm.indexOf('丸') !== -1 || nm.indexOf('散') !== -1 || nm.indexOf('膏') !== -1) {
			return 'pill';
		}
		return 'craft';
	}

	if (typeof WorldTownScreenTaxidermistDialogModule !== 'undefined') {
		var origTaxCreateDIV = WorldTownScreenTaxidermistDialogModule.prototype.createDIV;
		WorldTownScreenTaxidermistDialogModule.prototype.createDIV = function (_parentDiv) {
			var self = this;
			this.mWXCraftFilter = 'all';
			origTaxCreateDIV.call(this, _parentDiv);
			wxUpgradeImagesIn(this.mContainer);

			if (this.mDetailsPanel && this.mDetailsPanel.CraftButton) {
				this.mDetailsPanel.CraftButton.changeButtonText('开炉炼制');
			}
			if (this.mNoCraftablesLabel && this.mNoCraftablesLabel.length) {
				this.mNoCraftablesLabel.text('当前分类暂无配方。');
			}

			var leftCol = this.mContainer ? this.mContainer.find('.column.is-left:first') : null;
			if (leftCol && leftCol.length && !leftCol.find('.wx-craft-filter-bar').length) {
				var fBar = $(
					'<div class="wx-craft-filter-bar">' +
						'<span class="wx-cflt-btn is-active" data-cflt="all">全部配方</span>' +
						'<span class="wx-cflt-btn" data-cflt="pill">灵丹妙药</span>' +
						'<span class="wx-cflt-btn" data-cflt="shanhai">山海神装</span>' +
						'<span class="wx-cflt-btn" data-cflt="craft">百工奇物</span>' +
					'</div>'
				);
				fBar.find('[data-cflt]').on('click', function () {
					self.mWXCraftFilter = $(this).attr('data-cflt');
					fBar.find('[data-cflt]').removeClass('is-active');
					$(this).addClass('is-active');
					self.wxApplyBlueprintFilter();
				});
				leftCol.prepend(fBar);
				leftCol.addClass('has-wx-craft-filters');
			}
		};

		WorldTownScreenTaxidermistDialogModule.prototype.wxApplyBlueprintFilter = function () {
			if (!this.mListScrollContainer || !this.mBlueprints) return;
			this.mListScrollContainer.empty();
			var shown = 0;
			var flt = this.mWXCraftFilter || 'all';
			for (var i = 0; i < this.mBlueprints.length; i++) {
				var bp = this.mBlueprints[i];
				if (flt !== 'all' && wxClassifyBlueprint(bp) !== flt) continue;
				this.addListEntry(bp);
				shown++;
			}
			if (this.mNoCraftablesLabel) {
				this.mNoCraftablesLabel.toggleClass('display-none', shown > 0);
			}
			if (shown > 0) {
				this.selectListEntry(this.mListContainer.findListEntryByIndex(0), true);
			} else {
				this.selectListEntry(null);
			}
		};

		var origTaxLoadData = WorldTownScreenTaxidermistDialogModule.prototype.loadFromData;
		WorldTownScreenTaxidermistDialogModule.prototype.loadFromData = function (_data) {
			origTaxLoadData.call(this, _data);
			if (this.mDialogContainer) {
				if (!_data || !_data.Title || _data.Title.indexOf('剥制') !== -1 || _data.Title.indexOf('炼丹') !== -1) {
					this.mDialogContainer.find('.header:first .title:first').text('百工丹坊');
				}
				this.mDialogContainer.find('.header:first .sub-title:first').text('选择工坊，或在下方按图制作');
			}
			if (this.mWXCraftFilter && this.mWXCraftFilter !== 'all') {
				this.wxApplyBlueprintFilter();
			}
		};
	}

	// ------------------------------------------------------------------------
	// 8. Post-Battle Combat Result & Loot Screen + Obituary (忠义英魂录)
	// ------------------------------------------------------------------------
	// Decide once from the same list shown to the player. Getting knocked out
	// and surviving is not a death. A victory with missing values is ordinary.
	function wxHomecoming(data) {
		var info = data && data.combatInformation, stats = data && data.statistics;
		if (!info || info.arena || !stats || !stats.length) return '';
		if (info.result === 'loose' || info.result === 'lose') return 'rain';
		if (info.result !== 'win') return '';
		var clean = true, i, row;
		for (i = 0; i < stats.length; ++i) {
			row = stats[i];
			if (!row) { clean = false; continue; }
			if (row.isDead) return 'light';
			if (row.isSurvivor || (row.damageReceived !== 0 && row.damageReceived !== '0') ||
				row.daysWounded > 0 || (row.injuries && row.injuries.length)) clean = false;
		}
		return clean ? 'crane' : 'home';
	}

	if (typeof TacticalCombatResultScreen !== 'undefined') {
		var wxResultsShow = TacticalCombatResultScreen.prototype.show;
		if (typeof wxResultsShow === 'function') {
			TacticalCombatResultScreen.prototype.show = function (_data) {
				var result = wxResultsShow.apply(this, arguments);
				var key = wxHomecoming(_data), dlg = this.mDialogContainer;
				if (!dlg || !dlg.length) return result;
				var head = dlg.children('.header');
				head.removeClass('wx-return-head').children('.wx-return-wing').remove();
				if (!key || !head.length) return result;
				head.addClass('wx-return-head');
				var art = 'coui://gfx/ui/engage/wx_return_' + key;
				$('<span class="wx-return-wing wx-return-left"></span>').css('background-image', 'url("' + art + '_left.png")').prependTo(head);
				$('<span class="wx-return-wing wx-return-right"></span>').css('background-image', 'url("' + art + '_right.png")').prependTo(head);
				if (this.mSQHandle != null) SQ.call(this.mSQHandle, 'WX_returnSong', [key]);
				return result;
			};
		}
		// Preserve the original result and round count. The individual
		// examples also live with each participant's last practice.
		var origResInfo = TacticalCombatResultScreen.prototype.onCombatInformation;
		if (typeof origResInfo === 'function') {
			TacticalCombatResultScreen.prototype.onCombatInformation = function (_source, _data) {
				var result = origResInfo.call(this, _source, _data);
				var dlg = this.mDialogContainer;
				if (!dlg || typeof dlg.findDialogSubTitle !== 'function') return result;
				var sub = dlg.findDialogSubTitle();
				if (!sub || !sub.length) return result;
				sub.find('.wx-coop-result').remove();
				if (_data && _data.wxHandoff && _data.wxHandoff.first && _data.wxHandoff.total > 0) {
					var pair = _data.wxHandoff;
					var label = (pair.total > 1 ? '同袍配合 ' + pair.total + ' 次　' : '') + pair.first;
					var point = $('<span class="wx-coop-result"></span>').text('　·　' + label)
						.attr('title', label + '。去茶座或山门重演。老手若有二重入门内外功，还可在酒肆「四海来客」查看能否传艺。').css({display: 'inline-block', verticalAlign: 'top',
							fontSize: '1.55rem', lineHeight: '2rem', color: '#ebcd94', fontStyle: 'normal',
							whiteSpace: 'nowrap', textOverflow: 'ellipsis', overflow: 'hidden', maxWidth: '34rem'});
					sub.append(point);
					// Chinese glyphs can extend below a 2rem line without wrapping.
					if (point[0].offsetTop > sub[0].clientHeight / 2 || sub[0].scrollWidth > sub[0].clientWidth + 1) {
						// Preserve the base subtitle on clients with a larger font
						// or another mod using the same line.
						point.remove();
					}
				}
				return result;
			};
		}

		var origResCreateDIV = TacticalCombatResultScreen.prototype.createDIV;
		TacticalCombatResultScreen.prototype.createDIV = function (_parentDiv) {
			origResCreateDIV.call(this, _parentDiv);
			wxUpgradeImagesIn(this.mContainer);
			if (this.mSwitchToStatisticsButton) {
				this.mSwitchToStatisticsButton.find('.label:first').html('战功名录');
			}
			if (this.mSwitchToLootButton) {
				this.mSwitchToLootButton.find('.label:first').html('缴获战利');
			}
		};
	}

	if (typeof TacticalCombatResultScreenDatasource !== 'undefined' && TacticalCombatResultScreenDatasource.prototype.loadFromData) {
		var origResDsLoad = TacticalCombatResultScreenDatasource.prototype.loadFromData;
		TacticalCombatResultScreenDatasource.prototype.loadFromData = function (_data, _withoutNotify) {
			origResDsLoad.call(this, _data, _withoutNotify);
			if (_data && _data.wxSweepMessage) {
				var dlg = $('.tactical-combat-result-screen .ui-control.dialog:first');
				wxShowFloatingBanner(dlg, _data.wxSweepMessage, false);
			}
		};
	}

	if (typeof TacticalCombatResultScreenLootPanel !== 'undefined') {
		var origLootCreateDIV = TacticalCombatResultScreenLootPanel.prototype.createDIV;
		TacticalCombatResultScreenLootPanel.prototype.createDIV = function (_parentDiv) {
			var self = this;
			origLootCreateDIV.call(this, _parentDiv);
			wxUpgradeImagesIn(this.mContainer);

			var midContent = this.mContainer ? this.mContainer.find('.column.is-middle .row.is-content:first') : null;
			if (midContent && midContent.length && !midContent.find('.wx-loot-sweep-btn').length) {
				var lootSweepBtn = $('<div class="wx-loot-sweep-btn" title="将战利品与仓库中的秘籍、残页直接归入藏经阁">典籍入阁</div>');
				lootSweepBtn.on('click', function () {
					if (!self.mDataSource || !self.mDataSource.mSQHandle) return;
					SQ.call(self.mDataSource.mSQHandle, 'onWXSweepCombatLootManuals', null, function (_res) {
						if (_res && _res.ok) {
							self.mDataSource.loadFromData(_res);
							if (_res.movedCount > 0 && _res.sweepSummary && window.WX_Showcase && window.WX_Showcase.sweepFx) {
								window.WX_Showcase.sweepFx(lootSweepBtn, {
									theme: 'gold',
									icon: 'ui/items/misc/wx_book_waigong_sect.png',
									floatText: _res.sweepSummary,
									sqHandle: self.mDataSource.mSQHandle,
									soundCue: 'sweep_whoosh'
								});
							} else {
								var dlg = $('.tactical-combat-result-screen .ui-control.dialog:first');
								wxShowFloatingBanner(dlg, _res.wxSweepMessage, _res.movedCount === 0);
							}
						}
					});
				});
				midContent.append(lootSweepBtn);
			}
		};

		var origLootAssignSlot = TacticalCombatResultScreenLootPanel.prototype.assignItemToSlot;
		TacticalCombatResultScreenLootPanel.prototype.assignItemToSlot = function (_owner, _slot, _item) {
			origLootAssignSlot.call(this, _owner, _slot, _item);
			wxDecorateItemSlot(_slot, _item);
		};
	}

	if (typeof WorldObituaryScreen !== 'undefined') {
		var origObitCreateDIV = WorldObituaryScreen.prototype.createDIV;
		WorldObituaryScreen.prototype.createDIV = function (_parentDiv) {
			origObitCreateDIV.call(this, _parentDiv);
			if (this.mDialogContainer) {
				this.mDialogContainer.find('.header:first .title:first').text('忠义英魂录');
			}
			if (this.mColumnName)     this.mColumnName.html('侠名');
			if (this.mColumnTime)     this.mColumnTime.html('同行日');
			if (this.mColumnBattles)  this.mColumnBattles.html('历战');
			if (this.mColumnKills)    this.mColumnKills.html('斩敌');
			if (this.mColumnKilledBy) this.mColumnKilledBy.html('陨落之由');
		};

		var origObitLoad = WorldObituaryScreen.prototype.loadFromData;
		WorldObituaryScreen.prototype.loadFromData = function (_data) {
			origObitLoad.call(this, _data);
			if (_data && _data.Fallen && this.mDialogContainer) {
				if (_data.Fallen.length === 0) {
					this.mDialogContainer.find('.header:first .sub-title:first').text('自竖旗闯荡江湖以来，尚无同袍马革裹尸');
				} else {
					this.mDialogContainer.find('.header:first .sub-title:first').text('已有 ' + _data.Fallen.length + ' 位江湖同道喋血沙场，英名长存');
				}
			}
		};
	}

	// ------------------------------------------------------------------------
	// 9. 44-Sect Jianghu Directory & Interactive Town Tea-House (`江湖茶肆 · 宗门雅座`)
	// ------------------------------------------------------------------------
	var wxSectModalState = {
		region: 'all',
		vendettaOnly: false,
		query: '',
		selectedId: null,
		data: null,
		sqHandle: null,
		popupHostDS: null
	};

	function wxFormatCommaMoney(_n) {
		var s = String(Math.max(0, parseInt(_n, 10) || 0));
		return s.replace(/\B(?=(\d{3})+(?!\d))/g, ',');
	}

	function wxSyncWorldAndTownMoney(_money) {
		if (typeof _money !== 'number') return;
		var fmt = wxFormatCommaMoney(_money);
		$('.world-town-screen .asset-container.is-money .label, .world-town-screen .l-tab-asset.is-money .label, .world-screen .asset-container.is-money .label').text(fmt);
		$('.wx-sect-money-badge span, .wx-sanctum-money-val').text(fmt);
	}

	function wxShowSectToast(_dlg, _msg, _isErr) {
		if (!_msg) return;
		if (window.WX_Showcase && window.WX_Showcase.plaque) {
			window.WX_Showcase.plaque({
				title: _isErr ? '山门回音' : '宗门礼数',
				message: _msg,
				icon: _isErr ? 'ui/wx_icons/wx_seal_cinnabar.png' : 'ui/wx_icons/wx_glyph_sect_token.png',
				isError: !!_isErr,
				sqHandle: wxSanctumViewState.sqHandle || wxSectModalState.sqHandle || window.WX_SectRPCHandle,
				soundCue: _isErr ? null : 'sect_gain'
			});
			return;
		}
		if (!_dlg || !_dlg.length) return;
		_dlg.find('.wx-sect-toast').remove();
		var t = $('<div class="wx-sect-toast' + (_isErr ? ' is-err' : '') + '">' + wxEsc(_msg) + '</div>');
		_dlg.append(t);
		setTimeout(function () {
			t.fadeOut(280, function () { t.remove(); });
		}, 3800);
	}

	function wxCloseSectDirectory() {
		var existing = $('.wx-sect-backdrop');
		if (existing.length) {
			var wasSanctum = !!(wxSectModalState.data && wxSectModalState.data.inSanctum);
			var hasSanctumBehind = $('.wx-sanctum-backdrop').length > 0;
			var h = wxSectModalState.sqHandle || window.WX_SectRPCHandle;
			existing.remove();
			$(document).off('keydown.wxSectModal');
			if (wasSanctum && !hasSanctumBehind && h) {
				SQ.call(h, 'onWXCloseSanctum', null);
			}
			if (wxSectModalState.popupHostDS && wxSectModalState.popupHostDS.notifyBackendPopupDialogIsVisible) {
				wxSectModalState.popupHostDS.notifyBackendPopupDialogIsVisible(false);
			}
			wxSectModalState.popupHostDS = null;
		}
	}

	// A plain title attribute alone is not readable on all Coherent builds.
	function wxReadHeading(dialog, fields) {
		fields.attr('title', '点击查看全文').on('click', function () {
			if (dialog.find('.wx-choice-cover').length) return;
			var texts = [];
			fields.each(function () { texts.push($(this).text()); });
			var cover = $('<div class="wx-choice-cover"></div>').appendTo(dialog);
			var box = $('<div class="wx-choice-box"></div>').appendTo(cover);
			$('<div class="wx-choice-title"></div>').text('山门名帖').appendTo(box);
			$('<div class="wx-choice-copy"></div>').text(texts.join('\\n')).appendTo(box);
			$('<button type="button">返回</button>').on('click', function () { cover.remove(); }).appendTo(box);
		});
	}

	function wxCancelChoice(backdrop, event) {
		var cancel = backdrop.find('.wx-choice-cover .wx-choice-box > button:first, .wx-lesson-cover .wx-jy-close').first();
		if (!cancel.length) return false;
		cancel.trigger('click');
		event.stopImmediatePropagation();
		return true;
	}

	function wxChooseLesson(_host, _handle, _sect, _mode, _done) {
		var owner = _host.closest('.wx-sect-dialog, .wx-sanctum-dialog');
		if (!owner.length) owner = _host;
		if (owner.find('.wx-choice-cover').length) return;
		var spar = _mode === 'spar', mode = _mode, side = 0, version = 0, closed = false;
		var guests = [], seats = [null, null], info = null, ready = false;
		var cover = $('<div class="wx-choice-cover wx-lesson-cover"></div>').appendTo(owner);
		var box = $('<div class="wx-lesson-box wx-journey" role="dialog" aria-label="问艺"></div>').appendTo(cover);
		var head = $('<div class="wx-jy-head"></div>').appendTo(box);
		var flag = $('<img class="wx-jy-banner" alt=""/>').appendTo(head);
		var heading = $('<div class="wx-jy-title"></div>').text(spar ? '拆招印证' : '长老传功').appendTo(head);
		var school = $('<div class="wx-jy-sub"></div>').appendTo(head);
		var tabs = $('<div class="wx-ls-tabs"></div>').appendTo(box);
		var top = $('<div class="wx-ls-view"></div>').appendTo(box);
		var hint = $('<div class="wx-ls-title"></div>').appendTo(top);
		var words = $('<div class="wx-ls-verse"></div>').text('稍候片刻，待前辈落座。').appendTo(top);
		var columns = $('<div class="wx-ls-columns"></div>').appendTo(box);
		var left = $('<div class="wx-ls-part wx-ls-humans"></div>').appendTo(columns);
		var middle = $('<div class="wx-ls-part wx-ls-books"></div>').appendTo(columns);
		var right = $('<div class="wx-ls-part wx-ls-slip"></div>').appendTo(columns);
		var nameLabel = $('<h4></h4>').appendTo(left);
		var bookLabel = $('<h4></h4>').appendTo(middle);
		var names = $('<div class="wx-lesson-students wx-ls-list"></div>').appendTo(left);
		var books = $('<div class="wx-lesson-books wx-ls-list"></div>').appendTo(middle);
		var detail = $('<div class="wx-lesson-detail"></div>').appendTo(right);
		var foot = $('<div class="wx-ls-foot"></div>').appendTo(box);
		var note = $('<div class="wx-ls-note"></div>').appendTo(foot);
		var pop = function () { closed = true; ++version; cover.remove(); };
		var confirm = button(foot, 'wx-ls-ok', function () {
			if (!ready || closed || !seats[0]) return;
			var args = [_sect.id];
			if (spar) args.push(mode);
			args.push(seats[0].book.ticket);
			if (mode === 'duo') args.push(seats[1].book.ticket);
			pop();
			SQ.call(_handle, spar ? 'onWXTeaHouseSpar' : 'onWXSanctumElderEmpower', args, _done);
		}).text('落座').prop('disabled', true);
		button(head, 'wx-jy-close', pop).attr('title', '改日再来').attr('aria-label', '关闭')
			.append('<img src="coui://gfx/ui/skin/icon_cross.png" alt=""/>');
		cover.on('mousedown click mousewheel DOMMouseScroll', function (e) { e.stopPropagation(); });
		cover.on('keydown', function (e) {
			if (e.which === 27) { e.preventDefault(); e.stopPropagation(); pop(); }
		});
		function button(host, style, click) {
			return $('<button type="button"></button>').addClass(style).on('click', click).appendTo(host);
		}
		function small(host, style, label) {
			return $('<span></span>').addClass(style).text(label).appendTo(host);
		}
		function title(host, label) {
			return small(host, 'wx-ls-cut', label).attr('title', label);
		}
		function level(n) { return (['', '一', '二', '三'][n] || n) + '重'; }
		function actor(row, bro) {
			var face = $('<span class="wx-ls-face"></span>').appendTo(row);
			if (bro.portrait) $('<img alt=""/>').attr('src', wxToProceduralUrl(bro.portrait)).appendTo(face.addClass('has-image'));
		}
		function tab(key, glyph, name, line, enabled) {
			var t = button(tabs, 'wx-ls-mode', function () {
				if (!enabled || key === mode) return;
				mode = key;
				side = key === 'duo' ? 1 : 0;
				if (key === 'duo') matchMate();
				draw();
			}).attr('data-way', key).prop('disabled', !enabled);
			$('<img alt=""/>').attr('src','coui://gfx/ui/wx_icons/wx_' + glyph + '.png').appendTo(t);
			small(t, 'wx-ls-mode-name', name);
			t.attr('title',line);
		}
		function selected(bro) {
			var best = bro.books[0];
			$.each(bro.books, function (i, book) {
				var left = book.need - book.exp, old = best.need - best.exp;
				if ((!book.gateHint && best.gateHint) || ((!book.gateHint === !best.gateHint) && left < old)) best = book;
			});
			return { bro:bro, book:best };
		}
		function partners(a,b) {
			return a && b && a !== b && !!a.pair && a.pair === -b.pair;
		}
		function matchMate() {
			var main = seats[0].bro, other = null;
			$.each(guests, function (i, b) {
				if (b === main) return;
				if (!other || partners(main,b)) other = b;
			});
			if (!seats[1] || main === seats[1].bro) seats[1] = other ? selected(other) : null;
		}
		function setReady(text, okay) {
			ready = okay;
			confirm.text(text).prop('disabled', !okay);
		}
		function progress(row, book) {
			var bar = $('<span class="wx-ls-track"></span>').appendTo(row);
			$('<i></i>').css('width', Math.min(100, Math.floor(100 * book.exp / Math.max(1, book.need))) + '%').appendTo(bar);
		}
		function chooseName(bro) {
			if (seats[side] && seats[side].bro === bro) return;
			seats[side] = selected(bro);
			if (mode !== 'duo') seats[1] = null;
			draw();
		}
		function preview(gain, book) {
			var next = book.need - book.exp;
			if (next > gain) return '还差 ' + (next - gain) + ' 升重';
			if (book.gateHint) return '火候已足，待突破';
			if (gain >= book.room && !book.finalGate) return '三重大成';
			return (book.tier === 2 ? '三重大成' : '升至' + level(book.tier+1));
		}
		function totalRow(key, gain, relation, book, odds) {
			var row = $('<div class="wx-ls-outcome"></div>').appendTo(detail);
			small(row,'wx-ls-odds', odds);
			small(row,'wx-ls-action',key);
			small(row,'wx-ls-value','火候 +' + gain);
			if (spar) small(row,'wx-ls-standing','交情 +' + relation);
			small(row,'wx-ls-predict',preview(gain,book)).toggleClass('is-step',gain >= book.need-book.exp && !book.gateHint);
		}
		function partnerSlip(index, number) {
			var s = seats[index];
			var row = button(detail, 'wx-ls-seat', function () { if (index !== side) { side = index; draw(); } });
			row.toggleClass('is-editing',index === side);
			small(row, 'wx-ls-which',index ? '乙' : '甲');
			title(row,s.bro.name);
			small(row, 'wx-ls-value','+' + number);
			small(row, 'wx-ls-manual',s.book.name + ' · ' + preview(number, s.book)).attr('title',
				s.book.name + (s.book.gateHint ? '　' + s.book.gateHint : ''));
		}
		function drawPreview() {
			var a = seats[0], book = a.book, b = seats[1], ver = ++version;
			var chance = a.bro.chance, duo = mode === 'duo', ask = mode === 'ask';
			detail.empty();
			note.text('');
			if (duo) {
				hint.text('一人递招，一人接招');
				setReady('合练',false);
				small(detail,'wx-ls-muted','两人各走一遍…');
				SQ.call(_handle,'WX_queryLessons',[_sect.id,'duo',book.ticket,b.book.ticket],function (q) {
					if (closed || ver !== version) return;
					detail.empty();
					if (!q || !q.ok) { small(detail,'wx-ls-muted',(q && q.reason) || '请重新选人。'); return; }
					$('<h4></h4>').text(q.retell ? '故招重演' : '同袍合练').appendTo(detail);
					partnerSlip(0,q.firstExp);
					partnerSlip(1,q.secondExp);
					hint.text(q.retell ? '还记得那一手么？' : '一人递招，一人接招');
					small(detail,'wx-ls-stamp','门派交情 +' + q.relation + (q.retell ? '（含重演）' : ''));
					small(detail,'wx-ls-fine','点甲、乙换人换书。共分 ' + q.pool + ' 点基础火候，练满的余量给同伴，再各算天赋。');
					var lead = q.firstOpened ? a.bro.name : b.bro.name;
					var other = q.firstOpened ? b.bro.name : a.bro.name;
					var deed = q.scene === 'step' ? '掩护' + other + '撤了下来' : q.scene === 'cover' ? '替' + other + '接下了阵线' :
						(q.scene === 'challenge' ? '出声替' + other + '解围' : '先递的招');
					note.text(q.retell ? ('上回对阵' + (q.opponent || '旧敌') + '，' + lead + deed + '。这段往事只讲一回。') :
						'实战接招、换位救险或叫阵解围，每人可记住一位搭档。');
					setReady(q.retell ? '重演那一手' : '并肩合练', true);
				});
				return;
			}
			hint.text(!spar ? '长老独授一门' : (ask ? '一招一式，慢慢来' : '点到为止，胜负皆有所得'));
			$('<h4></h4>').text(spar ? '此番所得' : '传功所得').appendTo(detail);
			title(detail,a.bro.name + ' · 《' + book.name + '》');
			if (!spar || ask) {
				var xp = ask ? book.askExp : book.winExp;
				totalRow(ask ? '得指点' : '得传授', xp, ask ? info.askRelation : 0, book, '确定');
				small(detail, 'wx-ls-fine', ask ? '不争高下。专心练这一式，所得火候固定。' :
					'束脩 450 两。长老只传这一门，接近大成时仍收全额。');
				setReady(ask ? '向前辈请教' : '付 450 两传功', true);
			} else {
				if (chance > 0) totalRow('胜出',book.winExp,info.winRelation,book,chance+'%');
				if (chance < 100) totalRow('受指点',book.studyExp,info.studyRelation,book,(100-chance)+'%');
				if (chance === 0 || chance === 100)
					small(detail,'wx-ls-fine',chance === 100 ? '胜券在握。若想多练火候，也可放下胜负，向前辈请教。' : '输了也有师傅指点。每一处破绽，都能练成自己的本事。');
				setReady('出招',true);
			}
			note.text(book.gateHint ? ('三重尚缺　' + book.gateHint) :
				(book.limited || (ask && book.askExp === book.room) ? '已按能练到的火候计算。' :
					(spar ? (ask ? '请教和拆招共用本派一次机会。' : '胜负看武艺与定力。三种练法共用本派一次机会。') : '束脩只在成功授业后收取。')));
		}
		function draw() {
			var a = seats[side], duo = mode === 'duo', other = duo ? seats[1-side].bro : null;
			var scroll = names.scrollTop(), keep = names.attr('data-seat') === String(side);
			tabs.find('button').removeClass('is-active').filter('[data-way="' + mode + '"]').addClass('is-active');
			nameLabel.text(duo ? (side ? '乙 · 选同伴' : '甲 · 选同伴') : '哪位上场');
			bookLabel.text('所练功法 · ' + a.bro.books.length + ' 门');
			names.attr('data-seat',side).empty();
			$.each(guests,function (i,bro) {
				var row = button(names,'wx-ls-person',function () { chooseName(bro); });
				var match = partners(bro,other);
				row.toggleClass('is-selected',bro === a.bro).prop('disabled',bro === other);
				actor(row,bro);
				title(row,bro.name);
				small(row,'wx-ls-subline',bro===other ? '已在另一席' : (match ? '曾搭手 · 可重演' :
					(mode === 'spar' ? '胜算 ' + bro.chance + '%' : bro.level + ' 级 · 可练 ' + bro.books.length + ' 门'))).toggleClass('is-memory',match);
			});
			if (keep) names.scrollTop(scroll);
			else {
				var chosen = names.find('.is-selected')[0];
				if (chosen) names.scrollTop(Math.max(0, chosen.offsetTop - names.height()/3));
			}
			books.empty().scrollTop(0);
			$.each(a.bro.books, function (i,book) {
				var row = button(books,'wx-ls-book',function () {
					a.book = book;
					books.find('button').removeClass('is-selected');
					row.addClass('is-selected');
					drawPreview();
				}).toggleClass('is-selected',book === a.book);
				if (book.icon || book.art)
					$('<img alt=""/>').attr('src','coui://gfx/'+ (book.art || book.icon)).appendTo(row);
				title(row,book.name);
				small(row,'wx-ls-local',book.localStyle ? '本门' : ({neigong:'内功',waigong:'外功',qinggong:'轻功',henglian:'横练',zaxue:'杂学'}[book.category] || '功法'));
				small(row,'wx-ls-subline',level(book.tier) + '　' + book.exp + ' / ' + book.need).attr('title',book.gateHint || '');
				progress(row,book);
			});
			var chosenBook = books.find('.is-selected')[0];
			if (chosenBook) books.scrollTop(Math.max(0,chosenBook.offsetTop - books.height()/3));
			drawPreview();
		}
		SQ.call(_handle,'WX_queryLessons',[_sect.id,_mode],function (res) {
			if (closed) return;
			if (!res || !res.ok || !res.students || !res.students.length) {
				words.text((res && res.reason) || '眼下无人可受教。');
				box.addClass('is-empty');
				columns.hide(); tabs.hide(); foot.hide();
				return;
			}
			info = res;
			guests = res.students;
			var gate = !!res.atGate, v = res.verse || 0;
			box.toggleClass('is-mountain',gate);
			flag.attr('src','coui://gfx/' + (res.banner || 'ui/banners/banner_52.png'));
			school.text((res.venue || (gate ? '山门' : '迎客酒肆')) + '　·　' + (res.school || _sect.name || ''));
			heading.text(spar ? (gate ? '松风问招' : '雨窗拆招') : '松下传功');
			words.text(!spar ? '「先走一遍。脚下哪儿不稳，老夫一看便知。」' : (gate ?
				['「脚边有三片叶子。走完这趟，再数一数。」','「听得见松涛，听得见自己的呼吸么？」','「赢我半步算你本事，肯退半步，才算你有胆量。」'] :
				['「借掌柜一双筷子，咱们就在这儿比。」','「先说好，谁碰洒了茶，谁去跟掌柜赔礼。」','「这雨一时停不了。来，把上回那一招再走一遍。」'])[v]);
			seats[0] = selected(guests[0]);
			if (spar) {
				tab('spar','icon_melee_skill','独自应招','赢交情，输也能学',true);
				tab('ask','icon_qi','静心请教','只练一门，稳得火候',true);
				tab('duo','icon_camp','同袍合练',guests.length>1 ? '两人各选一门' : '还缺一位同伴',guests.length>1);
				var newest = 0;
				$.each(guests,function (i,bro) {
					if (bro.pair > newest) $.each(guests,function (j,mate) {
						if (partners(bro,mate)) {
							newest = bro.pair;
							seats[0] = selected(bro); seats[1] = selected(mate);
							tabs.find('[data-way="duo"]').attr('title','可重演实战中配合过的那一手')
								.find('.wx-ls-mode-name').text('同袍合练 · 有旧招');
							return false;
						}
					});
				});
			} else {
				tabs.addClass('is-teaching').text('传功堂　·　奉脩四百五十两');
			}
			draw();
		});
	}

	function wxSubmitSectQuest(_host, _handle, _sect, _done) {
		var q = _sect.questInfo || {};
		var pages = q.pageChoices;
		if (!pages) {
			if (!q.ticket || (q.active && !q.canComplete) || q.cd > 0) return;
			SQ.call(_handle, 'onWXSanctumHandleQuest', [_sect.id, q.ticket], _done);
			return;
		}
		var owner = _host.closest('.wx-sect-dialog, .wx-sanctum-dialog');
		if (!owner.length) owner = _host;
		if (!q.canComplete || owner.find('.wx-choice-cover').length) return;
		var cover = $('<div class="wx-choice-cover wx-page-offer"></div>').appendTo(owner);
		var box = $('<div class="wx-choice-box"></div>').appendTo(cover);
		$('<div class="wx-choice-title"></div>').text('校勘残卷 · 亲选两张').appendTo(box);
		var summary = $('<div class="wx-choice-summary"></div>').appendTo(box);
		var list = $('<div class="wx-choice-list"></div>').appendTo(box);
		var selected = [], sent = false, risky = false, reviewed = false;
		function button(parent, title, action) {
			return $('<button type="button"></button>').text(title).on('click', action).appendTo(parent);
		}
		function render() {
			var lines = [];
			risky = false;
			list.empty();
			$.each(pages, function (i, page) {
				var left = page.count;
				$.each(selected, function (j, picked) { if (page.id === picked.id) left--; });
				var title = (page.quality ? page.quality + ' · ' : '') + page.name;
				if (left !== page.count) {
					var losesBook = page.need > 0 && Math.floor(left / page.need) < Math.floor(page.count / page.need);
					var nearly = page.need > 1 && page.count === page.need - 1;
					risky = risky || !!page.rare || losesBook || nearly;
					lines.push(title + '　交 ' + (page.count - left) + ' 张　' + page.count + ' → ' + left +
						(page.need ? '（' + page.need + ' 张合卷）' : '') +
						(losesBook ? '　将少合一本！' : (nearly ? '　原本只差一张！' : '')));
				}
				if (left > 0 && selected.length < 2) {
					var pick = button(list, '', function () {
						if (sent || selected.length === 2) return;
						selected.push(page);
						reviewed = false;
						render();
					}).attr('title',title).toggleClass('is-rare',!!page.rare);
					if (page.icon) $('<img alt=""/>').attr('src','coui://gfx/'+page.icon).appendTo(pick);
					$('<span class="wx-ls-cut"></span>').text(page.name).appendTo(pick);
					$('<span class="wx-ls-subline"></span>').text(page.quality + '　存 ' + left + ' 张' +
						(page.need ? ' · ' + page.need + ' 张成册' : '')).appendTo(pick);
				}
			});
			if (risky && selected.length === 2) lines.push('含珍贵或接近合卷的残页，交出后无法取回。');
			summary.text(lines.length ? lines.join('\n') : '挑两张残页交给知客。同卷有余，可连选两张。').toggleClass('is-warning',risky);
			undo.prop('disabled',!selected.length);
			confirmBtn.text(risky ? (reviewed ? '仍要交出这两张' : '核对珍贵残页') : '确认交出两张').toggle(selected.length === 2);
		}
		button(box, '取消', function () { sent = true; cover.remove(); });
		var undo = button(box, '撤回一张', function () { selected.pop(); reviewed = false; render(); });
		var confirmBtn = button(box, '确认交出两张', function () {
			if (sent || selected.length !== 2) return;
			if (risky && !reviewed) { reviewed = true; render(); return; }
			sent = true;
			cover.remove();
			SQ.call(_handle, 'onWXSanctumHandleQuest', [_sect.id, selected[0].id, selected[1].id,
				selected[0].count, selected[1].count, q.pageSerial || 0], _done);
		});
		render();
	}

	function wxRenderSectDetail(_pane, _s, _payload, _onActionDone, _browseOnly) {
		if (!_s) {
			_pane.html('<div style="padding:2rem 0;color:#bd9d71;font-style:italic;text-align:center;">左键点击左侧宗门查阅渊源、独立山门方位、交情与传承秘籍。<br/><br/>（尚未结识的隐世宗门，可赴酒楼茶座结交、向酒保打探秘闻或踏勘荒山山门逐一揭开）</div>');
			return;
		}
		var localRegion = _payload ? _payload.localRegion : '';
		var inTown = !_browseOnly && !!(_payload && _payload.inTown);
		var inSanctum = !!(_payload && _payload.inSanctum);
		var atSanctum = !_browseOnly && _s.isAtSanctum;
		var canInteractHere = atSanctum || (inTown && _s.isSeatedInTown);
		var curMoney = (_payload && typeof _payload.money === 'number') ? _payload.money : 0;
		var relCls = _s.relation > 0 ? 'is-pos' : (_s.relation < 0 ? 'is-neg' : 'is-neu');
		var relSign = _s.relation > 0 ? ('+' + _s.relation) : String(_s.relation);
		var isLoc = (_s.region === localRegion);

		var metaParts = [wxEsc(_s.regionLabel) + (isLoc ? '（当前地界）' : ''), wxEsc(_s.alignmentLabel)];
		if (_s.isVendetta) {
			metaParts.push('<span style="color:#CD2626;font-style:normal;">寻仇追缉中</span>');
		}

		var anchorLine = '';
		if (_s.hasSanctum) {
			if (_s.sanctumDiscovered && _s.anchorTownName) {
				var sDir = _s.anchorDir ? (_s.anchorDir + (_s.anchorDist >= 0 ? (' · ' + _s.anchorDist + ' 格') : '')) : '';
				anchorLine = '独立山门：<span style="color:#ffe28a;">【' + wxEsc(_s.anchorTownName) + '】</span>' +
					(sDir ? (' <span style="color:#bd9d71;">（' + wxEsc(sDir) + '）</span>') : '') + '<br/>';
			} else {
				anchorLine = '独立山门：<span style="color:#bd9d71;">云深不知处（可向酒肆酒保打探或踏勘名山寻访）</span><br/>';
			}
		} else if (_s.anchorTownName) {
			var dirStr = _s.anchorDir ? (_s.anchorDir + (_s.anchorDist >= 0 ? (' · ' + _s.anchorDist + ' 格') : '')) : '';
			anchorLine = '常驻茶座：<span style="color:#ffe28a;">【' + wxEsc(_s.anchorTownName) + ' · 酒楼茶座】</span>' +
				(dirStr ? (' <span style="color:#bd9d71;">（' + wxEsc(dirStr) + '）</span>') : '') + '<br/>';
		}

		var seatHtml = (_s.isAtSanctum || _s.isSeatedInTown)
			? ('<span class="wx-sect-seat-pill">' + wxEsc(_s.seatBadge || (_s.isAtSanctum ? '亲临山门' : '茶座在席')) + '</span>')
			: '';

		var html =
			'<div class="wx-t-title" style="font-size:2.0rem;line-height:2.6rem;">' + wxEsc(_s.name) + seatHtml + '</div>' +
			'<div style="font-size:1.35rem;color:#bd9d71;font-style:italic;margin-bottom:0.5rem;">' + metaParts.join(' · ') + '</div>' +
			'<div class="wx-sect-gold-line"></div>' +
			'<div style="font-size:1.35rem;line-height:1.95rem;color:#bd9d71;font-style:italic;margin-bottom:0.65rem;">' + wxEsc(_s.description) + '</div>' +
			'<div style="font-size:1.38rem;line-height:2.0rem;margin-bottom:0.65rem;">' +
				anchorLine +
				'当前交情：<span class="wx-sect-rel-num ' + relCls + '" style="float:none;">' + relSign + ' · ' + wxEsc(_s.statusLabel) + '</span><br/>' +
				'寻仇红线：<span style="color:#CD2626;">&le; ' + _s.vendettaRel + '</span> <span style="color:#bd9d71;font-style:italic;">（交情 &ge;25 可飞鸽约见；镇派真传须亲赴山门）</span>' +
			'</div>';

		function wxTeaBtnHtml(_op, _ico, _label, _extraCls, _tip) {
			var tipAttr = _tip ? (' title="' + wxEsc(_tip) + '"') : '';
			return (
				'<span class="wx-tea-btn has-ico' + (_extraCls || '') + '" data-tea-op="' + _op + '"' + tipAttr + '>' +
					'<img class="wx-tea-btn-ico" src="coui://gfx/' + _ico + '" alt="" />' +
					'<span>' + wxEsc(_label) + '</span>' +
				'</span>'
			);
		}

		if (atSanctum) {
			var sealDays = _s.sealDays || 0;
			var sealedDis = sealDays > 0;

			var sBanqDis = (sealedDis || _s.banquetCd > 0 || curMoney < 350) ? ' is-disabled' : '';
			var sBanqLbl = (_s.banquetCd > 0)
				? ('递帖奉茗(隔' + _s.banquetCd + '日)')
				: '递帖奉茗(350两 · 交情+18)';

			var qInfo = _s.questInfo || { active: false, canComplete: false, cd: 0, label: '接领宗门法帖(交情+22)', detail: '' };
			var qDis = (sealedDis || (!qInfo.active && (qInfo.cd > 0 || _s.relation < -15)) || (qInfo.active && !qInfo.canComplete)) ? ' is-disabled' : '';

			var empCd = _s.empowerCd || 0;
			var empDis = (sealedDis || empCd > 0 || _s.relation < 30 || curMoney < 450) ? ' is-disabled' : '';
			var empLbl = empCd > 0
				? ('长老灌顶(隔' + empCd + '日)')
				: (_s.relation < 30 ? '长老灌顶(需交情≥30)' : '长老灌顶(450两 · 自选功法)');

			var healCd = _s.healCd || 0;
			var healDis = (sealedDis || healCd > 0 || _s.relation < 15 || curMoney < 380) ? ' is-disabled' : '';
			var healLbl = healCd > 0
				? ('运功疗内伤(隔' + healCd + '日)')
				: (_s.relation < 15 ? '运功疗内伤(需交情≥15)' : '运功拔除内伤(380两)');

			var herbCd = _s.herbCd || 0;
			var hCatD = _s.herbCatalog || { commonCost: 420, commonRel: 20 };
			var herbDis = (sealedDis || herbCd > 0 || _s.relation < hCatD.commonRel || curMoney < hCatD.commonCost) ? ' is-disabled' : '';
			var herbLbl = herbCd > 0
				? ('道地药庐(隔' + herbCd + '日)')
				: (_s.relation < hCatD.commonRel ? ('采买常备灵草(需交情≥' + hCatD.commonRel + ')') : ('采买常备灵草(' + hCatD.commonCost + '两)'));

			var sAlcDis = (sealedDis || (_s.alcCd || 0) > 0 || _s.relation < 35 || curMoney < 480) ? ' is-disabled' : '';
			var sAlcLbl = (_s.alcCd || 0) > 0
				? ('求教古丹方(隔' + _s.alcCd + '日)')
				: (_s.relation < 35 ? '求教丹房古方(需交情≥35)' : '求教丹房古方(480两)');

			var recCd = _s.recruitCd || 0;
			var recCost = _s.recruitCost || 1800;
			var recDis = (sealedDis || recCd > 0 || _s.relation < 45 || curMoney < recCost) ? ' is-disabled' : '';
			var recLbl = recCd > 0
				? ('求贤择徒(隔' + recCd + '日)')
				: (_s.relation < 45 ? '延请真传弟子(需交情≥45)' : ('延请真传弟子入队(' + recCost + '两)'));

			var sSparDis = (sealedDis || _s.sparCd > 0) ? ' is-disabled' : '';
			var sSparLbl = (_s.sparCd > 0)
				? ('演武拆招(隔' + _s.sparCd + '日)')
				: '校场拆招 · 合练';

			var trMinRel = (_s.alignment === 'outlaw') ? 0 : 10;
			var trCd = _s.trialCd || 0;
			var trDis = (sealedDis || trCd > 0 || _s.relation < trMinRel) ? ' is-disabled' : '';
			var trLbl = trCd > 0
				? ('护山大阵(隔' + trCd + '日)')
				: (_s.relation < trMinRel ? ('闯护山大阵(需交情≥' + trMinRel + ')') : '闯护山大阵(点到为止·不死人)');

			var rdCd = _s.raidCd || 0;
			var rdDis = (sealDays > 0 || rdCd > 0) ? ' is-disabled' : '';
			var rdLbl = (sealDays > 0 || rdCd > 0)
				? ('重创封山(余' + Math.max(sealDays, rdCd) + '日)')
				: '生死踢馆(强攻夺真传秘籍)';

			var sealBannerHtml = sealDays > 0
				? ('<div style="color:#e87a42;font-size:1.26rem;margin-bottom:0.35rem;">【封山戒严】本门前番遭强攻重创，当前紧闭山门疗伤（尚余 ' + sealDays + ' 日重开堂口）</div>')
				: '';
			var questDetailHtml = qInfo.detail
				? ('<div style="color:#bd9d71;font-size:1.22rem;font-style:italic;margin:0.2rem 0 0.35rem 0;">' + wxEsc(qInfo.detail) + '</div>')
				: '';

			html +=
				'<div class="wx-tea-actions">' +
					'<div style="font-size:1.38rem;color:#ffe28a;margin-bottom:0.35rem;">【' + wxEsc(_payload.sanctumName || (_s.name + '山门')) + '】山门四大堂口</div>' +
					sealBannerHtml +
					'<div class="wx-tea-hall-hdr">知客堂 · 拜山与宗门法帖</div>' +
					wxTeaBtnHtml('banquet', 'ui/wx_icons/wx_glyph_sect_token.png', sBanqLbl, sBanqDis, '奉上名茶厚礼拜会掌门与长老，提升本门交情') +
					wxTeaBtnHtml('quest', 'ui/wx_icons/wx_icon_ambition.png', qInfo.label, qDis, qInfo.detail || '接领或缴付本门知客堂法帖差事') +
					questDetailHtml +
					'<div class="wx-tea-hall-hdr">传功堂与药庐 · 授业疗伤炼丹</div>' +
					wxTeaBtnHtml('empower', 'ui/wx_icons/wx_icon_qi.png', empLbl, empDis, '挑选一名侠客的一门功法，传授前核对实得火候。') +
					wxTeaBtnHtml('heal', 'ui/wx_icons/wx_asset_medicine.png', healLbl, healDis, '为全队拔除【经脉内伤】【散功虚弱】并调满气血') +
					wxTeaBtnHtml('herbs', 'ui/wx_icons/wx_glyph_herb_cabinet.png', herbLbl, herbDis, '购入 2 株本门秘植《山海本草》道地灵药并直接收入百草药柜') +
					wxTeaBtnHtml('alchemy', 'ui/wx_icons/wx_glyph_cauldron.png', sAlcLbl, sAlcDis, '向本门丹房长老奉银求教一道尚未录入《丹经手札》的秘传丹方') +
					'<div class="wx-tea-hall-hdr">求贤堂 · 延请真传弟子下山</div>' +
					wxTeaBtnHtml('recruit', 'ui/icons/asset_brothers.png', recLbl, recDis, '延请 1 名兼修本门内功与外功的 2 级本门真传弟子加入义社') +
					'<div class="wx-tea-hall-hdr">演武校场 · 真武闯阵与生死踢馆</div>' +
					wxTeaBtnHtml('spar', 'ui/wx_icons/wx_slot_mainhand.png', sSparLbl, sSparDis, '独自应招、静心请教，或与同袍重演实战配合') +
					wxTeaBtnHtml('battle-trial', 'ui/wx_icons/wx_icon_melee_def.png', trLbl, trDis, '进入真实战术战场挑战本门护山大阵！不伤和气，破阵立赢秘籍残页、道地灵草、500两彩头及+18交情') +
					wxTeaBtnHtml('battle-raid', 'ui/wx_icons/wx_icon_melee_skill.png', rdLbl, ' is-danger' + rdDis, '拔刃强攻本门山门重阵！胜之可强夺镇派秘籍与库银，但将结下不共戴天死仇(-65交情)') +
				'</div>';
		} else if (inTown && _s.isSeatedInTown) {
			var banqDisabled = (_s.banquetCd > 0 || curMoney < 350) ? ' is-disabled' : '';
			var banqLbl = (_s.banquetCd > 0)
				? ('设茗款待(隔' + _s.banquetCd + '日)')
				: '设茗款待(350两 · 交情+14)';
			var sparDisabled = (_s.sparCd > 0) ? ' is-disabled' : '';
			var sparLbl = (_s.sparCd > 0)
				? ('拆招印证(隔' + _s.sparCd + '日)')
				: '拆招 · 同袍合练';

			html +=
				'<div class="wx-tea-actions">' +
					'<div style="font-size:1.3rem;color:#ffe28a;margin-bottom:0.35rem;">【' + wxEsc(_payload.townName) + ' · 酒楼二楼茶座】门人雅席</div>' +
					wxTeaBtnHtml('banquet', 'ui/wx_icons/wx_glyph_sect_token.png', banqLbl, banqDisabled, '设茗款待落座门人，增进宗门交情') +
					wxTeaBtnHtml('spar', 'ui/wx_icons/wx_slot_mainhand.png', sparLbl, sparDisabled, '独自应招、静心请教，或与同袍重演实战配合') +
					wxTeaBtnHtml('offend', 'ui/wx_icons/wx_seal_cinnabar.png', '撕毁门帖(-35)', ' is-danger', '当众撕毁该派拜帖，结下梁子') +
				'</div>';
		} else if (inTown && !_s.isSeatedInTown) {
			var whereHint = (_s.hasSanctum && _s.sanctumDiscovered && _s.anchorTownName)
				? ('亲赴荒山山门【' + wxEsc(_s.anchorTownName) + '】登门拜山')
				: (_s.anchorTownName ? ('前往【' + wxEsc(_s.anchorTownName) + '】酒楼茶座寻访') : '向酒保打探其山门方位后登门拜山');
			html +=
				'<div class="wx-tea-actions" style="font-size:1.28rem;color:#bd9d71;font-style:italic;">' +
					'该宗门传人今日未在此城酒楼落座。可' + whereHint + '；若交情达 25 以上，在任意城池酒楼皆可飞鸽约见。' +
				'</div>';
		} else if (_browseOnly && _s.isAtSanctum) {
			html += '<div class="wx-tea-actions">返回山门庭院，可前往各堂拜会、请教或演武。</div>';
		} else if (inSanctum && !_s.isAtSanctum) {
			html +=
				'<div class="wx-tea-actions" style="font-size:1.28rem;color:#bd9d71;font-style:italic;">' +
					'当前正身处他派山门。若欲拜会【' + wxEsc(_s.name) + '】，须前往其本门山门或州县酒楼茶座。' +
				'</div>';
		} else {
			var roWhere = (_s.hasSanctum && _s.sanctumDiscovered && _s.anchorTownName)
				? ('亲赴荒山山门【' + wxEsc(_s.anchorTownName) + '】登门拜山，或入州县【迎客酒肆 · 二楼茶座】')
				: (_s.anchorTownName ? ('前往【' + wxEsc(_s.anchorTownName) + ' · 迎客酒肆】二楼茶座') : '前往州县【迎客酒肆 · 二楼茶座】或向酒保打探山门方位');
			html +=
				'<div class="wx-tea-actions" style="font-size:1.26rem;color:#bd9d71;font-style:italic;">' +
					'随身《江湖名刺录》仅供查阅门派渊源与交情 —— 如需设茗结交、拆招或奉脩请教秘籍，请' + roWhere + '操作。' +
				'</div>';
		}

		var revCnt = (typeof _s.revealedManualCount === 'number') ? _s.revealedManualCount : _s.manuals.length;
		html += '<div style="font-size:1.5rem;color:#dda21f;margin-bottom:0.4rem;">独门武库（已探明 ' + revCnt + ' / ' + _s.manuals.length + ' 部）</div>';

		if (_s.manuals.length === 0) {
			html += '<div style="color:#bd9d71;font-style:italic;">该宗门暂无对外传授之秘籍。</div>';
		} else {
			for (var i = 0; i < _s.manuals.length; i++) {
				var m = _s.manuals[i];
				var bookSrc = m.bookIcon ? ('coui://gfx/' + m.bookIcon) : 'coui://gfx/ui/items/misc/wx_book_waigong_sect.png';
				if (m.isRevealed === false) {
					html +=
						'<div class="wx-sect-manual-item has-book is-masked">' +
							'<div class="wx-sect-manual-fig">' +
								'<img class="wx-sect-manual-ico is-dim" src="' + wxEsc(bookSrc) + '" alt="" />' +
								'<img class="wx-sect-manual-skico" src="coui://gfx/ui/wx_icons/wx_glyph_lock_sm.png" alt="" />' +
							'</div>' +
							'<div class="wx-sect-manual-body">' +
								'<div><span style="color:#a3875c;">《？？？》</span><span class="wx-sect-own-tag">' + (m.sought ? '所求 · 秘传未显' : '秘传未显') + '</span></div>' +
								'<div style="font-size:1.28rem;color:#8e7550;font-style:italic;">' +
									wxEsc(m.qualityLabel) + ' · ' + wxEsc(m.categoryLabel) + '　' + wxEsc(m.maskedHint || ('需交情 ≥' + m.minRel + ' 方显真容')) +
									'<div class="clear-both"></div>' +
								'</div>' +
							'</div>' +
							'<div class="clear-both"></div>' +
						'</div>';
					continue;
				}

				var reqStr = m.requiresSanctum
					? '<span style="color:#CD2626;">镇派绝学 · 须亲赴本门山门</span>'
					: (m.unlocked
						? '<span style="color:#dda21f;">交情达标(&ge;' + m.minRel + ')</span>'
						: '<span style="color:#CD2626;">需交情 &ge;' + m.minRel + '</span>');

				var ownBadge = '';
				if ((m.vaultBooks || 0) <= 0 && (m.learnedCount || 0) <= 0) {
					ownBadge = '<span class="wx-sect-own-tag is-new">未收录</span>';
				} else {
					var parts = [];
					if (m.vaultBooks > 0) parts.push('阁藏 ' + m.vaultBooks);
					if (m.learnedCount > 0) parts.push('已习 ' + m.learnedCount + ' 人');
					ownBadge = '<span class="wx-sect-own-tag">' + parts.join(' · ') + '</span>';
				}

				if (m.sought) ownBadge = '<span class="wx-sect-own-tag is-new">所求</span>' + ownBadge;
				var buyHtml = '';
				if (canInteractHere) {
					var canBuy = m.unlocked && !m.requiresSanctum && curMoney >= m.price;
					var buyTip = m.requiresSanctum
						? '须赴山门请教'
						: (!m.unlocked ? '交情未达' : (curMoney < m.price ? '银两不足' : '奉上束脩请教秘籍'));
					buyHtml = '<span class="wx-tea-buy-btn' + (canBuy ? '' : ' is-disabled') + '" data-buy-mid="' + m.id + '" title="' + wxEsc(buyTip) + '">' +
						(canBuy ? '奉脩请教' : buyTip) + '</span>';
				}

				var skBadgeHtml = '';
				if (m.skillIcon) {
					var skRel = (m.skillIcon.indexOf('ui/') === 0) ? m.skillIcon : ('ui/' + m.skillIcon);
					skBadgeHtml = '<img class="wx-sect-manual-skico" src="coui://gfx/' + wxEsc(skRel) + '" alt="" />';
				}

				html +=
					'<div class="wx-sect-manual-item has-book">' +
						'<div class="wx-sect-manual-fig">' +
							'<img class="wx-sect-manual-ico" src="' + wxEsc(bookSrc) + '" alt="" />' +
							skBadgeHtml +
						'</div>' +
						'<div class="wx-sect-manual-body">' +
							'<div><span style="color:#dda21f;">《' + wxEsc(m.name) + '》</span>' + ownBadge + '</div>' +
							'<div style="font-size:1.3rem;color:#bd9d71;">' +
								wxEsc(m.qualityLabel) + ' · ' + wxEsc(m.categoryLabel) + '　' + reqStr + '　束脩 ' + m.price + ' 两' + buyHtml +
								'<div class="clear-both"></div>' +
							'</div>' +
						'</div>' +
						'<div class="clear-both"></div>' +
					'</div>';
			}
		}
		_pane.html(html);

		if (canInteractHere && wxSectModalState.sqHandle) {
			_pane.find('[data-tea-op="banquet"]').on('click', function () {
				SQ.call(wxSectModalState.sqHandle, 'onWXTeaHouseBanquet', [_s.id], function (_res) {
					if (_onActionDone) _onActionDone(_res);
				});
			});
			_pane.find('[data-tea-op="spar"]').on('click', function () {
				wxChooseLesson(_pane, wxSectModalState.sqHandle, _s, 'spar', function (_res) {
					if (_onActionDone) _onActionDone(_res);
				});
			});
			_pane.find('[data-tea-op="alchemy"]').on('click', function () {
				SQ.call(wxSectModalState.sqHandle, 'onWXSanctumAskAlchemy', [_s.id], function (_res) {
					if (_onActionDone) _onActionDone(_res);
				});
			});
			_pane.find('[data-tea-op="quest"]').on('click', function () {
				wxSubmitSectQuest(_pane, wxSectModalState.sqHandle, _s, function (_res) {
					if (_onActionDone) _onActionDone(_res);
				});
			});
			_pane.find('[data-tea-op="empower"]').on('click', function () {
				wxChooseLesson(_pane, wxSectModalState.sqHandle, _s, 'empower', function (_res) {
					if (_onActionDone) _onActionDone(_res);
				});
			});
			_pane.find('[data-tea-op="heal"]').on('click', function () {
				SQ.call(wxSectModalState.sqHandle, 'onWXSanctumHealInternal', [_s.id], function (_res) {
					if (_onActionDone) _onActionDone(_res);
				});
			});
			_pane.find('[data-tea-op="herbs"]').on('click', function () {
				SQ.call(wxSectModalState.sqHandle, 'onWXSanctumBuyHerbs', [_s.id], function (_res) {
					if (_onActionDone) _onActionDone(_res);
				});
			});
			_pane.find('[data-tea-op="recruit"]').on('click', function () {
				SQ.call(wxSectModalState.sqHandle, 'onWXSanctumRecruitDisciple', [_s.id], function (_res) {
					if (_onActionDone) _onActionDone(_res);
				});
			});
			_pane.find('[data-tea-op="battle-trial"]').on('click', function () {
				SQ.call(wxSectModalState.sqHandle, 'onWXSanctumStartBattle', [_s.id, 'trial'], function (_res) {
					if (_res && _res.ok && _res.closeModal) {
						wxCloseSectDirectory();
						wxCloseSanctumView(true);
						return;
					}
					if (_onActionDone) _onActionDone(_res);
				});
			});
			_pane.find('[data-tea-op="battle-raid"]').on('click', function () {
				SQ.call(wxSectModalState.sqHandle, 'onWXSanctumStartBattle', [_s.id, 'raid'], function (_res) {
					if (_res && _res.ok && _res.closeModal) {
						wxCloseSectDirectory();
						wxCloseSanctumView(true);
						return;
					}
					if (_onActionDone) _onActionDone(_res);
				});
			});
			_pane.find('[data-tea-op="offend"]').on('click', function () {
				SQ.call(wxSectModalState.sqHandle, 'onWXTeaHouseSpar', [_s.id, 'offend'], function (_res) {
					if (_onActionDone) _onActionDone(_res);
				});
			});
			_pane.find('[data-buy-mid]').on('click', function () {
				var mid = $(this).attr('data-buy-mid');
				if (!mid) return;
				SQ.call(wxSectModalState.sqHandle, 'onWXTeaHouseBuyManual', [_s.id, mid], function (_res) {
					if (_onActionDone) _onActionDone(_res);
				});
			});
		}
	}

	function wxRenderSectModalDOM(_payload, _optionalDS, _initialFilter) {
		var prevSelected = wxSectModalState.selectedId;
		wxCloseSectDirectory();
		wxSectModalState.data = _payload;
		wxSectModalState.popupHostDS = _optionalDS || null;
		if (_payload && _payload.sanctumSectID) {
			wxSectModalState.selectedId = _payload.sanctumSectID;
		} else if (_initialFilter && _initialFilter !== 'teahouse' && _initialFilter !== 'sanctum') {
			wxSectModalState.selectedId = _initialFilter;
		} else {
			wxSectModalState.selectedId = _payload.studySect || prevSelected;
		}
		if (wxSectModalState.popupHostDS && wxSectModalState.popupHostDS.notifyBackendPopupDialogIsVisible) {
			wxSectModalState.popupHostDS.notifyBackendPopupDialogIsVisible(true);
		}

		var host = $('.root-screen:first');
		if (!host.length) host = $(document.body);

		var startRegion = 'all';
		if (_initialFilter === 'sanctum' && _payload.inSanctum) {
			startRegion = 'sanctum';
		} else if (_initialFilter === 'teahouse' && _payload.inTown) {
			startRegion = 'teahouse';
		}
		wxSectModalState.region = startRegion;
		wxSectModalState.vendettaOnly = false;
		wxSectModalState.query = '';

		var regBtnsHtml = '';
		if (_payload.inSanctum) {
			regBtnsHtml += '<span class="wx-sect-tab' + (startRegion === 'sanctum' ? ' is-active' : '') + '" data-sreg="sanctum">本门山门</span>';
		} else if (_payload.inTown) {
			regBtnsHtml += '<span class="wx-sect-tab' + (startRegion === 'teahouse' ? ' is-active' : '') + '" data-sreg="teahouse">酒肆茶座(' + (_payload.townSeatedCount || 0) + ')</span>';
		}
		var knownCnt = (typeof _payload.knownSectCount === 'number') ? _payload.knownSectCount : _payload.sects.length;
		var totalCnt = (typeof _payload.totalSectCount === 'number') ? _payload.totalSectCount : knownCnt;
		regBtnsHtml += '<span class="wx-sect-tab' + (startRegion === 'all' ? ' is-active' : '') + '" data-sreg="all">已识(' + knownCnt + '/' + totalCnt + ')</span>';
		for (var r = 0; r < _payload.regions.length; r++) {
			var rg = _payload.regions[r];
			var isHere = (rg.id === _payload.localRegion);
			regBtnsHtml += '<span class="wx-sect-tab" data-sreg="' + rg.id + '">' + wxEsc(rg.label) + (isHere ? '★' : '') + '</span>';
		}

		var rumorBtnHtml = '';
		if (_payload.inTown) {
			var rCd = _payload.rumorCd || 0;
			var rDis = (rCd > 0 || (_payload.money || 0) < 160) ? ' is-disabled' : '';
			var rTxt = rCd > 0 ? ('打探秘闻(隔' + rCd + '日)') : '向酒保打探山门/丹方(160两)';
			rumorBtnHtml = '<span class="wx-sect-rumor-btn' + rDis + '" data-sect-act="rumor" title="赏酒保 160 两纹银，打探一处尚未现世的名门山门坐落或一道失传丹方">' + wxEsc(rTxt) + '</span>';
		}

		var isOverlayDir = ($('.wx-sanctum-backdrop').length > 0 && _initialFilter !== 'sanctum');
		var hdrTitle = (_payload.inSanctum && !isOverlayDir)
			? ('【' + wxEsc(_payload.sanctumName || '宗门山门') + '】登门拜山 · 宗门议事堂')
			: (_payload.inTown
				? ('【' + wxEsc(_payload.townName) + ' · 迎风酒楼】二楼江湖茶座')
				: ('江湖名刺录（已结识 ' + knownCnt + ' / ' + totalCnt + ' 宗门）'));
		var moneyBadgeHtml = (typeof _payload.money === 'number')
			? ('<div class="wx-sect-money-badge">纹银：<span>' + wxFormatCommaMoney(_payload.money) + '</span> 两</div>')
			: '';
		var closeBtnText = isOverlayDir ? '返回山门' : (_payload.inSanctum ? '辞别下山' : '关闭');

		var backdrop = $(
			'<div class="wx-sect-backdrop ui-control">' +
				'<div class="wx-sect-dialog">' +
					'<div class="wx-sect-hdr">' +
						'<div class="wx-sect-hdr-title"><img src="coui://gfx/ui/wx_icons/wx_glyph_sect_token.png" alt=""/>' + hdrTitle + '</div>' +
						moneyBadgeHtml +
						'<div class="wx-sect-hdr-close" data-sect-act="close" title="关闭"><img src="coui://gfx/ui/skin/icon_cross.png" alt=""/></div>' +
					'</div>' +
					'<div class="wx-sect-gold-line"></div>' +
					'<div class="wx-sect-toolbar">' +
						regBtnsHtml +
						'<span class="wx-sect-tab" data-sect-act="vendetta">结仇</span>' +
						rumorBtnHtml +
						'<input type="text" class="wx-sect-search" data-sect-act="search" placeholder="搜已识门派 / 山门 / 秘籍" />' +
					'</div>' +
					'<div class="wx-sect-body">' +
						'<div class="wx-sect-list-pane" data-sect="list"></div>' +
						'<div class="wx-sect-detail-pane" data-sect="detail"></div>' +
					'</div>' +
					'<div class="wx-sect-foot">' +
						'<button type="button" class="wx-sect-foot-btn wx-study-ask" data-sect-act="ask"></button>' +
						'<span class="wx-sect-foot-btn" data-sect-act="close">' + closeBtnText + '</span>' +
					'</div>' +
				'</div>' +
			'</div>'
		);

		host.append(backdrop);

		var dialogBox = backdrop.find('.wx-sect-dialog:first');
		wxReadHeading(dialogBox, dialogBox.find('.wx-sect-hdr-title'));
		wxFitDialog(backdrop);
		var listPane = backdrop.find('[data-sect="list"]');
		var detailPane = backdrop.find('[data-sect="detail"]');
		var ask = backdrop.find('[data-sect-act="ask"]'), asking = false;
		function showEnquiry() {
			var offer = _payload.studyAsk;
			if (!offer || !_payload.inTown) { ask.hide(); return; }
			var cd = _payload.rumorCd || 0;
			ask.text(cd > 0 ? '寻艺 · 再等 ' + cd + ' 日' : offer.label).attr('title', offer.detail)
				.prop('disabled', asking || cd > 0 || _payload.money < 160).show();
		}
		ask.on('click', function () {
			if (asking || !_payload.studyAsk || !wxSectModalState.sqHandle) return;
			asking = true;
			showEnquiry();
			var wanted = _payload.studyAsk;
			SQ.call(wxSectModalState.sqHandle, 'onWXTavernInquireRumor', [wanted.mark], function (res) {
				asking = false;
				if (res && res.ok) {
					wxSectModalState.region = wanted.invite ? 'teahouse' : 'all';
					wxSectModalState.selectedId = wanted.sid;
					wxSectModalState.query = '';
					wxSectModalState.vendettaOnly = false;
					backdrop.find('[data-sect-act="vendetta"]').removeClass('is-active');
					backdrop.find('[data-sect-act="search"]').val('');
					backdrop.find('[data-sreg]').removeClass('is-active');
					backdrop.find('[data-sreg="' + wxSectModalState.region + '"]').addClass('is-active');
				}
				handleActionResponse(res);
				showEnquiry();
			});
		});
		showEnquiry();

		function handleActionResponse(_res) {
			if (!_res) return;
			if (!_res.ok) {
				wxShowSectToast(dialogBox, _res.reason || '无法执行该操作。', true);
				return;
			}
			_payload = _res;
			wxSectModalState.data = _res;
			showEnquiry();
			if (_res.activeSectQuests) wxRenderSectQuestTracker(_res.activeSectQuests);
			wxSyncWorldAndTownMoney(_res.money);
			var kCnt = (typeof _res.knownSectCount === 'number') ? _res.knownSectCount : (_res.sects ? _res.sects.length : 0);
			var tCnt = (typeof _res.totalSectCount === 'number') ? _res.totalSectCount : kCnt;
			backdrop.find('[data-sreg="all"]').text('已识(' + kCnt + '/' + tCnt + ')');
			if (_res.inTown) {
				backdrop.find('[data-sreg="teahouse"]').text('酒肆茶座(' + (_res.townSeatedCount || 0) + ')');
				var rBtn = backdrop.find('[data-sect-act="rumor"]');
				if (rBtn.length) {
					var cd = _res.rumorCd || 0;
					var dis = (cd > 0 || (_res.money || 0) < 160);
					rBtn.toggleClass('is-disabled', dis);
					rBtn.text(cd > 0 ? ('打探秘闻(隔' + cd + '日)') : '向酒保打探山门/丹方(160两)');
				}
			}
			refreshList();
			if (_res.wxShowcase && window.WX_Showcase) {
				window.WX_Showcase.play(_res.wxShowcase, { sqHandle: wxSectModalState.sqHandle || window.WX_SectRPCHandle });
			} else if (_res.actionMessage) {
				wxShowSectToast(dialogBox, _res.actionMessage, false);
			}
		}

		function refreshList() {
			listPane.empty();
			var sects = _payload.sects || [];
			var firstMatch = null;
			var selObj = null;

			for (var i = 0; i < sects.length; i++) {
				var s = sects[i];
				if (wxSectModalState.region === 'sanctum') {
					if (!s.isAtSanctum) continue;
				} else if (wxSectModalState.region === 'teahouse') {
					if (!s.isSeatedInTown) continue;
				} else if (wxSectModalState.region !== 'all' && s.region !== wxSectModalState.region) {
					continue;
				}
				if (wxSectModalState.vendettaOnly && !s.isVendetta && s.relation > -15) continue;
				if (wxSectModalState.query) {
					var hay = (s.name + ' ' + s.regionLabel + ' ' + (s.anchorTownName || '') + ' ' + s.description).toLowerCase();
					for (var m = 0; m < s.manuals.length; m++) {
						if (s.manuals[m].isRevealed !== false) {
							hay += ' ' + s.manuals[m].name.toLowerCase();
						}
					}
					if (hay.indexOf(wxSectModalState.query) === -1) continue;
				}

				if (!firstMatch) firstMatch = s;
				if (s.id === wxSectModalState.selectedId) selObj = s;

				var relCls = s.relation > 0 ? 'is-pos' : (s.relation < 0 ? 'is-neg' : 'is-neu');
				var relStr = (s.relation > 0 ? ('+' + s.relation) : String(s.relation)) + ' · ' + s.statusLabel;
				var subParts = [];
				if (s.isAtSanctum) {
					subParts.push('<span style="color:#ffe28a;font-style:normal;">[亲临山门]</span>');
				} else if (s.isSeatedInTown) {
					subParts.push('<span style="color:#ffe28a;font-style:normal;">[' + wxEsc(s.seatBadge || '茶座在席') + ']</span>');
				}
				if (s.hasSanctum) {
					if (s.sanctumDiscovered && s.anchorTownName) {
						var sTail = (s.anchorDist > 0 && s.anchorDir) ? ('(' + wxEsc(s.anchorDir) + s.anchorDist + '格)') : '';
						subParts.push('山门:' + wxEsc(s.anchorTownName) + sTail);
					} else {
						subParts.push('山门未探');
					}
				} else if (s.anchorTownName) {
					var distTail = (s.anchorDist > 0 && s.anchorDir) ? ('(' + wxEsc(s.anchorDir) + s.anchorDist + '格)') : '';
					subParts.push('常驻:' + wxEsc(s.anchorTownName) + distTail);
				} else {
					subParts.push(wxEsc(s.regionLabel));
				}
				if (s.isVendetta) subParts.push('<span style="color:#CD2626;font-style:normal;">寻仇追缉</span>');
				subParts.push(wxEsc(s.alignmentLabel));
				var revM = (typeof s.revealedManualCount === 'number') ? s.revealedManualCount : s.manuals.length;
				subParts.push('秘传 ' + revM + '/' + s.manuals.length);

				var row = $(
					'<div class="wx-sect-row" data-sid="' + s.id + '">' +
						'<div class="wx-sect-row-top">' +
							'<span class="wx-sect-name">' + wxEsc(s.name) + '</span>' +
							'<span class="wx-sect-rel-num ' + relCls + '">' + wxEsc(relStr) + '</span>' +
							'<div class="clear-both"></div>' +
						'</div>' +
						'<div class="wx-sect-row-sub">' + subParts.join(' · ') + '</div>' +
					'</div>'
				);

				(function (_sect) {
					row.on('click', function () {
						wxSectModalState.selectedId = _sect.id;
						listPane.find('.wx-sect-row').removeClass('is-selected');
						$(this).addClass('is-selected');
						wxRenderSectDetail(detailPane, _sect, _payload, handleActionResponse, isOverlayDir);
					});
				})(s);

				listPane.append(row);
			}

			var active = selObj || firstMatch;
			if (active) {
				wxSectModalState.selectedId = active.id;
				listPane.find('[data-sid="' + active.id + '"]').addClass('is-selected');
				wxRenderSectDetail(detailPane, active, _payload, handleActionResponse, isOverlayDir);
			} else {
				var emptyMsg = (_payload.sects && _payload.sects.length === 0)
					? '初涉江湖，尚未结识任何门派。<br/>可步入州县【迎风酒楼 · 二楼江湖茶座】会晤各派行客、向酒保打探隐世山门，或游历山川探访独立山门！'
					: '没有符合当前筛选条件的已结识宗门';
				listPane.append('<div style="padding:3rem 1.2rem;color:#bd9d71;font-style:italic;text-align:center;line-height:2.1rem;">' + emptyMsg + '</div>');
				wxRenderSectDetail(detailPane, null, _payload, handleActionResponse);
			}
		}

		backdrop.find('[data-sreg]').on('click', function () {
			wxSectModalState.region = $(this).attr('data-sreg');
			backdrop.find('[data-sreg]').removeClass('is-active');
			$(this).addClass('is-active');
			refreshList();
		});

		backdrop.find('[data-sect-act="vendetta"]').on('click', function () {
			wxSectModalState.vendettaOnly = !wxSectModalState.vendettaOnly;
			$(this).toggleClass('is-active', wxSectModalState.vendettaOnly);
			refreshList();
		});

		backdrop.find('[data-sect-act="rumor"]').on('click', function () {
			if ($(this).hasClass('is-disabled') || !wxSectModalState.sqHandle) return;
			SQ.call(wxSectModalState.sqHandle, 'onWXTavernInquireRumor', null, function (_res) {
				handleActionResponse(_res);
			});
		});

		var sInput = backdrop.find('[data-sect-act="search"]');
		sInput.on('keydown keyup keypress', function (_e) {
			if (_e.keyCode === 27) {
				if (_e.type !== 'keydown') return false;
				if (wxCancelChoice(backdrop, _e)) return false;
				wxCloseSectDirectory();
				return false;
			}
			_e.stopPropagation();
		});
		sInput.on('keyup change input', function () {
			var raw = $(this).val() || '';
			wxSectModalState.query = raw.replace(/^\s+|\s+$/g, '').toLowerCase();
			refreshList();
		});

		$(document).on('keydown.wxSectModal', function (_e) {
			if ($('.wx-fx-backdrop').length > 0) return;
			if (_e.keyCode === 27) {
				if (wxCancelChoice(backdrop, _e)) return false;
				wxCloseSectDirectory();
				_e.stopPropagation();
				return false;
			}
		});

		backdrop.find('[data-sect-act="close"]').on('click', function () {
			wxCloseSectDirectory();
		});
		backdrop.on('click', function (_e) {
			if ($(_e.target).hasClass('wx-sect-backdrop')) {
				wxCloseSectDirectory();
			}
		});

		refreshList();
	}

	// ------------------------------------------------------------------------
	// 9B. Town-Style Panoramic Sect Mountain Gate & 6 Clickable Hall Interiors
	// ------------------------------------------------------------------------
	var wxSanctumViewState = {
		data: null,
		sqHandle: null,
		activeHall: null
	};

	function wxCloseSanctumView(_skipBackendNotify) {
		var existing = $('.wx-sanctum-backdrop');
		if (existing.length) {
			var h = wxSanctumViewState.sqHandle || window.WX_SectRPCHandle;
			existing.remove();
			$(document).off('keydown.wxSanctumModal');
			wxSanctumViewState.activeHall = null;
			if (!_skipBackendNotify && h) {
				SQ.call(h, 'onWXCloseSanctum', null);
			}
		}
	}

	function wxFindSanctumSectObj(_payload) {
		if (!_payload || !_payload.sects) return null;
		var targetId = _payload.sanctumSectID || '';
		var i;
		for (i = 0; i < _payload.sects.length; i++) {
			if ((targetId && _payload.sects[i].id === targetId) || _payload.sects[i].isAtSanctum) {
				return _payload.sects[i];
			}
		}
		return null;
	}

	function wxSanctumCardHtml(_opts) {
		var disCls = _opts.disabled ? ' is-disabled' : '';
		var dngCls = _opts.danger ? ' is-danger' : '';
		var metaHtml = _opts.meta ? ('<div class="wx-sanc-card-meta">' + _opts.meta + '</div>') : '';
		return (
			'<div class="wx-sanc-card' + dngCls + '">' +
				'<div class="wx-sanc-card-ico"><img src="coui://gfx/' + wxEsc(_opts.icon) + '" alt="" /></div>' +
				'<div class="wx-sanc-card-body">' +
					'<div class="wx-sanc-card-title">' + wxEsc(_opts.title) + '</div>' +
					'<div class="wx-sanc-card-desc">' + _opts.desc + '</div>' +
					metaHtml +
				'</div>' +
				'<div class="wx-sanc-card-act">' +
					'<span class="wx-sanc-act-btn' + dngCls + disCls + '" data-sanc-op="' + wxEsc(_opts.op) + '">' + wxEsc(_opts.btnText) + '</span>' +
				'</div>' +
				'<div class="clear-both"></div>' +
			'</div>'
		);
	}

	function wxRenderSanctumSceneDOM(_payload) {
		wxCloseSectDirectory();
		wxCloseSanctumView(true);
		if (!_payload || !_payload.ok) return;

		var sectObj = wxFindSanctumSectObj(_payload);
		if (!sectObj) {
			wxRenderSectModalDOM(_payload, null, 'sanctum');
			return;
		}

		wxSanctumViewState.data = _payload;
		wxSanctumViewState.activeHall = null;

		var host = $('.root-screen:first');
		if (!host.length) host = $(document.body);

		var backdrop = $(
			'<div class="wx-sanctum-backdrop ui-control">' +
				'<div class="wx-sanctum-dialog">' +
					'<div class="wx-sanctum-hdr">' +
						'<img class="wx-sanctum-banner" data-sanc="banner" src="" alt="" />' +
						'<div class="wx-sanctum-hdr-text">' +
							'<div class="wx-sanctum-title" data-sanc="title"></div>' +
							'<div class="wx-sanctum-subtitle" data-sanc="subtitle"></div>' +
						'</div>' +
						'<div class="wx-sanctum-hdr-close" data-sanc-act="close" title="辞别下山 (ESC)"><img src="coui://gfx/ui/skin/icon_cross.png" alt="" /></div>' +
					'</div>' +
					'<div class="wx-sanctum-subbar" data-sanc="subbar"></div>' +
					'<div class="wx-sanctum-stage" data-sanc="stage"></div>' +
					'<div class="wx-sanctum-hall-overlay" data-sanc="overlay" style="display:none;"></div>' +
					'<div class="wx-sanctum-foot">' +
						'<span class="wx-sect-foot-btn" data-sanc-act="close">辞别下山</span>' +
					'</div>' +
				'</div>' +
			'</div>'
		);
		host.append(backdrop);

		var dlg = backdrop.find('.wx-sanctum-dialog:first');
		wxReadHeading(dlg, dlg.find('.wx-sanctum-title, .wx-sanctum-subtitle'));
		wxFitDialog(backdrop);
		var stageEl = backdrop.find('[data-sanc="stage"]');
		var overlayEl = backdrop.find('[data-sanc="overlay"]');

		function refreshAll() {
			var p = wxSanctumViewState.data;
			var s = wxFindSanctumSectObj(p);
			if (!p || !s) return;

			var isNight = !!p.isNight;
			var nightSfx = isNight ? '_night' : '';
			var sceneKey = p.sanctumSceneKey || 'reg_mountains';
			var bgSrc = 'coui://gfx/ui/sanctums/wx_sanctum_bg_' + sceneKey + nightSfx + '.jpg';
			var bannerSrc = p.sanctumBannerImg ? ('coui://gfx/' + p.sanctumBannerImg) : 'coui://gfx/ui/banners/banner_52.png';

			dlg.find('[data-sanc="banner"]').attr('src', bannerSrc);
			dlg.find('[data-sanc="title"]').text('【' + (p.sanctumName || (s.name + '山门')) + '】');
			dlg.find('[data-sanc="subtitle"]').text(s.regionLabel + ' · ' + s.alignmentLabel + ' · ' + s.description);

			var relCls = s.relation > 0 ? 'is-pos' : (s.relation < 0 ? 'is-neg' : 'is-neu');
			var relSign = s.relation > 0 ? ('+' + s.relation) : String(s.relation);
			var moneyFmt = wxFormatCommaMoney(typeof p.money === 'number' ? p.money : 0);
			var rosCnt = (typeof p.rosterCount === 'number') ? p.rosterCount : 0;
			var rosMax = (typeof p.rosterMax === 'number') ? p.rosterMax : 12;

			dlg.find('[data-sanc="subbar"]').html(
				'<div class="wx-sanctum-rel-group">' +
					'<span>当前交情：</span>' +
					'<span class="wx-sanctum-rel-pill ' + relCls + '">' + wxEsc(relSign + ' · ' + s.statusLabel) + '</span>' +
					'<span class="wx-sanctum-vendetta-note">寻仇红线 &le; ' + s.vendettaRel + '</span>' +
				'</div>' +
				'<div class="wx-sanctum-assets">' +
					'<span class="wx-sanctum-asset"><img src="coui://gfx/ui/wx_icons/wx_asset_money.png" alt="" /><span class="wx-sanctum-money-val">' + moneyFmt + '</span> 两</span>' +
					'<span class="wx-sanctum-asset"><img src="coui://gfx/ui/icons/asset_brothers.png" alt="" />' + rosCnt + ' / ' + rosMax + '</span>' +
				'</div>' +
				'<span class="wx-sanctum-dir-btn" data-sanc-act="open-dir" title="翻阅随身《江湖名刺录》，查阅九州各派渊源与交情">' +
					'<img src="coui://gfx/ui/wx_icons/wx_glyph_sect_token.png" alt="" />江湖名刺录' +
				'</span>'
			);

			dlg.find('[data-sanc-act="open-dir"]').on('click', function () {
				var h = wxSanctumViewState.sqHandle || window.WX_SectRPCHandle;
				if (h) {
					wxSectModalState.sqHandle = h;
					wxRenderSectModalDOM(wxSanctumViewState.data, null, 'all');
				}
			});

			// Compute live courtyard badges for the 6 Hall buildings
			var sealDays = s.sealDays || 0;
			var qInfo = s.questInfo || { active: false, canComplete: false, cd: 0, label: '接领宗门法帖(交情+22)', detail: '' };
			var zhikeBadge = '';
			if (qInfo.active && qInfo.canComplete) zhikeBadge = '<span class="wx-sanc-pip is-gold">可复命</span>';
			else if (qInfo.active) zhikeBadge = '<span class="wx-sanc-pip">法帖中</span>';

			var revCnt = (typeof s.revealedManualCount === 'number') ? s.revealedManualCount : (s.manuals ? s.manuals.length : 0);
			var totMan = s.manuals ? s.manuals.length : 0;
			var hasBuyableMan = false;
			if (s.manuals && sealDays <= 0) {
				for (var mi = 0; mi < s.manuals.length; mi++) {
					var mm = s.manuals[mi];
					if (mm.isRevealed !== false && mm.unlocked && !mm.requiresSanctum && (p.money || 0) >= mm.price && (mm.vaultBooks || 0) <= 0 && (mm.learnedCount || 0) <= 0) {
						hasBuyableMan = true;
						break;
					}
				}
			}
			var cangjingBadge = hasBuyableMan
				? '<span class="wx-sanc-pip is-gold">新秘传</span>'
				: ('<span class="wx-sanc-pip">' + revCnt + '/' + totMan + '</span>');

			var qiuxianBadge = (sealDays <= 0 && (s.recruitCd || 0) <= 0 && s.relation >= 45 && (p.money || 0) >= (s.recruitCost || 1800) && rosCnt < rosMax)
				? '<span class="wx-sanc-pip is-gold">可延请</span>'
				: '';

			var sealHtml = sealDays > 0
				? ('<div class="wx-sanctum-seal-banner">【封山戒严】本门前番遭强攻重创，紧闭山门疗伤（尚余 ' + sealDays + ' 日重开各堂）</div>')
				: '';

			var halls = [
				{ id: 'cangjing',  stem: 'wx_hall_cangjing',  slot: 'is-rear-left',   name: '藏经阁',   hint: '独门武库 · 奉脩请教', badge: cangjingBadge },
				{ id: 'chuangong', stem: 'wx_hall_chuangong', slot: 'is-rear-right',  name: '传功堂',   hint: '长老灌顶 · 运功疗伤', badge: '' },
				{ id: 'zhike',     stem: 'wx_hall_zhike',     slot: 'is-front-fl',    name: '知客堂',   hint: '递帖奉茗 · 宗门法帖', badge: zhikeBadge },
				{ id: 'yaolu',     stem: 'wx_hall_yaolu',     slot: 'is-front-il',    name: '药庐丹房', hint: '道地灵草 · 丹房古方', badge: '' },
				{ id: 'qiuxian',   stem: 'wx_hall_qiuxian',   slot: 'is-front-ir',    name: '求贤堂',   hint: '延请真传弟子下山',   badge: qiuxianBadge },
				{ id: 'yanwu',     stem: 'wx_hall_yanwu',     slot: 'is-front-fr',    name: '演武校场', hint: '合练 · 闯阵 · 踢馆', badge: '' }
			];

			var hallsHtml = '';
			for (var hi = 0; hi < halls.length; hi++) {
				var hl = halls[hi];
				var normSrc = 'coui://gfx/ui/sanctums/' + hl.stem + nightSfx + '.png';
				var hovSrc  = 'coui://gfx/ui/sanctums/' + hl.stem + nightSfx + '_b.png';
				hallsHtml +=
					'<div class="wx-sanctum-hall ' + hl.slot + (sealDays > 0 && hl.id !== 'cangjing' ? ' is-sealed' : '') + '" data-hall="' + hl.id + '" data-norm="' + normSrc + '" data-hov="' + hovSrc + '">' +
						'<img class="wx-sanctum-hall-img" src="' + normSrc + '" alt="" />' +
						'<div class="wx-sanctum-hall-sign">' + wxEsc(hl.name) + hl.badge + '</div>' +
						'<div class="wx-sanctum-hall-hint">' + wxEsc(hl.hint) + '</div>' +
					'</div>';
			}

			stageEl.html(
				'<img class="wx-sanctum-bg" src="' + bgSrc + '" alt="" />' +
				sealHtml +
				'<div class="wx-sanctum-stage-tip">点击庭院各座堂口建筑，步入殿内拜会、请教或闯阵</div>' +
				hallsHtml
			);

			stageEl.find('.wx-sanctum-hall').on('mouseenter', function () {
				var $h = $(this);
				$h.addClass('is-hovered');
				$h.find('.wx-sanctum-hall-img').attr('src', $h.attr('data-hov'));
			}).on('mouseleave', function () {
				var $h = $(this);
				$h.removeClass('is-hovered');
				$h.find('.wx-sanctum-hall-img').attr('src', $h.attr('data-norm'));
			}).on('click', function () {
				wxSanctumViewState.activeHall = $(this).attr('data-hall');
				renderActiveHall();
			});

			if (wxSanctumViewState.activeHall) {
				renderActiveHall();
			} else {
				overlayEl.hide().empty();
			}
		}

		function handleSanctumAction(_res) {
			if (!_res) return;
			if (_res.ok && _res.closeModal) {
				wxCloseSanctumView(true);
				return;
			}
			if (!_res.ok) {
				wxShowSectToast(dlg, _res.reason || '无法执行该操作。', true);
				return;
			}
			wxSanctumViewState.data = _res;
			wxSyncWorldAndTownMoney(_res.money);
			if (_res.activeSectQuests) {
				wxRenderSectQuestTracker(_res.activeSectQuests);
			} else if (typeof window.WX_RefreshSectQuestTracker === 'function') {
				window.WX_RefreshSectQuestTracker(wxSanctumViewState.sqHandle || window.WX_SectRPCHandle);
			}
			refreshAll();
			if (_res.wxShowcase && window.WX_Showcase) {
				window.WX_Showcase.play(_res.wxShowcase, { sqHandle: wxSanctumViewState.sqHandle || window.WX_SectRPCHandle });
			} else if (_res.actionMessage) {
				wxShowSectToast(dlg, _res.actionMessage, false);
			}
		}

		function renderActiveHall() {
			var hid = wxSanctumViewState.activeHall;
			var p = wxSanctumViewState.data;
			var s = wxFindSanctumSectObj(p);
			if (!hid || !p || !s) {
				overlayEl.hide().empty();
				return;
			}

			var curMoney = (typeof p.money === 'number') ? p.money : 0;
			var sealDays = s.sealDays || 0;
			var sealedDis = sealDays > 0;
			var sealWarn = sealedDis
				? ('<div class="wx-sanc-hall-warn">【封山戒严】本门前番遭强攻重创，尚余 ' + sealDays + ' 日方能重开堂口诸事。</div>')
				: '';

			var hallMeta = {
				zhike:     { title: '知客堂 · 拜山奉茗与宗门法帖', sub: '青砖茶轩迎四方侠客，可递帖奉茗厚结交情，或接领本门法帖差事立功扬名。', wide: false },
				cangjing:  { title: '藏经阁 · 本门独门武库',       sub: '飞檐阁楼典藏本门历代秘传心法与外功套路；亲临山门方可奉脩请教镇派绝学。', wide: true  },
				chuangong: { title: '传功堂 · 长老灌顶与运功疗伤', sub: '坐堂宿老深谙内劲调息之道，可助门下侠客贯通功法火候或推宫过穴拔除内伤。', wide: false },
				yaolu:     { title: '药庐丹房 · 道地灵草与丹房古方', sub: '山门药圃秘植九州道地灵草，丹房亦藏有不传外人的上古丹诀。', wide: false },
				qiuxian:   { title: '求贤堂 · 延请真传弟子下山',   sub: '交情深厚之同道可奉礼银延请本门入室弟子下山历练，随义社并肩闯荡江湖。', wide: false },
				yanwu:     { title: '演武校场 · 拆招闯阵与生死踢馆', sub: '银杏落在青石台上。可以邀人练上几手，合力试一试护山阵，也可以拔刃踢馆。', wide: false }
			};
			var hm = hallMeta[hid] || hallMeta.zhike;
			var bodyHtml = sealWarn;

			if (hid === 'zhike') {
				var sBanqDis = sealedDis || (s.banquetCd > 0) || (curMoney < 350);
				var sBanqLbl = (s.banquetCd > 0) ? ('隔 ' + s.banquetCd + ' 日再会') : '递帖奉茗 (350两)';
				var qInfo = s.questInfo || { active: false, canComplete: false, cd: 0, label: '接领宗门法帖', detail: '' };
				var qDis = sealedDis || (!qInfo.active && (qInfo.cd > 0 || s.relation < -15)) || (qInfo.active && !qInfo.canComplete);
				var qDesc = qInfo.detail
					? wxEsc(qInfo.detail)
					: '向知客长老接领本门法帖差事（荡寇除恶、奉山采药或校勘残卷），功成回山大涨交情与威名并获赐秘籍残页。';

				bodyHtml += wxSanctumCardHtml({
					icon: 'ui/wx_icons/wx_glyph_sect_token.png',
					title: '递帖奉茗 · 拜会掌门长老',
					desc: '奉上名茶厚礼登堂拜会，立增本门交情 <strong style="color:#ffe28a;">+18</strong>（冷却 3 日）。',
					meta: '需纹银 350 两' + (s.banquetCd > 0 ? (' · 尚需隔 ' + s.banquetCd + ' 日') : ''),
					op: 'banquet',
					btnText: sBanqLbl,
					disabled: sBanqDis,
					danger: false
				});
				bodyHtml += wxSanctumCardHtml({
					icon: 'ui/wx_icons/wx_icon_ambition.png',
					title: qInfo.active ? '宗门法帖 · 差事进度' : '接领宗门法帖差事',
					desc: qDesc,
					meta: '功成回山：交情 +22 · 江湖威名 · 本门残页（需交情 ≥ -15）',
					op: 'quest',
					btnText: qInfo.label,
					disabled: qDis,
					danger: false
				});
			} else if (hid === 'chuangong') {
				var empCd = s.empowerCd || 0;
				var empDis = sealedDis || (empCd > 0) || (s.relation < 30) || (curMoney < 450);
				var empLbl = empCd > 0 ? ('隔 ' + empCd + ' 日可再灌顶') : (s.relation < 30 ? '需交情 ≥30' : '长老灌顶 (450两)');

				var healCd = s.healCd || 0;
				var healDis = sealedDis || (healCd > 0) || (s.relation < 15) || (curMoney < 380);
				var healLbl = healCd > 0 ? ('隔 ' + healCd + ' 日可再疗伤') : (s.relation < 15 ? '需交情 ≥15' : '运功疗内伤 (380两)');

				bodyHtml += wxSanctumCardHtml({
					icon: 'ui/wx_icons/wx_icon_qi.png',
					title: '长老灌顶 · 贯通武学火候',
					desc: '亲选一位侠客和一门已装功法，受长老指点，基础火候 160，实得数额随资质和剩余火候变化。',
					meta: '需交情 ≥30 · 束脩 450 两' + (empCd > 0 ? (' · 冷却余 ' + empCd + ' 日') : ''),
					op: 'empower',
					btnText: empLbl,
					disabled: empDis,
					danger: false
				});
				bodyHtml += wxSanctumCardHtml({
					icon: 'ui/wx_icons/wx_asset_medicine.png',
					title: '推宫过穴 · 全队拔除内伤',
					desc: '坐堂宿老运功护脉，一次性为全队侠客拔除【经脉内伤】与【散功虚弱】，并调满全队气血。',
					meta: '需交情 ≥15 · 诊金 380 两' + (healCd > 0 ? (' · 冷却余 ' + healCd + ' 日') : ''),
					op: 'heal',
					btnText: healLbl,
					disabled: healDis,
					danger: false
				});
			} else if (hid === 'yaolu') {
				var hCat = s.herbCatalog || {
					common: [], commonCost: 420, commonQty: 2, commonRel: 20, commonCdMax: 4,
					rare: [],   rareCost: 980,   rareQty: 1,   rareRel: 50,   rareCdMax: 7
				};
				var fmtHerbPool = function (_arr) {
					if (!_arr || _arr.length === 0) return '本门道地常备灵草';
					var parts = [];
					for (var hi = 0; hi < _arr.length; hi++) {
						var it = _arr[hi];
						var tag = it.natureShort ? ('[' + it.natureShort + '·药力' + it.potency + ']') : '';
						parts.push(wxEsc(it.name) + tag);
					}
					return parts.join(' · ');
				};

				var herbCd = s.herbCd || 0;
				var herbDis = sealedDis || (herbCd > 0) || (s.relation < hCat.commonRel) || (curMoney < hCat.commonCost);
				var herbLbl = herbCd > 0
					? ('隔 ' + herbCd + ' 日采收')
					: (s.relation < hCat.commonRel ? ('需交情 ≥' + hCat.commonRel) : ('采买 ' + hCat.commonQty + ' 株 (' + hCat.commonCost + '两)'));

				var rareHerbCd = s.rareHerbCd || 0;
				var rareDis = sealedDis || (rareHerbCd > 0) || (s.relation < hCat.rareRel) || (curMoney < hCat.rareCost);
				var rareLbl = rareHerbCd > 0
					? ('隔 ' + rareHerbCd + ' 日育苗')
					: (s.relation < hCat.rareRel ? ('需交情 ≥' + hCat.rareRel) : ('求购 1 株 (' + hCat.rareCost + '两)'));

				var alcCd = s.alcCd || 0;
				var alcDis = sealedDis || (alcCd > 0) || (s.relation < 35) || (curMoney < 480);
				var alcLbl = alcCd > 0 ? ('隔 ' + alcCd + ' 日可再请教') : (s.relation < 35 ? '需交情 ≥35' : '求教古方 (480两)');

				bodyHtml += wxSanctumCardHtml({
					icon: 'ui/wx_icons/wx_glyph_herb_cabinet.png',
					title: '常备药圃 · 采买本门道地灵草（药力 2~3）',
					desc: '采买 <strong style="color:#7ee29a;">' + hCat.commonQty + ' 株</strong> 本门常备药圃所产灵草，直接入【百草药柜】。<br/><span style="color:#d6be96;">限供名录：' + fmtHerbPool(hCat.common) + '</span>',
					meta: '需交情 ≥' + hCat.commonRel + ' · 药资 ' + hCat.commonCost + ' 两 · 冷却 ' + hCat.commonCdMax + ' 日' + (herbCd > 0 ? ('（余 ' + herbCd + ' 日）') : ''),
					op: 'herbs',
					btnText: herbLbl,
					disabled: herbDis,
					danger: false
				});
				bodyHtml += wxSanctumCardHtml({
					icon: 'ui/wx_icons/wx_seal_vital.png',
					title: '镇庐珍株 · 限量匀购高阶奇草（药力 4）',
					desc: '交情深厚之同道方可限量求购 <strong style="color:#d4b3ff;">' + hCat.rareQty + ' 株</strong> 本门秘植奇草（<span style="color:#c8a878;">紫芝、扶桑、不死草、建木、月桂及洗髓血芝列为镇山禁品，概不外售</span>）。<br/><span style="color:#e6d0ff;">限供名录：' + fmtHerbPool(hCat.rare) + '</span>',
					meta: '需交情 ≥' + hCat.rareRel + ' · 药资 ' + hCat.rareCost + ' 两 · 冷却 ' + hCat.rareCdMax + ' 日' + (rareHerbCd > 0 ? ('（余 ' + rareHerbCd + ' 日）') : ''),
					op: 'herbs-rare',
					btnText: rareLbl,
					disabled: rareDis,
					danger: false
				});
				bodyHtml += wxSanctumCardHtml({
					icon: 'ui/wx_icons/wx_glyph_cauldron.png',
					title: '求教丹房秘传古丹方',
					desc: '奉上礼银向丹房长老请教一道尚未载入《丹经手札》的失传古丹方，习得后即可在城镇【百工丹坊】按方开炉。',
					meta: '需交情 ≥35 · 礼银 480 两' + (alcCd > 0 ? (' · 冷却余 ' + alcCd + ' 日') : ''),
					op: 'alchemy',
					btnText: alcLbl,
					disabled: alcDis,
					danger: false
				});
			} else if (hid === 'qiuxian') {
				var recCd = s.recruitCd || 0;
				var recCost = s.recruitCost || 1800;
				var rosCnt2 = (typeof p.rosterCount === 'number') ? p.rosterCount : 0;
				var rosMax2 = (typeof p.rosterMax === 'number') ? p.rosterMax : 12;
				var recDis = sealedDis || (recCd > 0) || (s.relation < 45) || (curMoney < recCost) || (rosCnt2 >= rosMax2);
				var recLbl = recCd > 0
					? ('隔 ' + recCd + ' 日再延请')
					: (rosCnt2 >= rosMax2
						? '义社编制已满'
						: (s.relation < 45 ? '需交情 ≥45' : ('延请入队 (' + recCost + '两)')));
				var dp = p.sanctumDisciple || { title: s.name + '真传', style: '成名游侠根骨 · 2 级入队并预装本门内功与外功' };

				bodyHtml += wxSanctumCardHtml({
					icon: 'ui/icons/asset_brothers.png',
					title: '延请本门真传弟子 · 【' + dp.title + '】',
					desc: wxEsc(dp.style) + '。<br/>弟子携趁手兵刃甲胄直接加入义社，省去从零寻书练功之苦。',
					meta: '需交情 ≥45 · 安家礼银 ' + recCost + ' 两 · 当前编制 ' + rosCnt2 + ' / ' + rosMax2 + (recCd > 0 ? (' · 冷却余 ' + recCd + ' 日') : ''),
					op: 'recruit',
					btnText: recLbl,
					disabled: recDis,
					danger: false
				});
			} else if (hid === 'yanwu') {
				var sSparDis = sealedDis || (s.sparCd > 0);
				var sSparLbl = (s.sparCd > 0) ? ('隔 ' + s.sparCd + ' 日拆招') : '拆招 · 合练';

				var trMinRel = (s.alignment === 'outlaw') ? 0 : 10;
				var trCd = s.trialCd || 0;
				var trDis = sealedDis || (trCd > 0) || (s.relation < trMinRel);
				var trLbl = trCd > 0 ? ('隔 ' + trCd + ' 日重布阵') : (s.relation < trMinRel ? ('需交情 ≥' + trMinRel) : '入阵闯关');

				var rdCd = s.raidCd || 0;
				var rdDis = (sealDays > 0) || (rdCd > 0);
				var rdLbl = (sealDays > 0 || rdCd > 0) ? ('封山余 ' + Math.max(sealDays, rdCd) + ' 日') : '拔刃踢馆';

				bodyHtml += wxSanctumCardHtml({
					icon: 'ui/wx_icons/wx_slot_mainhand.png',
					title: '松风问招 · 校场合练',
					desc: '独自应招赢交情，静心请教练火候。也可两人登台，把并肩迎敌的那一手再走一遍。',
					meta: '无需纹银' + (s.sparCd > 0 ? (' · 冷却余 ' + s.sparCd + ' 日') : ''),
					op: 'spar',
					btnText: sSparLbl,
					disabled: sSparDis,
					danger: false
				});
				bodyHtml += wxSanctumCardHtml({
					icon: 'ui/wx_icons/wx_icon_melee_def.png',
					title: '闯护山大阵 · 点到为止实战切磋',
					desc: '踏入演武场破本门护山大阵！<strong style="color:#7ee29a;">【点到为止 · 绝不死人 / 免永久伤残】</strong>（重创落败者由护阵长老扶下场，全军败北亦安全收势）；破阵赢本门残页、常备灵草、<strong style="color:#ffe28a;">500 两彩头</strong>、威名及交情 <strong style="color:#ffe28a;">+18</strong>。',
					meta: '非致命切磋 · 需交情 ≥' + trMinRel + (trCd > 0 ? (' · 冷却余 ' + trCd + ' 日') : ''),
					op: 'battle-trial',
					btnText: trLbl,
					disabled: trDis,
					danger: false
				});
				bodyHtml += wxSanctumCardHtml({
					icon: 'ui/wx_icons/wx_icon_melee_skill.png',
					title: '生死踢馆 · 强攻夺取镇派真传',
					desc: '拔刃强攻本门山门重阵！胜之可强夺本门<strong style="color:#ff9a8f;">镇派整本秘籍、多张残页与海量库银</strong>，但此为真刀真枪生死死战，且将结下不共戴天血仇（交情 -65、重创封山并招致追杀）。',
					meta: '高危死战 · 阵亡自负 · 胜败皆生血仇',
					op: 'battle-raid',
					btnText: rdLbl,
					disabled: rdDis,
					danger: true
				});
			} else if (hid === 'cangjing') {
				var revC = (typeof s.revealedManualCount === 'number') ? s.revealedManualCount : s.manuals.length;
				bodyHtml += '<div class="wx-sanc-lib-bar">本门藏经武库（已探明 <strong style="color:#ffe28a;">' + revC + ' / ' + s.manuals.length + '</strong> 部 · 交情越高解锁越深，亲临山门可请教镇派绝学）</div>';
				if (!s.manuals || s.manuals.length === 0) {
					bodyHtml += '<div style="padding:3rem;text-align:center;color:#bd9d71;font-style:italic;">该宗门暂无对外传授之秘籍。</div>';
				} else {
					bodyHtml += '<div class="wx-sanc-manual-grid">';
					for (var mIdx = 0; mIdx < s.manuals.length; mIdx++) {
						var m = s.manuals[mIdx];
						var bookSrc = m.bookIcon ? ('coui://gfx/' + m.bookIcon) : 'coui://gfx/ui/items/misc/wx_book_waigong_sect.png';
						if (m.isRevealed === false) {
							bodyHtml +=
								'<div class="wx-sanc-mcard is-masked">' +
									'<div class="wx-sect-manual-fig">' +
										'<img class="wx-sect-manual-ico is-dim" src="' + wxEsc(bookSrc) + '" alt="" />' +
										'<img class="wx-sect-manual-skico" src="coui://gfx/ui/wx_icons/wx_glyph_lock_sm.png" alt="" />' +
									'</div>' +
									'<div class="wx-sanc-mcard-body">' +
										'<div class="wx-sanc-mcard-top"><span style="color:#a3875c;">《？？？》</span><span class="wx-sect-own-tag">' + (m.sought ? '所求 · 秘传未显' : '秘传未显') + '</span></div>' +
										'<div class="wx-sanc-mcard-meta">' + wxEsc(m.qualityLabel) + ' · ' + wxEsc(m.categoryLabel) + '</div>' +
										'<div class="wx-sanc-mcard-foot" style="color:#8e7550;font-style:italic;">' + wxEsc(m.maskedHint || ('需交情 ≥' + m.minRel + ' 方显真容')) + '</div>' +
									'</div>' +
								'</div>';
							continue;
						}
						var reqHtml = m.unlocked
							? '<span style="color:#7ee29a;">交情达标(&ge;' + m.minRel + ')</span>'
							: '<span style="color:#e6766b;">需交情 &ge;' + m.minRel + '</span>';
						var ownHtml = '';
						if ((m.vaultBooks || 0) <= 0 && (m.learnedCount || 0) <= 0) {
							ownHtml = '<span class="wx-sect-own-tag is-new">未收录</span>';
						} else {
							var oParts = [];
							if (m.vaultBooks > 0) oParts.push('阁藏 ' + m.vaultBooks);
							if (m.learnedCount > 0) oParts.push('已习 ' + m.learnedCount + ' 人');
							ownHtml = '<span class="wx-sect-own-tag">' + oParts.join(' · ') + '</span>';
						}
						if (m.sought) ownHtml = '<span class="wx-sect-own-tag is-new">所求</span>' + ownHtml;
						var canBuy = !sealedDis && m.unlocked && !m.requiresSanctum && curMoney >= m.price;
						var buyTxt = sealedDis ? '封山禁授' : (!m.unlocked ? '交情未达' : (curMoney < m.price ? '纹银不足' : '奉脩请教'));
						var skHtml = '';
						if (m.skillIcon) {
							var skRel = (m.skillIcon.indexOf('ui/') === 0) ? m.skillIcon : ('ui/' + m.skillIcon);
							skHtml = '<img class="wx-sect-manual-skico" src="coui://gfx/' + wxEsc(skRel) + '" alt="" />';
						}
						bodyHtml +=
							'<div class="wx-sanc-mcard">' +
								'<div class="wx-sect-manual-fig">' +
									'<img class="wx-sect-manual-ico" src="' + wxEsc(bookSrc) + '" alt="" />' +
									skHtml +
								'</div>' +
								'<div class="wx-sanc-mcard-body">' +
									'<div class="wx-sanc-mcard-top"><span style="color:#ffe28a;">《' + wxEsc(m.name) + '》</span>' + ownHtml + '</div>' +
									'<div class="wx-sanc-mcard-meta">' + wxEsc(m.qualityLabel) + ' · ' + wxEsc(m.categoryLabel) + '　' + reqHtml + '</div>' +
									'<div class="wx-sanc-mcard-foot">' +
										'<span style="color:#dda21f;">束脩 ' + m.price + ' 两</span>' +
										'<span class="wx-tea-buy-btn' + (canBuy ? '' : ' is-disabled') + '" data-sanc-buy="' + wxEsc(m.id) + '">' + wxEsc(buyTxt) + '</span>' +
										'<div class="clear-both"></div>' +
									'</div>' +
								'</div>' +
							'</div>';
					}
					bodyHtml += '<div class="clear-both"></div></div>';
				}
			}

			overlayEl.html(
				'<div class="wx-sanctum-hall-modal' + (hm.wide ? ' is-wide' : '') + '">' +
					'<div class="wx-sanc-hall-hdr">' +
						'<div class="wx-sanc-hall-title">' + wxEsc(hm.title) + '</div>' +
						'<div class="wx-sanc-hall-sub">' + wxEsc(hm.sub) + '</div>' +
						'<div class="wx-sanc-hall-close" data-sanc-hall-close="1" title="返回山门庭院 (ESC)"><img src="coui://gfx/ui/skin/icon_cross.png" alt="" /></div>' +
					'</div>' +
					'<div class="wx-sect-gold-line"></div>' +
					'<div class="wx-sanc-hall-body">' + bodyHtml + '</div>' +
					'<div class="wx-sanc-hall-foot">' +
						'<span class="wx-sect-foot-btn" data-sanc-hall-close="1">返回山门庭院</span>' +
					'</div>' +
				'</div>'
			).show();

			overlayEl.find('[data-sanc-hall-close]').on('click', function () {
				wxSanctumViewState.activeHall = null;
				overlayEl.hide().empty();
			});

			var h = wxSanctumViewState.sqHandle || window.WX_SectRPCHandle;
			if (!h) return;

			overlayEl.find('[data-sanc-op]').on('click', function () {
				if ($(this).hasClass('is-disabled')) return;
				var op = $(this).attr('data-sanc-op');
				if (op === 'banquet') {
					SQ.call(h, 'onWXTeaHouseBanquet', [s.id], handleSanctumAction);
				} else if (op === 'quest') {
					wxSubmitSectQuest(overlayEl, h, s, handleSanctumAction);
				} else if (op === 'empower') {
					wxChooseLesson(overlayEl, h, s, 'empower', handleSanctumAction);
				} else if (op === 'heal') {
					SQ.call(h, 'onWXSanctumHealInternal', [s.id], handleSanctumAction);
				} else if (op === 'herbs') {
					SQ.call(h, 'onWXSanctumBuyHerbs', [s.id, 'common'], handleSanctumAction);
				} else if (op === 'herbs-rare') {
					SQ.call(h, 'onWXSanctumBuyHerbs', [s.id, 'rare'], handleSanctumAction);
				} else if (op === 'alchemy') {
					SQ.call(h, 'onWXSanctumAskAlchemy', [s.id], handleSanctumAction);
				} else if (op === 'recruit') {
					SQ.call(h, 'onWXSanctumRecruitDisciple', [s.id], handleSanctumAction);
				} else if (op === 'spar') {
					wxChooseLesson(overlayEl, h, s, 'spar', handleSanctumAction);
				} else if (op === 'battle-trial') {
					SQ.call(h, 'onWXSanctumStartBattle', [s.id, 'trial'], handleSanctumAction);
				} else if (op === 'battle-raid') {
					SQ.call(h, 'onWXSanctumStartBattle', [s.id, 'raid'], handleSanctumAction);
				}
			});

			overlayEl.find('[data-sanc-buy]').on('click', function () {
				if ($(this).hasClass('is-disabled')) return;
				var mid = $(this).attr('data-sanc-buy');
				if (!mid) return;
				SQ.call(h, 'onWXTeaHouseBuyManual', [s.id, mid], handleSanctumAction);
			});
		}

		overlayEl.on('click', function (_e) {
			if ($(_e.target).hasClass('wx-sanctum-hall-overlay')) {
				wxSanctumViewState.activeHall = null;
				overlayEl.hide().empty();
			}
		});

		backdrop.find('[data-sanc-act="close"]').on('click', function () {
			wxCloseSanctumView(false);
		});

		$(document).on('keydown.wxSanctumModal', function (_e) {
			if (_e.keyCode !== 27) return;
			if ($('.wx-fx-backdrop').length > 0) return;
			if ($('.wx-sect-backdrop').length > 0) return;
			if (wxCancelChoice(backdrop, _e)) return false;
			if (wxSanctumViewState.activeHall) {
				wxSanctumViewState.activeHall = null;
				overlayEl.hide().empty();
				_e.stopPropagation();
				return false;
			}
			wxCloseSanctumView(false);
			_e.stopPropagation();
			return false;
		});

		refreshAll();
	}

	window.WX_OpenSectDirectory = function (_sqHandle, _optionalDS, _initialFilter) {
		var h = _sqHandle || window.WX_SectRPCHandle;
		if (!h) return;
		window.WX_SectRPCHandle = h;
		wxSectModalState.sqHandle = h;
		SQ.call(h, 'onWXGetSectRelations', null, function (_res) {
			if (_res && _res.ok) {
				wxRenderSectModalDOM(_res, _optionalDS, _initialFilter);
			}
		});
	};

	// Use the native contract rail. A second scroll is rolled up by default
	// while a contract is visible, until the player explicitly unfolds it.
	function wxEnsureSectQuestTrackerDOM() {
		var $ws = $('.world-screen:first');
		if (!$ws.length) return null;
		var $box = $ws.find('.wx-sect-quest-tracker:first');
		if (!$box.length) {
			$box = $(
				'<div class="wx-sect-quest-tracker" style="display:none;">' +
					'<button type="button" class="wx-sqt-header" title="展开或收起行记">' +
						'<span class="wx-sqt-title">宗门法帖</span>' +
						'<span class="wx-sqt-brief"></span>' +
					'</button>' +
					'<div class="wx-sqt-paper"><div class="wx-sqt-list"></div></div>' +
				'</div>'
			);
			var rail = $ws.children('.active-contract-panel-container:first');
			(rail.length ? rail : $ws).append($box);
			$box.find('.wx-sqt-header').on('click', function (_e) {
				var open = $box.find('.wx-sqt-paper').css('display') === 'none';
				var alongside = $box.siblings('.active-contract-panel-module.display-block').length > 0;
				$box.toggleClass(alongside ? 'is-unrolled' : 'is-folded',alongside ? open : !open);
				_e.stopPropagation();
			});
		}
		return $box;
	}

	function wxStudyMapRow(list, q) {
		var row = $('<div class="wx-sqt-row"></div>').attr('title', q.detail).appendTo(list);
		var head = $('<div class="wx-sqt-row-top"></div>').appendTo(row);
		$('<span class="wx-sqt-sect"></span>').text(q.subject + '寻艺').appendTo(head);
		$('<span class="wx-sqt-badge"></span>').text(q.stocked ? '可研习' : (q.found ? '可拜访' : '待打听')).appendTo(head);
		$('<div class="wx-sqt-row-label"></div>').text(q.title).appendTo(row);
		var note = $('<div class="wx-sqt-row-loc"></div>').text(q.destination).appendTo(row);
		if (q.stocked) return;
		if (!q.found) {
			$('<div class="wx-sqt-row-loc"></div>').text(q.route).appendTo(row);
			return;
		}
		function view(where, label) {
			$('<button type="button" class="wx-sqt-look"></button>').text(label)
				.attr('title','只移动视野，不改变行军路线。').appendTo(row).on('click', function (e) {
					e.stopPropagation();
					var h = window.WX_SectRPCHandle;
					if (h) SQ.call(h, 'WX_lookAtSchool', [q.mark, where], function (res) {
						if (res && !res.ok) { note.text(res.note); window.WX_RefreshSectQuestTracker(h); }
					});
				});
		}
		view('gate', '看山门');
		view('company', '回队伍');
	}

	function wxLetterMapRow(list, q) {
		var row = $('<div class="wx-sqt-row wx-post-track"></div>').attr('title',q.detail).appendTo(list);
		$('<div class="wx-sqt-sect"></div>').text(q.subject + ' · ' + q.label).appendTo(row);
		var desc = $('<div class="wx-sqt-row-label"></div>').text(q.destination + '　' + q.recipient + ' 收').appendTo(row);
		function locate(where, name, tip) {
			$('<button type="button" class="wx-sqt-look"></button>').text(name).attr('title',tip).appendTo(row)
				.on('click',function (e) {
					e.stopPropagation();
					var h = window.WX_SectRPCHandle;
					if (h) SQ.call(h,'WX_lookAtLetter',[where],function (res) {
						if (res && !res.ok) desc.text(res.note);
					});
				});
		}
		locate('town','看去处','移到收信地查看，不改变行军路线。悬停干粮可看方位。');
		locate('company','回队伍','将视野移回队伍');
	}

	function wxRenderSectQuestTracker(_quests) {
		var $box = wxEnsureSectQuestTrackerDOM();
		if (!$box) return;
		if (!_quests || !_quests.length) {
			$box.hide();
			return;
		}
		var readyCnt = 0, journey = false;
		var i;
		for (i = 0; i < _quests.length; i++) {
			if (_quests[i] && (_quests[i].wxLetter || _quests[i].wxStudy)) journey = true;
			if (_quests[i] && _quests[i].canComplete) readyCnt++;
		}
		var hdrText = (journey ? '江湖行记' : '宗门法帖') + ' (' + _quests.length + ')';
		if (readyCnt > 0) {
			hdrText += ' · 可缴令 ' + readyCnt;
		}
		$box.find('.wx-sqt-title').text(hdrText);
		var lead = _quests[0];
		var shortTitle = lead && lead.wxStudy ? (lead.subject + '寻' + lead.title) : lead && lead.wxLetter ? lead.subject + ' · ' + lead.destination : (journey ? '江湖行记 ' : '宗门法帖 ') + _quests.length;
		$box.find('.wx-sqt-brief').text(shortTitle + (readyCnt ? ' · 可缴令' : ''));
		$box.toggleClass('has-ready', readyCnt > 0);
		if (!$box.siblings('.active-contract-panel-module.display-block').length) $box.removeClass('is-unrolled');

		var $list = $box.find('.wx-sqt-list');
		$list.empty();
		for (i = 0; i < _quests.length; i++) {
			var q = _quests[i];
			if (!q) continue;
			if (q.wxStudy) {
				wxStudyMapRow($list, q);
				continue;
			}
			if (q.wxLetter) {
				wxLetterMapRow($list, q);
				continue;
			}
			var badgeCls = q.canComplete ? 'wx-sqt-badge is-ready' : 'wx-sqt-badge';
			var badgeTxt = q.canComplete ? '回山缴令' : '在办';
			var $row = $(
				'<div class="wx-sqt-row' + (q.canComplete ? ' is-ready' : '') + '" data-sect="' + wxEsc(q.sectID) + '" title="' + wxEsc(q.detail + '（点击查阅《江湖名刺录》山门方位）') + '">' +
					'<div class="wx-sqt-row-top">' +
						'<span class="wx-sqt-sect">' + wxEsc(q.sectName) + '</span>' +
						'<span class="' + badgeCls + '">' + badgeTxt + '</span>' +
					'</div>' +
					'<div class="wx-sqt-row-label">' + wxEsc(q.label) + '</div>' +
					'<div class="wx-sqt-row-loc">缴令处　' + wxEsc(q.locHint || '本派山门知客堂') + '</div>' +
				'</div>'
			);
			(function (_sid) {
				$row.on('click', function (_ev) {
					if (typeof window.WX_OpenSectDirectory === 'function') {
						window.WX_OpenSectDirectory(window.WX_SectRPCHandle, null, _sid);
					}
					_ev.stopPropagation();
				});
			})(q.sectID);
			$list.append($row);
		}
		$box.show();
	}

	window.WX_RefreshSectQuestTracker = function (_sqHandle) {
		var h = _sqHandle || window.WX_SectRPCHandle;
		if (!h) return;
		SQ.call(h, 'onWXGetActiveSectQuests', null, function (_res) {
			if (_res && _res.ok) {
				wxRenderSectQuestTracker(_res.quests || []);
			}
		});
	};

	if (typeof WorldScreen !== 'undefined') {
		WorldScreen.prototype.wxUpdateSectQuestTracker = function (_quests) {
			if (this.mSQHandle) window.WX_SectRPCHandle = this.mSQHandle;
			wxRenderSectQuestTracker(_quests || []);
		};
		WorldScreen.prototype.wxOpenWayside = function (payload) {
			if (this.mSQHandle) window.WX_SectRPCHandle = this.mSQHandle;
			window.WX_Gazetteer.show(null, window.WX_SectRPCHandle, payload);
		};
		WorldScreen.prototype.wxOpenSanctumModal = function (_payload) {
			if (!_payload || !_payload.ok) return;
			var h = this.mSQHandle || window.WX_SectRPCHandle;
			if (h) {
				window.WX_SectRPCHandle = h;
				wxSectModalState.sqHandle = h;
				wxSanctumViewState.sqHandle = h;
			}
			wxRenderSanctumSceneDOM(_payload);
			window.WX_RefreshSectQuestTracker(h);
		};
		if (WorldScreen.prototype.show && !WorldScreen.prototype._wxSqtShowPatched) {
			WorldScreen.prototype._wxSqtShowPatched = true;
			var origWsShowForSqt = WorldScreen.prototype.show;
			WorldScreen.prototype.show = function (_animate) {
				origWsShowForSqt.call(this, _animate);
				if (this.mSQHandle) window.WX_SectRPCHandle = this.mSQHandle;
				window.WX_RefreshSectQuestTracker(this.mSQHandle || window.WX_SectRPCHandle);
			};
		}
		if (typeof Screens !== 'undefined' && Screens['WorldScreen']) {
			Screens['WorldScreen'].wxOpenWayside = WorldScreen.prototype.wxOpenWayside;
			Screens['WorldScreen'].wxOpenSanctumModal = WorldScreen.prototype.wxOpenSanctumModal;
			Screens['WorldScreen'].wxUpdateSectQuestTracker = WorldScreen.prototype.wxUpdateSectQuestTracker;
		}
	}

	if (typeof WorldScreenTopbarOptionsModule !== 'undefined') {
		if (WorldScreenTopbarOptionsModule.prototype.onConnection) {
			var origWorldOptConn = WorldScreenTopbarOptionsModule.prototype.onConnection;
			WorldScreenTopbarOptionsModule.prototype.onConnection = function (_handle) {
				origWorldOptConn.call(this, _handle);
				if (_handle) window.WX_SectRPCHandle = _handle;
			};
		}
		var origWorldOptCreate = WorldScreenTopbarOptionsModule.prototype.createDIV;
		WorldScreenTopbarOptionsModule.prototype.createDIV = function (_parentDiv) {
			origWorldOptCreate.call(this, _parentDiv);
			wxUpgradeImagesIn(this.mContainer);
			if (this.mSQHandle !== null) window.WX_SectRPCHandle = this.mSQHandle;
		};
	}

	if (typeof WorldRelationsScreen !== 'undefined') {
		var origRelCreateDIV = WorldRelationsScreen.prototype.createDIV;
		WorldRelationsScreen.prototype.createDIV = function (_parentDiv) {
			var self = this;
			origRelCreateDIV.call(this, _parentDiv);
			wxUpgradeImagesIn(this.mContainer);

			if (this.mDialogContainer) {
				this.mDialogContainer.find('.header:first .title:first').text('江湖录 · 朝堂与宗门');
				this.mDialogContainer.find('.header:first .sub-title:first').text('查阅朝堂藩镇邦交，或点击上方两侧翻阅随身【江湖宗门名刺】与【丹经与药柜录】');
				if (!this.mDialogContainer.find('.wx-rel-sect-btn').length) {
					var relSectBtn = $(
						'<div class="wx-rel-sect-btn" title="翻阅随身《江湖名刺录》已结识门派、独立山门方位与已探明传承（结交请赴酒肆茶座或山门）">' +
							'<img src="coui://gfx/ui/wx_icons/wx_glyph_sect_token.png" alt="" />江湖宗门名刺' +
						'</div>'
					);
					relSectBtn.on('click', function () {
						if (self.mSQHandle !== null && window.WX_OpenSectDirectory) {
							window.WX_OpenSectDirectory(self.mSQHandle, null, 'all');
						}
					});
					this.mDialogContainer.append(relSectBtn);

					var relAlcBtn = $(
						'<div class="wx-rel-alc-btn" title="翻阅随身《丹经手札》已悟丹方、百工器谱与百草药柜账册（开炉炼丹、重锻与存取奇材请赴城镇百工丹坊）">' +
							'<img src="coui://gfx/ui/wx_icons/wx_glyph_herb_cabinet.png" alt="" />丹经与药柜录' +
						'</div>'
					);
					relAlcBtn.on('click', function () {
						if (self.mSQHandle !== null && window.WX_OpenAlchemyCauldron) {
							window.WX_OpenAlchemyCauldron(self.mSQHandle, null, null, null, 'cauldron');
						}
					});
					this.mDialogContainer.append(relAlcBtn);
				}
			}
		};

		if (WorldRelationsScreen.prototype.loadFromData) {
			var origRelLoad = WorldRelationsScreen.prototype.loadFromData;
			WorldRelationsScreen.prototype.loadFromData = function (_data) {
				origRelLoad.call(this, _data);
				if (this.mDialogContainer) {
					this.mDialogContainer.find('.header:first .sub-title:first').text('查阅朝堂藩镇邦交，或点击上方两侧翻阅随身【江湖宗门名刺】与【丹经与药柜录】');
				}
			};
		}
	}

	if (typeof WorldScreenTopbarAssetsModule !== 'undefined') {
		var origWorldAssetsCreate = WorldScreenTopbarAssetsModule.prototype.createDIV;
		WorldScreenTopbarAssetsModule.prototype.createDIV = function (_parentDiv) {
			origWorldAssetsCreate.call(this, _parentDiv);
			wxUpgradeImagesIn(this.mContainer);
		};
	}

	// ------------------------------------------------------------------------
	// 10. New Campaign Screen Overhaul (Origins / Banners / Settings)
	// ------------------------------------------------------------------------
	var WX_DEFAULT_COMPANY_NAMES = [
		'长风义社', '听雨剑庐', '威远镖行', '神州侠隐社', '山河聚义堂', '沧海行营', '太行义从', '玄甲游侠社'
	];

	function wxFilterWuxiaBanners(_arr) {
		if (!_arr || !jQuery.isArray(_arr)) return _arr;
		var out = [];
		var i;
		for (i = 0; i < _arr.length; i++) {
			var b = String(_arr[i] || '');
			if (b.indexOf('banner_5') === 0 || b.indexOf('banner_6') === 0) {
				out.push(b);
			}
		}
		return out.length > 0 ? out : _arr;
	}

	function wxApplyNewCampaignOverhaul(_mod) {
		if (!_mod || !_mod.mContainer) return;

		if (_mod.mDialogContainer) {
			_mod.mDialogContainer.find('.header:first .title:first').text('开山立社 · 新闯江湖');
		}
		if (_mod.mOriginSelectionPanel) {
			_mod.mOriginSelectionPanel.find('.title:first').html('江湖出身流派');
		}
		if (_mod.mCompanyCrisisSelectionPanel) {
			var cTitles = _mod.mCompanyCrisisSelectionPanel.find('.column:first .title');
			if (cTitles.length >= 1) $(cTitles[0]).html('义社名号');
			if (cTitles.length >= 2) $(cTitles[1]).html('武林大势（中后期浩劫）');
		}
		if (_mod.mCompanyName && typeof _mod.mCompanyName.getInputText === 'function') {
			var curName = _mod.mCompanyName.getInputText();
			if (!curName || curName === '战场兄弟' || curName === 'Battle Brothers') {
				var pick = WX_DEFAULT_COMPANY_NAMES[Math.floor(Math.random() * WX_DEFAULT_COMPANY_NAMES.length)];
				_mod.mCompanyName.setInputText(pick);
			}
		}

		if (_mod.mEvilRandomLabel)               _mod.mEvilRandomLabel.html('天机莫测（随机大势）');
		if (_mod.mEvilWarLabel)                  _mod.mEvilWarLabel.html('藩镇节度争霸');
		if (_mod.mEvilGreenskinsLabel)           _mod.mEvilGreenskinsLabel.html('南疆五毒与药人犯境');
		if (_mod.mEvilUndeadLabel)               _mod.mEvilUndeadLabel.html('前朝玄宫尸傀浩劫');
		if (_mod.mEvilCrusadeLabel)              _mod.mEvilCrusadeLabel.html('西域都护与中原兵燹');
		if (_mod.mEvilPermanentDestructionLabel) _mod.mEvilPermanentDestructionLabel.html('兵燹焦土（州县可被永久焚毁）');

		if (_mod.mDifficultySelectionPanel) {
			var lTitles = _mod.mDifficultySelectionPanel.find('.column:first .title');
			if (lTitles.length >= 1) $(lTitles[0]).html('行商生计难度');
			if (lTitles.length >= 2) $(lTitles[1]).html('起家盘缠');
			if (lTitles.length >= 3) $(lTitles[2]).html('山河气运种子');
			var rTitles = _mod.mDifficultySelectionPanel.find('.column:eq(1) .title');
			if (rTitles.length >= 1) $(rTitles[0]).html('江湖凶险难度');
			if (rTitles.length >= 2) $(rTitles[1]).html('生死无悔模式');
		}

		if (_mod.mEconomicDifficultyEasyLabel)   _mod.mEconomicDifficultyEasyLabel.html('宽裕（初涉江湖）');
		if (_mod.mEconomicDifficultyNormalLabel) _mod.mEconomicDifficultyNormalLabel.html('常道（百业维艰）');
		if (_mod.mEconomicDifficultyHardLabel)   _mod.mEconomicDifficultyHardLabel.html('窘迫（乱世米贵）');

		if (_mod.mBudgetDifficultyEasyLabel)     _mod.mBudgetDifficultyEasyLabel.html('丰厚盘缠');
		if (_mod.mBudgetDifficultyNormalLabel)   _mod.mBudgetDifficultyNormalLabel.html('寻常盘缠');
		if (_mod.mBudgetDifficultyHardLabel)     _mod.mBudgetDifficultyHardLabel.html('囊中羞涩');

		if (_mod.mDifficultyEasyLabel)           _mod.mDifficultyEasyLabel.html('初窥门径');
		if (_mod.mDifficultyNormalLabel)         _mod.mDifficultyNormalLabel.html('刀口舔血');
		if (_mod.mDifficultyHardLabel)           _mod.mDifficultyHardLabel.html('九死一生');

		if (_mod.mIronmanCheckboxLabel)          _mod.mIronmanCheckboxLabel.html('生死无悔（铁人单档 · 落子无悔）');
		if (_mod.mExplorationCheckboxLabel)      _mod.mExplorationCheckboxLabel.html('迷雾山河（舆图未探）');

		if (_mod.mBanners && jQuery.isArray(_mod.mBanners)) {
			var filtered = wxFilterWuxiaBanners(_mod.mBanners);
			if (filtered.length > 0 && filtered.length !== _mod.mBanners.length) {
				_mod.mBanners = filtered;
				_mod.mCurrentBannerIndex = Math.floor(Math.random() * filtered.length);
				if (_mod.mBannerImage && typeof Path !== 'undefined') {
					_mod.mBannerImage.attr('src', Path.GFX + 'ui/banners/' + _mod.mBanners[_mod.mCurrentBannerIndex] + '.png');
				}
			}
		}
	}

	if (typeof NewCampaignMenuModule !== 'undefined') {
		var origNCCreateDIV = NewCampaignMenuModule.prototype.createDIV;
		var origNCShow = NewCampaignMenuModule.prototype.show;
		var origNCSetBanners = NewCampaignMenuModule.prototype.setBanners;

		NewCampaignMenuModule.prototype.createDIV = function (_parentDiv) {
			origNCCreateDIV.call(this, _parentDiv);
			wxApplyNewCampaignOverhaul(this);
		};

		NewCampaignMenuModule.prototype.show = function () {
			wxApplyNewCampaignOverhaul(this);
			origNCShow.call(this);
		};

		NewCampaignMenuModule.prototype.setBanners = function (_data) {
			origNCSetBanners.call(this, wxFilterWuxiaBanners(_data));
		};

		if (typeof Screens !== 'undefined' && Screens['MainMenuScreen'] && Screens['MainMenuScreen'].mNewCampaignModule) {
			wxApplyNewCampaignOverhaul(Screens['MainMenuScreen'].mNewCampaignModule);
		}
	}

	// ------------------------------------------------------------------------
	// 10B. Save & Load Campaign Menu Banner Sanitizer (prevents `ui/banners/.png` & missing foreign mod banners)
	// ------------------------------------------------------------------------
	function wxSanitizeSaveBanner(_raw, _fallbackSeed) {
		var s = String(_raw || '');
		var m = /^banner_([0-9]+)$/.exec(s);
		if (m) {
			var num = parseInt(m[1], 10);
			if ((num >= 1 && num <= 36) || (num >= 51 && num <= 66)) {
				return s;
			}
		}
		var seedStr = String(_fallbackSeed || s || 'wx');
		var h = 0;
		for (var i = 0; i < seedStr.length; i++) {
			h = (h * 31 + seedStr.charCodeAt(i)) & 0x7fffffff;
		}
		return 'banner_' + (51 + (h % 16));
	}

	function wxSanitizeCampaignRowData(_data) {
		if (!_data || typeof _data !== 'object') return;
		var imgKey = (typeof CampaignMenuModulesIdentifier !== 'undefined' && CampaignMenuModulesIdentifier.Campaign && CampaignMenuModulesIdentifier.Campaign.Image)
			? CampaignMenuModulesIdentifier.Campaign.Image
			: 'image';
		var nameKey = (typeof CampaignMenuModulesIdentifier !== 'undefined' && CampaignMenuModulesIdentifier.Campaign && CampaignMenuModulesIdentifier.Campaign.Name)
			? CampaignMenuModulesIdentifier.Campaign.Name
			: 'name';
		_data[imgKey] = wxSanitizeSaveBanner(_data[imgKey], _data[nameKey]);
	}

	if (typeof LoadCampaignMenuModule !== 'undefined' && LoadCampaignMenuModule.prototype.addCampaignEntryToList) {
		var origLoadAddEntry = LoadCampaignMenuModule.prototype.addCampaignEntryToList;
		LoadCampaignMenuModule.prototype.addCampaignEntryToList = function (_data) {
			wxSanitizeCampaignRowData(_data);
			return origLoadAddEntry.call(this, _data);
		};
		if (typeof Screens !== 'undefined') {
			if (Screens['MainMenuScreen'] && Screens['MainMenuScreen'].mLoadCampaignModule) {
				Screens['MainMenuScreen'].mLoadCampaignModule.addCampaignEntryToList = LoadCampaignMenuModule.prototype.addCampaignEntryToList;
			}
			if (Screens['WorldScreen'] && Screens['WorldScreen'].mLoadCampaignModule) {
				Screens['WorldScreen'].mLoadCampaignModule.addCampaignEntryToList = LoadCampaignMenuModule.prototype.addCampaignEntryToList;
			}
		}
	}

	if (typeof SaveCampaignMenuModule !== 'undefined' && SaveCampaignMenuModule.prototype.addCampaignEntryToList) {
		var origSaveAddEntry = SaveCampaignMenuModule.prototype.addCampaignEntryToList;
		SaveCampaignMenuModule.prototype.addCampaignEntryToList = function (_data) {
			wxSanitizeCampaignRowData(_data);
			return origSaveAddEntry.call(this, _data);
		};
		if (typeof Screens !== 'undefined' && Screens['WorldScreen'] && Screens['WorldScreen'].mSaveCampaignModule) {
			Screens['WorldScreen'].mSaveCampaignModule.addCampaignEntryToList = SaveCampaignMenuModule.prototype.addCampaignEntryToList;
		}
	}

	// ------------------------------------------------------------------------
	// 11. Universal Hover Tooltip Terminology & Economy Icon Harmonizer
	// ------------------------------------------------------------------------
	var WX_TOOLTIP_TERM_PAIRS = [
		['每回合疲劳恢复', '每回合内息恢复'],
		['疲劳值恢复率', '内息调息恢复'],
		['疲劳恢复率',   '内息调息恢复'],
		['疲劳值上限',   '内息上限'],
		['最大疲劳值',   '内息上限'],
		['最大疲劳',     '内息上限'],
		['疲劳上限',     '内息上限'],
		['可用疲劳值',   '可用内息'],
		['可用疲劳',     '可用内息'],
		['基础疲劳',     '基础内息'],
		['累积疲劳值',   '消耗内息'],
		['累积疲劳',     '消耗内息'],
		['产生疲劳',     '消耗内息'],
		['增加疲劳',     '消耗内息'],
		['造成疲劳',     '震损敌方内息'],
		['当前疲劳值',   '当前已耗内息'],
		['当前疲劳',     '当前已耗内息'],
		['疲劳恢复',     '内息调息恢复'],
		['疲劳惩罚',     '内息负重折损'],
		['疲劳消耗',     '内息消耗'],
		['点疲劳值',     '点内息'],
		['点疲劳',       '点内息'],
		['疲劳值',       '内息'],
		['疲劳',         '内息'],
		['Maximum Fatigue', '内息上限'],
		['Max. Fatigue',    '内息上限'],
		['Fatigue Recovery','内息调息恢复'],
		['Fatigue',         '内息'],
		['近战技能',   '武艺'],
		['近战命中',   '武艺'],
		['远程技能',   '射艺'],
		['远程命中',   '射艺'],
		['近战防御',   '招架'],
		['远程防御',   '避暗'],
		['先攻值',     '身法'],
		['先攻',       '身法'],
		['决心',       '定力'],
		['意志',       '定力'],
		['生命值',     '气血'],
		['行动点',     '行动力'],
		['剥制工坊',   '百工炼丹房'],
		['剥制匠',     '百工丹师'],
		['绿皮入侵',   '南疆五毒与药人犯境'],
		['绿皮',       '五毒奇兵与炼体药人'],
		['亡灵灾祸',   '前朝玄宫尸傀浩劫'],
		['贵族战争',   '藩镇节度争霸'],
		['圣战',       '西域都护与中原兵燹'],
		['哥布林',     '五毒密林伏兵'],
		['兽人',       '关外狂暴药人'],
		['死灵法师',   '湘西控魂妖道'],
		['吸血鬼',     '玄宫血煞尸魔'],
		['食尸鬼',     '食腐山魈'],
		['树精',       '千年木魅'],
		['林德虫',     '岭南毒蛟'],
		['巨魔',       '荒山巨猿'],
		['女巫',       '迷魂妖姬'],
		['梦魇',       '魇魅'],
		['佣兵团',     '江湖义社'],
		['雇佣兵',     '江湖豪客'],
		['军团声望',   '江湖威名'],
		['战团声望',   '江湖威名'],
		['公司声望',   '江湖威名'],
		['雇用随从',   '延揽江湖幕僚'],
		['非战斗随从', '江湖幕僚'],
		['随从栏位',   '幕僚席位'],
		['随从席位',   '幕僚席位'],
		['名随从',     '名江湖幕僚'],
		['你打算出多少克朗', '这趟差事打算出多少纹银'],
		['多少克朗',   '多少纹银'],
		['克朗',       '两纹银'],
		['两两纹银',   '两纹银'],
		['特长点',     '武学修为'],
		['特长树',     '武学经脉']
	];

	// Only cache immutable substitutions. Row state (price, AP, ownership,
	// character and targets) is still supplied live on every hover.
	var wxTermMemo = {}, wxTermCount = 0;
	function wxHarmonizeTooltipText(_str) {
		if (!_str || typeof _str !== 'string') return _str;
		var key = _str.length <= 512 ? '$' + _str : null;
		if (key && wxTermMemo.hasOwnProperty(key)) return wxTermMemo[key];
		var s = _str;
		for (var i = 0; i < WX_TOOLTIP_TERM_PAIRS.length; i++) {
			var from = WX_TOOLTIP_TERM_PAIRS[i][0];
			if (s.indexOf(from) !== -1) {
				s = s.split(from).join(WX_TOOLTIP_TERM_PAIRS[i][1]);
			}
		}
		if (key) {
			if (wxTermCount >= 1024) { wxTermMemo = {}; wxTermCount = 0; }
			wxTermMemo[key] = s;
			wxTermCount++;
		}
		return s;
	}

	function wxHarmonizeTooltipRows(_rows) {
		if (!_rows || !jQuery.isArray(_rows)) return;
		for (var i = 0; i < _rows.length; i++) {
			var row = _rows[i];
			if (row && typeof row === 'object') {
				if (typeof row.text === 'string') {
					row.text = wxHarmonizeTooltipText(row.text);
				}
				if (typeof row.label === 'string') {
					row.label = wxHarmonizeTooltipText(row.label);
				}
				if (typeof row.title === 'string') {
					row.title = wxHarmonizeTooltipText(row.title);
				}
				if (typeof row.icon === 'string') {
					var rel = row.icon.indexOf('gfx/') === 0 ? row.icon.substring(4) : row.icon;
					if (WX_ICON_MAP.hasOwnProperty(rel)) {
						row.icon = WX_ICON_MAP[rel];
					}
				}
				if (row.children && jQuery.isArray(row.children)) {
					wxHarmonizeTooltipRows(row.children);
				}
			}
		}
	}

	// ------------------------------------------------------------------------
	// 11B. High-Contrast Parchment Item Tooltip Colorizer (`ui-item` tooltips)
	// Strictly ES3-compatible; uses RegExp constructors for BBCode bracket patterns.
	// ------------------------------------------------------------------------
	var WX_ITEM_TIER_COLORS = ['#1b1510', '#0b4a1e', '#50187d', '#7c1414'];
	var WX_RE_PROTECTED_BB   = new RegExp('(\\[color=[^\\]]+\\][\\s\\S]*?\\[\\/color\\]|\\[img\\][\\s\\S]*?\\[\\/img\\])', 'gi');
	var WX_RE_VANILLA_COLOR  = new RegExp('\\[color=(#135213|#1e861e|#8f1e1e|#a22424)\\]([\\s\\S]*?)\\[\\/color\\]', 'gi');
	var WX_RE_VANILLA_POS    = new RegExp('\\[color=(#135213|#1e861e)\\]([\\s\\S]*?)\\[\\/color\\]', 'gi');
	var WX_RE_VANILLA_NEG    = new RegExp('\\[color=(#8f1e1e|#a22424)\\]([\\s\\S]*?)\\[\\/color\\]', 'gi');
	var WX_RE_BOLD_TAG       = new RegExp('\\[b\\]([\\s\\S]*?)\\[\\/b\\]', 'g');
	var WX_RE_CLOSE_SILVER   = new RegExp('(\\[\\/color\\])(\\s*两纹银)', 'g');
	var WX_RE_POS_NUM        = new RegExp('(\\+\\d+(?:\\.\\d+)?%?)', 'g');
	var WX_RE_NEG_NUM        = new RegExp('(^|[\\s（(，,、：:｜|])(-\\d+(?:\\.\\d+)?%?)', 'g');
	var WX_RE_BRACKET_LEAD   = new RegExp('^(【[^】]{1,24}】)');
	var WX_RE_CN_LABEL_LEAD  = new RegExp('^([\\u4e00-\\u9fff·]{2,9}[：:])');

	function wxGetIconBasename(_icon) {
		if (!_icon || typeof _icon !== 'string') return '';
		var idx = _icon.lastIndexOf('/');
		return (idx !== -1 ? _icon.substring(idx + 1) : _icon).toLowerCase();
	}

	function wxTransformUncolored(_str, _fn) {
		if (!_str || typeof _str !== 'string') return _str;
		WX_RE_PROTECTED_BB.lastIndex = 0;
		var out = '';
		var lastIdx = 0;
		var m;
		while ((m = WX_RE_PROTECTED_BB.exec(_str)) !== null) {
			if (m.index > lastIdx) {
				out += _fn(_str.substring(lastIdx, m.index));
			}
			out += m[0];
			lastIdx = m.index + m[0].length;
		}
		if (lastIdx < _str.length) {
			out += _fn(_str.substring(lastIdx));
		}
		return out;
	}

	function wxRecolorVanillaColorTags(_str, _newHex, _makeBold) {
		if (!_str || typeof _str !== 'string') return _str;
		WX_RE_VANILLA_COLOR.lastIndex = 0;
		return _str.replace(WX_RE_VANILLA_COLOR, function (_all, _hex, _inner) {
			var body = _inner;
			if (_makeBold && body.indexOf('[b]') === -1) {
				body = '[b]' + body + '[/b]';
			}
			return '[color=' + _newHex + ']' + body + '[/color]';
		});
	}

	function wxBoldVanillaPosNeg(_str) {
		if (!_str || typeof _str !== 'string') return _str;
		WX_RE_VANILLA_POS.lastIndex = 0;
		var s = _str.replace(WX_RE_VANILLA_POS, function (_a, _h, _in) {
			return '[color=#0e4d18]' + (_in.indexOf('[b]') === -1 ? ('[b]' + _in + '[/b]') : _in) + '[/color]';
		});
		WX_RE_VANILLA_NEG.lastIndex = 0;
		s = s.replace(WX_RE_VANILLA_NEG, function (_a, _h, _in) {
			return '[color=#8f1e1e]' + (_in.indexOf('[b]') === -1 ? ('[b]' + _in + '[/b]') : _in) + '[/color]';
		});
		return s;
	}

	function wxColorizeSignedNumbers(_plain, _invertNegAsGood) {
		if (!_plain) return _plain;
		WX_RE_POS_NUM.lastIndex = 0;
		var s = _plain.replace(WX_RE_POS_NUM, '[color=#0e4d18][b]$1[/b][/color]');
		var negHex = _invertNegAsGood ? '#0e4d18' : '#8f1e1e';
		WX_RE_NEG_NUM.lastIndex = 0;
		s = s.replace(WX_RE_NEG_NUM, '$1[color=' + negHex + '][b]$2[/b][/color]');
		return s;
	}

	function wxInferFallbackItemMeta(_rows) {
		var tier = 0;
		var tag = '';
		var titleText = '';
		var i;
		for (i = 0; i < _rows.length; i++) {
			var r = _rows[i];
			if (!r || typeof r !== 'object') continue;
			if (r.type === 'title') {
				if (typeof r.wxTier === 'number') {
					return {
						tier: Math.max(0, Math.min(3, r.wxTier)),
						tag: (typeof r.wxTierTag === 'string') ? r.wxTierTag : '',
						color: (typeof r.wxTierColor === 'string' && r.wxTierColor) ? r.wxTierColor : WX_ITEM_TIER_COLORS[Math.max(0, Math.min(3, r.wxTier))]
					};
				}
				titleText = (typeof r.text === 'string') ? r.text : '';
			}
		}

		// Fallback heuristic when backend row metadata is absent (e.g. blueprint previews or external items)
		var joined = titleText;
		for (i = 0; i < _rows.length; i++) {
			if (_rows[i] && typeof _rows[i].text === 'string') {
				joined += ' ' + _rows[i].text;
			}
		}

		if (titleText.indexOf('山海·') === 0 || joined.indexOf('【锻造品相 · 神工') !== -1 || joined.indexOf('【江湖孤本') !== -1 || joined.indexOf('丹霞') !== -1) {
			tier = 3;
			tag = (titleText.indexOf('山海·') === 0) ? '山海神兵' : (joined.indexOf('【江湖孤本') !== -1 ? '江湖孤本' : (joined.indexOf('丹霞') !== -1 ? '丹霞极品' : '神工'));
		} else if (titleText.indexOf('传世·') === 0 || joined.indexOf('【锻造品相 · 百炼') !== -1 || joined.indexOf('【绝学') !== -1) {
			tier = 2;
			tag = (titleText.indexOf('传世·') === 0) ? '传世名器' : (joined.indexOf('【绝学') !== -1 ? '绝学' : '百炼');
		} else if (joined.indexOf('【百工兽魄') !== -1 || joined.indexOf('【百工镶缀】') !== -1 || joined.indexOf('【锻造品相 · 良工') !== -1 || joined.indexOf('【门派上乘') !== -1 || joined.indexOf('灵纹') !== -1) {
			tier = 1;
			tag = (joined.indexOf('【门派上乘') !== -1) ? '门派上乘' : (joined.indexOf('灵纹') !== -1 ? '灵纹灵丹' : '百工奇物');
		}

		return { tier: tier, tag: tag, color: WX_ITEM_TIER_COLORS[tier] };
	}

	function wxColorizeItemStatRow(_row) {
		if (!_row || typeof _row.text !== 'string' || !_row.text || _row.wxColorized) return;
		var txt = _row.text;
		var ico = wxGetIconBasename(_row.icon);
		var hasColorTag = (txt.indexOf('[color=') !== -1);

		// 1. Silver value / price row (`价值 [img]money[/img][b]1200[/b]` or `Worth ...`)
		if (txt.indexOf('money.png') !== -1 || txt.indexOf('wx_icon_money_small.png') !== -1 || txt.indexOf('价值') === 0 || txt.indexOf('Worth') === 0) {
			if (!hasColorTag) {
				WX_RE_BOLD_TAG.lastIndex = 0;
				txt = txt.replace(WX_RE_BOLD_TAG, '[color=#6b3900][b]$1[/b][/color]');
				WX_RE_CLOSE_SILVER.lastIndex = 0;
				txt = txt.replace(WX_RE_CLOSE_SILVER, '$1[color=#6b3900]$2[/color]');
				if (txt.indexOf('[color=#6b3900]') === -1) {
					txt = wxTransformUncolored(txt, function (_p) {
						return _p.replace(/(\d[\d,]*\s*两纹银|\d[\d,]*)/g, '[color=#6b3900][b]$1[/b][/color]');
					});
				}
				txt = txt.replace(/^(价值|Worth)(\s*)/, '[color=#4f3718]$1[/color]$2');
			}
			_row.text = txt;
			_row.wxColorized = true;
			return;
		}

		// 2. Icon-less category / slot subtitle row (e.g. `单手剑`, `拳掌护手, 双手`, `身甲`, `装备于...`)
		if (!ico && !_row.label && !hasColorTag) {
			if (txt.length <= 44 && (_row.id === 64 || _row.id === 65 || _row.id === 66 || _row.id === 3 || _row.id === 4)) {
				_row.text = '[color=#3a3052][b]' + txt + '[/b][/color]';
				_row.wxColorized = true;
				return;
			}
		}

		// 3. Regular attack damage (`regular_damage.png`) -> Deep Blood-Crimson `#8b1818`
		//    (Skip martial page preview rows like `一重预览：` which reuse `regular_damage.png`)
		if ((ico === 'regular_damage.png' || ico === 'wx_icon_regular_damage.png') && txt.indexOf('预览') === -1) {
			txt = wxRecolorVanillaColorTags(txt, '#8b1818', true);
			txt = wxTransformUncolored(txt, function (_p) {
				var s = _p.replace(/(\d+\s*-\s*\d+)/g, '[color=#8b1818][b]$1[/b][/color]');
				s = s.replace(/^(伤害值为|伤害[：:]|Damage of\s*)/, '[color=#4f221b]$1[/color]');
				return s;
			});
			_row.text = txt;
			_row.wxColorized = true;
			return;
		}

		// 4. Armor effectiveness / crushing damage (`armor_damage.png`) -> Burnt Amber `#6e3400`
		if ((ico === 'armor_damage.png' || ico === 'wx_icon_armor_damage.png') && txt.indexOf('预览') === -1) {
			txt = wxRecolorVanillaColorTags(txt, '#6e3400', true);
			txt = wxTransformUncolored(txt, function (_p) {
				return _p.replace(/(\d+%)/g, '[color=#6e3400][b]$1[/b][/color]');
			});
			_row.text = txt;
			_row.wxColorized = true;
			return;
		}

		// 5. Direct damage / armor penetration (`direct_damage.png`) -> Steel Indigo `#153e6e`
		if ((ico === 'direct_damage.png' || ico === 'wx_icon_direct_damage.png') && txt.indexOf('预览') === -1) {
			txt = wxRecolorVanillaColorTags(txt, '#153e6e', true);
			txt = wxTransformUncolored(txt, function (_p) {
				return _p.replace(/(\d+%)/g, '[color=#153e6e][b]$1[/b][/color]');
			});
			_row.text = txt;
			_row.wxColorized = true;
			return;
		}

		// 6. Shield damage (`shield_damage.png`) -> Burnt Amber `#6e3400`
		if (ico === 'shield_damage.png') {
			txt = wxRecolorVanillaColorTags(txt, '#6e3400', true);
			txt = wxTransformUncolored(txt, function (_p) {
				var s = _p.replace(/(\d+)/g, '[color=#6e3400][b]$1[/b][/color]');
				s = s.replace(/^(盾牌伤害[：:]|Shield damage of\s*)/, '[color=#4f2d12]$1[/color]');
				return s;
			});
			_row.text = txt;
			_row.wxColorized = true;
			return;
		}

		// 7. Chance to hit head (`chance_to_hit_head.png`) -> Deep Plum-Crimson `#6b1d57`
		if (ico === 'chance_to_hit_head.png') {
			txt = wxRecolorVanillaColorTags(txt, '#6b1d57', true);
			txt = wxTransformUncolored(txt, function (_p) {
				var s = _p.replace(/([+-]?\d+%)/g, '[color=#6b1d57][b]$1[/b][/color]');
				s = s.replace(/^(头部命中率[：:]?|Chance to hit head\s*)/, '[color=#472042]$1[/color]');
				return s;
			});
			_row.text = txt;
			_row.wxColorized = true;
			return;
		}

		// 8. Armor / Helmet / Shield durability (`armor_body.png`, `armor_head.png`) -> Forest Jade `#0e4d18` (red if <50%)
		if (ico === 'armor_body.png' || ico === 'wx_icon_armor_body.png' || ico === 'armor_head.png' || ico === 'wx_icon_armor_head.png') {
			txt = wxRecolorVanillaColorTags(txt, '#0e4d18', true);
			txt = wxTransformUncolored(txt, function (_p) {
				var s = _p;
				if (s.indexOf('/') !== -1) {
					s = s.replace(/(\d+)\s*\/\s*(\d+)/g, function (_m, _cur, _max) {
						var cNum = parseInt(_cur, 10);
						var mNum = parseInt(_max, 10);
						var cHex = (mNum > 0 && cNum < mNum * 0.5) ? '#8f1e1e' : '#0e4d18';
						return '[color=' + cHex + '][b]' + _cur + '[/b][/color] / [color=#0e4d18][b]' + _max + '[/b][/color]';
					});
				} else {
					s = s.replace(/(\+?\d+)/g, '[color=#0e4d18][b]$1[/b][/color]');
				}
				s = s.replace(/^(护甲[：:]?|耐久[：:]?|Armor[：:]?\s*|Durability[：:]?\s*)/, '[color=#1f3e26]$1[/color]');
				return s;
			});
			_row.text = txt;
			_row.wxColorized = true;
			return;
		}

		// 9. Fatigue / Qi modifier (`fatigue.png`, `wx_icon_qi.png`)
		if (ico === 'fatigue.png' || ico === 'wx_icon_qi.png') {
			var isReduce = (txt.indexOf('降低') !== -1 || txt.indexOf('减少') !== -1 || txt.indexOf('减免') !== -1 || txt.indexOf('less') !== -1 || txt.indexOf('回气') !== -1);
			txt = wxBoldVanillaPosNeg(txt);
			txt = wxTransformUncolored(txt, function (_p) {
				var s = wxColorizeSignedNumbers(_p, isReduce);
				s = s.replace(/^(内息上限[：:]?|武器技能内息消耗修正[：:]?|盾牌技能内息消耗修正[：:]?)/, '[color=#4a2822]$1[/color]');
				return s;
			});
			_row.text = txt;
			_row.wxColorized = true;
			return;
		}

		// 10. Vision / Range (`vision.png`, `wx_icon_vision.png`)
		if (ico === 'vision.png' || ico === 'wx_icon_vision.png') {
			if (txt.indexOf('射程') !== -1 || txt.indexOf('Range') !== -1) {
				txt = wxRecolorVanillaColorTags(txt, '#094a44', true);
				txt = wxTransformUncolored(txt, function (_p) {
					var s = _p.replace(/(\d+(?:\s*-\s*\d+)?)/g, '[color=#094a44][b]$1[/b][/color]');
					s = s.replace(/^(射程[：:]|Range of\s*)/, '[color=#1b4440]$1[/color]');
					return s;
				});
			} else {
				txt = wxBoldVanillaPosNeg(txt);
				txt = wxTransformUncolored(txt, function (_p) {
					var s = wxColorizeSignedNumbers(_p, false);
					s = s.replace(/^(视野[：:]?|Vision\s*)/, '[color=#3a3052]$1[/color]');
					return s;
				});
			}
			_row.text = txt;
			_row.wxColorized = true;
			return;
		}

		// 11. Defense / Skill / Health / Bravery / Initiative / Hitchance
		if (ico === 'melee_defense.png' || ico === 'wx_icon_melee_def.png' ||
			ico === 'ranged_defense.png' || ico === 'wx_icon_ranged_def.png' ||
			ico === 'melee_skill.png' || ico === 'wx_icon_melee_skill.png' ||
			ico === 'ranged_skill.png' || ico === 'wx_icon_ranged_skill.png' ||
			ico === 'hitchance.png' || ico === 'health.png' || ico === 'wx_icon_hp.png' ||
			ico === 'bravery.png' || ico === 'wx_icon_bravery.png' ||
			ico === 'initiative.png' || ico === 'wx_icon_initiative.png') {
			var isRedMit = (txt.indexOf('减免') !== -1 || txt.indexOf('降低') !== -1 || txt.indexOf('减少') !== -1);
			txt = wxBoldVanillaPosNeg(txt);
			txt = wxTransformUncolored(txt, function (_p) {
				var s = wxColorizeSignedNumbers(_p, isRedMit);
				s = s.replace(WX_RE_CN_LABEL_LEAD, '[color=#3a3052][b]$1[/b][/color]');
				return s;
			});
			_row.text = txt;
			_row.wxColorized = true;
			return;
		}

		// 12. Ammo / Food / Supplies / Medicine (`ammo`, `asset_*`)
		if (ico === 'ammo.png' || ico === 'asset_ammo.png' || ico === 'wx_asset_ammo.png' ||
			ico === 'asset_food.png' || ico === 'wx_asset_food.png' ||
			ico === 'asset_medicine.png' || ico === 'wx_asset_medicine.png' ||
			ico === 'asset_supplies.png' || ico === 'wx_asset_supplies.png') {
			if (!hasColorTag) {
				txt = wxTransformUncolored(txt, function (_p) {
					var s = _p.replace(/(\d+\s*\/\s*\d+|\+?\d+%?)/g, '[color=#094a44][b]$1[/b][/color]');
					s = s.replace(WX_RE_CN_LABEL_LEAD, '[color=#3a3052][b]$1[/b][/color]');
					return s;
				});
			}
			_row.text = txt;
			_row.wxColorized = true;
			return;
		}

		// 13. Warning icon -> Alert crimson `#8b1818`
		if (ico === 'warning.png' || ico === 'negative.png') {
			if (!hasColorTag) {
				_row.text = '[color=#8b1818]' + txt + '[/color]';
			}
			_row.wxColorized = true;
			return;
		}

		// 14. General / Special / XP / Relations / Trait rows -> highlight uncolored prefixes & signed numbers only
		var isGoodNeg = (txt.indexOf('减免') !== -1 || txt.indexOf('降低') !== -1 || txt.indexOf('减少') !== -1 || txt.indexOf('省气') !== -1 || txt.indexOf('消耗 -') !== -1 || txt.indexOf('受击 -') !== -1 || txt.indexOf('伤 -') !== -1);
		txt = wxTransformUncolored(txt, function (_p) {
			var s = wxColorizeSignedNumbers(_p, isGoodNeg);
			if (!hasColorTag) {
				s = s.replace(WX_RE_BRACKET_LEAD, '[color=#5e2c00][b]$1[/b][/color]');
				s = s.replace(WX_RE_CN_LABEL_LEAD, '[color=#3a3052][b]$1[/b][/color]');
			}
			return s;
		});
		_row.text = txt;
		_row.wxColorized = true;
	}

	function wxEnhanceItemTooltipData(_rows) {
		var meta = { tier: 0, tag: '', color: WX_ITEM_TIER_COLORS[0] };
		if (!_rows || !jQuery.isArray(_rows)) return meta;
		meta = wxInferFallbackItemMeta(_rows);

		for (var i = 0; i < _rows.length; i++) {
			var row = _rows[i];
			if (!row || typeof row !== 'object') continue;
			if (row.type === 'title' && typeof row.text === 'string' && row.text.indexOf('《') === 0) meta.book = true;
			if (row.type === 'description' && typeof row.text === 'string' && !row.wxColorized) {
				// Highlight leading bracketed rank tag (e.g. `【门派上乘 · 外功】`) inside lore description
				if (row.text.indexOf('[color=') === -1 && row.text.indexOf('【') === 0) {
					row.text = row.text.replace(WX_RE_BRACKET_LEAD, '[color=' + meta.color + '][b]$1[/b][/color]');
				}
				row.wxColorized = true;
			} else if (row.type === 'text' || row.type === 'headerText') {
				wxColorizeItemStatRow(row);
			}
		}
		return meta;
	}

	if (typeof TooltipModule !== 'undefined' && TooltipModule.prototype.buildFromData) {
		var origTooltipBuild = TooltipModule.prototype.buildFromData;
		TooltipModule.prototype.buildFromData = function (_data, _shouldBeUpdated, _contentType) {
			wxHarmonizeTooltipRows(_data);
			var itemMeta = null;
			if (_contentType === 'ui-item') {
				itemMeta = wxEnhanceItemTooltipData(_data);
			}
			origTooltipBuild.call(this, _data, _shouldBeUpdated, _contentType);
			if (this.mContainer) {
				this.mContainer.removeClass('wx-tt-tier-0 wx-tt-tier-1 wx-tt-tier-2 wx-tt-tier-3 has-wx-hints wx-tt-book');
				if (_contentType === 'ui-item' && itemMeta) {
					if (itemMeta.book) this.mContainer.addClass('wx-tt-book');
					this.mContainer.addClass('wx-tt-tier-' + itemMeta.tier);
					if (this.mContainer.find('.hint-container .row').length > 0) {
						this.mContainer.addClass('has-wx-hints');
					}
					if (itemMeta.tag) {
						var titleEl = this.mContainer.find('.title-container .title:first');
						if (titleEl.length && !titleEl.find('.wx-tt-tier-pill').length) {
							var pillCls = 'wx-tt-tier-pill' + (itemMeta.tier >= 1 ? (' is-t' + itemMeta.tier) : '');
							titleEl.append('<span class="' + pillCls + '">' + wxEsc(itemMeta.tag) + '</span>');
						}
					}
				}
				wxUpgradeImagesIn(this.mContainer);
			}
		};
		if (typeof Screens !== 'undefined' && Screens['TooltipScreen'] && Screens['TooltipScreen'].mTooltipModule) {
			Screens['TooltipScreen'].mTooltipModule.buildFromData = TooltipModule.prototype.buildFromData;
		}
	}

	// =========================================================================
	// 12. Options Menu -> Gameplay Panel: Wuxia Combat VFX & Actor Motion Toggles
	// =========================================================================
	var WX_OPT_STORAGE_VFX = 'wx_opt_skill_vfx';
	var WX_OPT_STORAGE_MOTION = 'wx_opt_actor_motion';
	var WX_OPT_STORAGE_CUTIN = 'wx_opt_skill_cutin';
	var wxOptPanelUid = 0;

	function wxReadStoredCombatOptions() {
		var res = { hasStored: false, showSkillVfx: true, enableActorMotion: true, showSkillCutIn: false };
		try {
			if (typeof window !== 'undefined' && window.localStorage) {
				var v = window.localStorage.getItem(WX_OPT_STORAGE_VFX);
				var m = window.localStorage.getItem(WX_OPT_STORAGE_MOTION);
				var c = window.localStorage.getItem(WX_OPT_STORAGE_CUTIN);
				if (v !== null) {
					res.hasStored = true;
					res.showSkillVfx = (v !== '0' && v !== 'false');
				}
				if (m !== null) {
					res.hasStored = true;
					res.enableActorMotion = (m !== '0' && m !== 'false');
				}
				if (c !== null) {
					res.hasStored = true;
					res.showSkillCutIn = (c === '1' || c === 'true');
				}
			}
		} catch (_e) {}
		return res;
	}

	function wxWriteStoredCombatOptions(_opts) {
		if (!_opts) return;
		try {
			if (typeof window !== 'undefined' && window.localStorage) {
				window.localStorage.setItem(WX_OPT_STORAGE_VFX, _opts.showSkillVfx ? '1' : '0');
				window.localStorage.setItem(WX_OPT_STORAGE_MOTION, _opts.enableActorMotion ? '1' : '0');
				window.localStorage.setItem(WX_OPT_STORAGE_CUTIN, _opts.showSkillCutIn ? '1' : '0');
			}
		} catch (_e) {}
	}

	function wxEnsureDataSourceCombatOptions(_ds) {
		if (!_ds) return { showSkillVfx: true, enableActorMotion: true, showSkillCutIn: false };
		if (!_ds.mWXCombatOptions) {
			var stored = wxReadStoredCombatOptions();
			_ds.mWXCombatOptions = {
				showSkillVfx: stored.showSkillVfx,
				enableActorMotion: stored.enableActorMotion,
				showSkillCutIn: stored.showSkillCutIn
			};
		}
		return _ds.mWXCombatOptions;
	}

	function wxPushCombatOptionsToBackend(_ds, _opts) {
		if (!_ds || !_ds.mSQHandle || !_opts) return;
		try {
			SQ.call(_ds.mSQHandle, 'onWXApplyCombatOptions', [
				_opts.showSkillVfx ? true : false,
				_opts.enableActorMotion ? true : false,
				_opts.showSkillCutIn ? true : false
			]);
		} catch (_e) {}
	}

	function wxApplyCheckboxVisuals(_panel, _opts) {
		if (!_panel || !_opts) return;
		_panel.mWXSyncingCheckboxes = true;
		try {
			if (_panel.mWXSkillVfxCheckbox && _panel.mWXSkillVfxCheckbox.length > 0) {
				_panel.selectCheckboxOption(_panel.mWXSkillVfxCheckbox, _opts.showSkillVfx === true);
			}
			if (_panel.mWXActorMotionCheckbox && _panel.mWXActorMotionCheckbox.length > 0) {
				_panel.selectCheckboxOption(_panel.mWXActorMotionCheckbox, _opts.enableActorMotion === true);
			}
			if (_panel.mWXSkillCutInCheckbox && _panel.mWXSkillCutInCheckbox.length > 0) {
				_panel.selectCheckboxOption(_panel.mWXSkillCutInCheckbox, _opts.showSkillCutIn === true);
			}
		} catch (_e) {}
		_panel.mWXSyncingCheckboxes = false;
	}

	function wxBindGameplayCombatTooltips(_panel) {
		if (!_panel) return;
		try {
			if (_panel.mWXSkillVfxLabel && _panel.mWXSkillVfxLabel.length > 0) {
				_panel.mWXSkillVfxLabel.bindTooltip({ contentType: 'ui-element', elementId: 'menu-screen.options.WXSkillVfx' });
			}
			if (_panel.mWXActorMotionLabel && _panel.mWXActorMotionLabel.length > 0) {
				_panel.mWXActorMotionLabel.bindTooltip({ contentType: 'ui-element', elementId: 'menu-screen.options.WXActorMotion' });
			}
			if (_panel.mWXSkillCutInLabel && _panel.mWXSkillCutInLabel.length > 0) {
				_panel.mWXSkillCutInLabel.bindTooltip({ contentType: 'ui-element', elementId: 'menu-screen.options.WXSkillCutIn' });
			}
		} catch (_e) {}
	}

	function wxUnbindGameplayCombatTooltips(_panel) {
		if (!_panel) return;
		try {
			if (_panel.mWXSkillVfxLabel && _panel.mWXSkillVfxLabel.length > 0) {
				_panel.mWXSkillVfxLabel.unbindTooltip();
			}
			if (_panel.mWXActorMotionLabel && _panel.mWXActorMotionLabel.length > 0) {
				_panel.mWXActorMotionLabel.unbindTooltip();
			}
			if (_panel.mWXSkillCutInLabel && _panel.mWXSkillCutInLabel.length > 0) {
				_panel.mWXSkillCutInLabel.unbindTooltip();
			}
		} catch (_e) {}
	}

	function wxEnsureGameplayCombatControls(_panel) {
		if (!_panel || !_panel.mContainer || _panel.mContainer.length === 0) return;
		if (_panel.mWXCombatRow && _panel.mWXCombatRow.length > 0 && _panel.mContainer.find('.wx-combat-options-row').length > 0) {
			return;
		}

		var cols = _panel.mContainer.children('.column');
		var rightCol = cols.length >= 2 ? cols.eq(1) : _panel.mContainer;
		if (!rightCol || rightCol.length === 0) return;

		wxOptPanelUid = wxOptPanelUid + 1;
		var vfxId = 'cb-wx-skill-vfx-' + wxOptPanelUid;
		var motId = 'cb-wx-actor-motion-' + wxOptPanelUid;
		var cutId = 'cb-wx-skill-cutin-' + wxOptPanelUid;

		var row = $('<div class="row wx-combat-options-row"></div>');
		rightCol.append(row);

		var title = $('<div class="title title-font-big font-color-title">山海武侠 · 战斗演出</div>');
		row.append(title);

		var ctrlVfx = $('<div class="control"></div>');
		row.append(ctrlVfx);
		var cbVfx = $('<input type="checkbox" id="' + vfxId + '" name="wx-skill-vfx" />');
		ctrlVfx.append(cbVfx);
		var lblVfx = $('<label class="text-font-normal font-color-subtitle" for="' + vfxId + '">显示武学招式特效动画</label>');
		ctrlVfx.append(lblVfx);
		cbVfx.iCheck({
			checkboxClass: 'icheckbox_flat-orange',
			radioClass: 'iradio_flat-orange',
			increaseArea: '30%'
		});

		var ctrlMot = $('<div class="control"></div>');
		row.append(ctrlMot);
		var cbMot = $('<input type="checkbox" id="' + motId + '" name="wx-actor-motion" />');
		ctrlMot.append(cbMot);
		var lblMot = $('<label class="text-font-normal font-color-subtitle" for="' + motId + '">启用侠客出招身法动作</label>');
		ctrlMot.append(lblMot);
		cbMot.iCheck({
			checkboxClass: 'icheckbox_flat-orange',
			radioClass: 'iradio_flat-orange',
			increaseArea: '30%'
		});

		var ctrlCut = $('<div class="control"></div>');
		row.append(ctrlCut);
		var cbCut = $('<input type="checkbox" id="' + cutId + '" name="wx-skill-cutin" />');
		ctrlCut.append(cbCut);
		var lblCut = $('<label class="text-font-normal font-color-subtitle" for="' + cutId + '">显示招式特写横幅与屏幕压暗</label>');
		ctrlCut.append(lblCut);
		cbCut.iCheck({
			checkboxClass: 'icheckbox_flat-orange',
			radioClass: 'iradio_flat-orange',
			increaseArea: '30%'
		});

		_panel.mWXCombatRow = row;
		_panel.mWXSkillVfxCheckbox = cbVfx;
		_panel.mWXSkillVfxLabel = lblVfx;
		_panel.mWXActorMotionCheckbox = cbMot;
		_panel.mWXActorMotionLabel = lblMot;
		_panel.mWXSkillCutInCheckbox = cbCut;
		_panel.mWXSkillCutInLabel = lblCut;
		_panel.mWXSyncingCheckboxes = false;

		cbVfx.on('ifChecked ifUnchecked', null, _panel, function (_event) {
			var self = _event.data;
			if (!self || self.mWXSyncingCheckboxes || !self.mDataSource) return;
			var opts = wxEnsureDataSourceCombatOptions(self.mDataSource);
			opts.showSkillVfx = (self.mWXSkillVfxCheckbox.prop('checked') === true);
		});

		cbMot.on('ifChecked ifUnchecked', null, _panel, function (_event) {
			var self = _event.data;
			if (!self || self.mWXSyncingCheckboxes || !self.mDataSource) return;
			var opts = wxEnsureDataSourceCombatOptions(self.mDataSource);
			opts.enableActorMotion = (self.mWXActorMotionCheckbox.prop('checked') === true);
		});

		cbCut.on('ifChecked ifUnchecked', null, _panel, function (_event) {
			var self = _event.data;
			if (!self || self.mWXSyncingCheckboxes || !self.mDataSource) return;
			var opts = wxEnsureDataSourceCombatOptions(self.mDataSource);
			opts.showSkillCutIn = (self.mWXSkillCutInCheckbox.prop('checked') === true);
		});

		var initOpts = wxEnsureDataSourceCombatOptions(_panel.mDataSource);
		wxApplyCheckboxVisuals(_panel, initOpts);
	}

	function wxSyncGameplayPanelOptions(_panel) {
		if (!_panel) return;
		wxEnsureGameplayCombatControls(_panel);
		var ds = _panel.mDataSource;
		var opts = wxEnsureDataSourceCombatOptions(ds);
		wxApplyCheckboxVisuals(_panel, opts);

		if (ds && ds.mSQHandle) {
			try {
				SQ.call(ds.mSQHandle, 'onWXQueryCombatOptions', null, function (_res) {
					if (_res && typeof _res === 'object') {
						if (typeof _res.showSkillVfx === 'boolean') {
							opts.showSkillVfx = _res.showSkillVfx;
						}
						if (typeof _res.enableActorMotion === 'boolean') {
							opts.enableActorMotion = _res.enableActorMotion;
						}
						if (typeof _res.showSkillCutIn === 'boolean') {
							opts.showSkillCutIn = _res.showSkillCutIn;
						}
						wxApplyCheckboxVisuals(_panel, opts);
					}
				});
			} catch (_e) {}
		}
	}

	function wxResetGameplayPanelDefaults(_panel) {
		if (!_panel) return;
		wxEnsureGameplayCombatControls(_panel);
		var opts = wxEnsureDataSourceCombatOptions(_panel.mDataSource);
		opts.showSkillVfx = true;
		opts.enableActorMotion = true;
		opts.showSkillCutIn = false;
		wxApplyCheckboxVisuals(_panel, opts);
	}

	function wxSyncStoredOptionsOnConnect(_ds) {
		if (!_ds || !_ds.mSQHandle) return;
		var stored = wxReadStoredCombatOptions();
		var opts = wxEnsureDataSourceCombatOptions(_ds);
		if (stored.hasStored) {
			opts.showSkillVfx = stored.showSkillVfx;
			opts.enableActorMotion = stored.enableActorMotion;
			opts.showSkillCutIn = stored.showSkillCutIn;
			wxPushCombatOptionsToBackend(_ds, opts);
		} else {
			try {
				SQ.call(_ds.mSQHandle, 'onWXQueryCombatOptions', null, function (_res) {
					if (_res && typeof _res === 'object') {
						if (typeof _res.showSkillVfx === 'boolean') {
							opts.showSkillVfx = _res.showSkillVfx;
						}
						if (typeof _res.enableActorMotion === 'boolean') {
							opts.enableActorMotion = _res.enableActorMotion;
						}
						if (typeof _res.showSkillCutIn === 'boolean') {
							opts.showSkillCutIn = _res.showSkillCutIn;
						}
					}
				});
			} catch (_e) {}
		}
	}

	if (typeof OptionsMenuModuleDatasource !== 'undefined') {
		if (!OptionsMenuModuleDatasource.prototype._wxCombatOptsPatched) {
			OptionsMenuModuleDatasource.prototype._wxCombatOptsPatched = true;

			var origOptDsConnect = OptionsMenuModuleDatasource.prototype.onConnection;
			OptionsMenuModuleDatasource.prototype.onConnection = function (_handle) {
				origOptDsConnect.call(this, _handle);
				wxSyncStoredOptionsOnConnect(this);
			};

			var origOptDsApplyGameplay = OptionsMenuModuleDatasource.prototype.applyGameplayOptions;
			OptionsMenuModuleDatasource.prototype.applyGameplayOptions = function () {
				origOptDsApplyGameplay.call(this);
				var opts = wxEnsureDataSourceCombatOptions(this);
				wxWriteStoredCombatOptions(opts);
				wxPushCombatOptionsToBackend(this, opts);
			};
		}
	}

	if (typeof OptionsMenuModuleGameplayPanel !== 'undefined') {
		if (!OptionsMenuModuleGameplayPanel.prototype._wxCombatOptsPatched) {
			OptionsMenuModuleGameplayPanel.prototype._wxCombatOptsPatched = true;

			var origGpCreateDIV = OptionsMenuModuleGameplayPanel.prototype.createDIV;
			OptionsMenuModuleGameplayPanel.prototype.createDIV = function (_parentDiv) {
				origGpCreateDIV.call(this, _parentDiv);
				wxEnsureGameplayCombatControls(this);
			};

			var origGpBindTooltips = OptionsMenuModuleGameplayPanel.prototype.bindTooltips;
			OptionsMenuModuleGameplayPanel.prototype.bindTooltips = function () {
				origGpBindTooltips.call(this);
				wxBindGameplayCombatTooltips(this);
			};

			var origGpUnbindTooltips = OptionsMenuModuleGameplayPanel.prototype.unbindTooltips;
			OptionsMenuModuleGameplayPanel.prototype.unbindTooltips = function () {
				wxUnbindGameplayCombatTooltips(this);
				origGpUnbindTooltips.call(this);
			};

			var origGpDestroyDIV = OptionsMenuModuleGameplayPanel.prototype.destroyDIV;
			OptionsMenuModuleGameplayPanel.prototype.destroyDIV = function () {
				if (this.mWXSkillVfxCheckbox) {
					this.mWXSkillVfxCheckbox.remove();
					this.mWXSkillVfxCheckbox = null;
				}
				if (this.mWXActorMotionCheckbox) {
					this.mWXActorMotionCheckbox.remove();
					this.mWXActorMotionCheckbox = null;
				}
				if (this.mWXSkillCutInCheckbox) {
					this.mWXSkillCutInCheckbox.remove();
					this.mWXSkillCutInCheckbox = null;
				}
				this.mWXSkillVfxLabel = null;
				this.mWXActorMotionLabel = null;
				this.mWXSkillCutInLabel = null;
				this.mWXCombatRow = null;
				origGpDestroyDIV.call(this);
			};

			var origGpShow = OptionsMenuModuleGameplayPanel.prototype.show;
			OptionsMenuModuleGameplayPanel.prototype.show = function () {
				wxSyncGameplayPanelOptions(this);
				origGpShow.call(this);
			};

			var origGpOnLoaded = OptionsMenuModuleGameplayPanel.prototype.onOptionsLoaded;
			OptionsMenuModuleGameplayPanel.prototype.onOptionsLoaded = function (_dataSource, _data) {
				origGpOnLoaded.call(this, _dataSource, _data);
				wxSyncGameplayPanelOptions(this);
			};

			var origGpOnDefaults = OptionsMenuModuleGameplayPanel.prototype.onDefaultsLoaded;
			OptionsMenuModuleGameplayPanel.prototype.onDefaultsLoaded = function (_dataSource, _data) {
				origGpOnDefaults.call(this, _dataSource, _data);
				wxResetGameplayPanelDefaults(this);
			};
		}
	}

	if (typeof OptionsMenuModule !== 'undefined') {
		if (!OptionsMenuModule.prototype._wxCombatOptsPatched) {
			OptionsMenuModule.prototype._wxCombatOptsPatched = true;
			var origOptModShow = OptionsMenuModule.prototype.show;
			OptionsMenuModule.prototype.show = function (_data) {
				origOptModShow.call(this, _data);
				if (this.mGameplayPanel) {
					wxSyncGameplayPanelOptions(this.mGameplayPanel);
				}
			};
		}
	}

		// Patch any already-instantiated OptionsMenuModule instances across Screens (MainMenuScreen, IngameMenuScreen, etc.)
		if (typeof Screens !== 'undefined') {
			for (var wxScrKey in Screens) {
				if (!Screens.hasOwnProperty(wxScrKey)) continue;
				var wxScr = Screens[wxScrKey];
				if (!wxScr || !wxScr.mOptionsMenuModule) continue;
				var wxOptMod = wxScr.mOptionsMenuModule;
				if (wxOptMod.mDataSource && wxOptMod.mDataSource.mSQHandle) {
					wxSyncStoredOptionsOnConnect(wxOptMod.mDataSource);
				}
				if (wxOptMod.mGameplayPanel) {
					if (wxOptMod.mGameplayPanel.mContainer) {
						wxEnsureGameplayCombatControls(wxOptMod.mGameplayPanel);
						wxBindGameplayCombatTooltips(wxOptMod.mGameplayPanel);
					}
					if (wxOptMod.mDataSource && !wxOptMod.mGameplayPanel._wxLiveListenerAdded && typeof OptionsMenuModuleDatasourceIdentifier !== 'undefined') {
						wxOptMod.mGameplayPanel._wxLiveListenerAdded = true;
						(function (_panel) {
							wxOptMod.mDataSource.addListener(OptionsMenuModuleDatasourceIdentifier.Options.Loaded, function () {
								wxSyncGameplayPanelOptions(_panel);
							});
							wxOptMod.mDataSource.addListener(OptionsMenuModuleDatasourceIdentifier.Options.Reseted, function () {
								wxResetGameplayPanelDefaults(_panel);
							});
						})(wxOptMod.mGameplayPanel);
					}
				}
			}
		}

		// Unified In-Game Wuxia Mod Settings Modal (`江湖机枢设置`)
		window.WX_OpenModSettings = function (_sqHandle, _hostDS) {
			var sqH = _sqHandle || window.WX_SectRPCHandle;
			if (!sqH || typeof SQ === 'undefined' || !SQ.call) return;

			$('.wx-modcfg-backdrop').remove();
			if (_hostDS && _hostDS.notifyBackendPopupDialogIsVisible) {
				_hostDS.notifyBackendPopupDialogIsVisible(true);
			}

			function closeCfg() {
				$('.wx-modcfg-backdrop').remove();
				$(document).off('keydown.wxModCfg');
				if (_hostDS && _hostDS.notifyBackendPopupDialogIsVisible) {
					_hostDS.notifyBackendPopupDialogIsVisible(false);
				}
			}

			SQ.call(sqH, 'onWXGetModSettings', null, function (_st) {
				if (!_st) return;
				var fastOn = false;
				try {
					fastOn = !!(window.localStorage && window.localStorage.getItem('wx_showcase_fast') === '1');
				} catch (_eLs) {}

				var items = [
					{ key: 'showSkillVfx',      val: !!_st.showSkillVfx,      title: '招式气芒与法相特效', desc: '战斗中渲染 171 招刀剑气芒、掌劲冲击环与阵印粒子' },
					{ key: 'enableActorMotion', val: !!_st.enableActorMotion, title: '演武身法位移演出',   desc: '出招与受击时呈现轻功掠影、腾空劈斩与震退身架动作' },
					{ key: 'showSkillCutIn',    val: !!_st.showSkillCutIn,    title: '绝学出招水墨题字特写', desc: '施展成名武学时浮现招式意境题字与轻微压暗特写' },
					{ key: 'enableWuxiaSfx',    val: !!_st.enableWuxiaSfx,    title: '武侠破空与内劲音效', desc: '启用剑气破空、龙吟掌风、点穴清音与金钟破境专属音效' },
					{ key: 'fastShowcase',      val: fastOn,                  title: '炼丹/铸器/修习快速结算', desc: '跳过开炉与修习动画过场，直接展示成丹或破境结果' },
					{ key: 'autoStoreLibrary',  val: !!_st.autoStoreLibrary,  title: '典籍战后自动归入藏经阁', desc: '缴获或购入的秘籍与残页自动收入零占格藏经阁' },
					{ key: 'dynamicThreatOn',   val: !!_st.dynamicThreatOn,   title: '动态江湖武道演进（当前：' + wxEsc(_st.currentEraLabel || '初入江湖') + '）', desc: '随天数与主力等级逐步解锁敌方高重武学与历战强敌' }
				];

				var rows = '';
				for (var i = 0; i < items.length; i++) {
					var it = items[i];
					rows +=
						'<div style="position:relative;padding:0.65rem 9.2rem 0.65rem 0.9rem;margin-bottom:0.35rem;background:rgba(20,14,10,0.55);border:0.1rem solid rgba(189,157,113,0.28);">' +
							'<div style="color:#dda21f;font-size:1.45rem;">' + it.title + '</div>' +
							'<div style="color:#bd9d71;font-size:1.22rem;">' + wxEsc(it.desc) + '</div>' +
							'<span class="wx-cfg-toggle" data-cfg-key="' + it.key + '" data-cfg-on="' + (it.val ? '1' : '0') + '" ' +
								'style="position:absolute;right:0.9rem;top:1.1rem;width:7.2rem;height:2.8rem;line-height:2.8rem;text-align:center;cursor:pointer;' +
								'border:0.1rem solid ' + (it.val ? '#dda21f' : '#6e5c42') + ';color:' + (it.val ? '#ffe28a' : '#8a7454') + ';background:' + (it.val ? 'rgba(130,62,24,0.65)' : 'rgba(30,24,18,0.65)') + ';">' +
								(it.val ? '已开启' : '已关闭') +
							'</span>' +
						'</div>';
				}

				var bd = $(
					'<div class="wx-modcfg-backdrop" style="position:fixed;left:0;top:0;right:0;bottom:0;z-index:9980;background:rgba(0,0,0,0.62);">' +
						'<div style="position:relative;width:58.0rem;margin:8.5rem auto 0 auto;padding:2.0rem 2.8rem 1.6rem 2.8rem;background-image:url(\'coui://gfx/ui/skin/popup_background_600x300.png\');background-size:100% 100%;color:#d7b174;box-shadow:0 0 3rem #000;">' +
							'<div style="text-align:center;font-size:2.15rem;color:#dda21f;margin-bottom:0.85rem;">江湖机枢 · 模组全局设置</div>' +
							'<div style="max-height:43.0rem;overflow-y:auto;">' + rows + '</div>' +
							'<div style="text-align:center;margin-top:1.1rem;">' +
								'<span data-cfg-close="1" style="display:inline-block;width:11.0rem;height:3.6rem;line-height:3.7rem;cursor:pointer;color:#dda21f;background-image:url(\'coui://gfx/ui/skin/button_01_default.png\');background-size:100% 100%;">完成返回</span>' +
							'</div>' +
						'</div>' +
					'</div>'
				);

				var host = $('.root-screen:first');
				if (!host.length) host = $(document.body);
				host.append(bd);

				bd.find('.wx-cfg-toggle').on('click', function () {
					var btn = $(this);
					var k = btn.attr('data-cfg-key');
					var nextOn = btn.attr('data-cfg-on') !== '1';
					btn.attr('data-cfg-on', nextOn ? '1' : '0')
						.text(nextOn ? '已开启' : '已关闭')
						.css({
							borderColor: nextOn ? '#dda21f' : '#6e5c42',
							color: nextOn ? '#ffe28a' : '#8a7454',
							background: nextOn ? 'rgba(130,62,24,0.65)' : 'rgba(30,24,18,0.65)'
						});
					if (k === 'fastShowcase') {
						try {
							if (window.localStorage) window.localStorage.setItem('wx_showcase_fast', nextOn ? '1' : '0');
						} catch (_eF) {}
						if (window.WX_Showcase && window.WX_Showcase.setFastMode) {
							window.WX_Showcase.setFastMode(nextOn);
						}
						return;
					}
					if (k === 'showSkillVfx' || k === 'enableActorMotion' || k === 'showSkillCutIn') {
						var curStored = wxReadStoredCombatOptions();
						curStored[k] = nextOn;
						wxWriteStoredCombatOptions(curStored);
					}
					SQ.call(sqH, 'onWXUpdateModSetting', [k, nextOn], function () {});
				});

				bd.find('[data-cfg-close="1"]').on('click', function () { closeCfg(); });
				bd.on('click', function (_e) {
					if ($(_e.target).hasClass('wx-modcfg-backdrop')) closeCfg();
				});
				$(document).on('keydown.wxModCfg', function (_e) {
					if (_e.keyCode === 27) {
						closeCfg();
						_e.stopPropagation();
						return false;
					}
				});
			});
		};
	})();
