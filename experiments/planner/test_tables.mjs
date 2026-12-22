#!/usr/bin/env node
// tables.mjs has to give the answers of the engine.
//   test_tables.mjs [COUNT] [SEED]
// Take the record of a case, drop some of its facts, borrow others from
// other cases, ask about any result at all, and put it to both.
import assert from 'node:assert/strict';
import {mkdtempSync,rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {root,structure} from './model/solve.mjs';
import {answer,engine,load,quick} from './model/run-cases.mjs';
const count=Number(process.argv[2]??40);let seed=Number(process.argv[3]??1);
const random=n=>{seed=(seed+0x6D2B79F5)|0;let t=Math.imul(seed^seed>>>15,1|seed);t=t+Math.imul(t^t>>>7,61|t)^t;return ((t^t>>>14)>>>0)%n},pick=xs=>xs[random(xs.length)];
const tmp=mkdtempSync(join(tmpdir(),'tables-')),tally={};
try {
  for(const book of ['lost-property','bailees','used-car']) {
    const doc=structure(root+'experiments/planner/model/'+book+'.law'),ask=engine(book,doc,tmp),own=quick(doc),cases=load(book),jobs=[];
    // A fact as a list, so that somebody from another case can take a place.
    const facts=s=>(s.match(/\??[^\s(]+\([^)]*\)/gu)??[]),named=new Map([...doc.inputs,...doc.relations].map(d=>[d.name,d.roles.map(r=>r[1])]));
    for(let i=0;i<(book==='lost-property'?count:count/4);i++) {
      const side=pick(pick(cases).sides),mine=facts(side.facts).filter(()=>random(8)),by={};
      for(const f of mine){const [,n,a]=f.match(/^\??([^(]+)\((.*)\)$/u);a.split(',').forEach((x,j)=>(by[named.get(n)[j]]??=new Set()).add(x))}
      const someone=s=>by[s]?pick([...by[s]]):/^\d/u.test(s)?s:'nobody',dates=[...by['תאריך']??['20200101']];
      const put=d=>d.name+'('+d.roles.map(([,s])=>s==='תאריך'||s==='יום_נבדק'?pick(dates):s==='שנים'?'7':someone(s))+')';
      for(let j=random(4);j>0;j--)mine.push(put(pick(doc.inputs.filter(d=>d.name!=='כעבור'))));
      const seen=new Set(),record=mine.filter(f=>{const k=f.replace(/^\?/u,'');return !seen.has(k)&&seen.add(k)}).join(' '),question=put(pick(doc.relations));
      jobs.push([record,question]);
    }
    for(let i=0;i<jobs.length;i+=2)await Promise.all(jobs.slice(i,i+2).map(async([record,question])=>{
      const a=await answer(ask,record,question),b=await answer(own,record,question),short=x=>x.startsWith('refused')?'refused':x;
      if(/grounding needs/u.test(a)){tally['too large']=(tally['too large']??0)+1;return}
      assert.equal(short(b),short(a),book+'\n'+record+'\n'+question+'\n'+a);tally[short(a)]=(tally[short(a)]??0)+1;
    }));
  }
  console.log('ok  the tables and the engine agree: '+Object.entries(tally).map(([k,v])=>v+' '+k).join(', '));
} finally{rmSync(tmp,{recursive:true})}
