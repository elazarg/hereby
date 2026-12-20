// An independent check of choice and recovery in one finite menu.
// Signal and action lists are sets of ground tuples.
const assert = require('node:assert/strict');
const key = xs => JSON.stringify([...xs].sort());
const common = rows => rows[0].actions.filter(a => rows.every(r => r.actions.includes(a)));

// Inclusion-minimal. A failed choice need not have a separating pair.
function obstruction(rows) {
  let core = rows;
  for (const row of [...rows].reverse()) {
    const rest = core.filter(r => r !== row);
    if (rest.length && !common(rest).length) core = rest;
  }
  return core;
}

function analyze(records) {
  assert(records.length, 'no admitted records');
  const bySignal = new Map();
  for (const row of records) {
    const k = key(row.signal);
    if (!bySignal.has(k)) bySignal.set(k, []);
    bySignal.get(k).push(row);
  }
  const groups = Array.from(bySignal.values(), rows =>
    ({signal: rows[0].signal, rows, safe: common(rows)}));
  const blocked = records.filter(r => !r.actions.length);
  const failure = groups.find(g => !g.safe.length);
  const core = blocked.length ? [blocked[0]] : failure ? obstruction(failure.rows) : [];
  let pair = [];
  for (const {rows} of groups) {
    const other = rows.find(r => key(r.actions) !== key(rows[0].actions));
    if (other) { pair = [rows[0], other]; break; }
  }
  return {records, groups, blocked, core, pair, canChoose: !failure, recovers: !pair.length};
}

// Compare the decisions with the live commands. Check every branch of the
// returned policy, using the actual groups, without requiring a branch order.
function checkCommands({menu, report}, file, get, analysis) {
  const {records, groups, canChoose, recovers} = analysis;
  const plan = get('plan', file, menu, report).output;
  assert.equal(plan.split('\n')[0], (canChoose ? 'policy exists' : 'no policy') + ' (' + report + ')');
  const preserve = get('preserve', file, menu, '--from', report);
  assert.equal(preserve.status, recovers ? 0 : 2);
  const [count, result] = preserve.output.split('\n');
  assert.equal(count, 'admitted settings ' + records.length + ' · distinct summaries ' + groups.length);
  const exact = groups.length === records.length;
  if (recovers) assert.equal(result, exact ? 'preserved · no settings merged' : 'preserved');
  else assert(result.startsWith('answers differ for ' + menu + '('));

  const inquiry = get('inquire', file, menu, report, '--json').output;
  if (!canChoose) return assert.equal(inquiry, null);
  const always = common(records);
  if (always.length) return assert.deepEqual(inquiry, {maxRequests: 0, tree: {actions: always}});
  assert.equal(inquiry.maxRequests, 1);
  assert.equal(inquiry.tree.ask, report);
  const branches = inquiry.tree.branches.map(b => [key(b.signal), key(b.then.actions)]);
  assert.equal(branches.length, groups.length);
  assert.deepEqual(new Map(branches), new Map(groups.map(g => [key(g.signal), key(g.safe)])));
}

module.exports = {analyze, checkCommands};
