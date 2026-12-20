// The captions and selection of comparisons are editorial. The entries,
// counts, supports, contrasting records and policies come from replay.
const assert = require('node:assert/strict');
const yes = b => b ? 'Yes' : 'No';
const code = word => '`' + word + '`';
const titles = {
  council: 'Council', 'council-half': 'Council with ties', pair: 'Trust',
  'pair-half': 'Trust with ties', 'no-split': 'Ties, excluding splits',
  notice: 'Broader notice', referral: 'Referral allowed',
};
const link = id => '[' + titles[id] + '](' + id + '.parts)';
const words = {close: 'Close', fileEast: 'File East', fileWest: 'File West', refer: 'Refer'};
const list = tuples => tuples.map(t => {
  const arg = t.slice(t.indexOf('(') + 1, -1);
  return words[arg] ?? arg;
}).join(', ') || 'None';
const key = r => JSON.stringify(r.facts);

function render({results, profiles, aliases, books}) {
  const lines = [];
  const text = (...xs) => { for (const x of xs) lines.push(x, ''); };
  const row = (...cells) => lines.push('| ' + cells.join(' | ') + ' |');
  const table = (...cols) => { row(...cols); row(...cols.map(() => '---')); };
  const facts = r => r.facts.map(f => code(aliases.get(f)[0])).join(', ') || 'No signatures';
  const [council] = results;
  assert.deepEqual(council.alignment, {shared: [], beforeOnly: [], afterOnly: [], findings: []});
  const ties = profiles.get('pair-half'), limited = profiles.get('no-split');
  const {lost, summary} = results.find(c => c.operation === 'domains');
  const strict = profiles.get('pair'), notice = profiles.get('notice'), referral = profiles.get('referral');
  // Fail closed if a new example would invalidate the captions or require a
  // different witness. A changed scenario needs its own reviewed narrative.
  assert(ties.witness && !ties.witness.actions.length && !limited.witness);
  assert.deepEqual(new Set(lost.map(key)), new Set(ties.decision.blocked.map(key)),
    'lost records differ from blocked records');
  assert(lost.some(r => key(r) === key(ties.witness)));
  const restriction = results.find(c => c.after === limited.id && c.operation === 'review');
  assert(!summary.gained && !restriction.summary.changedAnswers && !restriction.summary.changedGrounds);
  assert(notice.decision.core.length > 1 && referral.decision.canChoose && !referral.decision.recovers);
  assert.deepEqual(new Set(strict.rows.keys()), new Set(notice.rows.keys()));
  assert.deepEqual(new Set(notice.rows.keys()), new Set(referral.rows.keys()));
  for (const [k, a] of notice.rows) {
    const b = referral.rows.get(k);
    assert.deepEqual(a.approved, strict.rows.get(k).approved);
    assert.deepEqual(a.entries, strict.rows.get(k).entries);
    assert(a.approved.every(t => a.signal.includes(t.replace(strict.report, notice.report))));
    assert.deepEqual(a.signal, b.signal);
    assert.deepEqual(a.entries, b.entries);
    assert.deepEqual(a.approved, b.approved);
    assert.equal(a.entries.length, 1);
  }

  text('# What changes when a tie can win?',
    'The council can pass a tied motion. The trust can authorize two competing plans for a register with one slot.',
    'One variation keeps the tie rule and excludes split votes. Two others require a strict majority for approval. The first broadens the notice to include ties. The second keeps that notice and allows the registrar to refer a case for review.');
  text('## Decisions and direct grounds');
  table('Before', 'After', 'Question', 'Shared settings', 'Lost', 'Gained', 'Changed tuples', 'Changed grounds');
  for (const c of results.filter(c => c.operation === 'review')) {
    const s = c.summary;
    row(link(c.before), link(c.after), code(c.relation), s.common, s.lost, s.gained, s.changedAnswers, s.changedGrounds);
  }
  lines.push('');
  text('Each row counts settings of the findings used in that comparison. Both council records project to one setting because Bo’s objection affects none of these outcomes or direct grounds. Changes count tuples and ground applications that differ somewhere on the overlap.');
  table('Council motion', 'Before', 'After', 'Direct grounds dropped', 'Direct grounds added');
  for (const r of council.result.results) {
    assert(typeof r.before === 'boolean' && typeof r.after === 'boolean');
    const changed = side => r.grounds.filter(g => g.witness[side]).map(g => code(g.label)).join(', ') || '—';
    row(code(r.target), yes(r.before), yes(r.after), changed('before'), changed('after'));
  }
  const count = [...books.values()].reduce((n, b) => n + b.libraries.length, 0);
  lines.push('');
  text(`All ${count} checks of attached library contracts pass across the ${books.size} assemblies. The [trust’s own safeguard](exclusive.contract) asks whether at most one plan is authorized. It fails in the example below.`);
  text('## One split vote, three treatments',
    facts(ties.witness) + '. In every example, unlisted signatures are false.');
  table('Arrangement', 'Admitted', 'Approved', 'Permitted entry', 'Safeguard on all admitted records');
  for (const id of ['pair', 'pair-half', 'no-split']) {
    const p = profiles.get(id), r = p.rows.get(key(ties.witness));
    row(link(id), yes(!!r), r ? list(r.approved) : '—', r ? list(r.entries) : '—', yes(!p.witness));
  }
  lines.push('');
  text(`A complete list cannot help when no entry is permitted. The [restriction](no-split.law) excludes exactly the ${lost.length} blocked records. The safeguard then passes. The ${summary.common} remaining records keep the same entries and direct grounds.`);
  text('## What can the registrar do with the list alone?',
    'A safe choice works for every record producing the same list. Recovering all options requires the entire set of permitted actions to agree. An empty set can be known exactly.');
  table('Arrangement', 'Official sees', 'Chooses from', 'Records', 'Lists', 'No action', 'Safe choice', 'All options known');
  for (const {id, menu, report, decision: d} of profiles.values()) {
    row(link(id), code(report), code(menu), d.records.length, d.groups.length,
      d.blocked.length, yes(d.canChoose), yes(d.recovers));
  }
  lines.push('');
  text('The [broader notice](notice.parts) lists tied plans as well as approved ones. It changes no approvals or entries. The two records below give the same notice but require different entries. The [referral power](referral.law) adds a common response and makes no entry.');
  table('True signatures', 'Notice', 'Permitted entry', 'Permitted responses');
  for (const r of notice.decision.core) {
    row(facts(r), list(r.signal), list(r.entries), list(referral.rows.get(key(r)).actions));
  }
  lines.push('');
  for (const g of referral.decision.groups) {
    assert(g.safe.includes(g.signal.length ? 'response(refer)' : 'response(close)'));
    if (g.signal.length === 2) assert(g.safe.includes('response(close)'));
  }
  text('The registrar can close on an empty notice and refer on any other notice. When both plans appear, either response is safe.');
  table('Notice', 'Records', 'Safe responses');
  for (const g of referral.decision.groups) row(list(g.signal), g.rows.length, list(g.safe));
  lines.push('');
  text('## Checking this report',
    '[Reproduce or replay the evidence](impact/README.md). The independent reader checks the saved programs, comparisons, settings, examples and choices. Repeating the contract checks and the original planning and preservation commands requires Law. These results cover only the linked assemblies and the stated questions.');
  return lines.join('\n');
}
module.exports = {render};
