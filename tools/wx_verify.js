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
console.log('Squirrel compile OK,', scripts.length, 'scripts');
const lines = run('--ui').split(/[\r\n]+/);
const result = lines.pop();
assert.match(result, /^64 encounters checked, \d+ assertions$/);
console.log(result);

const ui = 'mod_wuxia/ui/mods/mod_wuxia/';
const source = fs.readFileSync(ui + 'wx_alchemy_ui.js', 'utf8');
const globalUI = fs.readFileSync(ui + 'wx_ui_global_overhaul.js', 'utf8');
function fn(file, name) {
    const start = file.indexOf('\n\tfunction ' + name + '(');
    const end = file.indexOf('\n\t}', start + 1);
    assert.ok(start>=0 && end>start, 'Missing ' + name);
    return file.slice(start, end+3);
}
const data = {mastery:{}, money:9999, meridianGenerates:{}, meridianOvercomes:{},costMult:0.8};
const state = {data, slotKeys:['a','b','c']};
let ingredients;
const ctx = vm.createContext({wxAlcState:state, wxGetIngMap:()=>ingredients, wxResolveCoreImprint:()=>null});
for (const name of ['wxGetFireSpec','wxEvalClientMeridian','wxBrewChances','wxComputeClientPreview','wxClientDoesJunMatch'])
    vm.runInContext(fn(source, name), ctx);
let grades=0, pairs=0;
for (const line of lines) {
    const [kind, mode, x, y, ...rest] = line.split(' ');
    if (kind==='R') {
        const map = data['meridian'+mode];
        (map[x] ||= []).push(y);
        continue;
    }
    state.fireMode=mode;
    data.mastery.bonusDoublePct=+x;
    if (kind==='G') {
        const [sur, ...answer] = rest.map(Number);
        const v = ctx.wxBrewChances(sur,+y,+x,ctx.wxGetFireSpec(mode));
        assert.deepEqual([v.doubleChance,...v.gradeChances],answer,line);
        grades++;
    } else {
        assert.equal(kind,'S');
        const [k,l,pot,...answer] = rest;
        const jun = {nature:y,kind:'core',potency:+pot};
        const aux = [k,l].map(nature=>({nature,kind:'herb',potency:3}));
        const v = ctx.wxEvalClientMeridian(jun,aux,mode);
        assert.deepEqual([v.potencyBonus,v.harmonyDelta,v.tribulationPct,Number(v.reverseReady && mode==='fierce')],
            answer.map(Number),line);
        pairs++;
    }
}
assert.equal(grades,546);
assert.equal(pairs,2592);
ingredients = {a:{nature:'vital',kind:'herb',potency:1,totalCount:1},
    b:{nature:'vital',kind:'herb',potency:2,totalCount:1}};
state.slotKeys=['a','b',''];
state.fireMode='gentle';
const formula = {id:'f_jinchuang',baseSilverCost:80,minJunPotency:1,junNatures:['vital','yang'],minAuxCount:1,targetPotency:2};
assert.equal(ctx.wxComputeClientPreview(formula).silverCost,57);
assert.equal(ctx.wxComputeClientPreview({...formula,baseSilverCost:48}).silverCost,45);
assert.equal(ctx.wxComputeClientPreview({...formula,isHiddenMutation:true}).ok,false);
console.log('Brew preview OK,',grades,'grade combinations,',pairs,'ingredient combinations');

// Exercise both cancellation and a specific two-page confirmation, with a tiny
// fake jQuery boundary. Verify no RPC fires while browsing or undoing choices.
let buttons=[], calls=[];
function element() {
    const el = {
        length:0, css(){return this;}, appendTo(){return this;}, find(){return this;},
        text(t){this.label=t;return this;}, on(event,cb){buttons.push(this);this.click=cb;return this;},
        toggle(show){this.hidden=!show;return this;}, remove(){buttons=[];},
        empty(){buttons=buttons.filter(b=>!b.label.includes('×'));}
    };
    return el;
}
const $ = Object.assign(element,{each:(xs,f)=>xs.forEach((x,i)=>f(i,x))});
const modal = vm.createContext({$,SQ:{call:(h,op,args)=>calls.push([op,...args])}});
vm.runInContext(fn(globalUI,'wxSubmitSectQuest'),modal);
const choose = text=>buttons.find(b=>!b.hidden && b.label===text).click();
const open = ()=>modal.wxSubmitSectQuest(element(),1,{id:'gate',questInfo:{canComplete:true,
    pageChoices:[{id:'a',name:'甲',count:1},{id:'b',name:'乙',count:2}]}},()=>{});
open(); choose('甲 ×1'); choose('取消'); assert.equal(calls.length,0);
open(); choose('甲 ×1'); choose('撤回一张'); choose('乙 ×2'); choose('乙 ×1');
assert.equal(calls.length,0); choose('确认交出两张');
assert.deepEqual(calls,[['onWXSanctumHandleQuest','gate','b','b']]);
console.log('Page selection OK');
