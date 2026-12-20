// Run after building the bilingual collection. Only test the page itself.
const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const {pathToFileURL} = require('node:url');
const {chromium} = require('playwright');
const url = process.argv[2] || pathToFileURL('.lake/audit/index.html').href;

async function run(browser) {
  const page = await browser.newPage({viewport:{width:370,height:780}});
  page.setDefaultTimeout(6000);
  const errors = [];
  page.on('pageerror', err => errors.push(String(err)));
  const go = async (id, mode='readings') => {
    await page.goto(url+'#'+id+'?interview='+mode);
    await page.waitForFunction(name => view?.book.id===name &&
      desk.open && desk.dataset.tab==='interview',id);
  };
  const root = page.locator('#interview');
  const choose = bit => root.locator('[data-response="'+bit+'"]').click();
  await go('lost','challenge');
  assert.equal(await page.locator('#desk').getAttribute('dir'),'rtl');

  // Follow every predicted interview, then replay all possible abstentions.
  const stats = await page.evaluate(() => data.flatMap(b => b.editions.flatMap(e =>
    (e.interviews||[]).map(m => {
      const paths = m.candidates.map((_,i) => {
        const replies = [];
        for (;;) {
          const {index,remaining} = interviewStep(m,replies);
          if (index===undefined) {
            if (remaining.length!==1 || remaining[0]!==i) throw Error('wrong leaf');
            break;
          }
          if (replies.length>=m.cases.length) throw Error('loop');
          replies.push({index,answer:m.cases[index].answers[i]});
        }
        return replies.length;
      });
      const skips = [];
      for (;;) {
        const {index,remaining} = interviewStep(m,skips);
        if (remaining.length!==m.candidates.length) throw Error('abstention changed result');
        if (index===undefined) break;
        if (skips.some(s=>s.index===index)) throw Error('duplicate skipped case');
        skips.push({index,answer:null});
      }
      return [b.id,m.id,m.cases.length,paths.length,Math.max(...paths)];
    }))));
  assert.deepEqual(stats.sort(),[
    ['lost','challenge',24,7,3],['lost','readings',12,4,2],['overtime','readings',3,2,1]
  ]);
  const fits = async () => assert(await page.locator('#desk').evaluate(d =>
    d.scrollWidth<=d.clientWidth+1 && d.getBoundingClientRect().right<=innerWidth+1));
  await fits();
  assert.match(await root.innerText(),/יהודה/);
  assert.equal(await root.locator('.ivList .ivResult').count(),7);
  await choose(null);
  assert.equal(await root.locator('.ivList .ivResult').count(),7);
  await root.locator('.ivButtons .ivLink').click();
  await choose(true);
  await choose(false);
  assert.match(await root.locator('.ivResult').innerText(),/ספירה כפולה/);
  await root.locator('.ivNotes summary').click();
  const note = 'בדיקה <b> & ?';
  await root.locator('textarea').fill(note);
  assert(!page.url().includes(encodeURIComponent(note)));
  await root.locator('.ivSave').click({trial:true});
  const saved = page.waitForEvent('download');
  await root.locator('.ivSave').click();
  const review = JSON.parse(readFileSync(await (await saved).path(),'utf8'));
  assert.equal(review.notes,note);
  assert.deepEqual(review.replies.map(r=>r.answer),[true,false]);
  assert.equal(review.candidates[review.remaining[0]].control,'by_tally()');
  assert.equal(review.candidates.find(c=>c.voters).voters.length,3);
  assert(!review.replies.some(r=>'third' in r.facts));
  await root.locator('select').selectOption('readings');
  assert.equal(await root.locator('.ivList .ivResult').count(),4);
  await choose(true);
  await page.locator('#tabs [data-tab=quick]').click();
  assert(!page.url().includes('?interview='));
  await page.locator('#tabs [data-tab=interview]').click();
  assert.equal(await root.locator('.ivList .ivResult').count(),2);
  await page.locator('#closeDesk').click();
  await page.locator('#language').selectOption('en');
  await page.locator('#ask').click();
  await page.locator('#tabs [data-tab=interview]').click();
  assert.equal(await page.locator('#desk').getAttribute('dir'),'ltr');
  assert.match(await root.innerText(),/Levi/);
  await fits();
  await go('overtime');
  assert.match(await root.innerText(),/driver/);
  await choose(true);
  assert.match(await root.innerText(),/Distribution stands alone/);
  await root.locator('.ivButtons .ivAnswer').click();
  assert.match(await root.innerText(),/packs the goods for distribution/);
  await choose(true);
  assert.equal(await root.locator('.ivWarn').count(),2);
  await fits();
  await root.locator('.ivRow button').first().click();
  assert.match(await root.innerText(),/Two purposes for packing/);
  await page.goto(url+'#overtime/drivers?interview=1');
  await page.waitForFunction(()=>view?.which===2 && !desk.open);
  await page.locator('#ask').click();
  assert(!await page.locator('#tabs [data-tab=interview]').isVisible());
  assert.deepEqual(errors,[]);
  console.log('Interviews · 13 candidate paths, skipping, undo, challenge, conflict, export and bilingual layout.');
}
(async()=>{
  const browser=await chromium.launch({executablePath:process.env.CHROMIUM||undefined});
  try {await run(browser);} finally {await browser.close();}
})().catch(err=>{console.error(err);process.exitCode=1;});
