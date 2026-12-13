// The town counter, the contract scroll and a visit on the road use one book.
(function () {
	'use strict';
	var root = 'coui://gfx/ui/wx_wayside/';
	function image(kind, key) { return root + 'wx_' + kind + '_' + key + '.png'; }
	function line(parent, cls, text) {
		return $('<div></div>').addClass(cls).text(text || '').appendTo(parent);
	}
	function btn(parent, cls, name, act) {
		return $('<button type="button"></button>').addClass(cls).text(name).appendTo(parent).on('click',function (e) {
			e.stopPropagation();
			if (!this.disabled) act();
		});
	}
	function picture(host, src, desc) {
		return $('<img alt=""/>').attr('src',src).attr('alt',desc || '').appendTo(host);
	}
	function portrait(name) {
		if (!name || name.indexOf('://') >= 0) return name;
		return ((typeof Path !== 'undefined' && Path.PROCEDURAL) ? Path.PROCEDURAL : 'coui://') + name;
	}
	function gate(mod, sign) {
		var dlg = mod.mDialogContainer, bar = dlg.findDialogFooterContainer();
		bar.find('.wx-walk-gate').remove();
		var entry = btn(bar, 'wx-walk-gate', '', function () {
			if (dlg.find('.wx-walk-cover, .wx-post-cover').length) return;
			entry.prop('disabled', true);
			SQ.call(mod.mSQHandle,'WX_wayTown',['open',sign.key],function (sheet) {
				entry.prop('disabled', false);
				if (sheet && sheet.ok && entry.parent().length) show(mod,mod.mSQHandle,sheet);
			});
		});
		picture(entry,image('way',sign.key),'');
		$('<span></span>').text(sign.label).appendTo(entry);
		entry.attr('title',sign.text);
	}
	function rail(list, q) {
		var row = $('<div class="wx-sqt-row wx-post-track wx-walk-track"></div>').appendTo(list);
		line(row,'wx-sqt-sect',q.key ? '风物 · ' + q.label : q.label + '　' + q.count + '/6');
		var desc = line(row,'wx-sqt-row-label',q.key ? q.near + '附近 · 悬停干粮看方位' :
			(q.feast ? '信物已齐 · 进城邀故人赴席' : '已学 ' + q.learned + ' 门手艺' + (q.learned ? ' · 途中也能用' : ' · 进城问路')));
		function aim(where) {
			var h = window.WX_SectRPCHandle;
			if (h) SQ.call(h,'WX_wayLook',[q.key,where],function (res) {
				if (res && !res.ok) desc.text(res.note);
			});
		}
		if (q.key) {
			btn(row,'wx-sqt-look','看去处',function () { aim('site'); }).attr('title','移到风物所在，只移动视野');
			btn(row,'wx-sqt-look','回队伍',function () { aim('company'); });
		}
		function browse(op) {
			var h = window.WX_SectRPCHandle;
			if (!h || $('.wx-walk-cover').length) return;
			SQ.call(h,'WX_wayBook',[op,q.key],function (sheet) { show(null,h,sheet); });
		}
		btn(row,'wx-sqt-look','翻图志',function () { browse('open'); });
		if (!q.key && q.learned) btn(row,'wx-sqt-look','看休整',function () { browse('rest'); })
			.attr('title','找出能救急的手艺，先看人选和花费');
	}

	function show(mod,h,book) {
		if (!book || !book.ok || !book.rows || !book.rows.length) return;
		var host = mod ? mod.mDialogContainer : $('.world-screen:first');
		var busy = false, key = book.key, mode = book.advice ? 'craft' : 'read', pick = 0;
		host.find('.wx-walk-cover').remove();
		var cover = $('<div class="wx-choice-cover wx-walk-cover" tabindex="-1"></div>').appendTo(host);
		var box = $('<div class="wx-journey wx-walk-book" role="dialog" aria-label="山河图志"></div>').appendTo(cover);
		var head = line(box,'wx-jy-head','');
		var title = line(head,'wx-jy-title','山河图志'), sub = line(head,'wx-jy-sub','');
		var rest = btn(head,'wx-jy-wide wx-walk-rest','看休整',function () {
			if (!busy) dispatch('rest');
		}).attr('title','按全队近况翻到合用的随行手艺，先看人选和花费');
		var close = btn(head,'wx-jy-close','',leave).attr('title','收起图志').attr('aria-label','关闭');
		picture(close,'coui://gfx/ui/skin/icon_cross.png','');
		var desk = line(box,'wx-walk-table'), rack = line(desk,'wx-jy-panel wx-walk-rack');
		var count = $('<h4></h4>').appendTo(rack);
		var invite = btn(rack,'wx-jy-wide wx-walk-invite','',function () {
			if (!busy && book.count === book.rows.length) {
				mode = mode === 'gather' ? 'read' : 'gather';
				book.note = ''; render();
			}
		});
		var topics = line(rack,'wx-walk-tabs');
		var right = line(desk,'wx-walk-right');
		var scene = line(right,'wx-walk-scene');
		var frame = line(right,'wx-jy-panel wx-walk-frame');
		var paper = line(frame,'wx-post-paper wx-walk-leaf');
		var foot = line(right,'wx-walk-foot'), tip = line(foot,'wx-walk-tip'), actions = line(foot,'wx-walk-btns');
		var bottom = line(box,'wx-walk-bottom'), assets = line(bottom,'wx-walk-stock');
		var notice = line(bottom,'wx-walk-note');
		cover.on('mousedown click mousewheel DOMMouseScroll',function (e) { e.stopPropagation(); });
		cover.on('keydown',function (e) {
			if (e.which === 27) {
				e.preventDefault(); e.stopPropagation();
				if (mode !== 'read') back(); else leave();
			}
		});
		function leave() { if (!busy) cover.remove(); }
		function back() { if (!busy) { mode = 'read'; book.note = ''; render(); } }
		function dispatch(op, id) {
			if (busy) return;
			busy = true;
			box.addClass('is-waiting');
			SQ.call(h,mod ? 'WX_wayTown' : 'WX_wayBook',[op,key,id || 0,book.here || ''],function (res) {
				busy = false;
				box.removeClass('is-waiting');
				if (!cover.parent().length) return;
				if (!res || !res.ok) {
					notice.text(res && res.note ? res.note : '请合上图志，稍后再试。');
					return;
				}
				if (mod && res.assets) mod.updateAssets(res.assets);
				book = res;
				mode = op === 'gather' ? 'gather' : (book.bearers ? 'wrap' : 'read');
				if (op === 'rest') { key = book.key; mode = book.advice ? 'craft' : 'read'; }
				pick = 0;
				if (mode === 'wrap') {
					for (var j = 0; j < book.bearers.length; ++j) {
						var person = book.bearers[j];
						if ((id && person.id === id) || (!id && person.wears === key)) pick = j;
					}
				}
				render();
			});
		}
		function path(row) {
			var marked = book.pin === row.key;
			if (mode === 'wrap') return '披肩 · ' + row.mark;
			if (mode === 'craft') return '行路手艺 · ' + row.skill;
			if (book.here === row.key) return '拜访' + row.trade + (row.date ? '　·　第 ' + row.date + ' 日初识' : '');
			if (row.found) return (marked ? '已记路　' : '') + row.near + '附近　' + row.bearing;
			if (row.asked) return row.asked === book.town ? '本地有线索　·　' + row.trade + '指路' : '听说在' + row.asked + '附近';
			return '多向' + row.region + '人打听';
		}
		function topic(row) {
			var b = btn(topics,'wx-jy-row wx-walk-topic','',function () {
				if (busy) return;
				key = row.key; pick = 0; mode = 'read'; book.note = ''; render();
			});
			b.toggleClass('is-selected',key === row.key).attr('aria-pressed',key === row.key ? 'true' : 'false');
			picture(b,image('way',row.key),row.region);
			line(b,'wx-walk-place',row.name);
			line(b,'wx-walk-skill',row.skill);
			var seal = book.pin === row.key ? '寻' : row.choice ? '印' : row.key === book.localKey ? '本地' : row.status;
			if (seal) line(b,'wx-walk-tag',seal).toggleClass('is-owned',!!row.choice);
			if (row.choice) b.attr('title','第 ' + row.date + ' 日 · ' + row.mark + (row.knows ? ' · 已学会' : ' · 可回访'));
		}
		function cost(c) {
			var parts = [];
			if (c.cost) parts.push(c.cost + ' 银');
			if (c.meds) parts.push('伤药 ' + c.meds);
			if (c.tools) parts.push('器械 ' + c.tools);
			return parts.join('、');
		}
		function main(name, act, disabled) {
			return btn(actions,'wx-jy-wide wx-walk-action',name,act).prop('disabled',!!disabled);
		}
		function locate(row) {
			if (row.found && !mod) {
				main('看看' + row.name,function () {
					SQ.call(h,'WX_wayLook',[row.key,'site'],function (res) {
						if (res && res.ok) leave();
						else if (res) notice.text(res.note);
					});
				});
			}
			if (book.pin === key) main('收起路标',function () { dispatch('unpin'); });
			else if (row.found || row.asked) main(row.found ? '记下去处' : '请人指路',function () { dispatch('pin'); });
		}
		function craft(row) {
			var q = row.craft, people = q.people || [];
			line(paper,'wx-walk-subject',row.skill + (row.knows ? '　·　随行' : '　·　请' + row.trade + '代劳'));
			line(paper,'wx-walk-prose',row.use);
			if (q.fee) line(paper,'wx-walk-quote','另付 ' + q.fee + ' 银工钱。学会后自己动手，免去工钱。');
			if (people.length) {
				var p = people[pick], who = line(paper,'wx-walk-who');
				if (p.portrait) picture(who,portrait(p.portrait),p.name);
				line(who,'wx-walk-person',p.name + '　' + (pick + 1) + ' / ' + people.length);
				line(who,'wx-walk-amount',p.label);
				var turn = function (d) {
					if (busy) return;
					pick = (pick + d + people.length) % people.length;
					if (book.advice) book.note = '';
					render();
				};
				if (people.length > 1) {
					btn(who,'wx-jy-close wx-walk-prev','‹',function () { turn(-1); }).attr('aria-label','上一人');
					btn(who,'wx-jy-close wx-walk-next','›',function () { turn(1); }).attr('aria-label','下一人');
				}
			} else if (q.preview) line(paper,'wx-walk-quote','听书人　' + q.preview);
			tip.text(q.block || (q.spare ? '此时会用掉故人送的行装，原定第 ' + book.ready + ' 日的休整照常。' :
				'全队共用一次休整。今天用过，第 ' + (book.today + 3) + ' 日可以再用。'));
			main('翻回见闻',back);
			main('用' + row.skill + ' · ' + cost(q),function () {
				dispatch('use',people.length ? people[pick].id : 0);
			}, q.block);
		}
		function tailor(row) {
			var people = book.bearers || [], n = people.length;
			var p = n > 0 ? people[pick] : null;
			var textile = line(paper,'wx-walk-thread');
			picture(textile,image('wrap',key),row.mantle);
			line(paper,'wx-walk-subject',row.mantle + '　·　' + row.name);
			line(paper,'wx-walk-use',row.bearer ? row.bearer + '正佩着这件披肩。' : '披肩收在图志里，可以交给一位同伴。');
			if (p) {
				var who = line(paper,'wx-walk-who wx-walk-fit');
				if (p.portrait) picture(who,portrait(p.portrait),p.name);
				line(who,'wx-walk-person',p.name + '　' + (pick + 1) + ' / ' + n);
				line(who,'wx-walk-amount',p.cloth ? '现佩「' + p.cloth + '」' : '还未佩戴披肩');
				var turn = function (d) {
					if (busy) return;
					pick = (pick + d + n) % n;
					render();
				};
				if (n > 1) {
					btn(who,'wx-jy-close wx-walk-prev','‹',function () { turn(-1); }).attr('aria-label','上一人');
					btn(who,'wx-jy-close wx-walk-next','›',function () { turn(1); }).attr('aria-label','下一人');
				}
			}
			tip.text(!p ? '暂无能佩戴的同伴。' : p.wears && p.wears !== key ? '换下的「' + p.cloth + '」会自动收回。' :
				'每人一件，换甲时保留。随时可转赠，外观不影响武艺。');
			main('翻回见闻',back);
			if (row.bearer) main('收回披肩',function () { dispatch('wear',0); });
			if (p && p.wears !== key) main(row.bearer ? '转赠这位同伴' : '佩上披肩',function () { dispatch('wear',p.id); });
		}
		function read(row) {
			var here = book.here === key;
			if (row.choice) {
				var seal = btn(paper,'wx-walk-keepsake','',function () { dispatch('wrap'); });
				seal.attr('title','佩戴' + row.mantle + (row.bearer ? ' · ' + row.bearer : ''));
				picture(seal,image('token',row.key),row.mark);
				line(seal,'wx-walk-sign',row.mark);
				line(seal,'wx-walk-fit-label',row.bearer ? '转赠披肩' : '佩上披肩');
			}
			line(paper,'wx-walk-subject',row.first ? row.trade + '有托' :
				(row.choice ? '第 ' + row.date + ' 日　' + (row.choice === 1 ? '得 ' + row.wage + ' 银' : '习得' + row.skill) : '听' + row.region + '人说'));
			line(paper,'wx-walk-prose',row.words);
			if (row.after) line(paper,'wx-walk-prose',row.after);
			if (row.aside) line(paper,'wx-walk-quote',row.aside);
			if (!row.after) line(paper,'wx-walk-use','「' + row.skill + '」' + row.use);
			if (row.first) {
				tip.text(row.help);
				main(row.work + ' · ' + row.pay + ' 银',function () { dispatch('work'); });
				main(row.teach + ' · 学艺',function () { dispatch('study'); });
			} else if (here && row.choice && !row.knows) {
				var early = book.today <= row.date;
				tip.text(early ? '今日已收工，明日起可回访求教。' :
					(book.money < row.fee ? '还差 ' + (row.fee - book.money) + ' 银学费。' : row.help));
				main('先行告辞',leave);
				main('学' + row.skill + ' · ' + row.fee + ' 银',function () { dispatch('study'); },early || book.money < row.fee);
			} else {
				tip.text(row.knows ? (mod ? '出了城，从江湖行记也能翻到这一页。' : '已学会这门手艺，可在路上休整时使用。') :
					row.choice ? '重回' + row.name + '可以求教，' + row.help :
					row.found ? '走到地图上的' + row.name + '，向' + row.trade + '打声招呼。' :
					row.asked ? row.help : (mod ? '去' + row.region + '，或带两件信物再到另一座城打听。' : '先在城镇下方打听当地风物。'));
				if (!here) locate(row);
				if (row.craft) main(row.knows ? '使一回' + row.skill : '请' + row.trade + '代劳',function () {
					book.note = ''; pick = 0; mode = 'craft'; render();
				});
				if (!actions.children().length) main('收起图志',leave);
			}
		}
		function resources() {
			assets.empty();
			var numbers = [book.money,book.food,book.meds,book.tools,book.ammo];
			var types = ['money','food','medicine','supplies','ammo'];
			var names = ['银两','口粮','伤药','器械','弹药'];
			for (var i = 0; i < numbers.length; i++) {
				var part = $('<span></span>').attr('title',names[i]).appendTo(assets);
				picture(part,'coui://gfx/ui/wx_icons/wx_asset_' + types[i] + '.png',names[i]);
				$('<strong></strong>').text(Math.floor(numbers[i]) + '').appendTo(part);
			}
		}
		function gather() {
			var past = book.ending, remote = !book.town, lesson = null, guests = [], chosen = null, i;
			title.text('六印合卷　·　一席江湖');
			sub.text(past ? '第 ' + book.lastday + ' 日　·　' + book.banquet + '故人宴' :
				(remote ? '进城后可邀故人赴席' : book.town + '　·　以茶代酒'));
			scene.css('background-image','url("' + image('scene','camp') + '")').attr('aria-label','六地故人共饮');
			for (i = 0; i < book.rows.length; ++i) {
				var r = book.rows[i];
				if (past === r.key) lesson = r;
				if (!r.knows && (!chosen || r.key === key)) chosen = r;
				if (r.hand && $.inArray(r.hand,guests) < 0) guests.push(r.hand);
			}
			var marks = line(paper, 'wx-walk-marks');
			function token(r) {
				var b = btn(marks,'wx-walk-token','',function () {
					if (busy) return;
					if (past || remote || r.knows) { key = r.key; back(); return; }
					key = r.key; render();
				});
				var canPick = !past && !remote && !r.knows;
				b.toggleClass('is-lit', (!past && chosen === r && !remote) || r === lesson);
				b.attr('title',r.name + ' · ' + (canPick ? '选学' + r.skill : '翻看旧事'));
				picture(b,image('token',r.key),r.mark);
				line(b,'wx-walk-caption',canPick ? r.skill : r.mark);
			}
			for (i = 0; i < book.rows.length; ++i) token(book.rows[i]);
			line(paper,'wx-walk-prose',past === 'cups' ?
				'老卒点过一遍人，忽然笑起来。“齐了。”班主一声醒板，这一路竟从头唱到了天明。临行时，车辕上多了一包行装。' :
				lesson ? lesson.trade + '把「' + lesson.mark + '」往你面前一推。“上回急着赶路，今日总得把这手' + lesson.skill + '学全了。”' :
				'六件信物在桌上排开。船老大看了看空座，照旧喊起那声“客满喽”。竹帘一掀，最后一位客人正好跨进门。');
			if (guests.length) line(paper,'wx-walk-quote','当年帮过忙的同伴　' + guests.join('、'));
			if (past || remote) {
				tip.text(!past ? '带信物进城，可补学一门手艺或请全队共饮。' :
					past === 'cups' ? '全队心情改善。' + (book.spare ? '休整未到日子时，还有一份行装可用。' : '故人备下的行装已用过。') :
					'席间传授　·　' + (lesson ? lesson.skill : '行路手艺'));
				main('翻回见闻',back);
			} else {
				tip.text(chosen ? '点上方信物选一门补学，或共饮使全队心情 +0.7、额外休整一次。只能选其一。' :
					'六门手艺已齐。共饮使全队心情 +0.7，休整未到日子时可额外使用一次手艺。');
				main('稍后再聚',back);
				if (chosen) main('补学' + chosen.skill + ' · 免费',function () { dispatch('gather',chosen.key); });
				main('举杯共饮',function () { dispatch('gather','cups'); });
			}
		}
		function render() {
			var selected = null, i;
			topics.empty(); actions.empty(); paper.empty().scrollTop(0);
			for (i = 0; i < book.rows.length; ++i) {
				var r = book.rows[i];
				if (r.key === key) selected = r;
				topic(r);
			}
			if (!selected) { leave(); return; }
			var current = selected;
			title.text(current.name + '　·　' + current.region + '风物');
			sub.text(path(current));
			var full = book.count === book.rows.length;
			rest.toggle(book.learned > 0 && !book.here && mode === 'read');
			count.toggle(!full).text('山河图志　' + book.count + ' / ' + book.rows.length);
			invite.toggle(full).text(mode === 'gather' ? '翻回图志' : (book.ending ? '六印 · 故人宴' : '六印合卷 · 赴席'));
			scene.css('background-image','url("' + image('scene',key) + '")').attr('aria-label',current.name);
			if (mode === 'gather') gather();
			else if (mode === 'wrap') tailor(current);
			else if (mode === 'craft') craft(current);
			else read(current);
			resources();
			var fallback = (book.town ? book.town + '　·　' : '') + '第 ' + book.today + ' 日　' +
				(book.ready > book.today ? '下次休整在第 ' + book.ready + ' 日' : '尚可休整一次') + '　已学 ' + book.learned + ' 门';
			if (full && !book.ending && mode === 'read')
				fallback = '信物已齐。' + (book.town ? '点左上「六印合卷」邀故人赴席。' : '进城后可邀六地故人赴席。');
			else if (book.spare) fallback += '　另有行装一份';
			notice.text(book.note || (current.first ? '做工后明日起仍可花银求教，直接学艺则免学费。' : fallback))
				.toggleClass('is-new',!!book.note);
		}
		render();
		cover.focus();
	}

	window.WX_Gazetteer = { gate:gate, show:show, rail:rail };
}());
