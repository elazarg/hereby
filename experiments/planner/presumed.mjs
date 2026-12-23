#!/usr/bin/env node
// What do the names of the participants take for granted?
//   presumed.mjs BOOK.law BOOK.txt [DECISIONS]
// "The keeper may claim from a third party": the words say that these are
// two people. The rule may not. For two participants of one kind that a
// sentence calls by different names, look for a record in which they are
// the same and the ground still holds. DECISIONS has a line for each that
// is left so: KEY | why.
import {existsSync,readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {evaluate,named} from './identities.mjs';
import {planner} from './planner.mjs';
import {structure} from './model/solve.mjs';
import {vocabulary} from './words.mjs';

export function presumed(doc,record,language='en') {
  const rules=new Map(doc.relations.map(r=>[r.name,r])),words=planner(doc,record,language),out=[];
  const values=new Map(),look=(x,env)=>{
    if(!Array.isArray(x))return;
    let e=env;if(['some','every','count'].includes(x[0]))e={...env,[x[1]]:x[2]};
    const [l,r]=x[0]==='equal'?[x[1],x[2]]:x[0]==='compare'?[x[2],x[3]]:[];
    if(l?.[0]==='role'&&r?.[0]==='value'&&/^\d+$/u.test(r[1])&&e[l[1]])values.set(e[l[1]],String(r[1]));
    x.forEach(y=>look(y,e));
  };
  for(const r of doc.relations)for(const c of r.clauses)look(c.body,Object.fromEntries([...r.roles,...c.witnesses]));
  // Ways to make a condition true, with one member for each participant.
  const ways=(x,env,deep,put)=>{
    const [op,a,b,c]=x,val=y=>y[0]==='role'?env[y[1]]:String(y[1]);
    if(op==='and')return x.slice(1).reduce((all,y)=>all.flatMap(w=>ways(y,env,deep,put).map(v=>[...w,...v])).slice(0,200),[[]]);
    if(op==='or')return x.slice(1).flatMap(y=>ways(y,env,deep,put));
    if(op==='some')return ways(c,{...env,[a]:put(a,b,deep)},deep,put);
    if(op!=='call')return [[]];
    const r=rules.get(a),as=b.map(val);
    if(!r)return [[a+'('+as+')']];
    if(deep>8)return [];
    return r.clauses.flatMap(cl=>ways(cl.body,Object.fromEntries([...r.roles.map(([n],i)=>[n,as[i]]),...cl.witnesses.map(([n,s])=>[n,put(n,s,deep+1)])]),deep+1,put));
  };
  const inner=x=>!Array.isArray(x)?[]:[...(x[0]==='some'?[[x[1],x[2]]]:[]),...x.flatMap(inner)];
  for(const rule of doc.relations)for(const [k,cl] of rule.clauses.entries()) {
    const own=[...rule.roles,...cl.witnesses,...inner(cl.body)],said=new Map(words.called(rule,cl).map(v=>[v.name,JSON.stringify(v.the)]));
    for(const [i,[v,s]] of own.entries())for(const [w,t] of own.slice(i+1)) {
      if(s!==t||!said.get(v)||!said.get(w)||said.get(v)===said.get(w))continue;
      // One member stands for both. Two fixed people cannot be one.
      const fixed=[v,w].map(n=>named(cl.body,n)).filter(x=>x!==undefined);if(new Set(fixed).size>1)continue;
      const one=String(fixed[0]??values.get(s)??v);
      const domain={},put=(n,s,deep)=>{const m=!deep&&(n===v||n===w)?one:(deep?undefined:named(cl.body,n))??values.get(s)??(deep?n+deep:n);(domain[s]??=[]).includes(m)||domain[s].push(m);return m};
      const env=Object.fromEntries([...rule.roles,...cl.witnesses].map(([n,s])=>[n,put(n,s,0)])),options=ways(cl.body,env,0,put);
      for(const i of doc.inputs)for(const [,s] of i.roles)domain[s]??=['nobody'];
      // The ground must hold with these two as one, and not through others.
      const is=n=>['equal',['role',n],['value',one]],bound=x=>!Array.isArray(x)?x:x[0]==='some'&&(x[1]===v||x[1]===w)?['some',x[1],x[2],['and',is(x[1]),bound(x[3])]]:x.map(bound);
      const forced=cl.witnesses.filter(([n])=>n===v||n===w).map(([n])=>is(n)),body=forced.reduce((b,x)=>['and',x,b],bound(cl.body));
      const alone={...doc,relations:doc.relations.map(r=>r===rule?{...r,clauses:[{...cl,body}]}:r)};
      const args=rule.roles.map(([n])=>env[n]);
      const found=options.sort((a,b)=>a.length-b.length).find(facts=>{const e=evaluate(alone,new Set(facts),domain);return e.allowed()&&e.ask(rule.name,...args)});
      if(!found)continue;
      const strip=n=>JSON.parse(said.get(n));
      out.push({key:rule.name+' · '+v+' = '+w,names:[strip(v),strip(w)],ground:k,facts:found});
    }
  }
  return [...new Map(out.map(o=>[o.key,o])).values()];
}
export const accepted=text=>new Map(text.split('\n').filter(l=>l.trim()&&!l.startsWith('#')).map(l=>l.split(' | ')));

if(process.argv[1]&&import.meta.url===pathToFileURL(process.argv[1]).href) {
  const [law,words,file]=process.argv.slice(2),doc=structure(law),known=file&&existsSync(file)?accepted(readFileSync(file,'utf8')):new Map(),rows=presumed(doc,vocabulary(words,doc));
  for(const r of rows)if(!known.has(r.key)){process.exitCode=1;console.log('PRESUMED  '+r.key+'   “'+r.names[0]+'” can be “'+r.names[1]+'”\n    '+r.facts.join('  '))}
  for(const k of known.keys())if(!rows.some(r=>r.key===k)){process.exitCode=1;console.log('STALE  '+k)}
  console.log((process.exitCode?'FAILED  ':'ok  ')+rows.length+' pairs of names that could be one person, '+rows.filter(r=>known.has(r.key)).length+' of them accepted');
}
