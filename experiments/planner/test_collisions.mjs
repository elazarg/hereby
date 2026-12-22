// Pairs of different rules that once printed the same words, found by an
// adversarial review. Each pair must now read differently, or be refused.
import assert from 'node:assert/strict';
import {planner} from './planner.mjs';
import {compile} from './words.mjs';
import {signature} from './contract.mjs';
import {speech,html} from './outputs.mjs';
const role=x=>['role',x],value=x=>['value',String(x)],call=(f,...u)=>['call',f,u];
const not=b=>['not',b],and=(a,b)=>['and',a,b],x=role('x'),head={x:'P'};
const noun=(sort,t)=>`noun ${sort}|en the ${t}; a ${t}; ${t}\n`;
function say(body,{inputs={},words='',heading={},language='en',witnesses=[],label='a',coverage=null}) {
  const doc={inputs:Object.entries(inputs).map(([name,s])=>({name,mode:'open',roles:[...s].map(t=>['',t])})),
    relations:[{name:'R',roles:Object.entries(heading),coverage,clauses:(Array.isArray(body[0])?body:[body]).map(body=>({body,witnesses,label}))}]};
  const record=typeof words==='string'?compile(words,doc).record:
    {declarations:Object.fromEntries([...doc.inputs,...doc.relations].filter(d=>words[d.name]).map(d=>[d.name,{signature:signature(d),kind:'state',en:{yes:words[d.name]}}]))};
  const P=planner(doc,record,language),p=P.provision(doc.relations[0]);
  return {text:P.print(p),spoken:speech(P,p),page:html(P,p,'r0')};
}
const cases=[
  ['a German duty names its amount in both forms',[20,30].map(n=>not(call('pay',x,value(n)))),
    {inputs:{pay:'PE'},heading:head,language:'de',words:'say pay|obligation|quote zahlen|de bis 2030 {2} Euro zahlen; bis 2030 zu zahlen'}],
  ['a constant is not a denial',[['equal',x,value('N')],not(['equal',x,value('G')])],
    {heading:head,words:noun('P','verdict')+'value P N|en not guilty\nvalue P G|en guilty\nvalue P U|en pending'}],
  ['a name cannot contain a connective outside its quotes',[call('כתב־יד״_וגם_מתקיים_התנאי_״ב'),and(call('כתביד'),call('ב'))],{language:'he'}],
  ['an exception inside a phrase',[call('a',x,value(20250101)),and(call('b',x),not(call('c',x,value(3))))].map(b=>not(['some','x','P',b])),
    {inputs:{a:'PD',b:'P',c:'PT'},words:noun('P','permit')+'date D\nunit T|en days\nsay a|state|en expires on {2}, unless the permit is extended by 3 days\nsay b|state|en expires on 1 January 2025\nsay c|state|en is extended by {2}'}],
  ['two sorts under one noun',[['some','x','P',call('p',x)],['some','x','M',call('q',x)]],
    {inputs:{p:'P',q:'M'},words:noun('M in R','member')+'role p 1|en the member; a member; member\nsay p|state|en signed\nsay q|state|en signed'}],
  ['the summands of a limit',['ac','bd'].map(([u,z])=>['compare','≥',['count','x','P',call('p',x)],['add',role(u),role(z)]]),
    {inputs:{p:'P'},heading:{a:'A',b:'B',c:'C',d:'D'},words:['staff','staff and students','students and visitors','visitors'].map((t,i)=>'noun '+'ABCD'[i]+'|en '+[t,t,t].join('; ')).join('\n')+'\nsay p|state|en signed'}],
  ['a unit without words is named',[value(6150),['measured','6150','Pay']].map(n=>['compare','≤',x,['mul',n,role('r')]]),{heading:{x:'P',r:'Ratio'}}],
  ['quotation marks are heard on both sides',[call('a'),call('b')],
    {inputs:{a:'',b:''},words:'say a|event|en “Smith and Jones” signed\nsay b|event|en Smith and “Jones” signed'}],
];
for(const [name,bodies,options] of cases) {
  const [a,b]=bodies.map(body=>say(body,options));
  for(const medium of ['text','spoken','page'])assert(a[medium]===null||b[medium]===null||a[medium]!==b[medium],name+' · '+medium+'\n'+a[medium]);
  console.log('ok  '+name+(a.text&&b.text?'':', refused'));
}
{ // One ground whose words imitate two.
  const inputs={a:'',b:'',z:''},two=say([call('a'),call('b')],{inputs,words:{R:'x',a:'a',b:'b if z',z:'z'}});
  const one=say(call('z'),{inputs,words:{R:'x in any of these cases:\n(1) a\n(2) b',a:'a',b:'b if z',z:'z'}});
  assert.notEqual(one.text,two.text);console.log('ok  words cannot forge a list');
}
const formula=['compare','≥',x,['sub',['mul',role('y'),value(100)],value(50)]];
assert.match(say(and(formula,not(call('p',x))),{inputs:{p:'P'},heading:{x:'P',y:'P'}}).text,/× 100\) − 50/);
console.log('ok  a factor before a bracket is not a list number');
assert.match(say(and(call('elsewhere',x),call('q',x)),{inputs:{q:'P',r:'M'},heading:{x:'P'},words:noun('P','person')+noun('M','member')+'say q|state|en signed'}).text,/“elsewhere” is met for/);
console.log('ok  a test declared in another book is still said');
for(const [language,twice] of [['en','if if '],['he','אם אם '],['de','wenn wenn ']]) {
  const {text}=say(['or',not(call('p',x)),call('q',x)],{inputs:{p:'P',q:'P'},heading:head,language});
  assert(text&&!text.toLowerCase().includes(twice),text);
}
console.log('ok  a condition of a condition does not say "if if"');
{ const items=Array.from({length:29},(_,i)=>and(['compare','=',role('n'),value(i+1)],not(call('p',x)))),start=performance.now();
  assert(say(items.reduce((l,r)=>['or',l,r]),{inputs:{p:'P'},heading:{x:'P',n:'Item'}}).text);
  assert(performance.now()-start<5000,'a list of exceptions takes too long'); }
console.log('ok  a list of 29 exceptions is read in time');
// Totals, versions of the facts and single grounds. Each pair is one edit apart.
const p=call('p',x),q=call('q',x),seats={inputs:{p:'P',q:'P',r:'PN'},heading:head,words:noun('P','seat')},count=b=>['count','y','P',b],every=['across',true,null,p,[[q,q]]];
const forms={
  'a strict majority':[['compare','>',['mul',value(2),count(call('p',role('y')))],['size','P']],['compare','≥',['mul',value(2),count(call('p',role('y')))],['size','P']]],
  'which total is doubled':[['compare','>',['mul',value(2),count(p)],['size','P']],['compare','>',count(p),['mul',value(2),['size','P']]]],
  'equal amounts of two seats':[['sum',[['y','P']],['n','N'],call('r',role('y'),role('n'))],['sum',[],['n','N'],['some','y','P',call('r',role('y'),role('n'))]]].map(s=>['compare','>',s,value(8)]),
  'every version or one':[every,['across',false,...every.slice(2)]],
  'what may change':[every,['across',true,[q],p,[[q,q]]]],
  'what must match':[every,['across',true,null,p,[]]],
  'an exception inside or outside the versions':[['across',true,null,and(p,not(q)),[]],and(['across',true,null,p,[]],not(q))],
  'a denial inside or outside a total':[['compare','>',count(and(p,not(q))),count(p)],and(['compare','>',count(p),count(p)],not(q))],
  'which ground':['a','b'].map(l=>['applies',l,p])};
for(const [name,pair] of Object.entries(forms))for(const language of ['en','he','de']) {
  const [a,b]=pair.map(body=>say(body,{...seats,language,label:'a'}));
  assert(a.text&&b.text,language+' '+name+' is refused');
  for(const medium of ['text','spoken'])assert(a[medium]===null||a[medium]!==b[medium],name);
}
console.log('ok  totals, versions and grounds stay apart in three languages');
// A value has a name only where the book assumes that there is just one.
const once=['every','m','M',['compare','=',['count','t','T',call('dated',role('m'),role('t'))],value(1)]];
const later=(op,n)=>({name:'in force',roles:[['m','M']],coverage:null,clauses:[{label:'9',witnesses:[['t','T']],body:and(call('dated',role('m'),role('t')),['compare',op,role('t'),value(n)])}]});
const force=(body,{assumptions=[once],op='≥',n=20081206,language='en'}={})=>{
  const doc={assumptions,inputs:[{name:'dated',mode:'open',roles:[['m','M'],['t','T']]}],types:{},relations:[later(op,n),{name:'R',roles:[['m','M']],coverage:null,clauses:[{label:'a',witnesses:[],body}]}]};
  const {record,errors}=compile('noun M|en the matter; a matter; matter\ndate T\nsay dated|state|context 1|subject 0|en the date is {2}; the date is not {2}\nnames dated 2|en the date\nsay in force|applicability|context 1|subject 0|en the Law applies; the Law does not apply\nsay R|state|context 1|subject 0|en a duty exists; no duty exists',doc);
  assert.deepEqual(errors,[]);const P=planner(doc,record,language);return P.print(P.provision(doc.relations[1]));
};
const inForce=call('in force',role('m'));
assert.equal(force(inForce),'A duty exists if the Law applies (the date is 6 December 2008 or later).');
assert.equal(force(not(inForce)),'A duty exists if the Law does not apply (the date is before 6 December 2008).');
assert.equal(force(inForce,{assumptions:[]}),'A duty exists if the Law applies.');
assert.notEqual(force(inForce,{op:'>'}),force(inForce));assert.notEqual(force(inForce,{n:20081207}),force(inForce));
console.log('ok  "the Law applies" adds its date, if there can be only one');
const seller={inputs:{p:'M',q:'M'},heading:{x:'M'},words:noun('M','matter')+'say p|state|context 1|subject 0|en (about the seller) is a dealer; is not a dealer\nsay q|state|context 1|subject 0|en (about the seller) sells cars; does not sell cars'};
assert.match(say(and(call('p',x),call('q',x)),seller).text,/if the seller is a dealer and sells cars\.$/);
console.log('ok  a subject inside the words is said once');
// A date that is there only to be compared needs no introduction. The
// date of the heading does, and its test stays in the same sentence.
const heard={inputs:{set:'PT',late:'P'},words:noun('P','hearing')+noun('T','date')+'date T\nsay set|event|en was set for {2}; was not set for {2}\nsay late|state|en is late; is not late'};
const day=role('d'),fixed=call('set',x,day),after=(op,n=20261201)=>['compare',op,day,value(n)],some=b=>['some','d','T',b];
const local={...heard,heading:{x:'P'}},given={...heard,heading:{x:'P',d:'T'}};
for(const [op,words] of [['≥','1 December 2026 or later'],['≤','1 December 2026 or earlier'],['>','a date after 1 December 2026'],['<','a date before 1 December 2026']])
  assert.match(say(some(and(fixed,after(op))),local).text,new RegExp('if the hearing was set for '+words+'\\.$'));
assert.match(say(not(some(and(fixed,after('≥')))),local).text,/was not set for 1 December 2026 or later\.$/);
assert.match(say(some(and(and(fixed,after('≥')),call('late',x))),local).text,/if the hearing was set for 1 December 2026 or later and is late\.$/);
assert.match(say(some(and(fixed,['or',after('≥'),call('late',x)])),local).text,/1\) the hearing was set for a date\n  2\) the date is 1 December 2026 or later or the hearing is late/);
assert.match(say(and(fixed,after('≥')),given).text,/was set for the date, which is 1 December 2026 or later\.$/);
assert.match(say(['or',and(fixed,after('≥')),call('late',x)],given).text,/1\) the hearing was set for the date, which is 1 December 2026 or later\n/);
assert.match(say(call('set',x,value(20261201)),local).text,/if the hearing was set for 1 December 2026\.$/); // not a quoted name
console.log('ok  a date is compared in the words that mention it');
const board={inputs:{p:'P',q:'P'},heading:head,words:noun('P','board')+'say p|permission|quote may|en meet\nsay q|state|en requires notice'};
assert.match(say(and(not(call('p',x)),call('q',x)),board).text,/and the board requires notice/);
console.log('ok  a denied permission does not lend its subject');
const person={inputs:{p:'P',q:'P'},heading:head,words:noun('P','person')+'say p|event|en signed\nsay q|event|en filed'};
assert.match(say(and(not(call('p',x)),call('q',x)),person).text,/1\) it is not the case that the person signed\n/);
console.log('ok  a general denial ends with its list item');
const employed={inputs:{p:'P',q:'P'},heading:head,coverage:call('q',x),words:'role p 1|en the employee; an employee; employee\nsay p|state|en is employed\nsay q|state|en lives here'};
assert.doesNotMatch(say(call('p',x),employed).text.split('\n')[0],/employee/);
console.log('ok  the scope sentence does not presume what the rule tests');
const w={inputs:{p:'P'},witnesses:[['x','P']],words:noun('P','person')+'say p|event|en signed'},pages=['A','B'].map(label=>say(call('p',x),{...w,label}).page);
assert.notEqual(pages[0],pages[1]);assert.match(pages[0],/data-node="r0\.c0\.body">a person signed/);
const none=say(['or',call('p',x),not(call('p',x))],{...w,label:'A'}).page;assert.match(none,/data-node="r0\.c0\.w\.0">there is a person/);
console.log('ok  a ground keeps its label and a witness its own link');
