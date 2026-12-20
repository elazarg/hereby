const assert = require('node:assert/strict');
const {check} = require('../../../checks/snapshot.cjs');
const {book, exclusive, verify, versions, trusts, questions, rosters, vote, entry} = require('./scope.cjs');
const {inspect} = require('./evidence.cjs');
const {analyze, checkCommands} = require('./policy.cjs');

// This pilot accepts only the same six named findings on both sides at
// the trust. An omitted input is not a negative value.
function positives(settings, findings) {
  assert.deepEqual(settings.map(s => s.finding).sort(), findings);
  for (const s of settings) assert.equal(typeof s.value, 'boolean');
  return settings.filter(s => s.value).map(s => s.finding).sort();
}

function records(client, identity, get, aliases) {
  const {id, menu, report} = client;
  const findings = [...aliases.keys()].sort();
  const file = book(id);
  const tables = get('explore', file).output.relations;
  const targets = questions(client);
  for (const relation of new Set([vote, entry, menu, report])) {
    const [table, ...extra] = tables.filter(t => t.name === relation);
    assert(table && !extra.length, 'missing or duplicate relation ' + relation);
    assert.deepEqual(table.rows.map(r => r.args), rosters[relation].map(arg => [arg]),
      'incomplete roster for ' + relation);
  }
  let rows;
  for (const target of targets) {
    const s = get('snapshot', 'ask', file, target).output;
    assert.equal(s.operation, 'ask');
    assert.equal(s.result.target, target);
    for (const option of ['all', 'some', 'vary', 'without']) assert.deepEqual(s.result[option], []);
    const {source, interface: signature, libraries, program} = s.books[0];
    assert.deepEqual({source, signature, libraries}, identity, 'wrong edition for ' + target);
    const uses = program.params.filter(p => p.kind === 'finding').map(p => [p.name, p.uses]);
    assert.deepEqual(new Map(uses), aliases, 'different evidence for ' + target);
    const answers = new Map();
    check(s, undefined, (settings, {kind}) => {
      const facts = positives(settings, findings);
      if (kind !== 'excluded') answers.set(JSON.stringify(facts), kind === 'yes');
    });
    if (!rows) rows = new Map([...answers.keys()].map(k => [k, {facts: JSON.parse(k), tuples: []}]));
    assert.deepEqual(new Set(answers.keys()), new Set(rows.keys()), 'different admissions for ' + target);
    for (const [k, yes] of answers) if (yes) rows.get(k).tuples.push(target);
  }
  for (const row of rows.values()) {
    const select = name => row.tuples.filter(t => t.startsWith(name + '('));
    row.actions = select(menu);
    row.signal = select(report);
    row.approved = select(vote);
    row.entries = select(entry);
  }
  return rows;
}

// Require the retained verify request and the entire obligation inventory.
// Only Law checks the contract bodies. Separately check every application
// of the trust's explicit requirement against the replayed approvals.
function contract(bundle, get, books, id, extra = false) {
  const args = verify(id, extra);
  const {status, output: v} = get(...args);
  const expected = JSON.parse(bundle.sources[args.at(-2)]);
  const {libraries} = books.get(id);
  assert.equal(v.format, 'law.verify/1');
  assert.equal(v.book, book(id));
  assert.equal(v.backend, 'reference');
  assert.equal(v.method, 'reference');
  assert.equal(v.selection, extra ? 'explicit' : 'attached');
  assert.deepEqual(v.skipped, extra ? libraries : []);
  assert.deepEqual(v.contracts.map(c => c.source), extra ? [exclusive] : libraries);
  assert.deepEqual(v.obligations, expected, 'different obligations for ' + id);
  assert.equal(v.contracts.length, expected.length);
  const failures = [];
  for (const [i, c] of v.contracts.entries()) {
    const expectedProperties = expected[i].properties.map(p => [p.name, p.tuples]);
    assert(expectedProperties.length);
    assert.deepEqual(c.properties.map(p => [p.name, p.tuples]).sort(), expectedProperties.sort());
    for (const p of c.properties) {
      assert(p.tuples > 0);
      assert.equal(p.checked, p.tuples);
      if (p.failure !== null) failures.push(p.failure);
    }
  }
  assert.equal(status, failures.length ? 2 : 0);
  assert.equal(v.status, failures.length ? 'counterexample' : 'verified');
  if (!extra) assert.equal(failures.length, 0, 'library contract failed at ' + id);
  return failures[0];
}

function admission(comparison, profiles, names) {
  const {before, after, summary, result} = comparison;
  const a = profiles.get(before).rows, b = profiles.get(after).rows;
  const lost = [...a].filter(([k]) => !b.has(k)).map(([, row]) => row);
  assert.equal(summary.lost, lost.length);
  assert.equal(summary.common, a.size - lost.length);
  assert.equal(summary.gained, b.size - summary.common);
  if (lost.length) {
    const key = JSON.stringify(positives(result.lostWitness.settings, names));
    assert(a.has(key) && !b.has(key), 'lost witness admitted on the wrong side');
  }
  if (comparison.operation === 'review') {
    // Cross-check the paired and single-tuple questions on every shared row.
    assert.deepEqual([...summary.added, ...summary.removed], []);
    const common = [...a.keys()].filter(k => b.has(k));
    const answers = result.results.map(t => t.target);
    assert.deepEqual(answers, rosters[comparison.relation].map(arg => comparison.relation + '(' + arg + ')'));
    for (const t of result.results) {
      const changed = common.filter(k => a.get(k).tuples.includes(t.target) !== b.get(k).tuples.includes(t.target));
      assert.equal(!!t.witness, changed.length > 0, 'change differs for ' + t.target);
      if (t.witness) {
        const key = JSON.stringify(positives(t.witness.settings, names));
        assert(changed.includes(key), 'unrelated example for ' + t.target);
        assert.equal(t.witness.before, a.get(key).tuples.includes(t.target));
        assert.equal(t.witness.after, b.get(key).tuples.includes(t.target));
      }
    }
  }
  return lost;
}

function replay(bundle, accepted) {
  const {get, books, results} = inspect(bundle, accepted);
  for (const id of versions) contract(bundle, get, books, id);
  const trustResults = results.filter(c => c.before !== 'council');
  const alignment = trustResults[0].alignment;
  const aliases = new Map(alignment.findings.map(f => [f.name, f.before]));
  const names = [...aliases.keys()].sort();
  assert.deepEqual(alignment.shared, names.map(n => ['finding', n]));
  assert.deepEqual([...alignment.beforeOnly, ...alignment.afterOnly], []);
  for (const f of alignment.findings) {
    assert.equal(f.name, f.afterName);
    assert.deepEqual(f.before, f.after);
  }
  const profiles = new Map();
  for (const client of trusts) {
    const {id} = client;
    const rows = records(client, books.get(id), get, aliases);
    const decision = analyze([...rows.values()]);
    checkCommands(client, book(id), get, decision);
    const failure = contract(bundle, get, books, id, true);
    assert.equal(!!failure, decision.records.some(r => r.approved.length > 1));
    let witness;
    if (failure) {
      assert.equal(failure.tuple, 'exclusive()');
      assert.equal(failure.replayed, true);
      witness = rows.get(JSON.stringify(positives(failure.settings, names)));
      assert(witness && witness.approved.length > 1, 'invalid exclusivity counterexample');
    }
    profiles.set(id, {...client, rows, decision, witness});
  }
  for (const comparison of trustResults) {
    assert.deepEqual(comparison.alignment, alignment, 'this pilot requires one common record space');
    comparison.lost = admission(comparison, profiles, names);
  }
  return {results, profiles, aliases, books};
}

module.exports = {replay};
