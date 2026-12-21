// Stream one question at a time from cases/replay.py. The reader gets only
// the direct CLI answer. The expected verdict and grounds come from registers.
const assert = require('node:assert/strict');
const {check} = require('./snapshot.cjs');
const {readAnswer} = require('../runtime/answer.js');

const counts = {ask:0, why:0, errors:0, yes:0, no:0, excluded:0};
const input = require('node:readline').createInterface({input:process.stdin, crlfDelay:Infinity});
input.on('line', line => {
  const [label, snapshot, answer] = JSON.parse(line);
  try {
    if(answer===null) {
      assert.equal(snapshot.format,'law.snapshot/1');
      assert(['invalid','inconsistent'].includes(snapshot.status));
      assert.equal(snapshot.failure.reason,snapshot.status);
      assert(!Object.hasOwn(snapshot,'result'));
      counts.errors++;
      return;
    }
    assert.deepEqual(snapshot.result,answer);
    const reader=readAnswer(answer);
    let visited=0;
    check(snapshot,undefined,(settings,expected)=>{
      assert.deepEqual(reader.at(settings.reverse()),expected);
      counts[expected.kind]++;
      visited++;
    });
    assert.equal(visited,2**reader.parameters.length);
    counts[snapshot.operation]++;
  } catch(error) {
    console.error(label);
    throw error;
  }
});
input.on('close',()=>{
  assert(counts.ask&&counts.why,'incomplete question stream');
  console.log('Source replay',counts);
});
