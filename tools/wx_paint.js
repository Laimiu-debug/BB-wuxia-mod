// Slice the authored sheets and encode the game's single-frame sprite format.
// Run with node and sharp. Art masters live outside the distributed Mod.
'use strict';
const path = require('node:path');
const fs = require('node:fs');
const sharp = require('sharp');
const assert = require('node:assert/strict');
const root = path.resolve(__dirname, '..');
const dest = path.join(root, 'mod_wuxia');
const master = name => path.join(root, 'art/wx_huajuan/wx_' + name + '.png');
const file = rel => path.join(dest,rel);
function write(rel, b) {
    const p = file(rel);
    fs.mkdirSync(path.dirname(p), {recursive:true});
    fs.writeFileSync(p, b);
}
async function split(name, cols, rows, pad=0) {
    const src = master(name);
    const {width,height} = await sharp(src).metadata();
    const ret = [];
    for(let j=0; j<rows; ++j) for(let i=0; i<cols; ++i) {
        const left=Math.round(i*width/cols)+pad, top=Math.round(j*height/rows)+pad;
        const w=Math.round((i+1)*width/cols)-left-pad, h=Math.round((j+1)*height/rows)-top-pad;
        ret.push(await sharp(src).extract({left,top,width:w,height:h}).png().toBuffer());
    }
    return ret;
}
async function fit(input, w, h, threshold=20) {
    const {data,info} = await sharp(input).ensureAlpha().raw().toBuffer({resolveWithObject:true});
    let l=info.width, r=-1, t=info.height, b=-1;
    for(let y=0;y<info.height;y++) for(let x=0;x<info.width;x++) {
        if(data[4*(y*info.width+x)+3] <= threshold) continue;
        l=Math.min(l,x); t=Math.min(t,y); r=Math.max(r,x); b=Math.max(b,y);
    }
    assert(l<r && t<b,'Empty sprite');
    const rect={left:l,top:t,width:r-l+1,height:b-t+1};
    return sharp(input).extract(rect).resize(w,h,{fit:'inside'}).png().toBuffer();
}
function hash(id) {
    let h=0n;
    for(const c of id) h=BigInt.asUintN(64,h*65599n+BigInt(c.charCodeAt(0)));
    return h;
}
// Parameters w,h are original canvas dimensions. x,y locate the crop on that
// canvas. ox,oy are the original renderer's pivot. Flip only on disk, as BB does.
async function writeSheet(name, entries, size=512, fx=false) {
    const chunks=[], sprites=[], ids=new Set();
    function add(b) { chunks.push(b); }
    function str(s) { put('u16',Buffer.byteLength(s));add(Buffer.from(s)); }
    function put(t,n) {
        const [size,method]={u16:[2,'writeUInt16LE'],s16:[2,'writeInt16LE'],u32:[4,'writeUInt32LE'],
            u64:[8,'writeBigUInt64LE'], f:[4,'writeFloatLE']}[t];
        let b=Buffer.alloc(size);b[method](n,0);add(b);
    }
    put('u32',0xbaadfaad);put('u16',17);str('gfx/'+name+'.png');
    put('u16',size);put('u16',size);
    add(Buffer.from('010001010100'+(fx?'0100':'0000')+'01000000','hex'));
    put('u32',entries.length);put('u16',0);put('u32',1000);
    let left=3,top=3,rowH=0;
    for (const {id,input,w,h,x,y,ox=0,oy=0} of entries) {
        assert(/^[a-z0-9_]+$/.test(id) && id.startsWith('wx_') && !ids.has(id));
        ids.add(id);
        const {width:cw,height:ch}=await sharp(input).metadata();
        if(left+cw+3>size){ left=3;top+=rowH+4;rowH=0; }
        assert(top+ch+3<=size && left+cw+3<=size && cw<=w && ch<=h,id);
        const bx=x==null?Math.floor((w-cw)/2):x, by=y==null?Math.floor((h-ch)/2):y;
        sprites.push({input:await sharp(input).flip().png().toBuffer(),left,top});
        put('u64',hash(id));str(id);put('u64',0xbf795ef4d3fe85c5n);
        put('u32',w);put('u32',h);put('s16',ox);put('s16',oy);
        add(Buffer.from('00640000000000000000000000030400000000000000000000','hex'));
        const {channels}=await sharp(input).ensureAlpha().stats();
        add(Buffer.from(fx?[0,0,0,0]:channels.map(c=>Math.round(c.mean))));
        put('f',2);put('u16',1);str('entity\\'+id+'.png');
        for (const n of [left/size,(left+cw)/size,top/size,(top+ch)/size,
            bx-w/2,bx+cw-w/2,h/2-by-ch,h/2-by]) put('f',n);
        add(Buffer.alloc(3));
        left+=cw+4;
        rowH=Math.max(rowH,ch);
    }
    const gfx=await sharp({create:{width:size,height:size,channels:4,background:{r:0,g:0,b:0,alpha:0}}})
        .composite(sprites).png({compressionLevel:9}).toBuffer();
    write('gfx/'+name+'.png',gfx);
    write('brushes/'+name+'.brush',Buffer.concat(chunks));
    console.log(name,entries.length,'records',gfx.length,'bytes');
}
const keys=['jiuwei','zhuyin','xiangliuwang','xingtian','baize','gonggong'];
async function omens(){
    const arts=await split('omens',3,2,6), lights=await split('foxlights',3,2);
    const entries=[];
    for(let i=0;i<6;i++){
        write('gfx/ui/events/wx_omen_'+keys[i]+'.png',await sharp(arts[i]).resize(210,210).png({compressionLevel:9}).toBuffer());
        const id='wx_fox_'+['moon','ridge','knot'][i%3]+(i>2?'_injured':'');
        const input=await fit(lights[i],105,114);
        const {height}=await sharp(input).metadata();
        entries.push({id,input,w:156,h:156,y:146-height,oy:26});
        write('gfx/ui/icons/'+id+'.png',await sharp(input).resize(40,40,{fit:'contain',background:'#00000000'}).png().toBuffer());
    }
    await writeSheet('wx_foxlights_0',entries);
}
async function travelers() {
    const faces = await split('faces',3,3), coats = await split('coats',3,2);
    const entries = [];
    for (let n=0;n<faces.length;n++) {
        const w=[45,44,47,45,47,44,48,44,46][n];
        const src=await fit(faces[n],180,220,95);
        const input=await sharp(src).resize(w,53,{fit:'fill'}).png().toBuffer();
        entries.push({id:'wx_head_'+(49+n),input,w:128,h:164,x:65-Math.ceil(w/2),y:39,oy:35});
    }
    for(let n=0;n<coats.length;n++) {
        const src=await fit(coats[n],260,220,58);
        const width=[97,96,107,97,102,104][n];
        const input=await sharp(src).resize(width,68,{fit:'fill'}).png().toBuffer();
        entries.push({id:'wx_travel_coat_'+(1+n),input,w:128,h:164,y:67,oy:35});
        const map=await sharp(src).resize(Math.round(width*.44),30,{fit:'fill'}).png().toBuffer();
        entries.push({id:'wx_travel_map_'+(1+n),input:map,w:68,h:106,y:63,oy:20});
    }
    await writeSheet('wx_travelers_0',entries);
    // Player injury callbacks request <body>_injured at 40% HP. Reuse this
    // sheet's frames just like the existing body art, without a second atlas.
    require('node:child_process').execFileSync('python',
        ['-B',path.join(__dirname,'add_injured_brush_aliases.py'),'--sheet','wx_travelers_0.brush'],{stdio:'inherit',windowsHide:true});
}
async function traces(){
    const marks=await split('traces',3,2);
    const entries=[];
    for(let i=0;i<marks.length;i++) {
        const input=await fit(marks[i],119,72,60);
        entries.push({id:'wx_trace_'+keys[i],input,w:132,h:92});
    }
    await writeSheet('wx_traces_0',entries);
}
async function run() {
    await traces();
    await omens();
    await travelers();
}
if(require.main===module) run().catch(e=>{console.error(e);process.exitCode=1;});
module.exports={traces,split, fit, write, writeSheet, file, keys, hash};
