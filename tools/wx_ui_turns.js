// Local HUD contract. Load the player's JS in memory, never bundle it.
'use strict';
const assert=require('node:assert/strict');
const {execFileSync}=require('node:child_process');
module.exports=async function verifyTurns(ctx, jquery, hud, localData){
    const code=execFileSync('python',['-B','-c',
        "import zipfile,sys;z=zipfile.ZipFile(sys.argv[1]);sys.stdout.buffer.write(z.read(next(n for n in z.namelist() if n.endswith('/turnsequencebar_module.js'))))",
        localData],{windowsHide:true,encoding:'utf8'});
    const page=await ctx.newPage(), errors=[];
    page.on('pageerror',err=>errors.push(err.message));
    await page.route('https://wx.invalid/**',route=>route.fulfill({contentType:'image/svg+xml',
        body:'<svg xmlns="http://www.w3.org/2000/svg" width="1" height="1"/>'}));
    try {
        for(const content of [jquery,code,hud]) await page.addScriptTag({content});
        const results=await page.evaluate(async()=>{
            // Exercise the original DOM methods. Stub engine assets, tweening, tooltips and RPC only.
            window.Path={GFX:'https://wx.invalid/ui/',PROCEDURAL:'https://wx.invalid/procedural/'};
            window.Asset={IMAGE_SKILL_NOT_USABLE:'no.png'};
            window.ProgressbarValueIdentifier={};
            for(const row of ['ActionPoints','Fatigue']) for(const suffix of ['','Max','Label','Preview','MaxPreview']){
                const key=row+suffix;
                ProgressbarValueIdentifier[key]=key[0].toLowerCase()+key.slice(1);
            }
            $.fn.velocity=function(op){if(typeof op==='object') this.css(op);return this;};
            $.fn.bindTooltip=function(){return this;};
            const bar=Object.create(TacticalScreenTurnSequenceBarModule.prototype);
            const row=()=>{const p=$('<section/>').appendTo('body');return {
                Progressbar:$('<div/>').appendTo(p),ProgressbarPreview:$('<div/>').appendTo(p),
                ProgressbarLabel:$('<div/>').appendTo(p)
            };};
            bar.showStatsPanel=function(){};
            bar.mLeftStatsRows={ActionPoints:row(),Fatigue:row()};
            const readStats=()=>[...Object.values(bar.mLeftStatsRows).map(x=>x.ProgressbarLabel.text()),
                $('.wx-ap-marks span').length,$('.wx-ap-burst').length];
            const peak={actionPoints:13, actionPointsMax:13, wxPermanentAP:11, fatigue:24,fatigueMax:80};
            bar.updateStatsPanel(peak);
            const stats=[readStats()];
            bar.updateStatsPanel({actionPointsPreview:9,actionPointsMaxPreview:13,fatiguePreview:41,fatigueMaxPreview:80});
            stats.push(readStats());
            bar.updateStatsPanel({actionPoints:9,actionPointsMax:9,fatigue:7,fatigueMax:24});
            stats.push(readStats());
            bar.mSkillsContainer=$('<section/>').appendTo('body');
            const add=(i,entity=28)=>bar.addSkillToList({id:entity},{id:i,isUsable:true,imagePath:'test.png',
                wxAp:4,wxQi:12,wxLineage:'sword',wxAvailAp:3,wxAvailQi:9},i);
            const visible=()=>bar.mSkillsContainer.children('.l-skill').filter(function(){return $(this).css('display')!=='none';})
                .map(function(){return $(this).children('.skill').data('skill').skillId;}).get();
            for(let i=1;i<=9;i++) add(i);
            bar.showEntitySkillbar(true);
            const pages=[visible()], digits=$('.numeration-label').text();
            const cost=[$('.wx-tac-skill-cost.is-lack').length,$('.wx-qi-sub.is-lack').length];
            // External additions past the normal 9 must remain selectable.
            for(let i=10;i<=14;i++) add(i);
            bar.showEntitySkillbar(true);
            $('.wx-skill-page').trigger('click');
            pages.push(visible());
            $(document).trigger($.Event('keydown',{keyCode:219}));
            pages.push(visible());
            bar.selectSkill({id:13,select:true});
            pages.push(visible());
            bar.mSkillsContainer.empty();
            add(1,90);
            bar.showEntitySkillbar(true);
            pages.push(visible());
            const layer=bar.mEntitySliderContainer=$('<section/>').appendTo('body');
            // On a live client the first-slot tween sets img.data('newImage')
            // as src unconditionally. Even a slot marked for removal can finish
            // that tween. A queued procedural URL must not outlive its actor.
            const wait=ms=>new Promise(resolve=>setTimeout(resolve,ms));
            const requests=[];
            let awaiting=null;
            bar.notifyBackendQueryEntity=(id,cb)=>{
                requests.push(id);
                if(id===12){awaiting=cb;return;}
                if(id===11){cb(null);return;}
                cb({id,hitpoints:id===13?0:50,imagePath:'tacticalentity(3,'+id+',socket)'});
            };
            const make=(id=9,frame=null)=>{
                const slot=$('<div class="l-entity"><div class="image-layer"><img></div></div>').appendTo(layer);
                slot.data('entity',{id});
                const img=slot.find('img').data('placeholder',$('<div/>'));
                const paint=(n,key=frame)=>bar.updateEntityImage({id,wxPortraitFrame:key,imagePath:'tacticalentity('+n+','+id+',socket)'},slot);
                paint(1);
                return {img,slot,paint};
            };
            const live=make(), dying=make(), detached=make(), reused=make(), hidden=make();
            const zoom=make(10), gone=make(11), stale=make(12), noHP=make(13), removedZoom=make(14);
            for(const f of [live,dying,detached,reused,hidden,zoom,gone,stale,noHP,removedZoom]){f.paint(2);f.paint(3);}
            const first=live.img.attr('src');
            dying.slot.attr('in-removal',true);
            detached.slot.detach();
            reused.slot.data('entity',{id:19});
            bar.updateEntityImage({id:9,imagePathFoW:'hidden.png'},hidden.slot);
            zoom.img.data('is-scaling',true);
            removedZoom.img.data('is-scaling',true);
            await wait(130);
            const cache=[!!zoom.img.data('newImage'),!!removedZoom.img.data('newImage')];
            removedZoom.slot.attr('in-removal',true);
            zoom.img.data('is-scaling',false);
            removedZoom.img.data('is-scaling',false);
            stale.slot.attr('in-removal',true);
            if(awaiting)awaiting({id:12,hitpoints:50,imagePath:'tacticalentity(3,12,socket)'});
            await wait(120);
            const portraits=[live,dying,detached,reused,hidden,zoom,gone,stale,noHP,removedZoom]
                .map(f=>f.img.attr('src').split('/').pop());
            const seen=[];
            const coat='a|0+wx_travel_coat_1|5+wx_head_50', wound='e|0-wx_char_enemy_corpse_injured';
            let activeKey=coat;
            bar.notifyBackendQueryEntity=(id,cb)=>{
                seen.push(id);
                cb({id,hitpoints:30,imagePath:'tacticalentity(4,'+id+',socket)',wxPortraitFrame:activeKey});
            };
            const still=make(20,coat), hurt=make(21,coat), fog=make(22,coat), failed=make(23,coat);
            await wait(40);
            still.img.data('is-scaling',true);
            for(let tick=2;tick<=12;++tick)still.paint(tick);
            still.img.data('is-scaling',false);
            bar.updateEntityImage({id:22,imagePathFoW:'hidden.png'},fog.slot);
            const veil=fog.img.attr('src').split('/').pop();
            fog.paint(2);
            failed.img.trigger('error');
            failed.paint(2);
            await wait(140);
            activeKey=wound;
            hurt.paint(3,wound);
            await wait(135);
            hurt.paint(5,wound);
            await wait(125);
            const changes=[still,hurt,fog,failed].map(f=>f.img.attr('src').split('/').pop());
            return {stats,pages,digits,cost,first,portraits,veil,changes,seen,cache,requests,original:peak.fatigue};
        });
        assert.equal(results.original,24);
        assert.deepEqual(results.stats,[['13 / 11','内息 56 / 80',13,2],['9 / 11','内息 39 / 80',13,0],
            ['9 / 9','内息 17 / 24',9,0]]);
        const first=[1,2,3,4,5,6,7,8,9],second=[10,11,12,13,14];
        assert.deepEqual(results.pages,[first,second,first,second,[1]]);
        assert.equal(results.digits,'123456789');
        assert.deepEqual(results.cost,[9,9]);
        const base='tacticalentity(1,9,socket)';
        assert.ok(results.first.endsWith(base));
        assert.deepEqual(results.cache,[false,false]);
        assert.deepEqual(results.requests.slice().sort((a,b)=>a-b),[9,10,11,12,13]);
        assert.deepEqual(results.portraits,['tacticalentity(3,9,socket)',base,base,base,'hidden.png',
            'tacticalentity(3,10,socket)','tacticalentity(1,11,socket)','tacticalentity(1,12,socket)',
            'tacticalentity(1,13,socket)','tacticalentity(1,14,socket)']);
        assert.equal(results.veil,'hidden.png');
        assert.deepEqual(results.seen.slice().sort((a,b)=>a-b),[21,22,23]);
        assert.deepEqual(results.changes,['tacticalentity(1,20,socket)','tacticalentity(4,21,socket)',
            'tacticalentity(4,22,socket)','tacticalentity(4,23,socket)']);
        assert.deepEqual(errors,[]);
        console.log('Tactical UI: 9/11/13 AP, qi, 9 labels, foreign additions and 14 portrait transitions OK');
    } finally {await page.close();}
};
