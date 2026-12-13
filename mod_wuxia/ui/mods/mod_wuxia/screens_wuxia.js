/* ============================================================================
 * BB Wuxia Mod - Main Menu, Loading Scrolls, Epilogue & Campfire UI Hooks
 * Strictly ES3-compatible (no let/const/=>/template literals/class).
 * ============================================================================ */
(function () {
	'use strict';

	var wxMenuBgs = [
		'ui/screens/wx_menu_bg_01.jpg',
		'ui/screens/wx_menu_bg_02.jpg',
		'ui/screens/wx_menu_bg_03.jpg',
		'ui/screens/wx_menu_bg_04.jpg'
	];

	var wxLoadingBgs = [
		'ui/screens/wx_loading_01.jpg',
		'ui/screens/wx_loading_02.jpg',
		'ui/screens/wx_loading_03.jpg',
		'ui/screens/wx_loading_04.jpg',
		'ui/screens/wx_loading_05.jpg',
		'ui/screens/wx_loading_06.jpg',
		'ui/screens/wx_loading_07.jpg',
		'ui/screens/wx_loading_08.jpg',
		'ui/screens/wx_menu_bg_01.jpg',
		'ui/screens/wx_menu_bg_02.jpg',
		'ui/screens/wx_menu_bg_03.jpg',
		'ui/screens/wx_menu_bg_04.jpg'
	];

	var wxEpilogueMap = {
		'ui/screens/game_lost.jpg': 'ui/screens/wx_game_lost.jpg',
		'ui/screens/retirement_01.jpg': 'ui/screens/wx_retirement_01.jpg',
		'ui/screens/retirement_02.jpg': 'ui/screens/wx_retirement_02.jpg',
		'ui/screens/retirement_03.jpg': 'ui/screens/wx_retirement_03.jpg',
		'ui/screens/retirement_04.jpg': 'ui/screens/wx_retirement_04.jpg'
	};

	function wxMapCampfirePath(path) {
		if (!path || typeof path !== 'string') return path;
		if (path.indexOf('ui/campfire/wx_') === 0) return path;
		if (path.indexOf('ui/campfire/shield_') === 0) return path;
		if (path.indexOf('ui/campfire/') === 0) {
			return 'ui/campfire/wx_' + path.substring('ui/campfire/'.length);
		}
		return path;
	}

	// Draw only from the same seven sightings the base scout table actually prints.
	var wxScoutLand = {
		grass: '青原', grass_hills: '青丘', forest: '密林', autumn: '秋林',
		needles: '松林', swamp: '泽地', tundra: '寒原', tundra_hills: '冻丘',
		snow: '雪野', snow_hills: '雪岗', forest_snow: '雪林', mountains: '山隘',
		steppe: '草海', steppe_hills: '荒丘', desert: '大漠', desert_hills: '赤峡',
		oasis: '绿洲', quarry: '石场'
	};

	// Use these portraits only inside this roster. Leave all other markers alone.
	var wxScoutHead = /^(bandit_thug|bandit_raider|bandit_poacher|bandit_marksman|militia|militia_ranged|militia_veteran|militia_captain|footman_veteran|billman|arbalester|sergeant|nomad_0[1-4])_orientation$/;

	// Use the printed troop name rather than the file name. Special units
	// often borrow a common troop's icon but have their own tactics.
	var wxTells = [
		[/绿林打手|绿林劫客|绿林悍匪|山贼喽啰/, 'knot', '红绳', '爱合围，两人分开夹击，贴身普攻可破'],
		[/绿林暗箭手|绿林射手/, 'feather', '翠翎', '专挑无盾者，贴身普攻可破'],
		[/沙路短刃客|塞外马贼/, 'sand', '黄巾', '专截落单者，和同伴并肩贴身出手'],
		[/藩镇刀盾步卒|军镇应征卒/, 'scale', '青鳞', '爱替同袍解围，趁他落单贴身出手'],
		[/藩镇钩镰戟兵|官军神臂弩手/, 'silk', '白绶', '专挑被缠住的人，让同伴贴住他再远攻'],
		[/关外战帮役卒|关外掠阵武夫/, 'fang', '黑牙', '爱追伤员，等他近战扑空后贴身还手']
	];
	function wxKnownTells(column, seen, original) {
		var caption = column.find('.title-label').addClass('wx-scout-line').text(original);
		column.find('.entity-table tr').each(function (i) {
			var row = $(this), name = i < 7 && seen[i] ? seen[i].Name : '', j, info, mark, how;
			if (typeof name !== 'string' || !name) return;
			for (j = 0; j < wxTells.length; ++j) {
				info = wxTells[j];
				if (info[0].test(name)) {
					how = info[2] + '　·　' + info[3];
					mark = $('<span class="wx-scout-sign"></span>').appendTo(row.find('.entity-label').first());
					$('<img alt=""/>').attr('src','coui://gfx/ui/wx_fengchen/wx_livery_' + info[1] + '.png').appendTo(mark);
					$('<span></span>').text(info[2]).appendTo(mark);
					row.addClass('wx-scout-known').attr('title',how)
						.on('mouseenter.wxLore',function () { caption.text(how); })
						.on('mouseleave.wxLore',function () { caption.text(original); });
					break;
				}
			}
		});
	}

	function wxScoutReport(sightings, terrain) {
		var icons = '', i;
		for (i = 0; i < sightings.length && i < 7; ++i) {
			if (sightings[i] && sightings[i].Icon) icons += ' ' + sightings[i].Icon;
		}
		if (/ (bandit_marksman|bandit_poacher|arbalester|gunner|militia_ranged)_/.test(icons)) return '有远射手，持盾的走在前头';
		if (/ (ghost|vampire|hexe|alp)_/.test(icons)) return '有邪祟，定力弱的跟紧同伴';
		if (/ (zombie|skeleton)_/.test(icons)) return '尸傀不知疲倦，莫与它耗气';
		if (/ (direwolf|hyena|spider|serpent)_/.test(icons)) return '提防绕后，两翼各留人接应';
		if (/ goblin_/.test(icons)) return '小心毒物，别让伤员落单';
		if (/ (footman|greatsword|billman|orc|unhold)_/.test(icons)) return '前排稳住阵脚，同伴合势破阵';
		if (/ (bandit_raider|bandit_leader|nomad)_/.test(icons)) return '留一人换位，接出被围的兄弟';
		if (/ bandit_thug_/.test(icons)) return '两人盯紧一处，一人开隙一人接';
		if (/forest|autumn|needles/.test(terrain)) return '林深难望，过窄道时前后照应';
		if (/hills|mountains|quarry/.test(terrain)) return '先看高处，再定进退';
		if (terrain === 'swamp') return '留意脚下，先找落脚的硬地';
		return '哨探回报，见到以下人马';
	}

	if (typeof WorldCombatDialog !== 'undefined' && WorldCombatDialog.prototype.loadFromData) {
		var wxLoadEncounter = WorldCombatDialog.prototype.loadFromData;
		WorldCombatDialog.prototype.loadFromData = function (_data) {
			var m = _data && typeof _data.Image === 'string' && /^engage\/engage_([a-z_]+?)(_night)?\.png$/.exec(_data.Image);
			if (!m || !wxScoutLand.hasOwnProperty(m[1])) return wxLoadEncounter.apply(this, arguments);
			var data = $.extend({}, _data);
			data.Image = 'engage/wx_engage_' + m[1] + (m[2] || '') + '.png';
			var i, troop;
			if (data.Entities && data.Entities.length) {
				data.Entities = _data.Entities.slice();
				for (i = 0; i < data.Entities.length && i < 7; ++i) {
					troop = data.Entities[i];
					if (troop && wxScoutHead.test(troop.Icon)) {
						data.Entities[i] = $.extend({}, troop, { Icon: 'wx_' + troop.Icon });
					}
				}
			}
			var ret = wxLoadEncounter.call(this, data);
			var location = wxScoutLand[m[1]] + (m[2] ? '夜战' : '日战');
			var column = this.mContentContainer.find('.right-column');
			column.find('.terrain-image').attr('title', location);
			if (data.Entities && data.Entities.length) {
				wxKnownTells(column, _data.Entities, location + '　·　' + wxScoutReport(_data.Entities, m[1]));
			}
			return ret;
		};
	}

	// 1. Tavern Rumor & Drink Event Illustrations
	if (typeof Asset !== 'undefined') {
		Asset.IMAGE_TAVERN_RUMORS = 'ui/events/wx_ev_01.png';
		Asset.IMAGE_TAVERN_DRINK = 'ui/events/wx_ev_02.png';
	}

	// 2. Main Menu Rotating Wuxia Scrolls & Promo/DLC Link Removal
	function wxPurgeMainMenuPromos($root) {
		var $scope = ($root && $root.length) ? $root : $('.main-menu-screen');
		if (!$scope.length) return;
		$scope.find('.dlc-container, .marketing-container, .motd-container').off('click').empty().hide();
	}

	if (typeof MainMenuScreen !== 'undefined') {
		if (MainMenuScreen.prototype.show) {
			var origMenuShow = MainMenuScreen.prototype.show;
			MainMenuScreen.prototype.show = function (_animate) {
				origMenuShow.call(this, _animate);
				if (this.mBackgroundImage) {
					var pick = wxMenuBgs[Math.floor(Math.random() * wxMenuBgs.length)];
					this.mBackgroundImage.attr('src', Path.GFX + pick);
				}
				wxPurgeMainMenuPromos(this.mContainer);
			};
		}
		MainMenuScreen.prototype.addCrossMarketing = function () {
			wxPurgeMainMenuPromos(this.mContainer);
		};
		MainMenuScreen.prototype.setDLC = function () {
			wxPurgeMainMenuPromos(this.mContainer);
		};
		MainMenuScreen.prototype.setMOTD = function () {
			wxPurgeMainMenuPromos(this.mContainer);
		};
	}

	// 3. Main Menu Wuxia Title Crest
	if (typeof MainMenuModule !== 'undefined' && MainMenuModule.prototype.createDIV) {
		var origMenuCreateDIV = MainMenuModule.prototype.createDIV;
		MainMenuModule.prototype.createDIV = function (_parentDiv) {
			origMenuCreateDIV.call(this, _parentDiv);
			if (this.mContainer) {
				this.mContainer.find('.header img').attr('src', Path.GFX + 'ui/wx_skin/wx_main_menu_logo.png');
			}
		};
	}

	// 4. Loading Screen Wuxia Scrolls Fallback / Remap
	if (typeof LoadingScreen !== 'undefined' && LoadingScreen.prototype.show) {
		var origLoadingShow = LoadingScreen.prototype.show;
		LoadingScreen.prototype.show = function (_data) {
			if (_data && typeof LoadingScreenIdentifier !== 'undefined') {
				var key = LoadingScreenIdentifier.Data.ImagePath;
				if (key in _data && typeof _data[key] === 'string' && _data[key].indexOf('ui/screens/wx_') !== 0) {
					_data = $.extend({}, _data);
					_data[key] = wxLoadingBgs[Math.floor(Math.random() * wxLoadingBgs.length)];
				}
			}
			origLoadingShow.call(this, _data);
		};
	}

	// 5. Campaign Epilogue (Retirement & Game Lost) Scrolls
	if (typeof WorldGameFinishScreen !== 'undefined' && WorldGameFinishScreen.prototype.loadFromData) {
		var origFinishLoad = WorldGameFinishScreen.prototype.loadFromData;
		WorldGameFinishScreen.prototype.loadFromData = function (_data) {
			if (_data && _data.Image && (_data.Image in wxEpilogueMap)) {
				_data = $.extend({}, _data);
				_data.Image = wxEpilogueMap[_data.Image];
			}
			origFinishLoad.call(this, _data);
		};
	}

	// 6. Campfire & Retinue Main Screen Layers (Day/Night Backdrop, Tents, Fire, Escort Carts, Titles & Followers)
	function wxApplyCampfireMainLabels(_mod) {
		if (!_mod) return;
		if (_mod.mDialogContainer) {
			_mod.mDialogContainer.find('.header:first .title:first').text('行营篝火 · 江湖幕僚');
			_mod.mDialogContainer.find('.header:first .sub-title:first').text('延请十八路江湖奇人随军襄助 · 扩建义社重装镖车');
		}
	}

	if (typeof WorldCampfireScreenMainDialogModule !== 'undefined') {
		if (WorldCampfireScreenMainDialogModule.prototype.createDIV) {
			var origCampCreateDIV = WorldCampfireScreenMainDialogModule.prototype.createDIV;
			WorldCampfireScreenMainDialogModule.prototype.createDIV = function (_parentDiv) {
				origCampCreateDIV.call(this, _parentDiv);
				wxApplyCampfireMainLabels(this);
			};
		}
		if (WorldCampfireScreenMainDialogModule.prototype.loadFromData) {
			var origCampLoad = WorldCampfireScreenMainDialogModule.prototype.loadFromData;
			WorldCampfireScreenMainDialogModule.prototype.loadFromData = function (_data) {
				if (_data) {
					var d = $.extend({}, _data);
					d.Title = '行营篝火 · 江湖幕僚';
					d.SubTitle = '延请十八路江湖奇人随军襄助 · 扩建义社重装镖车';
					var isNight = (typeof d.Background === 'string' && d.Background.indexOf('night') !== -1);
					d.Background = isNight ? 'ui/campfire/wx_camp_bg_night.jpg' : 'ui/campfire/wx_camp_bg_day.jpg';
					if (typeof d.BackgroundLeft === 'string' && d.BackgroundLeft.indexOf('bg_houses_') !== -1) {
						d.BackgroundLeft = null;
					}
					if (typeof d.BackgroundRight === 'string' && d.BackgroundRight.indexOf('bg_houses_') !== -1) {
						d.BackgroundRight = null;
					}
					d.BackgroundCenter = 'ui/campfire/wx_campfire_tents_01.png';
					if (d.Fire) {
						d.Fire = 'ui/campfire/wx_fire_01.png';
					}
					if (d.Cart) {
						d.Cart = wxMapCampfirePath(d.Cart);
					}
					if (d.Slots && d.Slots.length) {
						var mappedSlots = [];
						for (var i = 0; i < d.Slots.length; i++) {
							var s = d.Slots[i];
							if (s && s.Image) {
								s = $.extend({}, s);
								s.Image = wxMapCampfirePath(s.Image);
							}
							mappedSlots.push(s);
						}
						d.Slots = mappedSlots;
					}
					_data = d;
				}
				origCampLoad.call(this, _data);
				wxApplyCampfireMainLabels(this);
			};
		}
	}

	// 7. Campfire Retinue Hire Dialog Portraits, Titles & Buttons
	function wxApplyCampfireHireLabels(_mod) {
		if (!_mod) return;
		if (_mod.mDialogContainer) {
			_mod.mDialogContainer.find('.header:first .title:first').text('延揽江湖幕僚');
			_mod.mDialogContainer.find('.header:first .sub-title:first').text('奉银延请奇人异士入驻行营（江湖威名愈盛，幕僚席位愈多）');
		}
		if (_mod.mHireFollowerButton && _mod.mHireFollowerButton.findButtonText) {
			var btnTxt = _mod.mHireFollowerButton.findButtonText();
			if (btnTxt && btnTxt.length) {
				btnTxt.html('奉银延请');
			}
		}
	}

	if (typeof WorldCampfireScreenHireDialogModule !== 'undefined') {
		if (WorldCampfireScreenHireDialogModule.prototype.createDIV) {
			var origHireCreateDIV = WorldCampfireScreenHireDialogModule.prototype.createDIV;
			WorldCampfireScreenHireDialogModule.prototype.createDIV = function (_parentDiv) {
				origHireCreateDIV.call(this, _parentDiv);
				wxApplyCampfireHireLabels(this);
			};
		}
		if (WorldCampfireScreenHireDialogModule.prototype.loadFromData) {
			var origHireLoad = WorldCampfireScreenHireDialogModule.prototype.loadFromData;
			WorldCampfireScreenHireDialogModule.prototype.loadFromData = function (_data) {
				origHireLoad.call(this, _data);
				wxApplyCampfireHireLabels(this);
			};
		}
		if (WorldCampfireScreenHireDialogModule.prototype.addListEntry) {
			var origHireAdd = WorldCampfireScreenHireDialogModule.prototype.addListEntry;
			WorldCampfireScreenHireDialogModule.prototype.addListEntry = function (_data) {
				if (_data && _data.ImagePath) {
					_data.ImagePath = wxMapCampfirePath(_data.ImagePath);
				}
				origHireAdd.call(this, _data);
			};
		}
	}

	// 8. Save / Load Campaign Banner Normalization (prevents missing banner_63..66 IO errors from legacy saves)
	function wxNormalizeSaveBanner(banner) {
		if (!banner || typeof banner !== 'string' || banner.indexOf('banner_') !== 0) return banner;
		var n = parseInt(banner.substring(7), 10);
		if (isNaN(n) || n <= 0) return 'banner_51';
		if (n >= 51 && n <= 62) return banner;
		return 'banner_' + (51 + ((n - 1) % 12));
	}

	function wxWrapCampaignBannerList(ModuleCtor) {
		if (!ModuleCtor || !ModuleCtor.prototype || !ModuleCtor.prototype.addCampaignEntryToList) return;
		var origAddEntry = ModuleCtor.prototype.addCampaignEntryToList;
		ModuleCtor.prototype.addCampaignEntryToList = function (_data) {
			if (_data && typeof CampaignMenuModulesIdentifier !== 'undefined' && CampaignMenuModulesIdentifier.Campaign) {
				var imgKey = CampaignMenuModulesIdentifier.Campaign.Image;
				if (imgKey in _data && typeof _data[imgKey] === 'string') {
					_data = $.extend({}, _data);
					_data[imgKey] = wxNormalizeSaveBanner(_data[imgKey]);
				}
			}
			return origAddEntry.call(this, _data);
		};
	}

	if (typeof LoadCampaignMenuModule !== 'undefined') {
		wxWrapCampaignBannerList(LoadCampaignMenuModule);
	}
	if (typeof SaveCampaignMenuModule !== 'undefined') {
		wxWrapCampaignBannerList(SaveCampaignMenuModule);
	}
	if (typeof NewCampaignMenuModule !== 'undefined' && NewCampaignMenuModule.prototype.setBanners) {
		var origSetBanners = NewCampaignMenuModule.prototype.setBanners;
		NewCampaignMenuModule.prototype.setBanners = function (_data) {
			if (_data && _data.length) {
				var cleaned = [];
				var seen = {};
				for (var i = 0; i < _data.length; i++) {
					var norm = wxNormalizeSaveBanner(_data[i]);
					if (norm && !seen[norm]) {
						seen[norm] = true;
						cleaned.push(norm);
					}
				}
				if (cleaned.length > 0) _data = cleaned;
			}
			return origSetBanners.call(this, _data);
		};
	}

	// 9. Immediate Cold-Boot Application (MainMenuScreen mounts before registerLateJS runs)
	var bootPrefix = (typeof Path !== 'undefined' && Path.GFX) ? Path.GFX : 'coui://gfx/';
	var bootBg = $('.main-menu-screen > img:first');
	if (bootBg.length) {
		var bootPick = wxMenuBgs[Math.floor(Math.random() * wxMenuBgs.length)];
		bootBg.attr('src', bootPrefix + bootPick);
	}
	var bootLogo = $('.main-menu-module .header img');
	if (bootLogo.length) {
		bootLogo.attr('src', bootPrefix + 'ui/wx_skin/wx_main_menu_logo.png');
	}
	wxPurgeMainMenuPromos($('.main-menu-screen'));
})();
