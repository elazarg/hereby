#!/usr/bin/env node
// Pairs of rules that differ in who is meant or how the tests group.
// Each pair must differ in text, page and speech in every language.
import assert from 'node:assert/strict';
import {planner} from './planner.mjs';
import {html,speech} from './outputs.mjs';
const r=x=>['role',x],c=(n,...a)=>['call',n,a.map(r)],and=(a,b)=>['and',a,b],or=(a,b)=>['or',a,b],not=x=>['not',x];
const some=(v,s,b)=>['some',v,s,b],every=(v,s,b)=>['every',v,s,b],ne=(a,b)=>not(['equal',r(a),r(b)]);
const count=(op,v,s,b,n)=>['compare',op,['count',v,s,b],['value',String(n)]];
const cmp=(op,v,n)=>['compare',op,r(v),['value',String(n)]];
const inputs=[['visited','Person','Site'],['signed','Person','Site'],['married','Person'],['age','Person','Years'],['hit','Shot','Target'],['legal','Shot'],['by','Shot','Person'],['owns','Person','Site'],['listed','Site'],['exempt','Site'],['gave','Person','Person','Site']]
  .map(([name,...s])=>({name,mode:'open',roles:s.map((x,i)=>['f'+i,x])}));
const roles=[['p','Person'],['q','Person'],['s','Site'],['t','Target']];
const pairs={
  'one examiner or two':[some('x','Person',and(c('visited','x','s'),c('signed','x','s'))),and(some('x','Person',c('visited','x','s')),some('y','Person',c('signed','y','s')))],
  'the same or a different examiner':[some('x','Person',and(c('visited','x','s'),some('y','Person',c('signed','y','s')))),some('x','Person',and(c('visited','x','s'),some('y','Person',and(c('signed','y','s'),ne('x','y')))))],
  'one shot or two':[some('x','Shot',and(c('hit','x','t'),c('legal','x'))),and(some('x','Shot',c('hit','x','t')),some('y','Shot',c('legal','y')))],
  'owner and either condition':[and(c('owns','p','s'),or(c('listed','s'),c('exempt','s'))),or(and(c('owns','p','s'),c('listed','s')),c('exempt','s'))],
  'married, or of age':[or(c('married','p'),some('n','Years',and(c('age','p','n'),cmp('≥','n',18)))),and(or(c('married','p'),some('n','Years',c('age','p','n'))),some('n','Years',cmp('≥','n',18)))],
  'who gave to whom':[c('gave','p','q','s'),c('gave','q','p','s')],
  'both people exchanged':[and(c('gave','p','q','s'),c('married','p')),and(c('gave','q','p','s'),c('married','q'))],
  'two at least or more than two':[count('≥','x','Person',c('signed','x','s'),2),count('>','x','Person',c('signed','x','s'),2)],
  'every signer or some signer':[every('x','Person',or(not(c('signed','x','s')),c('visited','x','s'))),some('x','Person',or(not(c('signed','x','s')),c('visited','x','s')))],
  'nobody did both, or somebody missed one':[not(some('x','Person',and(c('visited','x','s'),c('signed','x','s')))),some('x','Person',not(and(c('visited','x','s'),c('signed','x','s'))))],
  'exception to all or to the last':[and(and(c('married','p'),c('owns','p','s')),not(c('exempt','s'))),and(c('married','p'),not(and(c('owns','p','s'),c('exempt','s'))))],
};
let n=0;
for(const language of ['en','he','de'])for(const [name,bodies] of Object.entries(pairs)) {
  const all=bodies.map(body=>{
    const rule={name:'result',roles,clauses:[{label:'a',witnesses:[],body}]};
    const p=planner({inputs,relations:[rule],types:{}},{},language),q=p.provision(rule),t=p.print(q);
    assert(t,language+' '+name+' · '+q.declined);
    return [t,html(p,q,'r0').replace(/<[^>]*>/g,' '),speech(p,q)];
  });
  for(let i=0;i<3;i++){assert.notEqual(all[0][i],all[1][i],language+' '+name);n++}
}
console.log('ok  '+Object.keys(pairs).length+' pairs stay apart in three languages, '+n+' comparisons');
