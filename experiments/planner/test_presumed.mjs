#!/usr/bin/env node
// Does presumed.mjs notice when a name says more than its rule?
import assert from 'node:assert/strict';
import {existsSync,readFileSync} from 'node:fs';
import {presumed,accepted} from './presumed.mjs';
import {root,structure} from './model/solve.mjs';
import {vocabulary} from './words.mjs';
const at=root+'experiments/planner/model/';
for(const b of ['used-car','bailees','lost-property']) {
  const doc=structure(at+b+'.law'),known=existsSync(at+b+'.presumed')?accepted(readFileSync(at+b+'.presumed','utf8')):new Map(),rows=presumed(doc,vocabulary(at+b+'.txt',doc));
  assert.deepEqual(rows.map(r=>r.key).sort(),[...known.keys()].sort());for(const [k,why] of known)assert(why,k);
}
console.log('ok  two names in a sentence of the models are two people, or somebody said why not');
const doc=structure(at+'bailees.law'),record=vocabulary(at+'bailees.txt',doc),keys=d=>presumed(d,record).map(r=>r.key);
// Take out every "is not the same person", and then each assumption.
const same=x=>x[0]==='not'&&x[1][0]==='equal',drop=x=>!Array.isArray(x)?x:x[0]==='and'?[x[1],x[2]].map(drop).filter(y=>!same(y)).reduce((a,b)=>['and',a,b]):x.map(drop);
const loose={...doc,relations:doc.relations.map(r=>({...r,clauses:r.clauses.map(c=>({...c,body:drop(c.body)}))}))};
assert.deepEqual(keys(loose).sort(),['אחראי_כשואל · ש = א','רשאי_לתבוע · ב = א','רשאי_לתבוע · ש = א'].sort());
console.log('ok  a third party who could be the keeper or the owner is noticed');
assert(keys({...doc,assumptions:doc.assumptions.slice(1)}).includes('חייב_לשפות · ב = ש'));
console.log('ok  an owner who could be the keeper is noticed');
