// Run after lake build law. Use only a disposable directory for the evidence.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const {analyze, checkCommands} = require('./policy.cjs');
const {collect, propose, execute} = require('./evidence.cjs');
const {render} = require('./render.cjs');
const {replay} = require('./check.cjs');
const {report} = require('./report.cjs');
const {book, verify} = require('./scope.cjs');
const accepted = require('./accepted.json');

const temp = fs.mkdtempSync(path.join(os.tmpdir(), 'law-impact-check-'));
let original;
try {
  const file = path.join(temp, 'evidence.json');
  const published = fs.readFileSync(path.join(__dirname, '../REPORT.md'), 'utf8');
  assert.equal(report(['--save', file]), published);
  assert.equal(report(['--replay', file]), published);
  original = JSON.parse(fs.readFileSync(file));
  assert.deepEqual(propose(original), accepted);
  fs.writeFileSync(file, JSON.stringify({...original, sources: {}}));
  assert.throws(() => report(['--recheck', file]), /assembly files differ/);
  // One observation per record. Complete information gives no action at
  // first. Adding a raised entrance makes even the observation unnecessary.
  fs.writeFileSync(path.join(temp, 'shelter.law'), `type Door = front, back
input flooded()
vary flooded() = storm
define alert()
  under "Flood warning" if flooded()
define enter(door:Door)
  under "Use the front entrance" if door = @front and not flooded()
define visit(door:Door)
  under "Dry access" if enter(door)
  under "Use the raised back entrance" if door = @back
`);
  for (const menu of ['enter', 'visit']) {
    const back = menu === 'visit' ? ['visit(back)'] : [];
    const d = analyze([{signal: [], actions: [menu + '(front)', ...back]},
                       {signal: ['alert()'], actions: back}]);
    assert(d.recovers && d.canChoose === (menu === 'visit'));
    checkCommands({menu, report: 'alert'}, 'shelter.law', (...args) => execute(temp, args), d);
  }
} finally {
  fs.rmSync(temp, {recursive: true, force: true});
}

const {profiles, results} = replay(original, accepted);
assert.deepEqual([...profiles.values()].map(({decision: d}) =>
  [d.records.length, d.groups.length, d.blocked.length, d.canChoose, d.recovers]), [
  [27, 3, 0, true, true], [27, 4, 6, false, true], [21, 3, 0, true, true],
  [27, 4, 0, false, false], [27, 4, 0, true, false],
]);
assert.deepEqual(results.filter(c => c.operation === 'review').map(c => {
  const s = c.summary;
  return [s.common, s.lost, s.gained, s.changedAnswers, s.changedGrounds];
}), [[1,0,0,1,3], [27,0,0,2,4], [27,0,0,3,3], [21,6,0,0,0], [27,0,0,0,0], [27,0,0,0,0]]);

// Every pair shares an action. The triple alone defeats the policy.
const abc = [['a','b'], ['b','c'], ['a','c']].map(actions => ({signal: [], actions}));
const triple = analyze([...abc, {signal: [], actions: ['c','a','b']}]);
assert(!triple.canChoose && !triple.blocked.length);
assert.deepEqual(triple.core, abc);
for (const r of abc) assert(analyze(abc.filter(t => t !== r)).canChoose);

let rejected = 0;
function reject(change, reason, newProposal = false) {
  const copy = structuredClone(original);
  const reply = (...args) => copy.replies.find(r => JSON.stringify(r.args) === JSON.stringify(args));
  change(copy, reply);
  assert.throws(() => replay(copy, newProposal ? propose(copy) : accepted), reason);
  rejected++;
}

reject(b => { delete b.sources[book('council')]; }, /assembly files differ/);
reject(b => { b.sources[book('notice')] = b.sources[book('pair')]; }, /accepted files/);
reject(b => b.replies.splice(0, 1), /incomplete list/);
reject(b => { b.replies[0] = b.replies[1]; }, /wrong request/);
reject(b => { b.replies[0].output.result.results[1].witness.after = false; }, /accepted run/);
const wrong = structuredClone(accepted);
wrong.approvals[1].map = 0;
assert.throws(() => replay(original, wrong), /alignment or revisions differ/);

// Exercise the semantic checks independently of the accepted transcript.
// Recomputing a proposed digest in these tests grants no approval in the CLI.
reject(b => b.replies[0].output.result.results[3].grounds.pop(), /missing ground change/, true);
reject((b, reply) => {
  const close = id => reply('snapshot', 'ask', book(id), 'disposition(close)');
  close('notice').output = close('referral').output;
}, /wrong edition/, true);
reject((b, reply) => reply(...verify('notice')).output.obligations.pop(), /different obligations/, true);
reject((b, reply) => {
  const {settings} = reply(...verify('pair-half', true)).output.contracts[0].properties[0].failure;
  for (const s of settings) s.value = false;
}, /invalid exclusivity counterexample/, true);
reject((b, reply) => {
  const tables = reply('explore', book('referral')).output.relations;
  tables.find(t => t.name === 'response').rows.pop();
}, /incomplete roster/, true);
reject((b, reply) => {
  const q = reply('inquire', book('referral'), 'response', 'notice.passed', '--json');
  q.output.tree.branches[0].then.actions = ['response(refer)'];
}, assert.AssertionError, true);

// The same obligation can pass when extra, solvable cases disappear too.
// Rebuild the real assemblies. Even after inspecting a new candidate, the
// editor must remove the old explanation before publishing such a change.
const narrower = {...original.sources};
narrower['examples/decision/no-split.law'] += 'assume signs(@Cy,@West) or signs(@Cy,@East)\n';
const changed = collect(narrower);
assert.throws(() => replay(changed, accepted), /accepted files/);
const rerun = replay(changed, propose(changed));
const restriction = rerun.results.find(c => c.after === 'no-split' && c.operation === 'review');
assert.equal(rerun.profiles.get('no-split').witness, undefined);
assert.deepEqual([restriction.summary.common, restriction.lost.length, restriction.summary.changedAnswers,
  restriction.summary.changedGrounds], [14, 13, 0, 0]);
assert.throws(() => render(rerun), /lost records differ from blocked records/);

console.log('Amendment report matched. Checked', original.replies.length,
  'requests, five client policies, two exact notices, a triple obstruction and', rejected + 4, 'rejections.');
