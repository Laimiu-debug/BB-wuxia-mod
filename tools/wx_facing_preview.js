// Local QA only. Compose the player's actual atlas in CSS using verified client flags.
// Usage: node tools/wx_facing_preview.js <candidate> <Chromium>
const fs = require('node:fs');
const {PNG} = require('pngjs');
const path = require('node:path');
const {pathToFileURL} = require('node:url');
const {execFileSync} = require('node:child_process');
const {createHash} = require('node:crypto');
const assert = require('node:assert/strict');
const {chromium} = require('playwright');

const root = path.resolve(__dirname, '..');
const [name, browser] = process.argv.slice(2);
assert.match(name || '', /^wx_[A-Za-z0-9_-]+$/);
const dir = path.join(root, 'dist/wx_qa', name);
const hash = file => createHash('sha256').update(fs.readFileSync(file)).digest('hex');
const ev = JSON.parse(fs.readFileSync(path.join(dir, 'wx_evidence.json'), 'utf8'));
assert.equal(hash(path.join(dir, 'mod_wuxia.zip')), ev.sha256);
const scenarios = ev.checks.filter(e => e.trial === 'facing' && e.revivals > 0 && e.directionSamples);
const battle = scenarios[0];
assert.ok(battle && battle.archive === ev.sha256, 'first verify a full revival case');
const image = path.join(root, 'mod_wuxia/gfx/wx_beasts_0.png');
const sprite = ['wx_char_enemy_corpse', 'wx_enemy_iron_jiangshi'];
const layout = JSON.parse(execFileSync('python', ['-B', '-c', [
    'import sys, struct, json, zipfile',
    'from pathlib import Path',
    'from add_injured_brush_aliases import parse_wuxia_brush',
    'folder = Path("../mod_wuxia")',
    'info = parse_wuxia_brush(folder / "brushes/wx_beasts_0.brush")',
    'with zipfile.ZipFile(sys.argv[1]) as z:',
    '    for f in ["brushes/wx_beasts_0.brush", "gfx/wx_beasts_0.png"]:',
    '        assert z.read(f) == (folder / f).read_bytes()',
    'assert info["gfx_rel"] == "gfx/wx_beasts_0.png"',
    'out={}',
    'for record in info["records"]:',
    '    u,v,s,t = struct.unpack_from("<4f",record["tail_bytes"],record["src_len"])',
    '    out[record["id"]] = [round(y*x) for x,y in zip([u,s,v-u,t-s],[info["aw"],info["ah"]]*2)]',
    'print(json.dumps(out))'
].join('\n'), path.join(dir, 'mod_wuxia.zip')], {cwd:__dirname, windowsHide:true, encoding:'utf8'}));

// The paper charm is on the facing side of each of these four frames.
// This check reads atlas pixels, independently of the brush names and the
// scripted flip assertions. A future atlas rebuild may mirror the art again.
function charm(rows, frame, inAtlas) {
    const [x,y,w,h] = rows;
    let count = 0, center = 0;
    for (let v=0; v<Math.round(0.37*h); v++) {
        for (let u=0; u<w; u++) {
            const p = 4 * (frame.width*(inAtlas ? y+h-1-v : y+v) + x+u);
            const r=frame.data[p], g=frame.data[p+1], b=frame.data[p+2], a=frame.data[p+3];
            if (a>210 && r>=145 && r-g>16 && g-b>22 && g>=92) {
                count++;
                center += (u+0.5)/w;
            }
        }
    }
    assert.ok(count>=40,'check the charm manually after changes to the art');
    return center/count;
}
const atlas = PNG.sync.read(fs.readFileSync(image));
// A sprite can have a dedicated painted wound, or reuse the healthy image.
// Both cases must keep a closer match to the source than to its mirror.
// This compares changes of orientation, not absolute facing on other species.
const injuryPairs = {total:0, identical:0, different:0};
function rectangle(key) {
    const box = layout[key];
    assert.ok(box, 'missing frame '+key);
    const [x,y,w,h] = box;
    assert.ok(w>0 && h>0 && x>=0 && x+w<=atlas.width && y>=0 && y+h<=atlas.height, 'atlas bounds '+key);
    return box;
}
for (const key of Object.keys(layout)) {
    if (key.endsWith('_injured')) {
        assert.ok(key.slice(0,-8) in layout, 'orphaned injury frame '+key);
        continue;
    }
    if (/_(dead|damaged)$/.test(key)) continue;
    const [x,y,w,h] = rectangle(key);
    const [left,top,width,height] = rectangle(key+'_injured');
    assert.ok(w===width && h===height, 'check wounded size '+key);
    let normal = 0, mirror = 0;
    for (let v=0; v<h; v++) {
        let first = 4*((y+v)*atlas.width+x), next = 4*((top+v)*atlas.width+left);
        let reflected = next+4*(w-1);
        for (let u=0; u<w; u++, first+=4, next+=4, reflected-=4) {
            for (let c=0; c<4; c++) {
                const value = atlas.data[first+c];
                normal += Math.abs(value-atlas.data[next+c]);
                mirror += Math.abs(value-atlas.data[reflected+c]);
            }
        }
    }
    assert.ok(normal <= mirror, 'wounded art may have flipped '+key);
    injuryPairs.total++;
    if (normal === 0) injuryPairs.identical++;
    else injuryPairs.different++;
}
assert.ok(injuryPairs.total>0);
const charmCenters = {};
for (const scene of scenarios) {
    assert.equal(scene.archive, ev.sha256);
    assert.equal(scene.runs*scene.directionSamples.length, scene.directions);
}
for (const sample of scenarios.flatMap(scene=>scene.directionSamples)) {
    const key = sample.id;
    if (!(key in charmCenters)) charmCenters[key] = charm(layout[key], atlas, true);
    const center = sample.flip === 'true' ? 1-charmCenters[key] : charmCenters[key];
    assert.ok(sample.allied === 'true' ? center > 0.58 : center < 0.42,
        'check facing after an atlas change: '+key+' '+sample.facing);
}

function column(label, side, phase) {
    const rows = battle.directionSamples.filter(r => r.facing === (phase || 'spawn'));
    assert.equal(rows.length, 2);
    const cards = rows.map((r,i) => {
        assert.equal(r.id, sprite[i] + (['injured','return'].includes(phase) ? '_injured' : ''));
        assert.equal(r.right, r.allied);
        // Old behavior: both enemies were mirrored, even the left-facing copper corpse.
        const flipped = !phase || r.flip === 'true';
        const [x,y,w,h] = layout[r.id];
        return '<figure><i style="width:'+w+'px;height:'+h+'px;background-position:-'+x+'px -'+y+
            'px;transform:scale('+(flipped ? -1 : 1)+',-1)"></i><figcaption>'+
            (i ? '铁甲跳僵' : '铜甲尸傀')+'</figcaption></figure>';
    });
    return '<section><h2>'+label+'<small>'+side+'</small></h2><article>'+cards.join('')+'</article></section>';
}

function html() {
    return `<!doctype html><html lang="zh-CN"><meta charset="utf-8">
    <title>山海武侠 · 尸傀朝向核对</title>
    <style>
    *{box-sizing:border-box}body{width:960px;background:#1d2522;color:#f7f2e2;margin:0;padding:21px 26px 16px;
        font:14px/1.5 "Microsoft YaHei",sans-serif}
    header{font:600 23px/34px "Microsoft YaHei",sans-serif}
    header span{float:right;font-size:13px;font-weight:400;color:#a5b9a9;letter-spacing:1px}
    main{display:grid;grid-template-columns:repeat(3,1fr);gap:12px;margin:16px 0 11px}
    section{border:1px solid #53665b;background:#29352f;border-radius:6px;overflow:hidden}
    small{float:right;color:#eed7a0;font-size:14px;font-weight:400}
    h2{font-size:17px;margin:10px 14px}
    article{display:flex;justify-content:center;gap:8px;padding:12px 8px 0;
        background:linear-gradient(#8a8062,#c4b690 163px,transparent 163px)}
    figure{margin:0;display:flex;width:126px;height:190px;flex-direction:column;align-items:center;justify-content:end}
    i{display:block;background:url("${pathToFileURL(image).href}") no-repeat;filter:drop-shadow(1px 4px 3px #241f1777)}
    figcaption{padding-top:11px;line-height:36px}
    footer{font-size:13px;color:#b2c4b8}footer span{float:right;font-family:Consolas}
    </style><header>湘西尸傀 · 战场朝向<span>山海武侠　/　${ev.version}</span></header><main>
    ${column('修正前 · 敌方','方向不一致',null)}
    ${column('入场 · 敌方','朝左','spawn')}
    ${column('换边 · 友方','朝右','change')}
    ${column('受伤 · 友方','朝右','injured')}
    ${column('换回 · 敌方','朝左','return')}
    ${column('复起 · 敌方','朝左','afterRise')}
    </main><footer><span>${ev.sha256.slice(0,8)}</span>用游戏原图集排版。左上按旧版统一翻转，其余五组取自客户端各阶段的翻转记录。</footer></html>`;
}

(async () => {
    const file = path.join(dir, 'wx_directions.html');
    const picture = path.join(dir, 'wx_directions.png');
    fs.writeFileSync(file, html());
    process.chdir(dir); // keep local Chromium diagnostics with the QA output
    const app = await chromium.launch({executablePath: path.resolve(root, browser)});
    try {
        const page = await app.newPage({viewport:{width:960,height:160}});
        const bad = [];
        page.on('requestfailed', r => bad.push(r.url()));
        await page.goto(pathToFileURL(file).href);
        const rects = await page.evaluate(() => Array.from(document.querySelectorAll('i')).map(el => {
            const r = el.getBoundingClientRect(), p = el.parentElement.getBoundingClientRect();
            if (r.width < 100 || r.height < 100 || r.top < p.top || r.left < p.left || r.right > p.right) return null;
            return [r.left, r.top, r.width, r.height].map(Math.round);
        }));
        assert.equal(rects.length,12);
        assert.ok(rects.every(Boolean));
        assert.deepEqual(bad,[]);
        const shown = PNG.sync.read(await page.screenshot({fullPage:true,path:picture}));
        const expected = [true,false].concat(...['spawn','change','injured','return','afterRise'].map(
            phase => battle.directionSamples.filter(s => s.facing === phase).map(s => s.allied === 'true')));
        rects.forEach((rect,i) => {
            const x = charm(rect, shown, false);
            assert.ok(expected[i] ? x>0.58 : x<0.42, 'preview direction '+i+' measured at '+x);
        });
    } finally {
        await app.close();
    }
    fs.writeFileSync(path.join(dir, 'wx_directions.json'), JSON.stringify({
        archive:ev.sha256, charmCenters, injuryPairs, log:battle.log, screenshot:hash(picture),
        directionLogs:scenarios.map(scene=>scene.log), observed:scenarios.reduce((n,scene)=>n+scene.directions,0)
    }, null, 2)+'\n');
    console.log('Verified both actors in six states and checked '+injuryPairs.total+' injury pairs',injuryPairs);
})().catch(err => {console.error(err); process.exitCode=1;});
