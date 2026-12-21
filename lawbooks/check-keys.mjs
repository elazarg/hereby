import assert from 'node:assert/strict';
import {cardinality, reviewJoins, witnessBounds} from './keys.mjs';

const role = x=>['role',x];
const val = x=>['value',x];
const call = (name,...xs)=>['call',name,xs.map(role)];
const every = (name,sort,body)=>['every',name,sort,body];
const le = expr=>['compare','≤',expr,val('1')];
const unique = expr=>['compare','=',expr,val('1')];
const key = ['x','Job'], who = ['p','Person'];
const bind = (name,...roles)=>({name,roles});
const clause = (body,...witnesses)=>({label:'By test',body,witnesses});
const seen = call('visited','x','p'), signed = call('signature','p','x');
const membership = ['or',seen,signed];
const counted = body=>['count',...who,body];
const check = (body,test=le)=>every(...key,test(counted(body)));
const visit = {...bind('visit',key),clauses:[clause(seen,who)]};
const report = {...bind('report',key),clauses:[clause(signed,who)]};
const team = {...bind('team',key),clauses:[clause(['and',call('visit','x'),call('report','x')])]};
const actor = {...bind('actor',key,who),clauses:[clause(seen),clause(signed)]};
const renamed = {...bind('renamed',who,key),clauses:[clause(call('actor','x','p'))]};
const fallback = {...actor,name:'partial',coverage:call('inScope','x')};
const book = {
  format:'hereby.structure/1',
  inputs:[bind('visited',key,who),bind('signature',who,key),bind('inScope',key)],
  relations:[renamed,actor,visit,report,team,fallback], assumptions:[check(membership,unique)]
};
const keys=cardinality(book);
assert.equal(keys.constraints.length,1);
assert.equal(keys.constraints[0].exact,true);
for(const name of ['visited','signature','renamed','actor']){
  const [fact]=keys.forRelation(name);
  assert.equal(fact.total,false,'a union does not establish individual existence');
  const slot=['renamed','signature'].includes(name)?0:1;
  assert.equal(fact.value,slot);
  assert.deepEqual(fact.keys,[1-slot]);
}
assert.deepEqual(keys.forRelation('partial'),[]);
assert.deepEqual(witnessBounds(visit,visit.clauses[0],keys)[0].facts[0].key,[role('x')]);
assert.equal(reviewJoins(book)[0].common.assumption,0);
for(const assumptions of [
  [],[check(seen,unique),check(signed,unique)],
  [check(['and',seen,signed])],
  [['not',check(membership)]],
  [['or',check(membership),check(membership)]],
  [check(membership,q=>['compare','≤',q,val('2')])],
  [every('j','Job',check(membership))],
  [every(...key,le(counted(call('visited','p','x'))))]
]){
  const unlinked={...book,assumptions};
  assert.equal(reviewJoins(unlinked)[0].common,undefined);
  assert.deepEqual(cardinality(unlinked).forRelation('actor'),[]);
}
const exact=cardinality({...book,assumptions:[check(seen,unique)]});
assert(exact.forRelation('visited')[0].total);
assert(!cardinality({...book,assumptions:[check(seen)]}).forRelation('visited')[0].total);
const reversed=cardinality({...book,assumptions:[check(seen,q=>['compare','≥',val('1'),q])]});
assert.equal(reversed.forRelation('visited')[0].total,false);
const either={...team,clauses:[clause(['or',call('visit','x'),call('report','x')])]};
assert.equal(reviewJoins({...book,relations:[visit,report,either]}).length,0);
const wrapped={...bind('wrapper',key),clauses:[clause(call('visit','x'))]};
const chain={...team,clauses:[clause(['and',call('wrapper','x'),call('report','x')])]};
assert.equal(reviewJoins({...book,relations:[visit,report,wrapped,chain]})[0].common.assumption,0);
const cycle={...wrapped,clauses:[clause(call('wrapper','x'))]};
assert.deepEqual(reviewJoins({...book,relations:[cycle,chain,report]}),[]);

// The two helpers have equal signatures. Their calls use different keys.
const second=['y','Job'];
const a={...visit,roles:[key,second]}, b={...report,roles:[key,second],
  clauses:[clause(call('signature','p','y'),who)]};
const pair={...bind('pair',key,second),clauses:[clause(['and',call('visit','x','y'),call('report','x','y')])]};
assert.equal(reviewJoins({...book,relations:[a,b,pair]})[0].common,undefined);
assert.throws(()=>cardinality({...book,inputs:[...book.inputs,book.inputs[0]]}),/Duplicate/);
console.log('Keys, unions, missing values, separate witnesses, provider scope and reversed arguments passed.');
