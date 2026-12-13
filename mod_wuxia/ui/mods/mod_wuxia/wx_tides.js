// Native town dialogue, event sheet and map journal. Coherent / ES3.
(function () {
	var base = 'coui://gfx/ui/wx_tides/wx_tide_';
	function txt(host, style, words) {
		return $('<div></div>').addClass(style).text(words).appendTo(host);
	}
	function button(host, style, name, callback) {
		return $('<button type="button"></button>').addClass(style).text(name).appendTo(host).on('click',function (ev) {
			ev.stopPropagation();
			callback();
		});
	}
	function pic(host, path) {
		return $('<img alt=""/>').attr('src',path).appendTo(host);
	}
	function street(mod, sign) {
		var dlg = mod.mDialogContainer;
		if (!dlg || !dlg.length) return;
		var ground = dlg.find('.settlement-container:first');
		ground.find('.wx-tide-door, .wx-tide-crowd, .wx-tide-festive').remove();
		if (!sign || !ground.length) return;
		if (sign.image !== 'post') {
			pic(ground,base + 'plaza_' + sign.image + (sign.night ? '_night' : '') + '.png').addClass('wx-tide-crowd');
			if (sign.fair) {
				var hang = txt(ground,'wx-tide-festive','');
				pic(hang,base+'light_'+sign.image.slice(5)+'.png');
			}
		}
		var b = button(ground,'wx-street-caller wx-tide-door','',function () {
			if (dlg.find('.wx-post-cover, .wx-walk-cover').length) return;
			b.prop('disabled',true);
			SQ.call(mod.mSQHandle,'WX_tideBoard',[sign.site,'open'],function (sheet) {
				b.prop('disabled',false);
				if (sheet && sheet.ok && b.parent().length && mod.mDialogContainer === dlg) display(mod,sheet);
			});
		});
		b.toggleClass('wx-can-trade',!!sign.hot).attr('title',sign.tip).attr('aria-label',sign.label);
		pic(b,base + sign.image + (sign.night ? '_night' : '') + '.png');
		$('<span></span>').text(sign.label).appendTo(b);
	}

	function display(mod, sheet) {
		var busy = false, group = '', index = 0, flip = false, row = null, festival = null, played = false;
		var cover = $('<div class="wx-choice-cover wx-post-cover wx-tide-cover"></div>').appendTo(mod.mDialogContainer);
		var box = $('<div class="wx-journey wx-tide-board" role="dialog" aria-label="山河风信"></div>').appendTo(cover);
		var head = txt(box,'wx-jy-head','');
		pic(head,base + 'lamp.png').addClass('wx-jy-banner');
		txt(head,'wx-jy-title','山河风信');
		var sub = txt(head,'wx-jy-sub','');
		var exit = button(head,'wx-jy-close','',close).attr('title','离开').attr('aria-label','关闭');
		pic(exit,'coui://gfx/ui/skin/icon_cross.png');
		var tabs = txt(box,'wx-ls-tabs','');
		var live = button(tabs,'wx-ls-mode','',function () { choose('live',0); });
		var letters = button(tabs,'wx-ls-mode','',function () { choose('letters',0); });
		var past = button(tabs,'wx-ls-mode','',function () { choose('book',0); });
		var lamps = button(tabs,'wx-ls-mode','',function () { choose('lamps',0); });
		var works = button(tabs,'wx-ls-mode','',function () { choose('works',0); });
		var nav = txt(box,'wx-tide-nav','');
		var prev = button(nav,'wx-jy-btn','〈 前一桩',function () { choose(group,index-1); });
		var spot = txt(nav,'wx-tide-position','');
		var next = button(nav,'wx-jy-btn','下一桩 〉',function () { choose(group,index+1); });
		var body = txt(box,'wx-tide-body','');
		var left = txt(body,'wx-jy-panel wx-tide-picture','');
		var image = pic(left,base + 'post.png').addClass('wx-tide-paint');
		var under = txt(left,'wx-tide-under','');
		var right = txt(body,'wx-jy-panel wx-tide-sheet','');
		var page = txt(right,'wx-post-paper wx-tide-page','');
		var foot = txt(box,'wx-tide-foot','');
		var message = txt(foot,'wx-tide-news','');
		var mark = button(foot,'wx-jy-btn wx-tide-pin','记入行记',function () { act(group === 'lamps' ? 'hang' : group === 'works' ? 'leave' : 'pin'); });
		button(foot,'wx-jy-btn','收卷',close);
		cover.on('mousedown click mousewheel DOMMouseScroll',function (e) { e.stopPropagation(); });
		cover.on('keydown',function (e) {
			if (e.which === 27) { e.preventDefault(); e.stopPropagation(); close(); }
		});
		function close() {
			if (busy) return;
			if (festival) { returnToBook(); return; }
			cover.remove();
		}
		function act(pick, choice) {
			if (busy || !row) return;
			var tag = row.tag, args = [sheet.site,pick,row.id,row.start], i;
			if (choice) args = args.concat(choice);
			if (pick === 'study') tag = 'l_' + row.key;
			if (group === 'letters') args = [sheet.site,'claim',row.id,row.start,pick];
			busy = true;
			box.find('button').prop('disabled',true);
			SQ.call(mod.mSQHandle,'WX_tideBoard',args,function (data) {
				busy = false;
				if (!data || !data.ok || !cover.parent().length) { close(); return; }
				sheet = data;
				if (data.assets) mod.updateAssets(data.assets);
				street(mod,data.sign);
				box.find('button').prop('disabled',false);
				if (pick === 'study' && data.lamps.length) group = 'lamps';
				for (i = 0; i < sheet[group].length; i++) if (sheet[group][i].tag === tag) index = i;
				choose(group,index);
				message.text(data.message).attr('title',data.message);
			});
		}
		function choose(key, n) {
			if (busy) return;
			group = key;
			flip = false;
			var count = sheet[key].length, gifts = 0;
			$.each(sheet.letters,function (_,p) { gifts += p.start; });
			sub.text(sheet.place + '　·　第 ' + sheet.day + ' 日　·　百工帖 ' + sheet.stock + '/3');
			live.text('各地消息 (' + sheet.live.length + ')').toggleClass('is-active',group === 'live');
			letters.text('街坊托付 (' + gifts + ')').toggleClass('is-active',group === 'letters');
			past.text('故地重游 (' + sheet.book.length + '/6)').toggleClass('is-active',group === 'book');
			lamps.text('灯下悟招 (' + sheet.lamps.length + '/6)').toggleClass('is-active',group === 'lamps');
			var shops = 0;
			$.each(sheet.works,function (_,q) { if (q.localVisit) shops++; });
			works.text('走百工 (' + shops + ')').toggleClass('is-active',group === 'works');
			index = count ? (n + count) % count : 0;
			row = count ? sheet[key][index] : null;
			next.prop('disabled',count < 2); prev.prop('disabled',count < 2);
			refresh();
		}
		function returnToBook() {
			festival.remove();
			festival = null;
			box.show();
			cover.focus();
		}
		function night() {
			if (busy || festival || !sheet.book.length) return;
			if (!played) {
				played = true;
				SQ.call(mod.mSQHandle,'WX_tideSong',[sheet.site],function (ok) { if (!ok) played = false; });
			}
			box.hide();
			festival = txt(cover,'wx-journey wx-tide-night','').attr('role','dialog').attr('aria-label','万里同灯');
			var head = txt(festival,'wx-jy-head','');
			txt(head,'wx-jy-title','万里同灯');
			txt(head,'wx-jy-sub',sheet.place + '　·　' + sheet.book.length + ' 地重开集市');
			var closeNight = button(head,'wx-jy-close','',returnToBook).attr('aria-label','回灯架');
			pic(closeNight,'coui://gfx/ui/skin/icon_cross.png');
			var scene = txt(festival,'wx-tide-night-scene','');
			pic(scene,base+'homecoming.jpg');
			var panel = txt(festival,'wx-jy-panel wx-tide-night-tale','');
			var shelf = txt(panel,'wx-tide-night-places','');
			var title = txt(panel,'wx-tide-night-name','');
			var passage = txt(panel,'wx-tide-night-line','');
			var detail = txt(panel,'wx-tide-night-hand','');
			var selected = row ? row.key : sheet.book[0].key;
			function read(p, tile) {
				shelf.children().removeClass('is-lit');
				tile.addClass('is-lit');
				title.text(p.name + '　·　' + p.title);
				passage.text(p.text);
				var who = '';
				$.each(sheet.lamps,function (_,v) { if (v.key === p.key && v.past) who = '　　' + v.title + ' · ' + v.past; });
				detail.text(p.note + who).attr('title',p.note + who);
			}
			$.each(sheet.book,function (j,p) {
				var b = button(shelf,'wx-lamp-charm','',function () { read(p,b); });
				b.attr('aria-label',p.name).attr('title',p.name + ' · ' + p.title);
				pic(b,base+'light_'+p.key+'.png');
				if (j===0 || p.key === selected) read(p,b);
			});
			cover.focus();
		}
		function lesson() {
			var n = 0, m = 0, who, book, i, hands = sheet.readers, chosen;
			var front = row && row.pending;
			var shelf = row ? (row.name + '　·　' + row.title) : '六地灯会';
			spot.text((row ? (index+1) + '/' + sheet.lamps.length + '　' : '') + shelf).attr('title',shelf);
			image.attr('src',base + 'homecoming.jpg');
			var visit = button(left,'wx-jy-btn wx-tide-sing','看灯会 · 听《万里同灯》',night);
			visit.prop('disabled',!sheet.book.length).attr('title',sheet.book.length ? '看长卷，听灯会曲' : '帮过一座城，明日开集后再来');
			left.addClass('wx-tide-lamplight').removeClass('wx-tide-unfilled');
			var labels = txt(under,'wx-lamp-string','');
			$.each(sheet.lamps,function (j,v) {
				var b = button(labels,'wx-lamp-charm','',function () { choose('lamps',j); });
				b.attr('title',v.title + (v.current ? ' · 在练' : v.pending ? ' · 待练' : ' · 已悟'))
					.attr('aria-label',v.title).toggleClass('is-lit',j === index);
				pic(b,base+'light_'+v.key+'.png');
			});
			if (!row) {
				txt(under,'wx-tide-owner','百家灯火，照一程归路');
				txt(page,'wx-tide-heading','谁来掌灯');
				txt(page,'wx-tide-story','解急的第二天，到点起红灯的街市，向故人领一盏灯。每地的灯彩不同，藏在灯里的功夫也不同。');
				txt(page,'wx-tide-story','可以带一个后生去练，也可以交给阵前的老手。每回选一人一门功夫，打完一场再看他悟到了什么。');
				message.text('来回走几趟，灯架就热闹了。');
				return;
			}
			txt(page,'wx-tide-heading',row.title + '　·　' + row.school);
			txt(page,'wx-tide-story',row.verse);
			var cue = txt(page,'wx-lamp-rule',row.rule);
			if (row.past) cue.attr('title','上次悟招　' + row.past);
			var ledge = txt(under,'wx-lamp-stage','');
			pic(ledge,base + 'light_' + row.key + '.png').addClass('wx-lamp-large');
			var bust = txt(ledge,'wx-lamp-reader','');
			txt(under,'wx-tide-owner',row.shown ? '已挂在队旗旁' : '留在灯架上');
			mark.show().text(row.shown ? '摘下行灯' : '挂上行灯');
			message.text('只挂灯也可以。练功需选一位掌灯人。');
			if (!front) {
				ledge.addClass('is-alone');
				txt(page,'wx-tide-deed','悟招留名　' + row.past);
				txt(page,'wx-tide-story',row.line);
				message.text('这盏灯留作纪念。再赴当地的集会可以续一回灯油。');
				return;
			}
			if (!hands.length) {
				ledge.addClass('is-alone');
				txt(page,'wx-tide-explain','队里还没有合适的功法。选一门没练满的全本，外功要带上合手的兵器。');
				message.text('暂时不练也能把灯带上路。');
				return;
			}
			for (i=0; i<hands.length; ++i) if (hands[i].current) n=i;
			var personLine = txt(page,'wx-lamp-picker','');
			var bookLine = txt(page,'wx-lamp-picker','');
			function picker(line, fn) {
				button(line,'wx-jy-btn','〈',function () { fn(-1); });
				var value = txt(line,'wx-lamp-label','');
				button(line,'wx-jy-btn','〉',function () { fn(1); });
				return value;
			}
			var name = picker(personLine,function (s) { n = (n+s+hands.length)%hands.length; person(); });
			var manual = picker(bookLine,function (s) { m = (m+s+who.books.length)%who.books.length; volume(); });
			var receipt = txt(page,'wx-lamp-receipt','');
			var agree = button(page,'wx-jy-btn wx-lamp-agree','',function () { act('teach',[who.id,book.id]); });
			function person() {
				who = hands[n]; m=0;
				name.text(who.name + '　' + (n+1) + '/' + hands.length);
				personLine.find('button').prop('disabled',hands.length<2);
				bust.empty();
				ledge.toggleClass('is-alone',!window.WX_Regalia || !window.WX_Regalia.portrait(bust,who.layers,who.sash));
				for (i=0;i<who.books.length;++i) if (who.books[i].picked) m=i;
				volume();
			}
			function volume() {
				book = who.books[m];
				bookLine.find('button').prop('disabled',who.books.length<2);
				manual.text('《' + book.name + '》' + (m+1) + '/' + who.books.length);
				chosen = row.current && book.picked;
				agree.text(chosen ? '已交给此人' : '交给此人').prop('disabled',chosen);
				receipt.empty();
				pic(receipt,'coui://gfx/ui/wx_regalia/wx_silk_' + book.silk + '_' + book.rank + '.png');
				$('<span></span>').text('火候 ' + book.xp + '/' + book.next + '　悟招 +' + row.gain + ' 基础火候').appendTo(receipt);
				message.text(chosen ? who.name+'随队练功。打伤气血或护甲都算，战后看火候。' :
					'全队一次练一盏。换人换灯不耗灯油，出战时要带着这门功夫。');
			}
			person();
		}
		function workshop() {
			var path = 'coui://gfx/ui/wx_hinterland/', people = sheet.pupils, n = 0, i, selected;
			var ready = row.graduate, training = row.active, here = row.localVisit;
			var headline = row.place + '　·　' + row.work;
			var road = row.route ? '另寻同行　' + row.route : '还没打听到另一家同行';
			spot.text((index+1) + '/' + sheet.works.length + '　' + headline).attr('title',headline);
			left.addClass('wx-yard-picture');
			image.attr('src',path + 'wx_road_' + row.key + (sheet.sign.night ? '_night' : '') + '.jpg');
			var stage = txt(left,'wx-yard-stage','');
			if (row.art) pic(stage,path + row.art + '.png').addClass('wx-yard-house');
			pic(stage,path + 'wx_master_' + row.key + '.png').addClass('wx-yard-teacher');
			var figure = txt(stage,'wx-yard-student','');
			txt(under,'wx-tide-owner',row.mentor + '　·　' + row.lesson);
			var list = txt(under,'wx-yard-list','');
			$.each(sheet.works,function (j,q) {
				var b = button(list,'wx-lamp-charm','',function () { choose('works',j); });
				b.attr('title',q.title+'　'+q.place+'　'+q.work).attr('aria-label',q.title)
					.toggleClass('is-lit',j===index).toggleClass('in-town',q.localVisit);
				pic(b,path+'wx_master_'+q.key+'.png');
				$('<span></span>').text(q.title).appendTo(b);
			});
			var certified = row.craft && !training;
			txt(page,'wx-tide-heading',row.title + '　·　' + (training ? (ready ? '第二家' : '随队学艺') : certified ? '已出师' : '第一家'));
			txt(page,'wx-tide-story',certified ? row.close : row.story);
			txt(page,'wx-lamp-rule','遇上「' + row.use + '」，能带头' + row.benefit + '，省下工料。出师后能在同行处买' + row.item + '。');
			function show(person) {
				figure.empty();
				if (person && window.WX_Regalia) window.WX_Regalia.portrait(figure,person.layers,person.sash);
			}
			for (i=0;i<people.length;i++) if (people[i].id === (training ? row.pupil : row.craft)) n=i;
			selected = people[n];
			function option(action, title, info, enabled, args) {
				var line = txt(page,'wx-tide-action','');
				var b = button(line,'wx-jy-btn',title,function () { act(action,args); });
				b.prop('disabled',!enabled).attr('title',info);
				txt(line,'wx-tide-cost',info);
				return b;
			}
			if (training && selected) {
				show(selected);
				var before = selected.job ? '，学成后替换' + selected.job : '';
				txt(page,'wx-tide-deed',selected.name + '在' + row.intro + '跟师' + before);
				option('finish','向同行出师',ready ? '付 ' + row.fee + ' 两束脩' + (row.paid ? '' : '，银两不足') : road,ready && row.paid);
				option('invite','请师出山',sheet.stock ? '用一张百工帖，就在这里出师' : '有百工帖可就地出师，免束脩',sheet.stock>0);
				mark.text('辞别师父').show();
				message.text('跟师没有期限。辞别后可再拜师，已经学会的手艺照旧。');
				return;
			}
			if (certified) {
				show(selected);
				txt(page,'wx-tide-deed',row.master + '学成' + row.title + '。' + (here ? '同行留了一份货。' : '到开工的同行处进货。'));
				if (here) option('order','捎一包',row.item+' '+row.price+' 两　'+(row.blocked || '行里现货'),!row.blocked);
			}
			if (!here) {
				if (!certified) txt(page,'wx-tide-story',row.route ? '此地没有这门行当。去' + row.place + '，进城找「山河风信」走百工。' : '还没打听到开工的人家。走过新地方，再来翻手里的名册。');
				message.text(row.route || '路过城外的作坊，可看它教什么手艺。');
				return;
			}
			if (row.busy || !people.length) {
				message.text(row.busy ? row.busy + '。全队一次带一位学徒。' : '还没有能跟师的同伴。');
				return;
			}
			if (certified) {
				message.text('全队每 ' + row.days + ' 天可向同行捎一包货。' + (row.blocked || '也可再带一位学徒。'));
				if (people.length<2) return;
			}
			var line = txt(page,'wx-lamp-picker wx-yard-picker','');
			var title = txt(line,'wx-lamp-label','');
			button(line,'wx-jy-btn','〈',function () { pick(-1); }).prependTo(line);
			button(line,'wx-jy-btn','〉',function () { pick(1); });
			line.find('button').prop('disabled',people.length<2);
			var take = button(page,'wx-jy-btn wx-lamp-agree','跟师学艺',function () { act('enrol',[selected.id]); });
			function pick(step) {
				n = (n + step + people.length) % people.length;
				selected = people[n];
				show(selected);
				title.text(selected.name + '　' + (n+1) + '/' + people.length + (selected.job ? ' · '+selected.job : ''));
				take.prop('disabled',selected.known===row.key).text(selected.known===row.key ? '已学成 · 换人' : selected.job ? '改学' + row.title : '跟师学艺');
				if (selected.job && selected.known!==row.key) message.text('每人一门手艺。' + row.title + '出师时会替换' + selected.job + '。');
				else if (certified) message.text('全队每 ' + row.days + ' 天可捎一包。换人可再带一位徒弟。');
				else message.text('免费跟师。' + (row.route ? '去' + row.route + '，交 ' + row.fee + ' 两出师。' : '找另一座城的同行出师，或用百工帖请师出山。'));
			}
			pick(0);
		}
		function refresh() {
			var isBook = group === 'book', mail = group === 'letters';
			page.empty().scrollTop(0);
			left.children('.wx-tide-sing,.wx-yard-stage').remove();
			under.empty();
			mark.hide();
			message.text('').attr('title','');
			left.toggleClass('wx-tide-portrait',mail && !!row).toggleClass('wx-tide-unfilled',!row).removeClass('wx-tide-lamplight wx-yard-picture');
			if (group === 'works') { workshop(); return; }
			if (group === 'lamps') { lesson(); return; }
			if (!row) {
				spot.text(isBook ? '故地重游' : mail ? '街坊托付' : '城中无急事');
				image.attr('src',base + (mail ? 'letter' : isBook ? 'fish' : 'post') + '.png');
				txt(under,'wx-tide-owner',mail ? '取信不必回原处' : isBook ? '六地留念' : '留心城门旁的黄幡');
				txt(page,'wx-tide-heading',mail ? '尚无待领的谢礼' : isBook ? '旧事待续' : '此地风平浪静');
				txt(page,'wx-tide-story',mail ? '看委托时，价钱之外还有街坊的托付。挑一桩合手的，随主约一起办。办成后，进任一城镇来这里选一份回礼。' :
					isBook ? '替乡亲解一次急，隔日就能来这里翻看旧事。每一地都留两幅画，也记下出手的人。' :
					'路过新地方，先看看附近的集市。每隔几天会有新消息。见到黄幡是地方有急事，红灯亮起来，便是开集的好日子。');
				txt(page,'wx-tide-story',mail ? '托付落空，主约照付。缺人手时，领一张百工帖能解燃眉之急。' :
					'送货、施展旧手艺、请百工相助都能解急。来不及赶去，街坊也会自己想办法。');
				message.text('黄幡报急，红灯迎客。');
				return;
			}
			var caption = row.name + '　·　' + row.bearing;
			spot.text((index+1) + '/' + sheet[group].length + '　' + caption).attr('title',caption);
			var art = flip ? 'want_' + row.key : row.image;
			image.attr('src',mail ? 'coui://gfx/ui/events/wx_' + art + '.png' : base + art + '.jpg');
			txt(under,'wx-tide-owner',row.person + '　·　' + row.when);
			if (isBook) button(under,'wx-jy-btn',flip ? '看如今' : '看当初',function () { flip = !flip; refresh(); });
			else if (!mail) txt(under,'wx-tide-rate',row.deal);
			txt(page,'wx-tide-heading',flip ? row.deal.split('　')[0] : row.title);
			txt(page,'wx-tide-story',flip ? row.then : row.text);
			if (mail) txt(page,'wx-tide-deed',row.deal);
			if (row.note && !flip) txt(page,'wx-tide-explain',row.note);
			if (!mail && !isBook) mark.show().text(row.pin ? '取下书签' : '记入行记');
			var actions = txt(page,'wx-tide-actions','');
			$.each(row.options,function (_,pick) {
				var line = txt(actions,'wx-tide-action','');
				button(line,'wx-jy-btn',pick.title,function () { act(pick.id); })
					.prop('disabled',!(row.localVisit && pick.enabled)).attr('title',pick.info);
				txt(line,'wx-tide-cost',pick.info);
			});
			if (!mail && !row.options.length) {
				var artId = row.arch || '';
				if (artId) pic(page,'coui://gfx/ui/settlement_sprites/'+artId+'.png').addClass('wx-yard-signature');
			}
			var note = isBook ? '翻画可看这座城当初的模样。' : mail ? '在任一城里领一份回礼。不占委托名额。' :
				!row.localVisit ? '先到' + row.name + '，在街边找到' + row.person + '。' :
				row.phase === 'ask' ? '任选一法解急，明日开集。只在集市卖货不会动工。' :
				row.thanks ? '谢礼只领一次。' : row.phase === 'work' ? '明日开集，回城找' + row.person + '。'  : '集市开到' + row.when.replace('至','') + '。';
			message.text(note).attr('title',note);
		}
		choose(sheet.letters.length && (!sheet.live.length || !sheet.live[0].localVisit) ? 'letters' : 'live',0);
		cover.attr('tabindex','-1').focus();
	}

	function rail(list, q) {
		var row = txt(list,'wx-sqt-row wx-post-track wx-trade-rail wx-tide-track','');
		var badge = pic(row,base + 'letter.png'), pos = 0;
		var flip = button(row,'wx-route-next','',function () {
			pos = (pos + 1) % q.places.length;
			draw();
		});
		var name = txt(row,'wx-sqt-sect','');
		var place = txt(row,'wx-sqt-row-label','');
		var detail = txt(row,'wx-sqt-row-loc','');
		if (q.wxVow) {
			flip.hide();
			name.text(q.title);
			place.text(q.detail);
			detail.text(q.proof).attr('title',q.proof);
			row.attr('title',q.detail + '　' + q.proof);
			return;
		}
		function locate(id, source) {
			var h = window.WX_SectRPCHandle;
			if (!h) return;
			SQ.call(h,'WX_lookAtTide',[id,source],function (data) {
				if (data && !data.ok) {
					detail.text(data.note);
					window.WX_RefreshSectQuestTracker(h);
				}
			});
		}
		var go = button(row,'wx-sqt-look','看去处',function () {
			var target = q.places[pos];
			locate(target.id,target.yard ? 'yard' : false);
		});
		var source = button(row,'wx-sqt-look','看货源',function () { locate(q.places[pos].id,true); });
		button(row,'wx-sqt-look','回队伍',function () { locate(0,false); });
		function draw() {
			var p = q.places[pos];
			badge.attr('src',base + p.icon + '.png');
			flip.toggle(q.places.length > 1).text((pos+1) + '/' + q.places.length + ' 〉');
			name.text(p.title);
			go.toggle(!!p.id).text(p.yard ? '看师门' : '看去处');
			place.text(p.yard ? p.name : p.name + '　至 ' + p.until + ' 日').attr('title',p.name);
			detail.text(p.detail);
			source.toggle(!!p.buy).attr('title','货源　' + p.from);
			row.attr('title',p.hint + '。' + p.detail + '。点看去处只移动视野。');
		}
		draw();
	}

	// The illustration belongs to an ordinary task or price negotiation.
	// The native text, bullet points, payment buttons and result flow stay intact.
	function atDesk(screen, data) {
		var h = window.WX_SectRPCHandle;
		var sheet = screen.mContentContainer;
		if (!h || !sheet || !sheet.length) return;
		var ink = sheet.find('img[src*="wx_job_"]').first();
		var src = ink.attr('src') || '';
		var id = /wx_job_([a-z]+)\.png/.exec(src);
		if (!id && !src && data && data.length) {
			$.each(data,function (_,v) {
				if (v && typeof v.text === 'string') id = /wx_job_([a-z]+)\.png/.exec(v.text);
				if (id) return false;
			});
		}
		if (!id) return;
		var paper = txt(sheet,'wx-tide-contract','');
		function paint(choice) {
			if (!paper.parent().length) return;
			paper.empty();
			if (!choice || !choice.plans) { paper.remove(); return; }
			var label = txt(paper,'wx-tide-question',choice.name + ' · ' + choice.title);
			pic(label,base+'letter.png').prependTo(label);
			$.each(choice.plans,function (_,p) {
				var active = p.id === choice.picked;
				var b = button(paper,'wx-tide-option','',function () {
					if (active) return;
					paper.find('button').prop('disabled',true);
					SQ.call(h,'WX_choosePledge',[choice.key,choice.serial,p.id],paint);
				});
				b.toggleClass('is-signed',active).attr('aria-pressed',active ? 'true' : 'false');
				txt(b,'wx-tide-word',(active ? '已应 · ' : '') + p.title);
				txt(b,'wx-tide-rule',p.need);
			});
			txt(paper,'wx-tide-side','任选一项随主约办。成了可领谢礼，落空也照付酬银。');
		}
		SQ.call(h,'WX_choosePledge',[id[1]],paint);
	}
	window.WX_Tides = { street:street, rail:rail, atDesk:atDesk };
}());
