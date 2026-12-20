// Capture a closed set of requests. The reader can replay the data without
// Law, or reproduce every command with the original files in a fresh directory.
const assert = require('node:assert/strict');
const {spawnSync} = require('node:child_process');
const {createHash} = require('node:crypto');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const {binding, check} = require('../../../checks/snapshot.cjs');
const {files, requests, comparisons, compare} = require('./scope.cjs');

const root = path.resolve(__dirname, '../../..');
const read = file => fs.readFileSync(path.join(root, file), 'utf8');
const sha = str => createHash('sha256').update(str).digest('hex');
const index = new Map(requests.map((args, i) => [JSON.stringify(args), i]));
assert.equal(index.size, requests.length);

function execute(cwd, args) {
  const child = spawnSync(path.join(root, '.lake/build/bin/law'), args,
    {cwd, encoding: 'utf8', maxBuffer: 16 * 1024 * 1024});
  if (child.error) throw child.error;
  const {status, stdout, stderr} = child;
  assert((status === 0 || status === 2) && !stderr,
    args.join(' ') + ' failed with ' + status + '\n' + stderr + stdout.slice(0, 180));
  const json = args.includes('--json') || ['snapshot', 'explore'].includes(args[0]);
  return {args, status, output: json ? JSON.parse(stdout) : stdout};
}

function collect(sources = Object.fromEntries(files.map(file => [file, read(file)]))) {
  const cwd = fs.mkdtempSync(path.join(os.tmpdir(), 'law-decision-'));
  try {
    for (const file of files) {
      const target = path.join(cwd, file);
      fs.mkdirSync(path.dirname(target), {recursive: true});
      fs.writeFileSync(target, sources[file]);
    }
    return {sources, replies: requests.map(args => execute(cwd, args))};
  } finally {
    fs.rmSync(cwd, {recursive: true, force: true});
  }
}

function response(bundle, args) {
  const reply = bundle.replies[index.get(JSON.stringify(args))];
  assert.deepEqual(reply.args, args, 'wrong request for ' + args.join(' '));
  if (!['verify', 'preserve'].includes(args[0])) assert.equal(reply.status, 0, args.join(' '));
  return reply;
}

function pin(bundle) {
  assert.deepEqual(Object.keys(bundle).sort(), ['replies', 'sources']);
  assert.deepEqual(Object.keys(bundle.sources).sort(), [...files].sort(), 'assembly files differ');
  assert.equal(bundle.replies.length, requests.length, 'incomplete list of requests');
  for (const args of requests) response(bundle, args);
  const sources = Object.fromEntries(files.map(file => [file, sha(bundle.sources[file])]));
  const transcript = sha(JSON.stringify(bundle.replies));
  return {sources, transcript};
}

// Factor out repeated correspondence decisions without dropping the revision
// identities of any comparison. Only --propose emits a candidate approval.
function propose(bundle) {
  const pins = pin(bundle), maps = [];
  const approvals = comparisons.map(spec => {
    const {revisions, relation, operation, ...alignment} = binding(response(bundle, compare(spec)).output);
    let map = maps.findIndex(x => JSON.stringify(x) === JSON.stringify(alignment));
    if (map < 0) map = maps.push(alignment) - 1;
    return {request: spec, revisions, map};
  });
  return {...pins, maps, approvals};
}

function inspect(bundle, accepted) {
  const {sources, transcript} = pin(bundle);
  assert.deepEqual(sources, accepted.sources, 'assembly differs from the accepted files');
  assert.equal(transcript, accepted.transcript, 'command results differ from the accepted run');
  assert.equal(accepted.approvals.length, comparisons.length);
  const books = new Map();
  const get = (...args) => response(bundle, args);
  const results = comparisons.map((spec, i) => {
    const {request, revisions, map} = accepted.approvals[i];
    assert.deepEqual(request, spec);
    const [operation, before, after, relation] = spec;
    const snapshot = get(...compare(spec)).output;
    assert.equal(snapshot.format, 'law.snapshot/2');
    assert.equal(snapshot.operation, operation);
    const alignment = accepted.maps[map];
    const expected = {...alignment, relation, revisions};
    if (operation === 'domains') expected.operation = operation;
    const summary = check(snapshot, expected);
    // All questions at one endpoint must describe the same book. The compiled
    // programs differ because a snapshot focuses on one relation or tuple.
    for (const [j, id] of [before, after].entries()) {
      const {source, interface: signature, libraries} = snapshot.books[j];
      const identity = {source, signature, libraries};
      if (books.has(id)) assert.deepEqual(books.get(id), identity, 'mixed editions of ' + id);
      books.set(id, identity);
    }
    return {operation, before, after, relation, alignment, summary, result: snapshot.result};
  });
  return {get, books, results};
}

module.exports = {collect, propose, inspect, execute};
