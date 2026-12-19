// Check the independently built document, including its definition links.
const assert = require('node:assert/strict');
const {pathToFileURL} = require('node:url');
const {chromium} = require('playwright');
const url = process.argv[2] || pathToFileURL('.lake/us-constitution/index.html').href;

async function run(browser) {
  const page = await browser.newPage();
  page.setDefaultTimeout(5000);
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  await page.goto(url + '#III.3.1');
  const treason = page.locator('[id="III.3.1"]');
  assert.equal(await page.locator('section').count(), 134);
  assert.equal(await page.locator('#toc a').count(), 35);
  assert(await treason.evaluate(n => n.getBoundingClientRect().top < 120));
  const mapped = await page.evaluate(() => Object.values(sections).filter(u => Object.keys(u.groups).length).length);
  assert.equal(mapped, 119);
  assert.equal(await page.locator('section .meta button').count(), mapped);
  assert.equal(await page.locator('#toc .tally').count(), 35);
  const enforcement = page.locator('[id="A.XIII.2"]');
  assert.equal(await enforcement.locator('.clause:visible').count(),1);
  await enforcement.locator('summary').click();
  assert.equal(await enforcement.locator('.clause:visible').count(),7);
  await page.locator('[id="A.V"] .meta button').click();
  assert.match(await page.locator('dialog').innerText(), /define taking_violation/);
  assert.match(await page.locator('dialog').innerText(), /define grand_violation/);
  await page.keyboard.press('Escape');
  const total = await page.evaluate(() => {
    let count = 0;
    for (const [name, {entries,assumptions}] of Object.entries(books)) {
      for (const entry of [...Object.values(entries), ...assumptions]) {
        for (const block of entry.blocks) for (const [,kind,link] of block.parts) {
          if (link && !entries[link]) throw Error(name + ' missing ' + link);
          if (link) count++;
        }
      }
    }
    return count;
  });
  assert(!/Adams|Johnson|20300102|examples\/|cases\/|\btype Person =/.test(await page.content()));
  await page.click('#explain');
  await page.locator('[id="I.7.2"] .link').filter({hasText:'may exercise presidential powers'}).first().click();
  for (const [prop,phrase] of [
    ['authorized','exercises the presidential powers on'],
    ['exercising','identifies the exerciser'],
    ['executive_line','exercises the presidential powers at review'],
    ['exercises','holds the office of President at review'],
    ['president_now','incumbent remains in office'],
    ['vacancy','left the presidency by']
  ]) {
    assert((await page.locator('dialog pre').first().innerText()).startsWith('define '+prop+'('));
    await page.locator('dialog .link').filter({hasText:phrase}).first().click();
  }
  assert.match(await page.locator('dialog pre').first().innerText(), /^input left_office/);
  await page.click('dialog .supplier');
  assert.match(await page.locator('dialog pre').first().innerText(), /^define left_office/);
  await page.click('#back');
  assert.match(await page.locator('dialog pre').first().innerText(), /^input left_office/);
  await page.keyboard.press('Escape');
  await page.locator('[id="A.XII"] .link').filter({hasText:'is final'}).first().click();
  assert.match(await page.locator('dialog pre').first().innerText(), /^input final_count/);
  await page.click('dialog .supplier');
  assert.match(await page.locator('dialog pre').first().innerText(), /^define final_count/);
  await page.locator('dialog .link').filter({hasText:'agrees with the individual records'}).first().click();
  assert.match(await page.locator('dialog pre').first().innerText(), /^define agrees/);
  await page.keyboard.press('Escape');
  const priority = page.locator('[id="VI.2"] .link');
  await priority.filter({hasText:'some source satisfies'}).first().click();
  assert.match(await page.locator('dialog pre').first().innerText(), /^define ref\.found/);
  await page.locator('dialog .link').filter({hasText:'outside the register'}).first().click();
  assert.match(await page.locator('dialog pre').first().innerText(), /^define ref\.beyond/);
  await page.locator('dialog .link').filter({hasText:'completeness certificate'}).first().click();
  assert.match(await page.locator('dialog pre').first().innerText(), /^input exhaustive/);
  await page.keyboard.press('Escape');
  await priority.filter({hasText:/^\s*satisfies\s*$/}).first().click();
  assert.match(await page.locator('dialog pre').first().innerText(), /^define ref\.witness/);
  await page.locator('dialog .link').filter({hasText:'falls within the search'}).first().click();
  assert.match(await page.locator('dialog pre').first().innerText(), /^define eligible/);
  await page.locator('dialog .link').filter({hasText:'is in force on'}).first().click();
  assert.match(await page.locator('dialog pre').first().innerText(), /^define in_force/);
  await page.keyboard.press('Escape');
  await treason.locator('.link').first().click();
  assert.match(await page.locator('dialog pre').first().innerText(), /^define conduct/);
  await page.locator('dialog .link').first().click();
  assert.match(await page.locator('dialog pre').first().innerText(), /^input levied_war/);
  await page.click('#back');
  assert.match(await page.locator('dialog pre').first().innerText(), /^define conduct/);
  await page.keyboard.press('Escape');
  await treason.locator('button').click();
  assert(await page.locator('dialog .original').isVisible());
  await page.keyboard.press('Escape');
  await page.click('#original');
  assert.equal(await page.locator('section .original').count(), 134);
  assert.equal(await page.locator('section .rule').count(), 0);
  await page.click('#rules');
  await page.selectOption('#filter','mapped');
  assert.equal(await page.locator('section').count(),mapped);
  assert.equal(await page.locator('section .original').count(),0);
  await page.fill('#search','clears_treason_tests');
  assert.equal(await page.locator('section').count(),1);
  await page.fill('#search','');
  await page.selectOption('#filter','');
  await page.goto(url + '#I.8.18');
  await page.waitForFunction(() => reading?.section.id === 'I.8.18');
  for (const width of [375,1280]) {
    await page.setViewportSize({width,height:800});
    await page.waitForFunction(w => readingWidth === w, width);
    assert.equal(await page.evaluate(() => reading?.section.id), 'I.8.18');
    assert.equal(await page.locator('#outline').isVisible(), width>800);
    assert(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth));
  }
  assert.deepEqual(errors, []);
  console.log('Constitution · all 134 provisions,',total,'links, source comparison and nested definitions passed');
}

(async () => {
  const browser = await chromium.launch({executablePath:process.env.CHROMIUM});
  try { await run(browser); } finally { await browser.close(); }
})().catch(error => { console.error(error); process.exitCode = 1; });
