#!/usr/bin/env node
// Put the cases written from the statute to the actual engine.
//   run-cases.mjs [BOOK] [--show]
// The expected answers come from cases/BOOK.json, and the same facts in
// the words of the model from cases/BOOK.facts.
import assert from 'node:assert/strict';
import {execFile} from 'node:child_process';
import {existsSync,mkdtempSync,readFileSync,rmSync,writeFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {promisify} from 'node:util';
import {root,structure} from './solve.mjs';
const run=promisify(execFile),model=root+'experiments/planner/model/',show=process.argv.includes('--show');
const books=process.argv.slice(2).filter(a=>!a.startsWith('--')),tmp=mkdtempSync(join(tmpdir(),'cases-'));
const split=s=>s.match(/\??[^\s(]+\([^)]*\)/gu)??[],parsed=f=>{const [,name,args]=f.match(/^\??([^(]+)\(([^)]*)\)$/u);return {name,args:args.split(',')}};
export function records(text) {
  const out=new Map();let row;
  for(const line of text.split('\n')) {
    if(!line.trim()||line.startsWith('#'))continue;
    const [verb,...rest]=line.split(' ');
    if(!rest.length){out.set(verb,row={});continue}
    row[verb]=rest.join(' ');
  }
  return out;
}
let made=0;
// One record on the engine: always, never, or something still open.
async function ask(book,doc,facts,question) {
  const sorts=new Map(),roles=new Map([...doc.inputs,...doc.relations].map(d=>[d.name,d.roles.map(r=>r[1])]));
  for(const d of [...doc.inputs,...doc.relations])for(const [,s] of d.roles)sorts.set(s,new Set());
  for(const f of [...facts,...split(question)]){const {name,args}=parsed(f);assert(roles.has(name),'no '+name);assert.equal(args.length,roles.get(name).length,f);args.forEach((a,i)=>sorts.get(roles.get(name)[i]).add(a))}
  // A rule can name a value, such as seven years.
  const named=x=>{if(!Array.isArray(x))return;if(x[0]==='some'||x[0]==='every')env.set(x[1],x[2]);if(x[0]==='equal'&&x[1][0]==='role'&&x[2][0]==='value')sorts.get(env.get(x[1][1])).add(x[2][1]);x.forEach(named)};
  let env;for(const r of doc.relations)for(const c of r.clauses){env=new Map([...r.roles,...c.witnesses]);named(c.body)}
  for(const s of sorts.values())if(!s.size)s.add('nobody');
  const known=new Set(facts.map(f=>f.replace(/^\?/u,''))),lines=[...sorts].map(([s,m])=>'type '+s+' = '+[...m].join(', '));
  facts.forEach((f,i)=>lines.push(f[0]==='?'?'vary '+f.slice(1)+' = unknown'+i:'yes '+f));
  // What the case does not mention is known not to hold.
  const tuples=ss=>ss.reduce((ts,s)=>ts.flatMap(t=>[...sorts.get(s)].map(x=>[...t,x])),[[]]);
  for(const d of doc.inputs)if(d.mode==='open')for(const t of tuples(roles.get(d.name))){const f=d.name+'('+t+')';if(!known.has(f))lines.push('no '+f)}
  lines.push('define the_question()','  under "the question" if '+question.replace(/\(([^)]*)\)/gu,(_,a)=>'('+a.split(',').map(x=>'@'+x).join(',')+')'));
  const at=join(tmp,String(made++));
  writeFileSync(at+'.law',lines.join('\n')+'\n');
  writeFileSync(at+'.parts','book '+model+book+'.law lexicon '+root+'lexicons/he.txt\nbook '+at+'.law\n');
  try{const a=(await run(root+'.lake/build/bin/law',['ask',at+'.parts','the_question()'])).stdout.trim();return a==='always'?'yes':a==='never'?'no':'undecided'}
  catch(e){return 'refused: '+String(e.stdout+e.stderr).trim().split(' — ').at(-1)}
}
const plus7=d=>String(Number(d)+70000);
async function answer(book,doc,facts,question) {
  const one=facts.match(/one (\S+) \| (\S+)/u);
  if(one){const as=await Promise.all([one[1],one[2]].map(f=>answer(book,doc,facts.replace(one[0],f),question)));return as[0]===as[1]?as[0]:'undecided'}
  if(!question.startsWith('keep '))return ask(book,doc,split(facts),question);
  const day=question.match(/(\d{8})\)$/u)[1],starts=[...new Set(facts.match(/\b\d{8}\b/gu))].filter(d=>d<=day&&day<plus7(d));
  const as=await Promise.all(starts.map(d=>ask(book,doc,split(facts),question.slice(5).replace('*',d))));
  return as.find(a=>a.startsWith('refused'))??(as.includes('yes')?'yes':as.includes('undecided')?'undecided':'no');
}
try {
  for(const book of books.length?books:['bailees','used-car']) {
    const doc=structure(model+book+'.law'),facts=records(readFileSync(model+'cases/'+book+'.facts','utf8')),cases=[book,book+'-more'].map(f=>model+'cases/'+f+'.json').filter(f=>existsSync(f)).flatMap(f=>JSON.parse(readFileSync(f,'utf8')));
    assert.deepEqual([...facts.keys()],cases.map(c=>c.id));
    const out=[];
    for(let i=0;i<cases.length;i+=4)out.push(...await Promise.all(cases.slice(i,i+4).map(async c=>{
      const f=facts.get(c.id),got=await Promise.all([answer(book,doc,(f.both??'')+' '+(f.first??''),f.ask),answer(book,doc,(f.both??'')+' '+(f.then??''),f.later??f.ask)]);
      const readings=c.readings?.length?c.readings.map(r=>[r.answer,r.afterChange]):[[c.expect,c.expectAfter]];
      const ok=readings.findIndex(r=>r.join()===got.join());
      return {c,got,ok,readings};
    })));
    const wrong=out.filter(x=>x.ok<0),open=out.filter(x=>x.ok>=0&&x.c.readings?.length);
    for(const {c,got,readings} of wrong){process.exitCode=1;console.log('FAILED  '+book+' '+c.id+' · '+c.title+' · expected '+readings.map(r=>r.join(' then ')).join(', or ')+' · got '+got.join(' then '))}
    for(const {c,ok,got} of open)console.log('  disputed  '+c.id+' · '+c.title+' · the model takes reading '+(ok+1)+' of '+c.readings.length+' ('+got.join(' then ')+')');
    if(show)for(const {c,got} of out)console.log('  '+c.id+' '+got.join(' then '));
    if(!wrong.length)console.log('ok  '+book+' · the engine gives the expected answers in '+cases.length+' pairs of cases, '+open.length+' of them disputed');
  }
} finally{rmSync(tmp,{recursive:true})}
