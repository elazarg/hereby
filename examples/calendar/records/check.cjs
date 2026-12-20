// Independent expectations for the two finite rosters. The correspondence,
// coverage tests and questions themselves run in Law.
const assert = require('node:assert/strict');
const {spawnSync} = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const {check} = require('../../../checks/snapshot.cjs');

const binary = path.resolve(__dirname, '../../../.lake/build/bin/law');
const book = 'compare.parts';
function law(args, expected = 0) {
  const {status, stdout, stderr, error} = spawnSync(binary, args, {cwd: __dirname, encoding: 'utf8'});
  if (error) throw error;
  assert.equal(status, expected, stderr || stdout);
  return stdout;
}

const assessments = {late: [], timely: ['timely'], excused: ['assessmentLeave'],
  both: ['timely', 'assessmentLeave']};
const files = {missing: [], before: ['dayBefore'], on: ['anniversary'], after: ['dayAfter'],
  excused: ['dayAfter', 'fileLeave']};
const approved = ['timely/before', 'timely/on', 'late/after', 'excused/excused'];
const names = ['timely', 'assessmentLeave', 'dayBefore', 'anniversary', 'dayAfter', 'fileLeave'];
const key = facts => [...facts].sort().join(' ');
const roster = new Map();
for (const [a, left] of Object.entries(assessments))
  for (const [b, right] of Object.entries(files)) roster.set(key([...left, ...right]), a + '/' + b);
assert.equal(roster.size, 20);

// A focused question may omit irrelevant findings. Lift its answer to the
// whole sample. No provider answer creates another dated file.
function observe(source, target, answer) {
  const s = JSON.parse(law(['snapshot', 'ask', source, target + '()']));
  assert.equal(s.operation, 'ask');
  assert.equal(s.result.target, target + '()');
  for (const option of ['all', 'some', 'vary', 'without']) assert.deepEqual(s.result[option], []);
  const seen = new Set();
  check(s, undefined, (settings, {kind}) => {
    const given = new Map(settings.filter(x => x.finding).map(x => [x.finding, x.value]));
    for (const n of given.keys()) assert(names.includes(n));
    let cases = [[]];
    for (const n of names) {
      const add = cases.map(facts => [...facts, n]);
      cases = !given.has(n) ? cases.concat(add) : given.get(n) ? add : cases;
    }
    for (const facts of cases) {
      const id = roster.get(key(facts));
      seen.add(key(facts));
      const outcome = id ? (answer(id, settings) ? 'yes' : 'no') : 'excluded';
      assert.equal(kind, outcome, target + ' on ' + (id ?? key(facts)));
    }
  });
  assert.equal(seen.size, 2 ** names.length);
}

function verify(source, failure) {
  const v = JSON.parse(law(['verify', source, 'orders.contract', '--expect', 'orders.json', '--json'],
    failure ? 2 : 0));
  assert.equal(v.book, source);
  assert.equal(v.selection, 'explicit');
  assert.deepEqual(v.contracts.map(c => c.source), ['orders.contract']);
  assert.deepEqual(v.obligations, require('./orders.json'));
  assert.equal(v.status, failure ? 'counterexample' : 'verified');
  const properties = v.contracts.flatMap(c => c.properties);
  assert.deepEqual(properties.map(p => p.name).sort(), ['overlap', 'same_order']);
  for (const p of properties) assert(p.checked === 1 && p.tuples === 1);
  const failures = properties.flatMap(p => p.failure === null ? [] : [p.failure]);
  assert.deepEqual(failures.map(f => f.tuple), failure ? [failure + '()'] : []);
  if (failure) assert.equal(failures[0].replayed, true);
  if (failure === 'same_order') {
    const yes = failures[0].settings.filter(x => x.finding && x.value).map(x => x.finding);
    assert.equal(roster.get(key(yes)), 'timely/on');
  }
}

function compare(source, pairs, disagreement, failure) {
  verify(source, failure);
  observe(source, 'paired', id => pairs.includes(id));
  observe(source, 'differs', id => id === disagreement);
  observe(source, 'unmatched_assessment', id =>
    !pairs.some(p => p.split('/')[0] === id.split('/')[0]));
  observe(source, 'unmatched_file', id =>
    !pairs.some(p => p.split('/')[1] === id.split('/')[1]));
  observe(source, 'hidden_anniversary', id =>
    pairs.includes(id) && id.endsWith('/on') &&
    pairs.some(p => p !== id && p.split('/')[0] === id.split('/')[0]));
}

const attached = JSON.parse(law(['verify', book, '--json']));
assert.equal(attached.status, 'verified');
assert.deepEqual(attached.contracts.flatMap(c => c.properties.map(p => p.name)).sort(),
  ['period.boundary', 'period.coherent']);
compare(book, approved);
observe(book, 'assessed.order', id => !id.startsWith('late/'));
const missing = new Set();
observe(book, 'order', (id, settings) => {
  if (!id.endsWith('/missing')) return !id.endsWith('/after');
  const pending = settings.find(x => x.provider?.subject === 'within_three_years()');
  assert.equal(pending.provider.key, 'period_dated()');
  missing.add(pending.value);
  return pending.value;
});
assert.deepEqual(missing, new Set([true, false]));

const temp = fs.mkdtempSync(path.join(os.tmpdir(), 'law-records-'));
try {
  const source = law(['source', book]);
  function variant(name, text) {
    assert.notEqual(text, source);
    const file = path.join(temp, name + '.law');
    fs.writeFileSync(file, text);
    return file;
  }
  // Only the dated calculation changes. The anniversary is still paired
  // with the timely assessment. Keep the failing pair as an example.
  const exclusive = source.replace('period.through(m, p)', 'period.until(m, p)');
  const earlier = variant('exclusive', exclusive);
  compare(earlier, approved, 'timely/on', 'same_order');
  observe(earlier, 'assessed.order', id => !id.startsWith('late/'));
  observe(earlier, 'order', (id, settings) => {
    if (id.endsWith('/missing')) return settings.find(x => x.provider?.subject === 'within_three_years()').value;
    return id.endsWith('/before') || id.endsWith('/excused');
  });

  // Moving that one file to another partner hides the mistake while
  // preserving both coverage sets, the number of pairs and the inventory.
  const moved = variant('moved', exclusive
    .replace(' or instituted(@20220301)', '')
    .replace(/(under "Late assessment".*)instituted\(@20220302\)/,
      '$1(instituted(@20220301) or instituted(@20220302))'));
  const altered = approved.map(id => id === 'timely/on' ? 'late/on' : id);
  compare(moved, altered);
  assert.throws(() => observe(moved, 'paired', id => approved.includes(id)), /paired on/);

  // No partner anywhere. Agreement is vacuous and the overlap check fails.
  const empty = source.replace(/(under "(?:Timely|Late) assessment" if ).*/g, (_, clause) => clause + '1 = 0');
  compare(variant('empty', empty), [], undefined, 'overlap');
} finally {
  fs.rmSync(temp, {recursive: true, force: true});
}
console.log('Four assessments × five files. Checked four pairs, both gaps, a changed order, a moved pair and empty overlap.');
