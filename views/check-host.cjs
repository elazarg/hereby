// A custom host has no access to the collection shell or browser internals.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const {chromium} = require('playwright');

async function check({assets, book}) {
  assert.equal(assets.format, 'hereby.projection/1');
  const browser = await chromium.launch({executablePath:process.env.CHROMIUM || undefined});
  try {
    const page = await browser.newPage({offline:true});
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    await page.setContent('<main></main>'+assets.html);
    await page.addStyleTag({content:assets.css});
    await page.addScriptTag({content:assets.circuit});
    await page.addScriptTag({content:assets.script});
    assert.deepEqual(errors, []);
    const edition = book.editions[0];
    await page.evaluate(()=>{ window.projection=createHerebyProjection(); });
    for(const [native,language] of [['he','he'],['he','en'],['en','en']]){
      const original = native===language;
      const model = structuredClone(edition);
      // Older collections have only printer annotations.
      if(native==='en'){
        delete model.structure;
        for(const style of Object.values(model.styles))delete style.mentions;
      }
      if(original){
        const other=native==='he'?'en':'he';
        delete model[other];
        delete model.styles[other];
      }
      const result=await page.evaluate(({book,model,language})=>{
        const target=document.createElement('div');
        document.querySelector('main').append(target);
        projection.mount(target,book,model,{language});
        const m=model.explore;
        return runCircuit(m,m.params.map(p=>p.initial)).registers.length;
      },{book:{...book,language:native},model,language});
      assert.equal(result,edition.explore.params.length+edition.explore.code.length);
      assert.equal(await page.locator('#sheet').getAttribute('dir'),language==='he'?'rtl':'ltr');
      assert.equal(await page.locator('#modelLanguage').isHidden(),original);
      assert.equal(await page.locator('#text .ruleGroup').count(),edition.primary.length);
      assert.equal(await page.locator('#source .src-line').count(),edition.origins.length);
      await page.click('#explainModel');
      await page.locator('#text .word.rule:visible').first().click();
      await page.waitForSelector('#popup');
      await page.keyboard.press('Escape');
      await page.waitForSelector('#popup',{state:'hidden'});
      await page.evaluate(()=>projection.unmount());
      assert.equal(await page.locator('main #reader').count(),0);
    }
    assert.deepEqual(errors,[]);
    console.log('Embedded projection · native-only and translated editions, inspection, dismissal and replay.');
  } finally {
    await browser.close();
  }
}

check(JSON.parse(fs.readFileSync(0,'utf8'))).catch(e=>{console.error(e);process.exitCode=1});
