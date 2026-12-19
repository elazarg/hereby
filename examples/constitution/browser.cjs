// Compare every visible setting to the separately exported Law.Explore circuit.
const assert = require('node:assert/strict');
const {pathToFileURL} = require('node:url');
const {chromium} = require('playwright');
const url = process.argv[2] || pathToFileURL('.lake/constitution-dev/index.html').href;

async function test(browser) {
  const guide = await browser.newPage();
  const explorer = await browser.newPage();
  const errors = [];
  for (const page of [guide, explorer]) page.on('pageerror', e => errors.push(e.message));
  await guide.goto(url);
  let comparisons = 0;
  for (const name of await guide.evaluate(() => names)) {
    await guide.goto(url + '#' + name);
    await guide.waitForFunction(n => document.getElementById('pick').value === n, name);
    const records = await guide.evaluate(() => {
      const inputs = [...document.querySelectorAll('#choices input')];
      return Array.from({length: 2 ** inputs.length}, (_, mask) => {
        for (const [i, box] of inputs.entries())
          if (box.checked !== Boolean(mask & (1 << i))) box.click();
        return {
          facts: Object.fromEntries(inputs.map(box => [box.name, box.checked])),
          answers: [...document.querySelectorAll('details')].map(row => ({
            target: row.dataset.target,
            yes: row.querySelector('strong').textContent === 'Yes',
            grounds: [...row.querySelectorAll('.reason p')].map(p => p.textContent)
          }))
        };
      });
    });
    await explorer.goto(await guide.locator('#more').getAttribute('href')
      .then(file => new URL(file, url).href));
    comparisons += await explorer.evaluate(records => {
      const m = book.model;
      const outputs = new Map(m.relations.flatMap(r =>
        r.rows.map(a => [r.name + '(' + a.args.join(',') + ')', a])));
      let checked = 0;
      for (const {facts, answers} of records) {
        const pins = m.params.map(p => p.kind === 'finding' ? facts[p.name] : p.initial);
        const solve = investigate(m, pins);
        function value(port) {
          const result = solve(port).kind;
          if (!['yes','no'].includes(result)) throw Error('Unexpected ' + result + ' for port ' + port);
          return result === 'yes';
        }
        for (const {target, yes, grounds} of answers) {
          const row = outputs.get(target);
          const live = row.grounds.filter(g => value(g.port)).map(g =>
            g.label + (g.witnesses.length ? ' · ' + g.witnesses.map(pair => pair.join(' = ')).join(', ') : ''));
          if (!live.length) live.push('No direct clause applies in this record.');
          if (value(row.port) !== yes || JSON.stringify(live) !== JSON.stringify(grounds))
            throw Error(JSON.stringify({target, facts, grounds, live}));
          checked++;
        }
      }
      return checked;
    }, records);
    for (const width of [375, 1280]) {
      await guide.setViewportSize({width, height: 800});
      assert(await guide.evaluate(() => document.documentElement.scrollWidth <= innerWidth), name);
    }
  }
  await guide.click('#all');
  await guide.fill('#search','treason');
  assert.equal(await guide.locator('.unit').count(),1);
  await guide.fill('#search','');
  assert.equal(await guide.locator('.unit').count(),134);
  await guide.selectOption('#filter','Open');
  assert.equal(await guide.locator('.unit code').count(),0);
  assert.deepEqual(errors, []);
  console.log('Constitution ·', comparisons, 'guided answers and grounds agree with the full explorers');
}

(async () => {
  const browser = await chromium.launch({executablePath: process.env.CHROMIUM});
  try { await test(browser); } finally { await browser.close(); }
})().catch(error => { console.error(error); process.exitCode = 1; });
