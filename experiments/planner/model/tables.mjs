// The answers of a book for one record, without listing every combination
// of its members. Each definition becomes a table, and its conditions are
// taken in the order in which they narrow the search. The engine lists all
// combinations, which is more than it will take when a rule has four dates.
// test_tables.mjs holds the two against each other.
//
// Law speaks of periods, and the engine has no calendar. A book that needs
// one asks whether a date is so many months after another. The answer is
// worked out here, and `ends` says which dates that brought in.
import assert from 'node:assert/strict';
export const calendar='כעבור';
export const months=(d,n)=>{const y=Number(d.slice(0,4)),m=Number(d.slice(4,6))-1+n,last=new Date(Date.UTC(y,m+1,0)),day=Math.min(Number(d.slice(6)),last.getUTCDate());return String(last.getUTCFullYear()*10000+(last.getUTCMonth()+1)*100+day)};
const flat=(op,x)=>x[0]===op?x.slice(1).flatMap(y=>flat(op,y)):[x],number=x=>Number(String(x).replace(/\D/gu,''));
export function tables(doc,facts,domain) {
  const rows=new Map(doc.inputs.map(d=>[d.name,[]])),keys=new Map(doc.inputs.map(d=>[d.name,new Set()])),rules=new Map(doc.relations.map(r=>[r.name,r])),ends=new Map(),busy=new Set(),loose=new Set(),memo=new Map();
  for(const f of facts){const [,n,a]=f.match(/^([^(]+)\((.*)\)$/u);rows.get(n).push(a.split(','));keys.get(n).add(a)}
  let fresh=0;
  const val=(a,env)=>a[0]==='role'?env[a[1]]:String(a[1]);
  const free=(x,env,own=new Set())=>x[0]==='role'?own.has(x[1])||env[x[1]]!==undefined?[]:[x[1]]:['some','every','count'].includes(x[0])?free(x[3],env,new Set([...own,x[1]])):x[0]==='call'?x[2].flatMap(a=>free(a,env,own)):Array.isArray(x)?x.slice(1).filter(Array.isArray).flatMap(y=>free(y,env,own)):[];
  const after=(x,env)=>{const [n,a,b]=x[2].map(y=>val(y,env));if(n===undefined||a===undefined||!/^\d{8}$/u.test(a))return null;const e=months(a,Number(n));if(b===undefined||b===e)ends.set(n+','+a,e);return e};
  const amount=(y,env,sorts)=>y[0]==='count'?domain[y[2]].filter(m=>holds(y[3],{...env,[y[1]]:m},{...sorts,[y[1]]:y[2]})).length:number(val(y,env));
  const holds=(x,env,sorts)=>{for(const _ of all([x],env,sorts))return true;return false};
  const renamed=(x,from,to)=>!Array.isArray(x)?x:x[0]==='role'?x[1]===from?['role',to]:x:x.map(y=>renamed(y,from,to));
  // Every way to make all of these conditions true.
  function* all(xs,env,sorts) {
    xs=xs.flatMap(x=>flat('and',x));
    if(!xs.length){yield env;return}
    const take=i=>xs.filter((_,j)=>j!==i),open=xs.map(x=>new Set(free(x,env)).size);
    let i=xs.findIndex((x,j)=>x[0]==='some');
    if(i>=0){const [,v,s,b]=xs[i],w=v+'·'+fresh++;yield* all([...take(i),renamed(b,v,w)],env,{...sorts,[w]:s});return}
    // A test with nothing left to find.
    i=xs.findIndex((x,j)=>!open[j]);
    if(i>=0) {
      const x=xs[i],[op,a,b,c]=x;let yes;
      if(op==='or')yes=x.slice(1).some(y=>holds(y,env,sorts));
      else if(op==='not')yes=!holds(a,env,sorts);
      else if(op==='every')yes=domain[b].every(m=>holds(c,{...env,[a]:m},{...sorts,[a]:b}));
      else if(op==='equal')yes=val(a,env)===val(b,env);
      else if(op==='compare'){const l=amount(b,env,sorts),r=amount(c,env,sorts);yes={'≥':l>=r,'<':l<r,'≤':l<=r,'>':l>r,'=':l===r}[a]}
      else {assert.equal(op,'call',op);yes=a===calendar?after(x,env)===val(b[2],env):test(a,b.map(y=>val(y,env)))}
      if(yes)yield* all(take(i),env,sorts);
      return;
    }
    i=xs.findIndex(x=>x[0]==='equal'&&x.slice(1).some(a=>val(a,env)!==undefined));
    if(i>=0){const [,a,b]=xs[i],[v,k]=val(a,env)===undefined?[a[1],val(b,env)]:[b[1],val(a,env)];yield* all(take(i),{...env,[v]:k},sorts);return}
    i=xs.findIndex(x=>x[0]==='call'&&x[1]===calendar&&after(x,env)!==null&&val(x[2][2],env)===undefined);
    if(i>=0){yield* all(take(i),{...env,[xs[i][2][2][1]]:after(xs[i],env)},sorts);return}
    // The call that fixes most.
    const calls=xs.map((x,j)=>[x,j]).filter(([x])=>x[0]==='call'&&x[1]!==calendar&&(table(x[1]),!loose.has(x[1])));
    if(calls.length) {
      const [x,j]=calls.map(([x,j])=>{const t=rows.get(x[1]).filter(r=>x[2].every((a,k)=>val(a,env)===undefined||val(a,env)===r[k]));return [x,j,t]}).sort((a,b)=>a[2].length-b[2].length)[0];
      for(const r of rows.get(x[1])){const next={...env};if(x[2].every((a,k)=>{const v=val(a,next);if(v===undefined){next[a[1]]=r[k];return true}return v===r[k]}))yield* all(take(j),next,sorts)}
      return;
    }
    i=xs.findIndex(x=>x[0]==='or');
    if(i>=0){for(const y of flat('or',xs[i]))yield* all([...take(i),y],env,sorts);return}
    const v=free(xs[open.indexOf(Math.min(...open))],env)[0];
    yield* each(v,sorts,m=>all(xs,{...env,[v]:m},sorts));
  }
  // Nothing narrows this one down, so every member is tried. The table is
  // then about the dates of the record alone, and a date that a period
  // brought in has to be put to the definition itself.
  function* each(v,sorts,f){if(domain[sorts[v]].some(m=>/^\d{8}$/u.test(m)))for(const b of busy)loose.add(b);for(const m of domain[sorts[v]])yield* f(m)}
  const test=(name,args)=>{
    const r=rules.get(name),k=name+'('+args+')';
    if(!r)return keys.get(name).has(args.join());
    if(!memo.has(k)){const env=Object.fromEntries(r.roles.map(([n],i)=>[n,args[i]]));memo.set(k,r.clauses.some(c=>c.body===null||holds(c.body,env,Object.fromEntries([...r.roles,...c.witnesses]))))}
    return memo.get(k);
  };
  const table=name=>{
    if(keys.has(name))return keys.get(name);
    const r=rules.get(name),out=new Map(),heads=r.roles.map(x=>x[0]);assert(r&&!busy.has(name),name+' depends on itself');assert(!r.coverage,name);busy.add(name);
    for(const c of r.clauses){
      const sorts=Object.fromEntries([...r.roles,...c.witnesses]);
      const rest=function*(env){const v=heads.find(h=>env[h]===undefined);if(v===undefined)yield env;else yield* each(v,sorts,m=>rest({...env,[v]:m}))};
      for(const e of all(c.body===null?[]:[c.body],{},sorts))for(const env of rest(e)){const t=heads.map(h=>env[h]);out.set(t.join(),t)}
    }
    busy.delete(name);rows.set(name,[...out.values()]);keys.set(name,new Set(out.keys()));return keys.get(name);
  };
  return {ask:(name,...args)=>test(name,args),table:name=>(table(name),rows.get(name)),allowed:()=>doc.assumptions.every(a=>holds(a,{},{})),ends};
}
