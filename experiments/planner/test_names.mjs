#!/usr/bin/env node
// What things are called inside a book must not matter to its sentences.
// Give every declaration, kind of thing and variable of the two model laws
// a name that the planner might mistake for one of its own.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {root,structure} from './model/solve.mjs';
import {planner} from './planner.mjs';
import {compile} from './words.mjs';
const model=root+'experiments/planner/model/';
const styles={
  numbered:{relation:i=>'u'+i,sort:i=>'b'+i,variable:i=>'u'+i},
  keywords:{relation:i=>['role','call','and','or','not','some','value','equal'][i]??'h'+i,sort:i=>['value','role','some'][i]??'u'+i,variable:i=>['call','some','and'][i]??'b'+i}};
let n=0;
for(const book of ['used-car','bailees']) {
  const doc=structure(model+book+'.law'),words=readFileSync(model+book+'.txt','utf8');
  const sorts=new Set(),variables=new Set(),binder=([v,s])=>{variables.add(v);sorts.add(s)};
  const look=x=>{if(!Array.isArray(x))return;if(['some','every','count'].includes(x[0]))binder([x[1],x[2]]);x.forEach(look)};
  for(const i of doc.inputs)for(const [r,s] of i.roles){sorts.add(s);if(r)variables.add(r)}
  for(const r of doc.relations){r.roles.forEach(binder);for(const c of r.clauses){c.witnesses.forEach(binder);look(c.body)}}
  const relations=[...doc.inputs,...doc.relations].map(d=>d.name);
  for(const [style,names] of Object.entries(styles)) {
    const table=(xs,f)=>new Map([...xs].map((x,i)=>[x,f(i)])),R=table(relations,names.relation),T=table(sorts,names.sort),V=table(variables,names.variable);
    const bind=([v,s])=>[V.get(v)??v,T.get(s)];
    const body=x=>x===null?null:x[0]==='role'?['role',V.get(x[1])]:x[0]==='call'?['call',R.get(x[1]),x[2].map(body)]:['value','measured','size'].includes(x[0])?x:
      ['some','every','count'].includes(x[0])?[x[0],...bind([x[1],x[2]]),body(x[3])]:[x[0],...x.slice(1).map(y=>Array.isArray(y)?body(y):y)];
    const sorted=x=>Array.isArray(x)?x.map(sorted):x&&typeof x==='object'?Object.fromEntries(Object.entries(x).map(([k,v])=>[k,sorted(v)])):T.get(x)??x;
    const renamed={...doc,types:sorted(doc.types),inputs:doc.inputs.map(i=>({...i,name:R.get(i.name),roles:i.roles.map(bind)})),
      relations:doc.relations.map(r=>({...r,name:R.get(r.name),roles:r.roles.map(bind),coverage:r.coverage&&body(r.coverage),clauses:r.clauses.map(c=>({...c,witnesses:c.witnesses.map(bind),body:body(c.body)}))}))};
    const lines=words.split('\n').map(l=>{
      const [head,...rest]=l.split('|'),[verb,name,...more]=head.trim().split(/\s+/u);
      if(!name||verb.startsWith('#'))return l;
      const sort=['noun','unit','value','date'].includes(verb),at=more.indexOf('in');
      if(at>=0)more[at+1]=R.get(more[at+1]);
      return [[verb,(sort?T:R).get(name)??name,...more].join(' '),...rest].join(' | ');
    }).join('\n');
    const print=(doc,words,l)=>{const {record,errors}=compile(words,doc);assert.deepEqual(errors,[]);const p=planner(doc,record,l);return doc.relations.map(r=>p.print(p.provision(r)))};
    for(const l of ['en','he']) {
      const a=print(doc,words,l),b=print(renamed,lines,l);
      a.forEach((t,i)=>{assert(t,relations[i]);assert.equal(b[i],t,style+' '+l+' '+doc.relations[i].name);n++});
    }
  }
}
console.log('ok  '+n+' sentences stay the same whatever their parts are called');
