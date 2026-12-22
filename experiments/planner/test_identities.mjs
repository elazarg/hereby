#!/usr/bin/env node
// Does identities.mjs report the participants that were lost, and only
// those? Each record it gives is put to the engine as well.
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {mkdtempSync,readFileSync,rmSync,writeFileSync,existsSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {identities,decisions} from './identities.mjs';
import {root,structure} from './model/solve.mjs';
const tmp=mkdtempSync(join(tmpdir(),'identities-')),law=(...a)=>execFileSync(root+'.lake/build/bin/law',a,{encoding:'utf8',stdio:['ignore','pipe','pipe']}).trim();
let made=0,put=0;
const find=text=>{
  const at=join(tmp,made+++'.law');writeFileSync(at,text+'\n');
  const doc=JSON.parse(law('structure',at)),rows=identities(doc);
  for(const {record:r} of rows)if(r) {
    writeFileSync(at,Object.entries(r.domain).map(([s,m])=>'type '+s+' = '+m.join(', ')).concat(text.split('\n').filter(l=>!l.startsWith('type ')),r.facts.map(f=>'yes '+f)).join('\n')+'\n');
    assert.equal(law('ask',at,r.question),r.now?'always':'never',r.question);put++;
  }
  return rows;
};
const keys=text=>find(text).map(r=>r.key+(r.record?'':' (no record)'));
const inputs=['type Person = p','type Thing = t','type Act = a','type Cost = c','input keeps(Person,Thing) closed','input owns(Person,Thing) closed','input needed(Act,Thing) closed','input cost(Cost,Act,Thing) closed'];
const book=(...l)=>[...inputs,...l].join('\n');
const may='define may(k:Person,a:Act)\n  under "6" for t:Thing if keeps(k,t) and needed(a,t)';
const test=(name,f)=>{f();console.log('ok  '+name)};
try {
  test('an action for one thing is charged to another',()=>{
    const rows=find(book(may,'define owes(o:Person,k:Person,c:Cost)\n  under "8" for t:Thing, a:Act if keeps(k,t) and owns(o,t) and may(k,a) and cost(c,a,t)'));
    assert.deepEqual(rows.map(r=>r.key),['owes.t ~ may.t']);
    assert.equal(rows[0].record.now,true);assert.equal(rows[0].record.joined,false);
  });
  test('nothing is lost if the result says for which thing',()=>assert.deepEqual(keys(book(
    'define may(k:Person,a:Act,t:Thing)\n  under "6" if keeps(k,t) and needed(a,t)',
    'define owes(o:Person,k:Person,c:Cost)\n  under "8" for t:Thing, a:Act if keeps(k,t) and owns(o,t) and may(k,a,t) and cost(c,a,t)')),[]));
  test('two owners of one thing, although a keeper is a person too',()=>{
    const rows=keys(book('input told(Person,Person) closed',
      'define liable(k:Person,t:Thing)\n  under "2" for o:Person if keeps(k,t) and owns(o,t) and not told(k,o)',
      'define paid(o:Person,k:Person)\n  under "5" for t:Thing if owns(o,t) and liable(k,t)'));
    assert.deepEqual(rows,['paid.o ~ liable.o']);
  });
  test('two people are not one because both are people',()=>assert.deepEqual(keys(book('input signed(Person,Thing) closed',
    'define valid(t:Thing)\n  under "1" for clerk:Person if signed(clerk,t)',
    'define receives(o:Person,t:Thing)\n  under "2" if owns(o,t) and valid(t)')),[]));
  test('somebody who is not an owner is not mistaken for one',()=>assert.deepEqual(keys(book('input gave(Person,Thing,Person) closed',
    'define strict(k:Person,t:Thing)\n  under "3" if some x:Person (gave(k,t,x) and not owns(x,t))',
    'define paid(o:Person,k:Person)\n  under "5" for t:Thing if owns(o,t) and strict(k,t)')),[]));
  test('two grounds of one result do not meet',()=>assert.deepEqual(keys(book(
    'define busy(k:Person)\n  under "1" for t:Thing if keeps(k,t)\n  under "2" for t:Thing if owns(k,t) and keeps(k,t)',
    'define free(k:Person)\n  under "3" if not busy(k)')),[]));
  // The same two rules, with and without a promise about the facts.
  const loss=['type Loss = l','input harmed(Loss,Thing) closed','define liable(k:Person,l:Loss)\n  under "2" for t:Thing if keeps(k,t) and harmed(l,t)','define paid(o:Person,k:Person,l:Loss)\n  under "5" for t:Thing if owns(o,t) and harmed(l,t) and liable(k,l)'];
  test('one fire harms two things, unless a loss is of one thing',()=>{
    assert.deepEqual(keys(book(...loss)),['paid.t ~ liable.t']);
    assert.deepEqual(keys(book(...loss,'assume every l:Loss (count t:Thing (harmed(l,t)) <= 1)')),[]);
    // A promise the other way round does not help.
    assert.deepEqual(keys(book(...loss,'assume every t:Thing (count l:Loss (harmed(l,t)) <= 1)')),['paid.t ~ liable.t']);
  });
  // Found by an outside review. The promise is about the main thing only,
  // and an emergency can concern another.
  const main=(...l)=>find(book('input main(Person,Thing) closed','input urgent(Act,Thing) closed','input insured(Thing) closed','assume every k:Person (count t:Thing (main(k,t)) <= 1)',...l)).map(r=>r.key+(r.record?'':' (no record)'));
  test('a promise about one alternative does not settle the others',()=>{
    const owes='define owes(k:Person,c:Cost)\n  under "8" for t:Thing, a:Act if keeps(k,t) and (main(k,t) or insured(t)) and may(k,a) and cost(c,a,t)';
    assert.deepEqual(main('define may(k:Person,a:Act)\n  under "6" for t:Thing if keeps(k,t) and (main(k,t) or urgent(a,t))',owes),['owes.t ~ may.t']);
    // The same with a ground for each, and with the choice one rule away.
    assert.deepEqual(main('define may(k:Person,a:Act)\n  under "6" for t:Thing if keeps(k,t) and main(k,t) and needed(a,t)\n  under "7" for t:Thing if keeps(k,t) and urgent(a,t)',owes),['owes.t ~ may.t']);
    assert.deepEqual(main('define fit(k:Person,a:Act,t:Thing)\n  under "5" if main(k,t)\n  under "5a" if urgent(a,t)','define may(k:Person,a:Act)\n  under "6" for t:Thing if keeps(k,t) and fit(k,a,t)',owes),['owes.t ~ may.t']);
    // If both rules always speak of the main thing, it is one thing.
    assert.deepEqual(main('define may(k:Person,a:Act)\n  under "6" for t:Thing if keeps(k,t) and main(k,t) and (needed(a,t) or urgent(a,t))',owes.replace('(main(k,t) or insured(t))','main(k,t) and insured(t)')),[]);
  });
  test('an exception that forgets for which thing it was made',()=>{
    const [r]=find(book('input excused(Person,Thing) closed','define exempt(k:Person)\n  under "4" for t:Thing if keeps(k,t) and excused(k,t)','define liable(k:Person,t:Thing)\n  under "2" if keeps(k,t) and not exempt(k)'));
    assert.equal(r.key,'liable.t ~ exempt.t');assert.equal(r.record.now,false);assert.equal(r.record.joined,true);
  });
  test('every loss in the two models was repaired or decided, with a case',()=>{
    for(const b of ['used-car','bailees']) {
      const at=root+'experiments/planner/model/',rows=identities(structure(at+b+'.law')),known=existsSync(at+b+'.identities')?decisions(readFileSync(at+b+'.identities','utf8')):new Map();
      assert.deepEqual(rows.map(r=>r.key).sort(),[...known.keys()].sort());
      const cases=new Set(JSON.parse(readFileSync(at+'cases/'+b+'.json','utf8')).map(c=>c.id));
      for(const [k,d] of known){assert(['apart','open'].includes(d.verdict)&&d.why,k);assert(d.cases.length&&d.cases.every(c=>cases.has(c)),k+' needs a case')}
      for(const r of rows)assert(r.record,r.key);
    }
  });
  console.log('ok  the engine gives the same answer in '+put+' records');
} finally{rmSync(tmp,{recursive:true})}
