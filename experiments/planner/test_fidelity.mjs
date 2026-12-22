// What the words must not lose: whose kind a noun hides, which provision a
// date comes from, where each test stands, and what the words were
// written for. Each case was found by an outside review.
import assert from 'node:assert/strict';
import {planner} from './planner.mjs';
import {compile} from './words.mjs';
import {resolve} from './contract.mjs';
import {html} from './outputs.mjs';
const role=x=>['role',x],value=x=>['value',String(x)],call=(f,...u)=>['call',f,u],and=(a,b)=>['and',a,b];
const input=(name,...s)=>({name,mode:'open',roles:s.map(t=>['',t])});
const define=(name,roles,body,witnesses=[],label='a')=>({name,roles:Object.entries(roles),coverage:null,clauses:[{label,witnesses,body}]});
const compiled=(lines,doc,lock)=>{const {record,errors}=compile(lines,doc,lock);assert.deepEqual(errors,[]);return record};
const languages=['en','he','de'];
const say=(doc,record,name,l='en')=>{const P=planner(doc,record,l),p=P.provision(doc.relations.find(r=>r.name===name));return {text:P.print(p),page:html(P,p,'r'+doc.relations.findIndex(r=>r.name===name))}};
const tried=[];const test=(name,f)=>{try{f();console.log('ok  '+name)}catch(e){tried.push(name);console.log('FAILED  '+name+'\n    '+String(e.message).split('\n').slice(0,6).join('\n    '))}};

const members=['board','council'].map((s,i)=>'role '+s+' approves 1|en the member; a member; member|he החבר; חבר; חבר; m|de das Mitglied; ein Mitglied; Mitglied; n\n'+
  'say '+s+' approves|event|subject 1|en approved; did not approve|he אישר; לא אישר|de hat zugestimmt; hat nicht zugestimmt').join('\n');
test('two kinds that borrow one noun from their roles',()=>{
  const doc=s=>({inputs:[input('board approves','Board'),input('council approves','Council')],types:{},
    relations:[define('R',{},call(s+' approves',role('m')),[['m',s==='board'?'Board':'Council']])]});
  for(const l of languages){const [a,b]=['board','council'].map(s=>say(doc(s),compiled(members,doc(s)),'R',l));
    assert(a.text&&b.text,l+' refused');assert.notEqual(a.text,b.text);assert.notEqual(a.page,b.page)}
});
test('a noun of two kinds that no test tells apart',()=>{
  const doc=s=>({inputs:[input('board approves','Board'),input('council approves','Council')],types:{},
    relations:[define('R',{},['compare','≥',['count','m',s,['equal',role('m'),role('m')]],value(3)])]});
  const lines='noun Board|en the member; a member; member\nnoun Council|en the member; a member; member';
  const [a,b]=['Board','Council'].map(s=>say(doc(s),compiled(lines,doc(s)),'R').text);
  assert(a===null||a!==b,a);
});
test('whose case it is, if two people could be the case',()=>{
  const doc=who=>({inputs:[input('hired','P','P'),input('late','P')],types:{},
    relations:[define('R',{x:'P',y:'P'},and(call('hired',role('x'),role('y')),call('late',role(who))))]});
  const lines='role hired 1|en the employer; an employer; employer\nrole hired 2|en the employee; an employee; employee\n'+
    'say hired|event|subject 1|en hired {2}; did not hire {2}\nsay late|state|context 1|subject 0|en the report is late; the report is not late';
  const [a,b]=['x','y'].map(w=>say(doc(w),compiled(lines,doc(w)),'R').text);
  assert(a===null||a!==b,a);
});

test('more people than there are ordinals',()=>{
  const n=22,doc={inputs:[input('late','P')],types:{},relations:[define('R',{},Array.from({length:n},(_,i)=>call('late',role('x'+i))).reduce(and),Array.from({length:n},(_,i)=>['x'+i,'P']))]};
  const record=compiled('noun P|en the person; a person; person|he האדם; אדם; אדם; m\nsay late|state|subject 1|en is late; is not late|he מאחר; אינו מאחר',doc);
  for(const l of ['en','he']){const {text}=say(doc,record,'R',l);assert(text,l+' refused');assert.doesNotMatch(text,/undefined/)}
  assert.match(say(doc,record,'R').text,/the 11th person is late[^]*the 22nd person is late/);
});

const once=['every','m','M',['compare','=',['count','t','T',call('dated',role('m'),role('t'))],value(1)]];
const later=(n=20081206)=>define('in force',{m:'M'},and(call('dated',role('m'),role('t')),['compare','≥',role('t'),value(n)]),[['t','T']],'9');
const lines='noun M|en the matter; a matter; matter\ndate T\nsay dated|state|context 1|subject 0|en the date is {2}; the date is not {2}\nnames dated 2|en the date\n'+
  'say in force|applicability|context 1|subject 0|en the Law applies; the Law does not apply\nsay R|state|context 1|subject 0|en a duty exists; no duty exists';
const force=(body,witnesses=[],law=later())=>{const doc={assumptions:[once],inputs:[input('dated','M','T')],types:{},relations:[law,define('R',{m:'M'},body,witnesses)]};return say(doc,compiled(lines,doc),'R')};
test('a date from another provision still names that provision',()=>{
  const inlined=force(...(({body,witnesses})=>[body,witnesses])(later().clauses[0])),called=force(call('in force',role('m')));
  assert(inlined.text&&called.text);assert.notEqual(inlined.text,called.text);
  assert.match(called.text,/the Law applies/);assert.match(called.text,/6 December 2008 or later/);
  const withdrawn=force(call('in force',role('m')),[],{...later(),clauses:[]});
  assert.match(withdrawn.text,/the Law applies/);assert.doesNotMatch(withdrawn.text,/2008/);
  assert.match(force(['not',call('in force',role('m'))]).text,/the Law does not apply.*before 6 December 2008/);
});
test('every test keeps its own address in the page',()=>{
  const has=(page,...ids)=>ids.forEach(id=>assert(page.includes('data-node="r1.c0.body'+id+'"'),id+'\n'+page));
  has(force(call('in force',role('m'))).page,'');
  has(force(and(call('dated',role('m'),role('t')),['compare','≥',role('t'),value(20081206)]),[['t','T']]).page,'.l','.r');
  const doc=(body,witnesses,roles)=>({inputs:[input('set','P','T'),input('late','P')],types:{},relations:[define('Z',{},call('late',value('A'))),define('R',roles,body,witnesses)]});
  const words='noun P|en the hearing; a hearing; hearing\nnoun T|en the date; a date; date\ndate T\nsay set|event|subject 1|en was set for {2}; was not set for {2}\nsay late|state|subject 1|en is late; is not late';
  const x=role('x'),t=role('t'),pair=and(call('set',x,t),['compare','≥',t,value(20261201)]),page=(...a)=>{const d=doc(...a);return say(d,compiled(words,d),'R')};
  has(page(pair,[],{x:'P',t:'T'}).page,'.l','.r');
  has(page(pair,[['t','T']],{x:'P'}).page,'.l','.r');
  has(page(and(and(call('late',x),pair[1]),pair[2]),[],{x:'P',t:'T'}).page,'.l.l','.l.r','.r');
  has(page(and(and(call('late',x),pair[1]),pair[2]),[['t','T']],{x:'P'}).page,'.l.l','.l.r','.r');
  has(page(and(call('late',x),pair),[['t','T']],{x:'P'}).page,'.l','.r.l','.r.r');
  has(page(['not',['some','t','T',pair]],[],{x:'P'}).page,'.l.r.l','.l.r.r');
  has(page(['or',call('late',x),['some','t','T',and(call('late',x),pair)]],[],{x:'P'}).page,'.l','.r.r.l','.r.r.r.l','.r.r.r.r');
});

const waits=(unit,category='Permission')=>({inputs:[input('waited','P','Days')],types:{sorts:[['Days',['unit',unit]]],domains:[],categories:[['may',category]]},
  relations:[define('may',{x:'P'},['some','n','Days',and(call('waited',role('x'),role('n')),['compare','≥',role('n'),value(5)])])]});
const waitWords='noun P|en the person; a person; person\nnoun Days|en the period; a period; period\nunit Days|en days\nsay waited|event|subject 1|en waited {2}; did not wait {2}\nsay may|permission|subject 1|quote may|en leave';
const problems=(doc,record)=>resolve(doc,record).notes.map(n=>n.name+' '+n.status+' '+n.why).join('\n');
test('a unit that changed is not printed',()=>{
  const old=waits('day'),record=compiled(waitWords,old);
  assert.match(say(old,record,'may').text,/may leave if the person waited at least 5 days\.$/);assert.equal(problems(old,record),'');
  const now=waits('month');assert.doesNotMatch(say(now,record,'may').text,/days/);assert.match(problems(now,record),/Days disabled/);
});
test('a permission that became a prohibition is not printed as one',()=>{
  const record=compiled(waitWords,waits('day')),now=waits('day','Prohibition');
  assert.doesNotMatch(say(now,record,'may').text,/may leave/);assert.match(problems(now,record),/may disabled.*Prohibition/);
});
test('compiling again does not approve a changed book',()=>{
  const old=waits('day'),{lock}=compile(waitWords,old),now=waits('month');
  now.relations[0].clauses[0].body[3][2][1]='>';
  const again=compiled(waitWords,now,lock);
  assert.match(problems(now,again),/may review/);assert.match(problems(now,again),/Days disabled/);
  assert.equal(problems(old,compiled(waitWords,old,lock)),'');
  // Someone who changes the words has looked at the rule.
  const edited=waitWords.replace('en leave','en go home').replace('en days','en months');
  assert.match(problems(now,compiled(edited,now,lock)),/^waited review [^\n]*$/);
  assert.equal(problems(now,compile(edited,now,lock,['waited']).record),'');
  // Two fields that change places make the old words false.
  const swap={...old,inputs:[input('waited','Days','P')]};
  assert.match(problems(swap,compiled(waitWords,swap,lock)),/waited disabled interface changed/);
});
process.exitCode=tried.length?1:0;
