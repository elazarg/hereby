#!/usr/bin/env node
const assert = require('node:assert/strict');
const fs = require('node:fs');
const {collect, propose} = require('./evidence.cjs');
const {replay} = require('./check.cjs');
const {render} = require('./render.cjs');

function report(args) {
  const [mode, file] = args;
  const proposeOnly = mode === '--propose';
  const saved = mode === '--replay' || mode === '--recheck';
  assert(!args.length || (proposeOnly && args.length === 1) ||
    ((saved || mode === '--save') && file && args.length === 2),
    'usage: node report.cjs [--propose | --save FILE | --replay FILE | --recheck FILE]');
  const bundle = saved ? JSON.parse(fs.readFileSync(file, 'utf8')) : collect();
  const pins = proposeOnly ? propose(bundle) : require('./accepted.json');
  const markdown = render(replay(bundle, pins));
  if (mode === '--recheck') {
    // Only after validating the saved files against our separate approval.
    const fresh = collect(bundle.sources);
    assert.equal(render(replay(fresh, pins)), markdown);
  }
  if (mode === '--save') fs.writeFileSync(file, JSON.stringify(bundle) + '\n', {flag: 'wx'});
  return proposeOnly ? JSON.stringify(pins, null, 2) + '\n' : markdown;
}

if (require.main === module) {
  try { process.stdout.write(report(process.argv.slice(2))); }
  catch (e) { console.error('Cannot reproduce amendment report. ' + e.message); process.exitCode = 1; }
}
module.exports = {report};
