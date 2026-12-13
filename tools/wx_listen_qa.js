// Offline browser check. The choices below are fixed test inputs, never listener feedback.
'use strict';
const { chromium } = require('playwright');
const { pathToFileURL } = require('node:url');
const path = require('node:path');
const assert = require('node:assert/strict');
const folder = path.resolve(__dirname, '../dist/wx_qa/wx_listen');

async function run() {
  const executablePath = process.argv[2] ? path.resolve(process.argv[2]) : undefined;
  process.chdir(folder);
  const browser = await chromium.launch({executablePath,
    args: ['--log-file=' + path.join(folder,'wx_chromium.log')]});
  try {
    const page = await browser.newPage({ viewport: { width: 1280, height: 820 }, acceptDownloads: true });
    page.setDefaultTimeout(6000);
    const errors = [], network = [];
    page.on('pageerror', e => errors.push(e.message.slice(0, 160)));
    page.on('request', r => {if (/^https?:/i.test(r.url())) network.push(r.resourceType());});
    await page.goto(pathToFileURL(path.join(folder,'wx_listen.html')).href);
    const click = sel => page.locator(sel).click();
    const shot = async name => {
      const overflow = await page.evaluate(() => document.documentElement.scrollWidth - innerWidth);
      assert.ok(overflow <= 1, name + ' overflows by ' + overflow);
      await page.screenshot({path:path.join(folder,'wx_'+name+'.jpg'), quality:86, fullPage:true});
    };
    const playing = () => page.waitForFunction(() => {
      const a = document.querySelector('#audio');
      return !a.paused && a.currentTime > 0 && a.duration > 0 && document.querySelector('#image').naturalWidth > 0;
    });
    assert.equal(await page.locator('.track').count(),3);
    assert.equal(await page.locator('#wave i').count(),192);
    assert.ok(await page.locator('#audio').evaluate(a=>a.paused));
    await page.locator('#play').press('Enter');
    await playing();
    await shot('pc');
    const tracks = [];
    for(let i=0;i<3;i++) {
      if(i) await click('#next');
      await playing();
      await page.locator('#chapters button').last().click();
      const target = [74,79.8,12][i];
      await page.waitForFunction(t=>document.querySelector('#audio').currentTime>=t, target);
      const duration = await page.locator('#audio').evaluate(a=>a.duration);
      assert.ok(Math.abs(duration-[88.208,108.841,24][i])<.2);
      tracks.push([await page.locator('#title').textContent(), duration.toFixed(2)]);
      if(i===1){
        await page.setViewportSize({width:390,height:844});
        await shot('mobile');
      }
    }
    await click('#prev');
    await playing();
    await page.locator('#seek').press('Home');
    assert.ok(await page.locator('#audio').evaluate(a=>a.currentTime<1));
    await page.locator('#volume').press('ArrowLeft');
    assert.ok(await page.evaluate(()=>Array.from(document.querySelectorAll('audio')).every(a=>Math.abs(a.volume-.57)<.001)));
    await click('#go');
    assert.ok(await page.locator('#audio').evaluate(a=>a.paused));
    await click('#begin');
    assert.ok(await page.locator('#unsure').isDisabled());
    await click('#music');
    assert.ok(await page.locator('#clip').evaluate(a=>a.paused));
    await click('#quiz');
    assert.ok(await page.locator('#unsure').isDisabled());
    await page.locator('#clip').evaluate(a=>a.defaultPlaybackRate=a.playbackRate=4);
    await click('#again');
    for(let i=0;i<16;i++) {
      await page.waitForSelector('#unsure:enabled');
      if(i===0)await shot('question');
      if(i===7) await page.setViewportSize({width:1000,height:720});
      if(i===15) await click('#unsure');
      else await page.locator('#choices button').nth(i%8).click();
    }
    assert.equal(await page.locator('#details button').count(),16);
    assert.equal(await page.locator('#tally b').last().textContent(),'1');
    await page.setViewportSize({width:360,height:800});
    await shot('automation_result');
    await page.locator('#details button').first().click();
    await page.waitForFunction(()=>!document.querySelector('#clip').paused);
    const [file] = await Promise.all([page.waitForEvent('download'), click('#save')]);
    const stream = await file.createReadStream();
    const buffers=[];
    for await(const chunk of stream) buffers.push(chunk);
    const records=JSON.parse(Buffer.concat(buffers).toString('utf8')).answers;
    assert.equal(records.length,16);
    assert.equal(new Set(records.map(r=>r.id)).size,16);
    assert.equal(records[0].listens,2);
    assert.equal(records[15].answer,'不确定');
    assert.ok(records.every((r,i)=>r.trial===i+1 && r.correct===(r.expected===r.answer)));
    for (const [i,mode] of ['清听','合奏'].entries()){
      const vs=records.filter(r=>r.mode===mode);
      assert.equal(vs.length,8);
      assert.equal(await page.locator('#tally b').nth(i).textContent(),vs.filter(r=>r.correct).length+' / 8');
    }
    await click('#repeat');await click('#restart');
    assert.ok(await page.locator('#begin').isVisible());
    assert.equal(await page.locator('#error').textContent(),'');
    assert.deepEqual(network,[]);
    assert.deepEqual(errors,[]);
    console.log(JSON.stringify({tracks, clips:16, download:'checked in memory', externalRequests:network.length, errors}));
  } finally {await browser.close();}
}
run().catch(e=>{console.error(String(e).slice(0,450));process.exitCode=1;});
