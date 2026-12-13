// Uses the local client's jQuery and this checkout's actual ES3/CSS. No network,
// no user browser profile and no game campaign. Only the SQ RPC boundary is fake.
// Usage: node tools/wx_ui_qa.js path/to/data_001.dat [path/to/chromium]
'use strict';
const {chromium} = require('playwright');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {execFileSync} = require('node:child_process');
const root = path.resolve(__dirname, '..');
const ui = path.join(root,'mod_wuxia/ui/mods/mod_wuxia');
const out = path.join(root,'dist/wx_qa/wx_layout');
fs.mkdirSync(out,{recursive:true});
const jquery = execFileSync('python', ['-B','-c',
 "import zipfile,sys;sys.stdout.buffer.write(zipfile.ZipFile(sys.argv[1]).read('ui/extern/jquery-2.1.4.min.js'))",
 process.argv[2]], {windowsHide:true,encoding:'utf8'});
const read = name => fs.readFileSync(path.join(ui,name),'utf8').replaceAll('coui://gfx/','https://wx.invalid/gfx/');
// Serve only UI files referenced by the mod from the installed archive,
// in memory for this local browser process. Never extract them into the mod.
const basePaths=[...new Set(fs.readdirSync(ui).filter(n=>/\.(js|css)$/.test(n))
    .flatMap(n=>read(n).match(/gfx\/ui\/[\w.\/-]+\.png/g)||[]))];
const stock=JSON.parse(execFileSync('python',['-B','-c',
    "import base64,json,sys,zipfile;z=zipfile.ZipFile(sys.argv[1]);print(json.dumps({n:base64.b64encode(z.read(n)).decode() for n in sys.argv[2:] if n in z.namelist()}))",
    process.argv[2],...basePaths],{windowsHide:true,encoding:'utf8',maxBuffer:12*1024*1024}));
const sizes = [[1024,640],[1280,720],[1366,768],[1600,900],[1920,1080],[2560,1440],[3840,2160]];
// Exercise the actual result listener and base subtitle styling without
// redistributing any game UI code in the build or the stored screenshot.
const gameUI=name=>execFileSync('python',['-B','-c',
    "import sys,zipfile;sys.stdout.buffer.write(zipfile.ZipFile(sys.argv[1]).read(sys.argv[2]))",
    process.argv[2],name],{windowsHide:true,encoding:'utf8'}).replace(/\r/g,'');
async function resultsFixture(page,width) {
    const got=await page.evaluate(()=>{
        const dlg=$('<div class="ui-control dialog wx-qa-header"><div class="header"><div class="text-container"><div class="title has-sub-title"></div><div class="sub-title"></div></div></div><div class="tab-container"></div></div>')
            .css({position:'relative',width:Math.min(innerWidth,1024)+'px',height:'17rem'}).appendTo('.root-screen');
        dlg.findDialogSubTitle=()=>dlg.find('.sub-title');
        dlg.findDialogTitle=()=>dlg.find('.title');
        const subtitle=dlg.findDialogSubTitle().css({fontSize:'1.7rem'});
        const controller={mDialogContainer:dlg,mSwitchToLootButton:{enableButton(){}},mLeaveButton:{changeButtonText(){}}};
        const text='敌军在第三回合败退';
        function render(first,total=1,base=text){
            const row={title:'胜利',subTitle:base,result:'win',loot:true};
            if(first)row.wxHandoff={first,total};
            TacticalCombatResultScreen.prototype.onCombatInformation.call(controller,null,row);
        }
        function fits(){
            return subtitle[0].scrollHeight<=subtitle[0].clientHeight+1 &&
                subtitle[0].scrollWidth<=subtitle[0].clientWidth+1 &&
                subtitle[0].getBoundingClientRect().bottom<=dlg.find('.tab-container')[0].getBoundingClientRect().top;
        }
        render('沈青留破绽，白玉接招',2);
        render('沈青留破绽，白玉接招',2);
        const simple=subtitle.text(), single=subtitle.children().length===1 && fits();
        render('<i>沈青</i>留破绽，白玉接招');
        const safe=subtitle.find('i').length===0 && subtitle.text().includes('<i>');
        render('闻人三十六'.repeat(9)+'留破绽，白玉接招');
        const long=fits() && subtitle.text().startsWith(text) && subtitle.find('.wx-coop-result').attr('title').endsWith('白玉接招');
        render(null);
        const reset=subtitle.text()===text && !subtitle.children().length;
        render('沈青留破绽，白玉接招',2,'退'.repeat(55));
        const preserve=subtitle.text()==='退'.repeat(55);
        dlg.remove();
        return {simple,single,safe,long,reset,preserve};
    });
    assert.deepEqual(got,{simple:'敌军在第三回合败退　·　接招 2 次，首次由沈青留破绽，白玉接招',single:true,safe:true,long:true,reset:true,preserve:true},'result line '+width+' '+JSON.stringify(got));
}


function bridge() {
    window.sent=[];
    window.CharacterScreenPerksModule=function(){};
    window.CharacterScreenDatasource=function(){};
    window.prepareInfuseFixture=function(mode='slot'){
        const f=new CharacterScreenPerksModule(), ds=new CharacterScreenDatasource();
        f.mWXCurrentEntityId=28;
        f.mWXRoot=$('<div class="character-screen" style="position:absolute;inset:0"></div>').appendTo('.root-screen');
        f.mDataSource=ds;ds.mSQHandle=1;
        const id='wx_manual_qingfeng', book='ui/items/misc/wx_book_waigong_common.png';
        const t={manualID:id,rawName:'清风连环剑',tier:2,exp:350,slotIndex:1,unlocked:true,icon:book};
        const p={itemKind:'pill_infuse',name:'幽谷讹兽梦魇幻丹',stashIndex:3,stashKey:'core3',icon:'ui/items/misc/wx_core_esha.png',expAmount:260};
        const page={itemKind:'page',name:'清风连环剑',manualID:id,count:3,icon:book};
        const state={brother:{name:'沈青',slots:[null,t]},stashItems:[p],library:{items:[page]}};
        f.mWXState=state;f.mWXSelectedSlotIdx=1;
        window.wxPanel=f;
        const row={manualID:id,slotIndex:1,tier:2,exp:350,amount:10,confirm:true};
        const offers=[{...row,source:3,key:'core3',note:'',unused:250,ticket:'ticket3'},
            {...row,source:id,note:'同名印证 (+50%)',unused:50,count:3,need:3,ticket:'page3'}];
        window.wxQuotes=offers;
        if(mode==='page'){
            const lib=Object.create(wxLibrary.prototype);
            Object.assign(lib,{mState:state,mCurrentEntityId:28,mContainer:f.mWXRoot,mDataSource:ds});
            lib.openPageInfuseSlotModal(page);
        }else if(mode==='drop'){
            f.mWXMeridian=$('<div><div class="wx-mcol"></div><div class="wx-mcol" style="position:absolute;left:130px;top:90px;width:60px;height:60px"></div></div>').appendTo(f.mWXRoot);
            f.mWXDragPayload={kind:'pill_infuse',who:28,pill:p};f.wxEndDrag(155,120);
        }else if(mode==='quick'){
            const shelf=$('<div></div>').appendTo(f.mWXRoot);
            f.wxRenderPillSlots(shelf);shelf.find('.wx-vslot').eq(0).trigger('dblclick');
        }else f.wxOpenInfusePickerModal(t);
    };
    window.prepareBindFixture=function(){
        const lib=Object.create(wxLibrary.prototype), ds=new CharacterScreenDatasource();
        const root=$('<div class="character-screen" style="position:absolute;inset:0"></div>').appendTo('.root-screen');
        Object.assign(lib,{mCurrentEntityId:28,mContainer:root,mDataSource:ds});
        ds.mSQHandle=1;
        lib.triggerWildcardCraft({manualID:'zixia',name:'紫霞功',count:2});
    };
    window.preparePresetsFixture=function(locked=false,grace=false){
        const panel=new CharacterScreenPerksModule();
        panel.mWXCurrentEntityId=28;
        panel.mWXRoot=$('<div class="character-screen" style="position:absolute;inset:0"></div>').appendTo('.root-screen');
        panel.mDataSource=new CharacterScreenDatasource();
        panel.mDataSource.mSQHandle=1;
        const manuals=['太虚无极心法','天外飞仙剑诀','凌波微步','聚义令','太极真剑','万剑归宗','孤锋诀'];
        panel.mWXState={brother:{name:'沈青',battlePlan:{locked},loadoutPresets:[
            {saved:true,label:'常规江湖',manualNames:manuals,count:7,moveCount:4,token:'wx_a',useGrace:grace,removes:manuals},
            {saved:true,label:'破尸诛邪',warning:'第 3 穴的旧功法已无法识别。',token:'wx_b'},
            {saved:false,label:'猎妖攻坚',token:'wx_c'}
        ]}};
        panel.wxOpenPresetsModal();
        window.wxPanel=panel;
    };
    window.preparePartyFixture=function(){
    const p=new CharacterScreenPerksModule();
    window.wxPanel=p;
    p.mDataSource=new CharacterScreenDatasource();p.mDataSource.mSQHandle=1;
    p.mWXCurrentEntityId=28;p.mWXSelectedSlotIdx=1;p.mWXShelfMode='learned';
    p.mWXInspected=null;p.mWXCatFilter=null;p.mWXDragPayload=null;
    p.mContainer=$('<div class="perks-module" style="position:absolute;width:69.4rem;height:48.5rem;left:50%;top:50%;margin:-24.25rem 0 0 -34.7rem;background:#211d18"></div>').appendTo('.root-screen');
    p.wxBuildRootDOM(p.mContainer);
    const cats=['neigong','waigong','qinggong','henglian'];
    const samples=[
        ['tuna','粗浅吐纳',0,'火候 +40，含出招加成。'],
        ['jichujian','基础剑法',1,'火候 +40，已升重，含出招加成。'],
        ['jianbu','健步功',2,'火候 +28。'],
        ['tiebushan','铁布衫',3,'火候 +28。'],
        ['luohan','罗汉拳',1,'兵器不合，未得实战火候。'],
        ['xingqi','行气桩',0,'火候 +28。共用招式的加成归《粗浅吐纳》。'],
        ['gufeng','孤锋诀',3,'火候 +7，已到突破门槛。']
    ];
    const slots=samples.map(([key,name,cat,practice],i)=>({
        slotIndex:i,slotLabel:['主修内功','基础外功','轻功身法','横练杂学','进阶专精','自由槽','宗师自由槽'][i],
        allowedCategories:i<4?[cats[cat]]:i===4?['waigong','henglian']:cats,
        category:cats[cat],categoryLabel:['内功','外功','轻功','横练杂学'][cat],unlocked:true,
        practice,manualID:'wx_manual_'+key,rawName:name,name,tier:2,tierLabel:'二重',exp:i===1?12:33,
        quality:'common',qualityLabel:'大路货',expNeeded:180,icon:'ui/perks/wx_manual_'+key+'.png',
        matchesWeapon:i!==4,weaponLabel:i===4?'拳套':i===1?'剑':'',equippedSlotIndex:i,
        description:'入门时先求站稳脚跟，沉肩松腕，出招见隙再进。'+(i===4?'功法须有相合的兵器，出手时才有加成。':''),
        levelSummaries:[1,2,3].map(l=>({tier:l,title:['','一重','二重','三重'][l],text:'气贯周身，临阵时能够收势调息。'}))
    }));
    p.mWXState={ok:true,brother:{entityId:28,name:'沈青',mainElementLabel:'平和',actionPointsMax:9,slots,
        lastPracticeBase:28,lastHandoffs:['同伴接招 1 次。你让山贼露出破绽，白玉紧跟着击中了对方。','接应同伴 1 次。白玉破了山贼的架势，你趁势命中。'],activeMoves:[],aggSummaryTags:['身法 +12','回气 +3','内息 +15'],learnedManuals:slots,
        battlePlan:{slots:4,fixed:4,total:8,limit:9,token:'roster',locked:false}},stashItems:[],library:{items:[]}};
    p.wxRenderAll();
};
window.prepareMovesFixture=function(locked=false){
        const ids=['sword_dugu','sword_feixian','sword_qinggang','sword_taiji','sword_tianwai','sword_wanjian',
            'sword_zhenwu','qinggong_shuishang','neigong_guiyuan','sword_counter','qinggong_lingbo','rally_command'];
        const names=['独孤破剑式','天河落星剑','青釭透甲剑','太极云剑','天外一剑','万剑归宗',
            '真武剑诀','水上漂','归元行气','回锋架势','凌波御风步','聚义号令'];
        const moves=ids.map((key,i)=>({id:'actives.wx_'+key,icon:'ui/skills/wx_'+key+'.png',name:names[i],
            ap:[5,5,5,4,7,7,6,3,4,4,3,4][i],qi:[20,22,19,16,31,35,27,16,0,18,13,22][i],
            prepared:[0,7,8,11].includes(i),optional:true,weaponOk:true}));
        for(const name of ['机关','药散']) moves.push({prepared:true,optional:false,name});
        const panel=new CharacterScreenPerksModule();
        panel.mWXCurrentEntityId=28;
        panel.mWXRoot=$('<div class="character-screen" style="position:absolute;inset:0"></div>').appendTo('.root-screen');
        panel.mWXPassives=$('<div class="wx-pas"></div>').appendTo(panel.mWXRoot);
        panel.mDataSource={mSQHandle:1};
        panel.mWXState={brother:{name:'沈青',activeMoves:moves,battlePlan:{slots:4,fixed:5,total:17,limit:9,token:'roster',locked}}};
        panel.wxRenderMovesAndPassives();
        panel.mWXPassives.find('.wx-ready-toggle').click();
    };
    const books=Array.from({length:7},(_,i)=>({name:['吐纳功','基础剑式','踏雪无痕','铁布衫','聚义令','归元诀','青城十三式'][i],
        localStyle:i===1,tier:i%2+1,exp:47,need:120,ticket:'pick'+i,winExp:60,studyExp:85,gateHint:''}));
    const students=Array.from({length:20},(_,i)=>({name:i===0?'跑堂阿九':'走镖人 · '+(i+1),chance:i===0?0:75,books}));
    const sect={id:'mountain',name:'青城',isAtSanctum:true,isSeatedInTown:true,discovered:true,statusLabel:"相识",vendettaRel:-35,region:'reg_mountains',
        regionLabel:'巴山蜀水',alignmentLabel:'正派',relation:46,description:'山腰有观，练剑者常在晨钟时分齐聚石阶。'.repeat(6),
        shopManuals:[],manuals:[],sparCd:0,empCd:0,questInfo:{active:true,pageSerial:4,canComplete:true,
        label:'挑选两张残页',pageChoices:[{id:'gun',name:'八宝亮寅枪',quality:'绝学',count:4,need:5,rare:true},
            {id:'bow',name:'白马连珠羽箭谱',quality:'门派上乘',count:7,need:3},
            ...Array.from({length:40},(_,i)=>({id:'b'+i,name:'青城剑式第'+i+'卷',count:6,need:3}))]}};
    const venue={ok:true,sects:[sect],sanctumSectID:sect.id,inSanctum:true,inTown:false,money:4000,
        sanctumName:('青城山门与沿江巡守客栈').repeat(6),region:'reg_mountains',regions:[],rosterCount:20,rosterMax:20};
    const forge={ok:true,inWorkshop:true,stashSpaceUsed:12,stashSpaceMax:63,totalFormulaCount:65,money:1200,formulas:[],ingredients:[],mastery:{},forge:{
        catalystFound:true,catalystTotal:3,quenchCatalysts:[
            {id:'none',name:'清泉守正',short:'无引',available:true,lockAvailable:true,mats:'赤炎妖禽翎',lockMats:'赤炎妖禽翎、赤炎妖禽翎',signature:'red',lockSignature:'red2'},
            {id:'flame',name:'地肺赤火引',short:'赤阳淬',available:true,lockAvailable:true,mats:'赤炎妖禽翎',
            matName:'赤炎妖禽翎',lockMatName:'赤炎妖禽翎',lockMats:'赤炎妖禽翎、赤炎妖禽翎',signature:'fire2',lockSignature:'fire3'}],
        items:[{uid:'st:0',name:'玄铁剑',baseName:'玄铁剑',ownerLabel:'战团行囊',grade:2,gradeTitle:'百炼',perfectionPct:86,
            icon:'ui/items/weapons/wx_beast_sword.png',silverCost:350,lockCost:525,ticket:'quoted',
            statRows:[{label:'耐久',cur:64,range:'60 ～ 80'}],description:'百炼青锋，刃口见寒。'}]}};
    window.pending=[];
    window.brewed=(cost,ticket)=>({ok:true,curPot:3,silverCost:cost,gradeChances:[40,42,18],
        baseYield:2,tribulationPct:26,doubleChance:30,ticket,relation:'两极相克',ranges:[[92,106],[114,130],[136,155]]});
    forge.ingredients=['鹿角','蛛丝'].map((name,i)=>({name,icon:'ui/wx_icons/wx_glyph_herb_cabinet.png',
        key:i?'silk':'horn',nature:i?'yin':'yang',natureColor:'#eef',natureShort:i?'阴':'阳',natureName:i?'玄阴':'赤阳',
        potency:1,kind:'trophy',totalCount:4,description:name,cabinetCount:3,stashCount:1}));
    forge.formulas=[{id:'f_jinchuang',name:'金疮药',description:'疗治外伤。',qualityLabel:'常用',
        subLabel:'外用',icon:'ui/wx_icons/wx_glyph_cauldron.png',category:'heal',formulaNote:'取生机或赤阳主药调和。',
        baseYield:2,junNatures:['vital','yang'],minJunPotency:1,junNatureText:'生机/赤阳',minAuxCount:1,
        autoPick:['horn','silk',''],silverCost:80,hasAutoIngredients:true,canAutoBrew:true,targetPotency:2,
        byFire:{balanced:{cost:80,ready:true,ingredients:true},fierce:{cost:96,ready:true,ingredients:true},
            gentle:{cost:72,ready:true,ingredients:true}}}];
    window.SQ={call(handle,op,args,done) {
        if(op==='onWXLibraryCraft'&&args[4]===null) return done({needsWildcardConfirm:true,preview:{
            manualName:'紫霞功',ownPages:2,missingPages:1,spareNeeded:2,qualityLabel:'门派上乘',
            candidates:[{manualID:'guard',name:'威远护镖枪',count:4,need:3},{manualID:'qingfeng',name:'清风连环剑',count:2,need:3},
                        {manualID:'guiyuan',name:'归元诀',count:3,need:3}]
        }});
        if(op==='onWXGetInfusionAmounts') return pending.push({args,done});
        if(op==='onWXAlchemyPreview') return pending.push({args,done});
        if(op==='onWXAlchemyBrew') {sent.push([op,args]);return done({ok:false,reason:'报价已更新'});}
        if(op==='WX_queryLessons') return done({ok:true,students,skipped:2,winRelation:15,studyRelation:10});
        if(op==='onWXCasinoAction' && args[0]==='refresh') return done({ok:true,money:1230,game:null,tables:[{ID:"dice",Name:"行令",Rule:"行令"}]});
        if(op==='onWXGetSectRelations') return done(venue);
        if(op==='onWXGetAlchemyState') return done(forge);
        if(op==='onWXGetActiveSectQuests') return done({ok:true,quests:[]});
        sent.push([op,args]);
        if(op==='onWXApplyPreset'&&!args[2]) return done({ok:false,needsConfirm:true,penaltyDays:4});
    }};
    window.venue=venue;
    window.sect=sect;
    window.WX_SectRPCHandle=1;
}
async function main(){
    const executablePath=process.argv[3] ? path.resolve(process.argv[3]) : undefined;
    process.argv[2]=path.resolve(process.argv[2]);
    // Some Windows Chromium builds write debug.log to the working directory.
    process.chdir(out);
    const browser=await chromium.launch({headless:true,executablePath,
        args:['--log-file='+path.join(out,'wx_chromium.log')]});
    try {
        const ctx=await browser.newContext({serviceWorkers:'block'});
        await ctx.route('**/*',route=>{
            const url=new URL(route.request().url());
            const base=path.resolve(root,'mod_wuxia/gfx')+path.sep;
            const file=path.resolve(root,'mod_wuxia',url.pathname.slice(1));
            if(url.hostname==='wx.invalid'&&file.startsWith(base)&&/\.(png|jpe?g)$/i.test(file)&&fs.existsSync(file))return route.fulfill({path:file});
            const key=url.pathname.slice(1);
            if(url.hostname==='wx.invalid' && Object.prototype.hasOwnProperty.call(stock,key)){
                return route.fulfill({body:Buffer.from(stock[key],'base64'),contentType:'image/png'});
            }
            return route.abort();
        });
        await require('./wx_ui_turns')(ctx,jquery,read('tactical_hud_wuxia.js'),process.argv[2]);
        const page=await ctx.newPage(), errors=[];
        page.on('pageerror',err=>errors.push(err.message));
        page.setDefaultTimeout(3600);
        await page.setContent('<!doctype html><meta charset="utf-8"><style>*{box-sizing:border-box}html{font-size:10px}html,body,.root-screen{width:100%;height:100%;margin:0;position:relative;overflow:hidden;background:#343128}body,button{font:1.4rem "Microsoft YaHei",sans-serif}</style><div class="root-screen"></div>');
        await page.addScriptTag({content:jquery});
        await page.evaluate(bridge);
        await page.addStyleTag({content:gameUI('ui/controls/dialog.css').replaceAll('.ui-control.dialog','.wx-qa-header.ui-control.dialog')});
        await page.addScriptTag({content:gameUI('ui/screens/tactical/modules/tactical_combat_result_screen/tactical_combat_result_screen_identifiers.js')});
        await page.addScriptTag({content:gameUI('ui/screens/tactical/tactical_combat_result_screen.js')});
        for(const mod of ['mod_wuxia','wx_global_theme','wx_alchemy_ui','wx_gambling_ui','wx_showcase_fx'])
            await page.addStyleTag({content:read(mod+'.css')});
        await page.addStyleTag({content:'*{transition:none!important;animation:none!important}'});
        for(const mod of ['wx_showcase_fx','wx_ui_global_overhaul','wx_alchemy_ui','wx_gambling_ui','character_screen_wuxia_module']) {
            let js=read(mod+'.js');
            if(mod==='wx_ui_global_overhaul') js=js.replace('window.WX_fitDialog =','window.qa={lesson:wxChooseLesson,pages:wxSubmitSectQuest,scene:wxRenderSanctumSceneDOM}; window.WX_fitDialog =');
            if(mod==='character_screen_wuxia_module') js=js.replace('var CharacterScreenWuxiaLibraryModule = function','var CharacterScreenWuxiaLibraryModule = window.wxLibrary = function');
            await page.addScriptTag({content:js});
        }
        assert.deepEqual(errors,[]);
        const reset=async()=>page.evaluate(()=>{// Synthetic fixture teardown, e.g. do not leave a previous dialog's ESC handler bound.
            $(document).off('.wxSectModal .wxSanctumModal .wxAlcModal .wxCasinoModal');
            $('.root-screen').empty();sent.length=0;pending.length=0;});
        const click=async text=>page.getByRole('button',{name:text,exact:true}).click();
        const shot=async name=>{
            await page.evaluate(()=>Promise.all([...document.images].map(img=>img.decode().catch(()=>{}))));
            return page.screenshot({path:path.join(out,'wx_'+name+'.png')});
        };
        const data=[];
        for (const [width,height] of sizes){
            await page.setViewportSize({width,height});
            await resultsFixture(page,width);
            await reset();
            await page.evaluate(()=>preparePartyFixture());
            const detail=page.locator('.wx-panel .wx-insp-body');
            for(const [i,piece] of [[1,'已升重'],[5,'共用招式的加成归《粗浅吐纳》'],[4,'兵器不合，未得实战火候']]){
                await page.locator('.wx-panel [data-slot-idx="'+i+'"]').first().click();
                assert.ok((await detail.textContent()).includes(piece),'practice text '+i);
            }
            assert.equal(await page.locator('.wx-panel [data-slot-idx]').count(),7);
            for(const op of ['open-infuse','unequip']){
                const action=page.locator('.wx-panel [data-sact="'+op+'"]');
                const b=await action.boundingBox();
                assert.ok(b&&b.y+b.height<=height&&b.x+b.width<=width,'unreachable '+op);
                await action.click({trial:true});
            }
            if(width===1024)await shot('party');
            const journal=await page.evaluate(()=>{
                const p=window.wxPanel, a=p.mWXState.brother;
                a.hasConflict=true;
                a.hasScatterWeakness=true; a.scatterDays=4; a.internalSeverity=2;
                a.tempInjuryNames=['伤一','伤二','伤三']; a.permScars=2;
                a.pendingWashChances=2;
                a.aggSummaryTags.push('身法转双防 18%','额外穿甲 25%');
                a.buildDiagnostics=[{level:'warn',short:'外功不符',detail:'未装备合适兵器。'},
                    {level:'info',short:'辅内折半',detail:'第二门内功回气折半。'}];
                a.activeMoves=Array.from({length:14},(_,i)=>({id:'test'+i,weaponOk:i!==5,prepared:i<9,optional:i>1,
                    icon:a.slots[i%7].icon,name:'招式'+i,ap:4,qi:16}));
                a.battlePlan.total=17;
                p.wxRenderAll();
                const left=p.mWXHeader.find('[data-wx=heal-ext]')[0].getBoundingClientRect();
                const right=p.mWXHeader.find('[data-wx=open-presets]')[0].getBoundingClientRect();
                return {over:Math.ceil(left.right-right.left),cropped:p.mWXPassives[0].scrollWidth-p.mWXPassives[0].clientWidth};
            });
            if(width===1024){await shot('injuries');console.log('Panel stress',journal);}
            assert.ok(journal.over<0 && journal.cropped===0,'panel overlap '+JSON.stringify(journal));
            const shortcuts=page.locator('.wx-panel .wx-head button');
            assert.equal(await shortcuts.count(),7);
            for (let j=0;j<7;++j)await shortcuts.nth(j).click({trial:true});
            const moves=page.locator('.wx-panel .wx-pas .wx-mv-ico');
            assert.equal(await moves.count(),9);
            await moves.last().click({trial:true});
            const toggle=page.locator('.wx-panel .wx-review-toggle');
            assert.equal(await toggle.textContent(),'注意 1');
            await toggle.click();
            const explanation=await detail.textContent();
            for(const key of ['未装备合适兵器','常驻功效','上次参战','基础火候 28','同伴接招 1 次','接应同伴 1 次','共用招式','全部招式','候补　招式13'])
                assert.ok(explanation.includes(key),'missing '+key);
            assert.ok(await detail.evaluate(el=>el.scrollHeight>el.clientHeight&&el.scrollWidth<=el.clientWidth));
            if(width===1024)await shot('review');
            for(const [label,heading] of [['战后','上次参战'],['招式','全部招式']]){
                await page.locator('.wx-panel .wx-review-jump').filter({hasText:label}).click();
                const target=detail.locator('.wx-review-heading').filter({hasText:heading});
                const y=(await target.boundingBox()).y-(await detail.boundingBox()).y;
                assert.ok(y>=0 && y<10,heading+' scroll '+y);
                if(width===1024 && label==='战后')await shot('practice');
            }
            await page.locator('.wx-panel .wx-review-move').last().click();
            assert.ok((await detail.textContent()).includes('招式13'));
            await toggle.click();
            await page.getByText('返回功法',{exact:true}).click();
            assert.ok((await detail.textContent()).includes('兵器不合'));
            await page.evaluate(()=>Promise.all([...document.images].map(img=>img.decode().catch(()=>{}))));
            assert.deepEqual(await page.evaluate(()=>[...document.images].filter(img=>!img.naturalWidth).map(img=>img.src)),[]);
            await page.evaluate(()=>{
                const b=wxPanel.mWXState.brother;
                b.lastPracticeBase=0;
                b.lastHandoffs=[];
                b.learnedManuals.forEach(m=>m.practice='未交手便撤退，未得实战火候。');
                wxPanel.wxRenderPracticeReview();
            });
            const retreat=await detail.textContent();
            assert.equal(retreat.split('未交手').length-1,1);
            assert.ok(!retreat.includes('基础火候')&&!retreat.includes('接应同伴'));
            data.push({width,height,panel:'party',slots:7,reviewMoves:14,shortcuts:7});
            await reset();
            for (const panel of ['sect','sanctum','gmb','alc','workshop','cauldron','ready','preset','infuse','bind']){
                await reset();
                const info=await page.evaluate(panel=>{
                    const root=$('.root-screen');
                    if(panel==='ready') prepareMovesFixture();
                if(panel==='preset') preparePresetsFixture();
                if(panel==='infuse') prepareInfuseFixture();
                if(panel==='bind') prepareBindFixture();
                    if(panel==='sect') WX_OpenSectDirectory(1,null,'sanctum');
                    if(panel==='sanctum') qa.scene(venue);
                    if(panel==='gmb') WX_OpenCasinoModal(null,1,'dice');
                    if(panel==='alc'){
                        const backdrop=$('<div class="wx-alc-backdrop"><div class="wx-alc-dialog"></div></div>').appendTo(root);
                        WX_fitDialog(backdrop);
                    }
                    if(panel==='workshop') WX_OpenAlchemyCauldron(1,null,null,0,'reforge');
                if(panel==='cauldron') WX_OpenAlchemyCauldron(1,null,null,0,'cauldron');
                    const el=root.find('.wx-'+(panel==='workshop'||panel==='cauldron'?'alc':panel)+'-dialog')[0];
                    if(!el) throw Error('No dialog '+panel+' '+root.text().slice(0,80));
                    const b=el.getBoundingClientRect();
                    return {x:b.left,y:b.top,right:b.right,bottom:b.bottom,w:b.width,h:b.height,overflow:el.scrollWidth-el.clientWidth};
                },panel);
                assert.ok(info.x>=0&&info.y>=0&&info.right<=width&&info.bottom<=height&&info.h>400,JSON.stringify({width,height,panel,info}));
                data.push({width,height,panel,...info});
                if(panel==='bind'){
                assert.equal(await page.locator('.wx-bind-row').count(),3);
                if(width===1024||width===1366||width===1920){
                    await click('归元诀 加一张');
                    assert.ok((await page.locator('[data-donor=guiyuan]').textContent()).includes('本可成册'));
                    assert.ok(await page.getByRole('button',{name:'核对用页'}).isDisabled());
                    await click('威远护镖枪 加一张');
                    assert.ok(await page.getByRole('button',{name:'清风连环剑 加一张'}).isDisabled());
                    if(width===1024) await shot('bind');
                    await click('核对用页');
                    assert.equal(await page.locator('.wx-bind-row:visible').count(),2);
                    assert.equal(await page.evaluate(()=>sent.length),0);
                    await click('重选');
                    await click('归元诀 减一张');
                    await click('清风连环剑 加一张');
                    await click('核对用页');
                    await click('确认装帧');
                    await page.evaluate(()=>$('.wx-bind-dialog .wx-vb1').click());
                    assert.deepEqual(await page.evaluate(()=>sent),[['onWXLibraryCraft',[28,'zixia',true,2,[['guard',4,1],['qingfeng',2,1]]]]]);
                    await page.keyboard.press('Escape');await reset();
                    await page.evaluate(()=>prepareBindFixture());
                    await click('威远护镖枪 加一张');await click('取消');
                    assert.equal(await page.evaluate(()=>sent.length),0);
                }
                await page.keyboard.press('Escape');
            }
            if(panel==='infuse'){
                const preview=async(mode)=>{
                    const args=await page.evaluate(()=>pending[0].args);
                    assert.deepEqual(args,mode==='page'?[28,-1,'','wx_manual_qingfeng']:[28,1,'wx_manual_qingfeng',mode==='slot'?null:3]);
                    await page.evaluate(mode=>pending.shift().done(mode==='page'?[wxQuotes[1]]:mode==='slot'?wxQuotes:[wxQuotes[0]]),mode);
                };
                const rows=page.locator('.wx-infuse-row');
                assert.equal(await rows.count(),0);
                await preview('slot');
                assert.equal(await rows.count(),2);
                assert.ok((await rows.last().textContent()).includes('溢出 50 点'));
                if(width===1024)await shot('infuse');
                if(width===1024||width===1366||width===1920){
                    await rows.last().click();
                    assert.equal(await page.evaluate(()=>sent.length),0);
                    assert.ok((await page.locator('.wx-infuse-tip').textContent()).includes('还差 1 张'));
                    if(width===1024) await shot('infuse_confirm');
                    const ok=page.getByRole('button',{name:'确认灌注'});
                    const b=await ok.boundingBox();assert.ok(b.y>0&&b.y+b.height<=height,'confirm visible');
                    const frame=await page.locator('.wx-infuse-dialog').boundingBox();
                    assert.ok(Math.abs(frame.y+frame.height/2-height/2)<1,'recenter confirmation');
                    await ok.click();
                    await page.evaluate(()=>$('.wx-infuse-dialog .wx-vb1').click());
                    assert.deepEqual(await page.evaluate(()=>sent),[['onWXInfuseLibraryPage',[28,'wx_manual_qingfeng',1,'page3',true]]]);
                    for(const mode of ['page','drop','quick','stale','closed','late']){
                        await page.keyboard.press('Escape');await reset();
                        await page.evaluate(mode=>prepareInfuseFixture(mode),mode);
                        if(mode==='closed')await page.keyboard.press('Escape');
                        if(mode==='late')await page.evaluate(()=>wxPanel.mWXCurrentEntityId=29);
                        if(mode==='stale')await page.evaluate(()=>{wxQuotes[0].key='moved';wxQuotes[1].count--;});
                        await preview(['stale','closed','late'].includes(mode)?'slot':mode);
                        if(mode==='page')await rows.first().click();
                        if(mode==='drop'||mode==='quick'){
                            await ok.click();
                            assert.deepEqual(await page.evaluate(()=>sent),[['onWXInfusePill',[28,3,1,'ticket3',true]]]);
                        }else{
                            if(mode==='page')await click('取消');
                            assert.equal(await rows.count(),0);
                            assert.equal(await page.evaluate(()=>sent.length),0);
                        }
                    }
                }
                await page.keyboard.press('Escape');
            }
            if(panel==='preset'){
                const store=page.locator('[data-preset-save]'), load=page.locator('[data-preset-apply]');
                assert.equal(await store.count(),3);
                assert.ok(await load.nth(1).isDisabled()&&await load.nth(2).isDisabled());
                assert.ok(await page.evaluate(()=>$('.wx-preset-row').toArray().every(
                    el=>el.scrollWidth<=el.clientWidth+1&&el.scrollHeight<=el.clientHeight+1)));
                if(width===1024) await shot('preset');
                if(width===1024||width===1366||width===1920){
                    await store.first().click();
                    assert.equal(await page.evaluate(()=>sent.length),0);
                    await page.getByRole('button',{name:'确认覆盖'}).click();
                    assert.deepEqual(await page.evaluate(()=>sent),[['onWXSavePreset',[28,0,'','wx_a']]]);
                    await page.keyboard.press('Escape'); await reset();
                    await page.evaluate(()=>preparePresetsFixture());
                    await load.first().click();
                    assert.ok((await page.locator('.wx-preset-help').textContent()).includes('4 天'));
                    const submit=page.getByRole('button',{name:'确认换功'});
                    const b=await submit.boundingBox();
                    assert.ok(b.y>=0&&b.y+b.height<=height);
                    if(width===1024) await shot('preset_confirm');
                    await submit.click();
                    await page.evaluate(()=>$('.wx-apply-plan').eq(0).click());
                    assert.deepEqual(await page.evaluate(()=>sent),[
                        ['onWXApplyPreset',[28,0,false,'wx_a']],['onWXApplyPreset',[28,0,true,'wx_a']]]);
                    await page.keyboard.press('Escape'); await reset();
                    await page.evaluate(()=>preparePresetsFixture(false,true));
                    await load.first().click();
                    assert.ok((await page.locator('.wx-preset-help').textContent()).includes('消耗归元护脉'));
                    assert.equal(await page.evaluate(()=>sent.length),0);
                    await page.getByRole('button',{name:'取消'}).click();
                    await reset();
                    await page.evaluate(()=>preparePresetsFixture(true));
                    assert.ok(await load.first().isDisabled()&&await store.first().isDisabled());
                    await page.keyboard.press('Escape'); await reset();
                    await page.evaluate(()=>{preparePresetsFixture();wxPanel.mWXCurrentEntityId=30;});
                    await load.first().click();await store.last().click();
                    assert.equal(await page.evaluate(()=>sent.length),0);
                }
                await page.keyboard.press('Escape');
            }
            if(panel==='ready'){
                    const row=page.locator('.wx-ready-row'), save=page.getByRole('button',{name:'备好招式'});
                    assert.equal(await row.count(),12);
                    assert.equal(await page.locator('.wx-ready-row.is-ready').count(),4);
                    if(width===1024||width===1366||width===1920){
                        if(width===1024) await shot('ready');
                        await row.nth(4).click();
                        assert.ok((await page.locator('.wx-ready-help').textContent()).includes('已满'));
                        await row.nth(0).click();
                        assert.equal(await save.isDisabled(),true);
                        await row.nth(4).click();
                        await save.click();
                        assert.deepEqual(await page.evaluate(()=>sent),[['onWXPrepareMoves',[28,'roster',
                            ['actives.wx_qinggong_shuishang','actives.wx_neigong_guiyuan','actives.wx_rally_command','actives.wx_sword_tianwai']]]]);
                    }
                    await page.keyboard.press('Escape');
                    assert.equal(await page.locator('.wx-ready-dialog').count(),0);
                    await reset();
                    await page.evaluate(()=>prepareMovesFixture(true));
                    assert.ok(await row.first().isDisabled());
                    await page.keyboard.press('Escape');
                    assert.equal(await page.evaluate(()=>sent.length),0);
                }
                if(panel==='cauldron'){
                const brew=page.locator('[data-wbact="brew"]'), pv=page.locator('.wx-alc-preview-bar');
                await page.locator('[data-fid="free"]').click();
                await page.evaluate(()=>{pending.length=0;});
                await page.locator('[data-pick-key="horn"]').click();
                await page.locator('[data-pick-key="silk"]').click();
                await page.locator('[data-fmode="fierce"]').click();
                assert.ok(await brew.evaluate(el=>el.classList.contains('is-disabled')),'waiting price not locked');
                await page.evaluate(()=>{
                    if(pending.length!==3)throw Error('quotes '+pending.length);
                    pending.pop().done(brewed(96,'updated'));
                    pending.pop().done(brewed(80,'old'));
                    pending.pop().done({ok:false,reason:'stale'});
                });
                assert.match(await pv.textContent(),/96 两.*丹劫 26%.*114–130%/s);
                if(width===1024||width===1366){
                    await brew.scrollIntoViewIfNeeded();
                    const b=await brew.boundingBox();
                    assert.ok(b.y>=0&&b.y+b.height<=height,'cannot reach brew');
                    if(width===1024)await shot('cauldron');
                }
                await page.locator('[data-fid="f_jinchuang"]').click();
                await page.evaluate(()=>pending.pop().done(brewed(96,'fixed')));
                assert.match(await brew.textContent(),/96两/);
                await page.locator('[data-fmode="gentle"]').click();
                await page.evaluate(()=>pending.pop().done(brewed(72,'gentle')));
                assert.match(await brew.textContent(),/72两/);
                if(width===1024){
                    await brew.evaluate(el=>{el.click();el.click();});
                    await page.waitForFunction(()=>sent.some(a=>a[0]==='onWXAlchemyBrew'));
                    const requests=await page.evaluate(()=>sent.filter(a=>a[0]==='onWXAlchemyBrew'));
                    assert.equal(requests.length,1);
                    assert.deepEqual(requests[0][1].slice(0,4),['f_jinchuang','horn','silk','']);
                    assert.deepEqual(requests[0][1].slice(5),['gentle','gentle']);
                    assert.ok(await brew.evaluate(el=>el.classList.contains('is-disabled')),'old quote stayed valid');
                }
            }
            if(panel==='workshop'&&width===1024){
                    await page.locator('[data-qid="flame"]').click();
                    await page.locator('[data-rlock="f1"]').click();
                    const pay=page.locator('[data-rfg-exec="1"]');
                    assert.match(await pay.textContent(),/525/);
                    await pay.scrollIntoViewIfNeeded();
                    await shot('forge');
                    await pay.click();
                    await page.waitForFunction(()=>sent.some(a=>a[0]==='onWXForgeReforge'));
                    assert.deepEqual(await page.evaluate(()=>sent.find(a=>a[0]==='onWXForgeReforge')[1].slice(2)),['flame','f1','quoted','fire3']);
                }
                if(panel==='sanctum'&&width===1280){
                    await shot('hall');
                    await page.locator('.wx-sanctum-title').click();
                    assert.match(await page.locator('.wx-choice-copy').textContent(),/腰有观/);
                    await page.keyboard.press('Escape');
                    assert.equal(await page.locator('.wx-choice-cover').count(),0);
                    assert.equal(await page.locator('.wx-sanctum-dialog').count(),1);
                }
                if(panel==='gmb'&&width===1024) await shot('casino');
            }
            if(width>1366) continue;
            await reset();
            await page.evaluate(()=>{WX_OpenSectDirectory(1,null,'sanctum');$('.wx-sect-detail-pane').scrollTop(9999);qa.lesson($('.wx-sect-detail-pane'),1,sect,'spar',function(){});});
            await click('跑堂阿九 · 胜算 0%'); await click('本门 · 基础剑式　2 重　47/120');
            if(width===1024) await shot('lesson');
            await click('确认拆招');
            assert.deepEqual(await page.evaluate(()=>sent.filter(a=>a[0]==='onWXTeaHouseSpar')),[['onWXTeaHouseSpar',['mountain','spar','pick1']]]);
            await page.evaluate(()=>qa.lesson($('.wx-sect-dialog'),1,sect,'empower',function(){}));
            await click('跑堂阿九'); await click('吐纳功　1 重　47/120'); await page.keyboard.press('Escape');
            assert.equal(await page.locator('.wx-choice-cover').count(),0);
            assert.equal(await page.locator('.wx-sect-dialog').count(),1);
            assert.equal(await page.evaluate(()=>sent.filter(a=>a[0]==='onWXSanctumElderEmpower').length),0);
            await page.evaluate(()=>qa.pages($('.wx-sect-dialog'),1,sect,function(){}));
            await click('绝学 · 八宝亮寅枪 ×4 / 5'); await click('门派上乘 · 白马连珠羽箭谱 ×7 / 3');
            await click('核对珍贵残页');
            if(width===1024) await shot('pages');
            await click('仍要交出这两张');
            assert.deepEqual(await page.evaluate(()=>sent.find(a=>a[0]==='onWXSanctumHandleQuest')[1]),['mountain','gun','bow',4,7,4]);
            await reset();
            await page.evaluate(()=>{ WX_Showcase.setFastMode(true); WX_Showcase.play({kind:'spar',title:'演武校场拆招印证'.repeat(7),subtitle:'本门长老传授心法'.repeat(13),broName:'阿九',manualName:'基础剑式',expGain:85,relGain:10,newRel:33,insight:'招有尽时，心无尽时。'.repeat(250)},{sqHandle:1}); });
            const ok=page.locator('[data-fx-act="close"]');
            await ok.waitFor();
            const box=await ok.boundingBox();
            assert.ok(box.y>=0&&box.y+box.height<=height,'hidden confirm');
            assert.ok(await page.evaluate(()=>{const s=$('.wx-fx-reveal-scroll')[0];return s.scrollHeight>s.clientHeight&&s.scrollWidth<=s.clientWidth+1;}),'reveal scroll');
            if(width===1024)await shot('result');
            await ok.click();
        }
        assert.deepEqual(errors,[]);
        fs.writeFileSync(path.join(out,'wx_sizes.json'),JSON.stringify(data,null,2));
        console.log('Browser checks:',data.length,'layouts, 3 small-window action sets. Output',out);
    } finally {await browser.close();}
}
main().catch(e=>{console.error(e);process.exitCode=1;});
