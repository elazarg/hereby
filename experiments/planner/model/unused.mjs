#!/usr/bin/env node
// Which parts of the rules do the cases never test?
//   unused.mjs [BOOK] [--engine]
// Take out one ground, one alternative or one condition at a time, and put
// all the cases again. If no answer changes, that part could be wrong without
// anybody noticing. BOOK.untested lists those that we know of, with why.
import assert from 'node:assert/strict';
import {existsSync,readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {root,structure} from './solve.mjs';
import {answer,load,members} from './run-cases.mjs';
import {evaluate} from '../identities.mjs';
const model=root+'experiments/planner/model/';
// The same answers as the engine, for one record, without starting it.
export const quick=doc=>(facts,question)=>{
  const {sorts}=members(doc,facts,question),domain=Object.fromEntries([...sorts].map(([s,m])=>[s,[...m]])),open=facts.filter(f=>f[0]==='?').map(f=>f.slice(1)),known=facts.filter(f=>f[0]!=='?'),seen=new Set();
  for(let bits=0;bits<1<<open.length;bits++) {
    const e=evaluate(doc,new Set([...known,...open.filter((_,i)=>bits>>i&1)]),domain);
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
    if(r.clauses.length>1)yield [at+' · the whole ground',put(r.clauses.filter((_,j)=>j!==k))];
    for(const [n,body] of without(c.body))yield [at+' · '+n,put(r.clauses.map((d,j)=>j===k?{...d,body}:d))];
  }
}
const answers=(doc,cases)=>Promise.all(cases.map(async c=>(await Promise.all(c.sides.map(s=>answer(quick(doc),s.facts,s.question)))).join()));
export async function unused(book) {
  const doc=structure(model+book+'.law'),cases=load(book),now=await answers(doc,cases);
  cases.forEach((c,i)=>assert((c.expected[(c.takes||1)-1].join()===now[i])!==!!c.misses,c.id));
  const missed=[];let n=0;
  for(const [name,other] of parts(doc)){n++;if((await answers(other,cases)).join('|')===now.join('|'))missed.push(name)}
  return {missed,n};
}
if(process.argv[1]&&import.meta.url===pathToFileURL(process.argv[1]).href)for(const book of process.argv[2]?[process.argv[2]]:['bailees','used-car']) {
  const {missed,n}=await unused(book),file=model+book+'.untested',known=new Map(existsSync(file)?readFileSync(file,'utf8').split('\n').filter(l=>l.trim()&&!l.startsWith('#')).map(l=>l.split(' | ')):[]);
  for(const m of missed)if(!known.has(m)){process.exitCode=1;console.log('UNTESTED  '+book+' · '+m)}
  for(const k of known.keys())if(!missed.includes(k)){process.exitCode=1;console.log('STALE  '+book+' · '+k+' is tested now')}
  console.log((missed.every(m=>known.has(m))?'ok  ':'FAILED  ')+book+' · '+(n-missed.length)+' of '+n+' parts of the rules are tested by some case, and '+known.size+' are known not to be');
}
