// Character costume fitting. Use the visible brushes recorded for this person;
// never swap their equipment, helmet, wounds or actual tier to show a future look.
(function () {
	var names = ['', '一重 · 素绣', '二重 · 铜章', '三重 · 金错'];
	function row(box, style, text) {
		return $('<div></div>').addClass(style).text(text).appendTo(box);
	}
	function btn(box, cls, text, command) {
		var b = $('<button type="button"></button>').text(text).addClass(cls).appendTo(box);
		if (command) b.on('click',command);
		return b;
	}
	function picture(b, key, alt) {
		return $('<img alt=""/>').attr('src','coui://gfx/ui/wx_regalia/wx_silk_' + key + '.png').attr('alt',alt || '').appendTo(b);
	}
	function member(sheet, idx) {
		var i;
		for (i = 0; i < sheet.options.length; ++i) if (sheet.options[i].slot === idx) return i;
		return -1;
	}
	function portrait(host, layers, sash) {
		var data = window.WX_PortraitAtlas, body = row(host,'wx-silk-bust',''), i, belt = false;
		var head = false, torso = false;
		function part(id) {
			var rec = data.parts[id];
			if (!rec) return;
			var image = data.textures[rec[0]];
			var layer = $('<i></i>').appendTo(body);
			function rem(pixel) { return (pixel / 10) + 'rem'; }
			layer.css({
				backgroundImage:'url("coui://gfx/' + image[0].slice(4) + '")',
				backgroundSize:rem(image[1])+' '+rem(image[2]), backgroundPosition:rem(-rec[1])+' '+rem(-rec[2]),
				left:rem(64+rec[3]), top:rem(82-rec[4]), width:rem(rec[5]), height:rem(rec[6])
			});
		}
		for (i = 0; i < layers.length; ++i) {
			var k = layers[i];
			if (!data.parts[k]) continue;
			if (i === 0) torso = true;
			if (k.indexOf('wx_head_') === 0) {
				head = true;
				if (sash) { part('wx_silk_' + sash); belt = true; }
			}
			part(k);
		}
		if (sash && !belt) part('wx_silk_' + sash);
		if (!head || !torso) {
			body.remove();
			return false;
		}
		return true;
	}
	function show(owner, selected) {
		var bro = owner.mWXState.brother, page = bro.regalia, who = owner.mWXCurrentEntityId;
		if (!page || !page.options.length) return;
		var index = Math.max(0,member(page,selected)), busy = false;
		var box = $('<div class="wx-popup wx-wash-dialog wx-ready-dialog wx-silk-dialog"></div>');
		row(box,'wx-ph',bro.name + ' · 武绦');
		var body = row(box,'wx-pb',''), nav = row(body,'wx-silk-nav','');
		var before = btn(nav,'wx-vb wx-vb2','〈 上一门',function () { change(-1); });
		var heading = row(nav,'wx-silk-title','');
		var after = btn(nav,'wx-vb wx-vb2','下一门 〉',function () { change(1); });
		var art = row(body,'wx-silk-scenery','');
		var samples = row(body,'wx-silk-samples','');
		var message = row(body,'wx-silk-detail','');
		var footer = row(box,'wx-pf','');
		btn(footer,'wx-vb wx-vb2','返回').attr('data-wx-close','1');
		var hide = btn(footer,'wx-vb wx-vb2','收起',function () { wear(-2); });
		var auto = btn(footer,'wx-vb wx-vb1','随功换绦',function () { wear(-1); });
		var use = btn(footer,'wx-vb wx-vb1','跟随此位',function () { wear(page.options[index].slot); });
		auto.attr('title','自动跟随重数最高的一门。重数相同，先看外功，再看内功。');
		use.attr('title','跟随这一功法位。换上别的功法也会换绦，卸下时暂时收起。');
		function wear(slot) {
			if (busy || page.locked || who !== owner.mWXCurrentEntityId) return;
			busy = true;
			footer.find('button').prop('disabled',true);
			SQ.call(owner.mDataSource.mSQHandle,'WX_wearSilk',[who,slot,page.options[index].id],function (res) {
				if ($.contains(document,box[0])) owner.wxCloseModal();
				if (owner.mWXCurrentEntityId === who) owner.wxApplyBackendState(res);
			});
		}
		function change(step) {
			if (busy) return;
			var total = page.options.length;
			index = (index+step+total)%total;
			var opt = page.options[index], tier = opt.tier, i;
			var pinned = page.mode === opt.slot, off = !page.canWear || page.locked;
			var state = page.mode === -2 ? '已收起' : page.mode === -1 ? '随功' : '跟随第 ' + (page.mode+1) + ' 位';
			var fixed = member(page,page.chosen);
			if (fixed >= 0) state += ' · ' + page.options[fixed].title;
			before.prop('disabled',total < 2); after.prop('disabled',total < 2);
			auto.prop('disabled',off || page.mode === -1);
			hide.prop('disabled',page.locked || page.mode === -2);
			use.prop('disabled',off || pinned).text(pinned ? '已跟随此位' : '跟随第 ' + (opt.slot+1) + ' 位');
			heading.text((index+1) + '/' + total + '　《' + opt.name + '》　' + opt.school + ' · ' + opt.title);
			art.empty(); samples.empty(); message.empty();
			for (i = 1; i <= 3; ++i) {
				var look = opt.key + '_' + i;
				var figure = row(art,'wx-silk-fit','');
				if (!page.preview || !portrait(figure,page.layers,look)) picture(figure,look,opt.title).addClass('wx-silk-alone');
				var strip = row(samples,'wx-silk-step','').toggleClass('is-current',i === tier);
				picture(strip,look, opt.title + ' · ' + names[i]);
				row(strip,'wx-silk-rank',names[i]);
				row(strip,'wx-silk-state',i === tier ? (opt.focus ? '正在佩戴' : '当前功力') : i < tier ? '已习得' : '试样');
			}
			var progress = tier === 3 ? '三重已成' : opt.fragment ? '残篇止于一重' :
				(opt.xp >= opt.goal ? '火候已足，查看突破条件' : '再积 ' + (opt.goal-opt.xp) + ' 点火候升重');
			row(message,'wx-silk-verse',opt.verse + '　' + progress);
			row(message,'wx-silk-mode',state + '　·　' + (page.locked ? '离战后可改佩' : page.canWear ?
				'升重时换新绦，只改外观。' : '这件外衣暂时不能系绦。'));
		}
		change(0);
		owner.wxOpenModal(box);
		if (window.WX_fitDialog) window.WX_fitDialog(box.parent());
	}
	function entry(owner, target, seal, slot) {
		var page = owner.mWXState.brother.regalia;
		if (!page || !page.options.length) return;
		var idx = member(page,seal ? page.chosen : slot);
		if (!seal && idx < 0) return;
		if (idx < 0) idx = Math.max(0,member(page,page.autoSlot));
		var item = page.options[idx];
		var b = $('<button type="button"></button>').addClass(seal ? 'wx-breath-knot wx-silk-knot' : 'wx-breath-entry wx-silk-entry');
		var title = '武绦 · ' + item.title + '　' + names[item.tier];
		b.attr('aria-label',title).attr('title',title + '。查看三重穿戴，选择跟随哪门功法。');
		picture(b,item.key+'_'+item.tier);
		if (seal) target.append(b);
		else {
			$('<span></span>').text('武绦 · ' + item.title).appendTo(b);
			$('<small></small>').text(item.focus ? '已系 · 试穿' : '试穿').appendTo(b);
			b.insertAfter(target.find('.wx-hd').first());
		}
		b.on('mousedown contextmenu',function (e) { e.stopPropagation(); e.preventDefault(); });
		b.on('click',function (e) {
			e.stopPropagation();
			show(owner,item.slot);
		});
	}
	window.WX_Regalia = { entry:entry, show:show, portrait:portrait };
}());
