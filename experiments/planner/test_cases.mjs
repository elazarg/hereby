#!/usr/bin/env node
// Can the tools that check the models be wrong without saying so?
// Each of these was, until a review by another model tried it.
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {mkdtempSync,rmSync,writeFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {root} from './model/solve.mjs';
import {quick,verdict} from './model/run-cases.mjs';
import {parts,stale} from './model/unused.mjs';
import {presumed} from './presumed.mjs';
import {uncovered,coverage} from './identities.mjs';
import {compile} from './words.mjs';

const tmp=mkdtempSync(join(tmpdir(),'tools-')),book=(...lines)=>{const at=join(tmp,'b.law');writeFileSync(at,lines.join('\n')+'\n');return JSON.parse(execFileSync(root+'.lake/build/bin/law',['structure',at],{encoding:'utf8'}))};
try {
  // An answer that no reading gives is wrong, whichever reading is taken.
  const two={takes:1,expected:[['yes','no'],['no','no']]};
  assert.equal(verdict(two,['yes','no']).ok,true);
  for(const got of [['no','no'],['yes','yes'],['undecided','no']])assert.equal(verdict(two,got).ok,false,got.join());
  assert.equal(verdict({takes:0,expected:[['yes','no']]},['yes','yes']).ok,false);
  // A known miss has to go on being one, and a refusal is no answer at all.
  const miss={takes:0,misses:'why',expected:[['yes','no']]};
  assert.deepEqual([['no','no'],['yes','no'],['refused: x','no']].map(g=>verdict(miss,g).ok),[true,false,false]);
  console.log('ok  an answer outside every permitted reading fails');

  // Unknown facts: those that cannot matter are left out, and too many of
  // the others are refused and never cut short.
  const doc=book('type Person = p','type Thing = t','input held(Person,Thing) open','input lent(Person,Thing) open','define liable(p:Person,t:Thing)','  under "1" if held(p,t)','define any(p:Person)','  under "2" for t:Thing if held(p,t)');
  const ask=quick(doc);
  for(const n of [1,31,32,40])assert.equal(ask(Array.from({length:n},(_,i)=>i?'?lent(Ada,t'+i+')':'?held(Ada,t0)'),'liable(Ada,t0)'),'undecided',String(n));
  assert.match(ask(Array.from({length:32},(_,i)=>'?held(Ada,t'+i+')'),'any(Ada)'),/^refused: .*32 unknown/u);
  console.log('ok  many unknown facts are answered or refused, and not miscounted');

  // Two names of fixed people are not one person.
  const fixed=book('type Person = Ada, Ben','input transfer(Person,Person) closed','define gave(giver:Person,taker:Person)','  under "1" if giver = @Ada and taker = @Ben and transfer(giver,taker)','define moved(giver:Person,taker:Person)','  under "2" if transfer(giver,taker)');
  const {record,errors}=compile(['noun Person | en the person; a person; person','role transfer 1 | en the giver; a giver; giver','role transfer 2 | en the taker; a taker; taker',
    'say transfer | event | subject 1 | en transferred it to {2}; did not transfer it to {2}','say gave | event | subject 1 | en gave it to {2}; did not give it to {2}','say moved | event | subject 1 | en moved it to {2}; did not move it to {2}'].join('\n')+'\n',fixed);
  assert.deepEqual(errors,[]);
  const rows=presumed(fixed,record);
  assert.deepEqual(rows.map(r=>r.key),['moved · giver = taker']);
  // The record that is shown has to be about one person.
  for(const r of rows)assert.equal(new Set(r.facts[0].match(/\((.*)\)/u)[1].split(',')).size,1,r.facts.join());
  console.log('ok  a record with two different people is no evidence that they are one');

  // A decision for a whole group covers the pairs that somebody looked at.
  const known=new Map([['* ~ r.x',{verdict:'apart'}],['a.y ~ q.z',{verdict:'open'}]]),pairs=['a.b ~ r.x','c.d ~ r.x','a.y ~ q.z'].map(key=>({key}));
  assert.deepEqual(uncovered(pairs,known,new Set(['a.b ~ r.x'])),['c.d ~ r.x']);
  assert.deepEqual(coverage(pairs,known),{pairs:3,decisions:2,apart:2,open:1,undecided:0});
  console.log('ok  a new pair under an old group decision is noticed, and open ones are counted as open');

  // An entry about a condition that is gone is stale in every share.
  const names=[...parts(fixed)].map(p=>p[0]);assert.deepEqual(stale(fixed,new Map([[names[0],'why'],['liable · condition gone(p)','why']])),['liable · condition gone(p)']);
  console.log('ok  an entry about a condition that no longer exists is noticed');
} finally{rmSync(tmp,{recursive:true})}
