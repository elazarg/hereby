// Rules as data, and their answers for one record. A fact that is not
// given counts as false here. The engine can also leave it open, so use
// this only to compare many complete records quickly. See run-cases.mjs.
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
export const root=fileURLToPath(new URL('../../../',import.meta.url));
export const structure=f=>JSON.parse(execFileSync(root+'.lake/build/bin/law',['--lexicon',root+'lexicons/he.txt','structure',f],{encoding:'utf8',maxBuffer:1e9}));
// Answers for one record: `facts` holds "name(a,b)", `domain` the members.
export function solver(doc,facts,domain) {
  const memo=new Map(),rules=new Map(doc.relations.map(r=>[r.name,r])),arg=(x,env)=>x[0]==='role'?env[x[1]]:x[1];
  const over=(bs,env,f)=>{if(!bs.length)return f(env);const [[n,s],...rest]=bs;assert(domain[s],s);return domain[s].some(v=>over(rest,{...env,[n]:v},f))};
  const holds=(x,env)=>{
    const [op,a,b,c]=x;
    if(op==='and')return holds(a,env)&&holds(b,env);
    if(op==='or')return holds(a,env)||holds(b,env);
    if(op==='not')return !holds(a,env);
    if(op==='some')return over([[a,b]],env,e=>holds(c,e));
    if(op==='equal')return arg(a,env)===arg(b,env);
    if(op==='compare'){const x=Number(arg(b,env)),y=Number(arg(c,env));const by={'≥':x>=y,'<':x<y,'≤':x<=y,'>':x>y,'=':x===y};assert(a in by,a);return by[a]}
    assert.equal(op,'call');return ask(a,...b.map(y=>arg(y,env)));
  };
  const ask=(name,...args)=>{
    const k=name+'('+args+')',r=rules.get(name);
    if(!r)return facts.has(k);
    if(!memo.has(k)){const env=Object.fromEntries(r.roles.map(([n],i)=>[n,args[i]]));memo.set(k,r.clauses.some(cl=>over(cl.witnesses,env,e=>holds(cl.body,e))))}
    return memo.get(k);
  };
  return ask;
}
