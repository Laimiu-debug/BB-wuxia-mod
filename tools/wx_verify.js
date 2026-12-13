// Offline regression runner. Supply a Squirrel 3.0 CLI, not the unrelated SQL tool.
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const {spawnSync} = require('node:child_process');
const sq = process.argv[2] || process.env.WX_SQUIRREL;
if (!sq) throw Error('Usage: node tools/wx_verify.js <path-to-squirrel-cli>');
process.chdir(path.resolve(__dirname, '..'));
function run(...args) {
    const r = spawnSync(sq, ['tools/wx_duel_tests.nut', ...args], {
        timeout: 30000, encoding: 'utf8', windowsHide: true, maxBuffer: 8 * 1024 * 1024
    });
    if (r.error) throw r.error;
    // sq.exe can signal a script exception with exit status zero.
    if (r.status !== 0 || r.stderr.trim() || /AN ERROR|CALLSTACK|error \[/i.test(r.stdout))
        throw Error((r.stderr || r.stdout).slice(-3000));
    return r.stdout.trim();
}
const scripts = [];
function collect(dir) {
    for (const ent of fs.readdirSync(dir, {withFileTypes:true})) {
        const p = dir + '/' + ent.name;
        if (ent.isDirectory()) collect(p);
        else if (p.endsWith('.nut')) scripts.push(p);
    }
}
collect('mod_wuxia');
for (let i=0; i<scripts.length; i+=96) {
    const batch = scripts.slice(i, i+96);
    assert.equal(run('--compile', ...batch), 'Compiled ' + batch.length);
}
const fixtures=fs.readdirSync('tools').filter(f=>/^wx_.*\.nut$/.test(f)).map(f=>'tools/'+f);
assert.equal(run('--compile', ...fixtures), 'Compiled ' + fixtures.length);
console.log('Squirrel compile OK,', scripts.length, 'scripts and', fixtures.length, 'fixtures');
const lines = run('--ui').split(/[\r\n]+/);
const result = lines.pop();
assert.match(result, /^64 encounters checked, \d+ assertions$/);
console.log(result);
const receipts=run('--receipts');
assert.match(receipts,/^Event receipts OK, \d+ assertions$/);
console.log(receipts);

// Keep the input columns in the original review order. HP is after the
// ordinary hit, before a possible follow-up. A hit here deals positive damage.
const cases=run('--openings').split(/[\r\n]+/);
assert.match(cases.pop(),/^64 encounters checked, \d+ assertions$/);
const rows=['剑前破绽,剑命中,剑常规伤后HP,旧状态在后置前已移除,后置前新挂或重挂,时序,武艺增量,额外穿甲总百分比_初值12,受击倍率,回气,追加扣血,后置后破绽'];
let artificial=0;
const distinct=new Set();
for (const line of cases){
    const [has,hit,hp,removed,fresh,attack,pen,mult,recover,loss,next]=line.split(' ').map(Number);
    const post=!!(has&&hit&&hp>0), forced=!!(has&&hit&&!removed);
    assert.deepEqual([attack,pen,mult,recover,loss,next],
        [has?12:0,has?18:12,has&&hit?115:100,post?8:0,post&&hp>11?10:0,Number(!!(fresh||has&&!hit))],line);
    const inputs=[has?'有':'无',hit?'中':'失',hp,removed?'是':'否',fresh?'是':'否'];
    distinct.add(inputs.join(','));
    if(forced) artificial++;
    rows.push([...inputs,forced?'强制保留旧标记':'常规回调顺序',attack,pen,mult/100,recover,loss,next?'有':'无'].join(','));
}
assert.equal(cases.length,35);assert.equal(distinct.size,35);assert.equal(artificial,9);
const evidenceDir='dist/wx_qa/wx_layout';
fs.mkdirSync(evidenceDir,{recursive:true});
fs.writeFileSync(path.join(evidenceDir,'wx_opening_cases.csv'),'\ufeff'+rows.join('\r\n')+'\r\n');
console.log('Opening checks OK,',cases.length-artificial,'normal and',artificial,'forced sequences');

const ui = 'mod_wuxia/ui/mods/mod_wuxia/';
const source = fs.readFileSync(ui + 'wx_alchemy_ui.js', 'utf8');
const globalUI = fs.readFileSync(ui + 'wx_ui_global_overhaul.js', 'utf8');
function fn(file, name) {
    const start = file.indexOf('\n\tfunction ' + name + '(');
    const end = file.indexOf('\n\t}', start + 1);
    assert.ok(start>=0 && end>start, 'Missing ' + name);
    return file.slice(start, end+3);
}
// Independent check of the original audit grid. No pricing or probability rules
// are shipped in the client. It renders the signed-off backend preview verbatim.
const relations = {Generates:{}, Overcomes:{}};
const clamp = (v,min,max) => Math.min(max, Math.max(min,v));
const preview = vm.createContext({wxEsc:String});
for (const name of ['wxPotencyText','wxPriceLines']) vm.runInContext(fn(source, name),preview);
let grades=0, pairs=0;
for (const line of lines) {
    const [kind, mode, x, y, ...rest] = line.split(' ');
    if (kind==='R') {
        (relations[mode][x] ||= []).push(y);
        continue;
    }
    const fierce=mode==='fierce', gentle=mode==='gentle';
    if (kind==='G') {
        const [sur, ...answer] = rest.map(Number);
        const skill=Number(x)+Number(y);
        const bonus=clamp(12+10*sur+skill+(fierce?15:gentle?-5:0),5,fierce?92:85);
        const high=clamp(8+4*sur+Math.floor(.40*skill)+(fierce?18:gentle?-4:0),2,fierce?62:42);
        const mid=clamp(30+5*sur+Math.floor(.35*skill)+(fierce?4:gentle?8:0),15,Math.min(54,92-high));
        assert.deepEqual([bonus,100-high-mid,mid,high],answer,line);
        const html=preview.wxPriceLines({ok:true, gradeChances:answer.slice(1),doubleChance:answer[0],
            curPot:sur+2, silverCost:61, baseYield:1, ranges:[[92,106],[114,130],[136,155]]},null);
        for (const word of ['成丹 '+answer[1]+'%', '灵纹 '+mid+'%', '丹霞 '+high+'%', '另得一枚 '+bonus+'%', '61 两'])
            assert.ok(html.includes(word),word);
        grades++;
    } else {
        assert.equal(kind,'S');
        const [k,l,pot,...answer]=rest;
        const related=(map,a,b) => map[a]?.includes(b)||map[b]?.includes(a);
        const gen=(a,b) => related(relations.Generates,a,b);
        const same=[k,l].filter(a=>gen(y,a)).length;
        const cross=gen(k,l)?1:0;
        const clash=[k,l].filter(a=>!gen(y,a) && related(relations.Overcomes,y,a)).length;
        const natures=[y,k,l];
        const has=(a,b)=>natures.includes(a)&&natures.includes(b);
        const yin=has('yang','yin'), mixed=yin||has('vital','venom')||has('spirit','venom');
        const extra=mixed && !clash?1:0;
        const power=same+cross;
        const mutation=fierce && mixed && (+pot+6+power >= (yin?10:11));
        const risk=fierce && !mutation ? clamp(14+12*(clash+extra)-5*power-Math.floor(.3*x),4,42) : 0;
        assert.deepEqual([power,12*same+8*cross-10*clash-8*extra,risk,Number(mutation)],answer.map(Number),line);
        pairs++;
    }
}
assert.equal(grades,546);
assert.equal(pairs,2592);
console.log('Brew preview OK,',grades,'grade combinations,',pairs,'ingredient combinations');

// Exercise both cancellation and a specific two-page confirmation, with a tiny
// fake jQuery boundary. Verify no RPC fires while browsing or undoing choices.
let buttons=[], calls=[];
function element() {
    const el = {
        length:0, closest(){return this;}, css(){return this;}, find(){return this;},
        appendTo(parent){
            this.parent=parent;
            if(parent.click && this.label) parent.label += (parent.label ? ' ' : '')+this.label;
            return this;
        },
        attr(){return this;}, toggleClass(){return this;}, prop(k,v){this[k]=v;return this;},
        text(t){this.label=t;return this;}, on(event,cb){buttons.push(this);this.click=cb;return this;},
        toggle(show){this.hidden=!show;return this;}, remove(){buttons=[];},
        empty(){buttons=buttons.filter(b=>b.parent!==this);return this;}
    };
    return el;
}
const $ = Object.assign(element,{each:(xs,f)=>xs.forEach((x,i)=>f(i,x))});
const modal = vm.createContext({$,SQ:{call:(h,op,args)=>calls.push([op,...args])}});
vm.runInContext(fn(globalUI,'wxSubmitSectQuest'),modal);
const choose = text=>buttons.find(b=>!b.hidden && !b.disabled && b.label===text).click();
const open = ()=>modal.wxSubmitSectQuest(element(),1,{id:'gate',questInfo:{canComplete:true,
    pageChoices:[{id:'a',quality:'普通',name:'甲',count:1},{id:'b',quality:'普通',name:'乙',count:2}]}},()=>{});
open(); choose('甲 普通　存 1 张'); choose('取消'); assert.equal(calls.length,0);
open(); choose('甲 普通　存 1 张'); choose('撤回一张'); choose('乙 普通　存 2 张'); choose('乙 普通　存 1 张');
assert.equal(calls.length,0); choose('确认交出两张');
assert.deepEqual(calls,[['onWXSanctumHandleQuest','gate','b','b',2,2,0]]);
const risk = ()=>modal.wxSubmitSectQuest(element(),1,{id:'gate',questInfo:{canComplete:true,pageSerial:17,
    pageChoices:[{id:'babao',quality:'绝学',name:'八宝',rare:true,count:4,need:5},
                 {id:'baima',quality:'门派上乘',name:'白马',count:3,need:3}]}},()=>{});
risk(); choose('八宝 绝学　存 4 张 · 5 张成册'); choose('白马 门派上乘　存 3 张 · 3 张成册');
choose('核对珍贵残页'); choose('取消'); assert.equal(calls.length,1);
risk(); choose('八宝 绝学　存 4 张 · 5 张成册'); choose('白马 门派上乘　存 3 张 · 3 张成册');
choose('核对珍贵残页'); choose('撤回一张'); choose('白马 门派上乘　存 3 张 · 3 张成册');
choose('核对珍贵残页'); assert.equal(calls.length,1);
const repeat = buttons.find(b=>b.label==='仍要交出这两张').click;
repeat(); repeat(); assert.equal(calls.length,2);
assert.deepEqual(calls[1],['onWXSanctumHandleQuest','gate','babao','baima',4,3,17]);
const submitOrder = questInfo=>modal.wxSubmitSectQuest(element(),1,{id:'gate',questInfo},()=>{});
submitOrder({active:true,canComplete:false,ticket:'incomplete'});
submitOrder({cd:2,ticket:'cooldown'});
submitOrder({active:false});
assert.equal(calls.length,2);
submitOrder({active:false,ticket:'gate|0|1'});
submitOrder({active:true,canComplete:true,ticket:'gate|2|2|herb|1|1'});
assert.deepEqual(calls.slice(2),[['onWXSanctumHandleQuest','gate','gate|0|1'],
    ['onWXSanctumHandleQuest','gate','gate|2|2|herb|1|1']]);
console.log('Page selection and quest dispatch OK');
