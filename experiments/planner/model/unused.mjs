#!/usr/bin/env node
// Which parts of the rules do the cases never test?
//   unused.mjs [BOOK] [K/N]   (every Nth part, starting with K)
// Take out one ground, one alternative or one condition at a time, and put
// all the cases again. If no answer changes, that part could be wrong without
// anybody noticing. BOOK.untested lists those that we know of, with why.
import assert from 'node:assert/strict';
import {existsSync,readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {root,structure} from './solve.mjs';
import {answer,dated,load,members} from './run-cases.mjs';
import {tables} from './tables.mjs';
const model=root+'experiments/planner/model/';
// The same answers as the engine, for one record, without starting it.
// `whole` is the book before a part of it was taken out.
export const quick=(doc,whole)=>(facts,question)=>{
  const dates=whole&&dated(whole,facts,question).join().match(/\b\d{8}\b/gu);
  const {sorts}=members(doc,facts,question),domain=Object.fromEntries([...sorts].map(([s,m])=>[s,[...m]])),open=facts.filter(f=>f[0]==='?').map(f=>f.slice(1)),known=facts.filter(f=>f[0]!=='?'),seen=new Set();
  for(let bits=0;bits<1<<open.length;bits++) {
    const e=tables(doc,[...known,...open.filter((_,i)=>bits>>i&1)],domain,dates&&[...new Set(dates)]);
    if(e.allowed())seen.add(question.split(' or ').some(q=>{const [,n,a]=q.match(/^([^(]+)\((.*)\)$/u);return e.ask(n,...a.split(','))}));
  }
  return !seen.size?'refused: no such record':seen.size>1?'undecided':seen.has(true)?'yes':'no';
};
const flat=(op,x)=>x[0]===op?x.slice(1).flatMap(y=>flat(op,y)):[x],join=(op,xs)=>xs.reduce((a,b)=>[op,a,b]);
export const brief=x=>{
  const t=a=>a[0]==='role'?a[1]:'@'+a[1];
  return x[0]==='call'?x[1]+'('+x[2].map(t)+')':x[0]==='not'?'not '+brief(x[1]):x[0]==='and'||x[0]==='or'?'('+flat(x[0],x).map(brief).join(' '+x[0]+' ')+')':x[0]==='equal'?t(x[1])+' = '+t(x[2]):x[0]==='compare'?t(x[2])+' '+x[1]+' '+t(x[3]):x[0]+' '+x[1]+' '+brief(x[3]);
};
// Every way to leave one part out of a condition.
function* without(x) {
  if(!Array.isArray(x))return;
  const [op]=x;
  if(op==='and'||op==='or') {
    const xs=flat(op,x);
    for(const [i,y] of xs.entries()) {
      yield [(op==='and'?'condition ':'alternative ')+brief(y),join(op,xs.filter((_,j)=>j!==i))];
      for(const [n,z] of without(y))yield [n,join(op,xs.map((w,j)=>j===i?z:w))];
    }
  } else if(op==='not')for(const [n,z] of without(x[1]))yield [n,['not',z]];
  else if(op==='some'||op==='every')for(const [n,z] of without(x[3]))yield [n,[op,x[1],x[2],z]];
}
export function* parts(doc) {
  for(const [i,r] of doc.relations.entries())for(const [k,c] of r.clauses.entries()) {
    const put=clauses=>({...doc,relations:doc.relations.map((q,j)=>j===i?{...r,clauses}:q)}),at=r.name+(r.clauses.length>1?' ('+(k+1)+')':'');
    if(r.clauses.length>1)yield [at+' · the whole ground',put(r.clauses.filter((_,j)=>j!==k)),r.name];
    for(const [n,body] of without(c.body))yield [at+' · '+n,put(r.clauses.map((d,j)=>j===k?{...d,body}:d)),r.name];
  }
}
const answers=async(doc,c,whole)=>(await Promise.all(c.sides.map(s=>answer(quick(doc,whole),s.facts,s.question)))).join();
// What a question leads to. A part of any other rule cannot change its answer.
export const reach=doc=>{
  const rules=new Map(doc.relations.map(r=>[r.name,r])),calls=x=>!Array.isArray(x)?[]:[...(x[0]==='call'?[x[1]]:[]),...x.flatMap(calls)];
  return names=>{const seen=new Set(),go=n=>{if(rules.has(n)&&!seen.has(n)){seen.add(n);rules.get(n).clauses.forEach(c=>calls(c.body).forEach(go))}};names.forEach(go);return seen};
};
export async function unused(book,[k,of]=[0,1]) {
  const doc=structure(model+book+'.law'),near=reach(doc),cases=load(book).map(c=>({...c,near:near(c.sides.flatMap(s=>s.question.match(/[^\s(]+(?=\()/gu)))})),now=new Map();
  for(const c of cases){now.set(c,await answers(doc,c));assert((c.expected[(c.takes||1)-1].join()===now.get(c))!==!!c.misses,c.id+' · '+now.get(c))}
  const missed=[];let n=0;
  for(const [name,other,rule] of parts(doc)) {
    if(n++%of!==k)continue;
    let told=false;
    for(const c of cases)if(c.near.has(rule)&&await answers(other,c,doc)!==now.get(c)){told=true;break}
    if(!told)missed.push(name);
  }
  return {missed,n:Math.floor((n-k-1)/of)+1};
}
if(process.argv[1]&&import.meta.url===pathToFileURL(process.argv[1]).href)for(const book of process.argv[2]?[process.argv[2]]:['bailees','used-car']) {
  const share=process.argv[3]?.split('/').map(Number),{missed,n}=await unused(book,share),file=model+book+'.untested',known=new Map(existsSync(file)?readFileSync(file,'utf8').split('\n').filter(l=>l.trim()&&!l.startsWith('#')).map(l=>l.split(' | ')):[]);
  for(const m of missed)if(!known.has(m)){process.exitCode=1;console.log('UNTESTED  '+book+' · '+m)}
  // A share cannot tell what became of the parts of another.
  const all=new Set([...parts(structure(model+book+'.law'))].filter((_,i)=>!share||i%share[1]===share[0]).map(p=>p[0]));
  for(const k of known.keys())if(!missed.includes(k)&&(!share||all.has(k))){process.exitCode=1;console.log('STALE  '+book+' · '+k+' is tested now')}
  console.log((missed.every(m=>known.has(m))?'ok  ':'FAILED  ')+book+' · '+(n-missed.length)+' of '+n+' parts of the rules'+(share?' in share '+share.join('/'):'')+' are tested by some case, and '+missed.filter(m=>known.has(m)).length+' are known not to be');
}
