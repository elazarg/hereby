#!/usr/bin/env node
// How many provisions can be printed and read back with no annotations?
//   coverage.mjs JOURNAL [STEP] [OFFSET] [LANGUAGE]
import {execFileSync} from 'node:child_process';
import {readdirSync,existsSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {planner} from './planner.mjs';
const root=fileURLToPath(new URL('../../',import.meta.url));
const [journal,step=10,offset=0,language='he']=process.argv.slice(2);
const names=readdirSync(journal).filter(n=>existsSync(journal+'/'+n+'/rules.law')).sort().filter((_,i)=>i%step===Number(offset));
const r={books:0,provisions:0,printed:0,declined:{},slowest:0};
for(const n of names) {
  const doc=JSON.parse(execFileSync(root+'.lake/build/bin/law',['--lexicon',root+'lexicons/he.txt','structure',journal+'/'+n+'/rules.law'],{encoding:'utf8',maxBuffer:1e9}));
  const p=planner(doc,{},language);r.books++;
  for(const rule of doc.relations) {
    const t0=performance.now(),q=p.provision(rule),ms=performance.now()-t0;
    if(ms>r.slowest){r.slowest=Math.round(ms);r.which=n.slice(0,30)+' '+rule.name}
    r.provisions++;
    if(p.print(q))r.printed++;
    else {
      const ops=new Set();(function walk(x){if(Array.isArray(x)){if(['across','applies','sum','size','sub','mul'].includes(x[0]))ops.add(x[0]);x.forEach(walk)}})(rule.clauses.map(c=>c.body));
      const why=[...ops].join('+')||q.declined.replace(/\d+/,'N');
      r.declined[why]=(r.declined[why]??0)+1;(r.examples??={})[why]??=n.slice(0,24)+' '+rule.name;
    }
  }
}
console.log(JSON.stringify(r,null,1));
