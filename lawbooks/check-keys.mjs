import assert from 'node:assert/strict';
import {capturedFields,walkExpression} from './scope.mjs';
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

// Inline and named projections have the same obligations. The field
// passed to each local question is determined by lexical scope.
const any = (p,body) => ['some',p,'Person',body];
const left = any('p',seen), right = any('p',signed);
const review = (body, assumptions=book.assumptions, roles=[key]) => {
  const check = {...bind('result',...roles),clauses:[clause(body)]};
  return reviewJoins({...book,relations:[report,visit,check],assumptions});
};
for (const [x,y] of [[left,right],[left,call('report','x')],[call('visit','x'),right]]) {
  const both = ['and',x,y];
  const [pair] = review(both);
  assert.equal(pair.common.assumption,0);
  assert.equal(pair.left.inline??pair.left.call,x);
  assert.equal(pair.right.inline??pair.right.call,y);
  assert.equal(review(both,[check(seen),check(signed)])[0].common,undefined);
  assert.equal(review(every(...key,both),book.assumptions,[])[0].common.assumption,0);
  assert.equal(review(['some',...key,both],book.assumptions,[])[0].common.assumption,0);
  assert.deepEqual(review(['or',x,y]),[]);
  assert.deepEqual(review(['not',both]),[]);
  assert.deepEqual(review(['across',true,null,both,[]]),[]);
}
const distinct = ['and',left,any('q',call('signature','q','x'))];
assert.equal(review(distinct)[0].common.assumption,0);
assert.deepEqual(review(['and',left,any('q',call('signature','q','y'))],[],[key,second]),[]);
assert.deepEqual(review(any('p',['and',seen,signed])),[]);
assert.deepEqual(review(['and',left,left]),[]);
assert.deepEqual(review(['and',left,any('q',signed)]),[]);
assert.equal(review(['and',left,['and',call('inScope','x'),right]]).length,1);
console.log('Separate inline choices, surrounding fields and mixed named definitions passed.');

const num = (test,n,reverse=false) => ['compare',test,...(reverse?[val(n),role('d')]:[role('d'),val(n)])];
const date = condition => ['some','d','Day',['and',call('date','x','d'),condition]];
const days = (p,q) => review(['and',date(p),date(q)],[])[0];
const early = num('<','9007199254740994');
const late = num('≤','9007199254740994',true);
assert.deepEqual(days(early,late).disjoint,{left:early,right:late});
assert.deepEqual(days(late,early).disjoint,{left:late,right:early});
assert(days(num('>','20'),num('<','21')).disjoint);
assert(days(num('=','2'),num('=','1')).disjoint);
assert(!days(num('≥','20'),num('≤','20')).disjoint);
assert(!days(['or',early,late],late).disjoint);
assert(!days(['not',late],late).disjoint);
assert(!days(['compare','=',role('x'),val('1')],num('=','2')).disjoint);
console.log('Disjoint integer restrictions retain both comparisons. Overlap remains open.');

// The order of first mention need not be the order of the enclosing
// parameters. An aggregate binds its indices and its amount together.
const amount = ['v','Amount'];
const question = ['compare','≥',
  ['sum',[who],amount,call('amount','x','p','v')],
  ['count','z','Job',['and',call('visited','z','p'),call('signature','p','y')]]];
const surrounding = [second,amount,who,key];
assert.deepEqual(capturedFields(question,surrounding),[second,who,key]);
assert.equal(capturedFields(question,[second,who]),null);
assert.equal(capturedFields(question,[second,who,key,key]),null);
const trace=[];
walkExpression(question,([op,name],path,bound)=>{
  if(op==='call')trace.push([name,path,bound]);
});
assert.deepEqual(trace,[
  ['amount',[['compare',0],['sum','body']],[who,amount]],
  ['visited',[['compare',1],['count','body'],['and',0]],[['z','Job']]],
  ['signature',[['compare',1],['count','body'],['and',1]],[['z','Job']]]
]);
console.log('Captured fields under aggregate indices, amounts and sibling scopes passed.');
