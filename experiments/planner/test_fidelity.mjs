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

// A shared condition is said once, for the rules it governs.
const m=role('m'),A=call('in force',m),not=x=>['not',x];
function law(bodies,{main=later(),roles={m:'M'},language='en',input:asInput=false}={}) {
  const names=['due','owed','paid'],states=['late','open'];
  const doc={assumptions:[once],inputs:[input('dated','M','T'),...states.map(n=>input(n,'M')),...(asInput?[{...input('in force','M')}]:[])],types:{},
    relations:[...bodies.map((b,i)=>({...define(names[i],roles,b),clauses:(Array.isArray(b[0])?b:[b]).map((body,j)=>({label:String(j),witnesses:[],body}))})),...(asInput?[]:[main])]};
  const words=lines.replace(/\nsay R.*/u,'').replace('noun M|','noun M|he העניין; עניין; עניין; m|de die Sache; eine Sache; Sache; f|')
    .replace('subject 0|en the date is','subject 0|he המועד הוא {2}; המועד אינו {2}|de das Datum ist {2}; das Datum ist nicht {2}|en the date is').replace('dated 2|','dated 2|he המועד; m|de das Datum; n|')
    .replace('subject 0|en the Law','subject 0|he החוק חל; החוק אינו חל|de das Gesetz gilt; das Gesetz gilt nicht|en the Law')+
    [...names,...states].map(n=>`\nsay ${n}|state|context 1|subject 0|en it is ${n}; it is not ${n}|he זה ${n}; זה לא ${n}|de es ist ${n}; es ist nicht ${n}`).join('');
  const P=planner(doc,compiled(words,doc),language),w=P.whole();return {P,w,doc,text:w.text};
}
const late=call('late',m),open=call('open',m);
test('a condition of several rules is said once',()=>{
  assert.equal(law([and(A,late),A,open]).text,'1. It is due if it is late.\n2. It is owed.\n3. It is paid if it is open.\n4. The Law applies if the date is 6 December 2008 or later.\nOnly then do rules 1 and 2 apply.');
  // Another list of rules is another book.
  assert.notEqual(law([and(A,late),A,open]).text,law([and(A,late),A,and(A,open)]).text);
  assert.match(law([and(A,late),A,and(open,A)]).text,/Only then do rules 1 to 3 apply\./);
  for(const language of languages){const {P,w,text}=law([and(late,A),A,open],{language});
    assert.equal(w.entries.filter(e=>e.needs.length).length,2,language);
    // Put back by a reader that has only the text and the vocabulary.
    const full=w.entries.map(e=>P.meaning({...e.rule,clauses:e.rule.clauses.map(c=>({...c,body:e.needs.length&&c.body!==A?and(A,late):c.body}))}));
    assert.deepEqual(P.readWhole(text),full);
    assert.notDeepEqual(P.readWhole(text.replace(/2(?=\D*$)/u,'3')),full)}
  assert.match(law([and(A,late),A,open],{main:{...later(),clauses:[]}}).text,/Only then do rules 1 and 2 apply/);
  assert.match(law([and(A,late),A,open],{input:true}).text,/^Rules 1 and 2 apply only if the Law applies\.\n1\. It is due if it is late\./);
});
test('a condition stays where it is not shared by every ground',()=>{
  const kept=bodies=>assert.doesNotMatch(law(bodies).text,/Only then/);
  kept([and(A,late),open,late]);                  // one rule
  kept([['or',A,late],['or',A,open],open]);       // an alternative
  kept([not(A),not(A),open]);                     // a denial
  kept([[and(A,late),open],[and(A,open),late],open]); // one ground of two
  assert.match(law([[and(A,late),and(A,open)],A,open]).text,/Only then do rules 1 and 2 apply/);
  // Two participants could be the one that the Law applies to.
  assert.doesNotMatch(law([and(A,late),A,open],{roles:{m:'M',n:'M'}}).text,/Only then/);
});
test('a rule without its shared condition keeps the other addresses',()=>{
  const {P,w,doc}=law([and(and(late,A),open),A,open]),page=html(P,w.entries[0].provision,'r0');
  for(const id of ['.l.l','.r'])assert(page.includes('data-node="r0.c0.body'+id+'"'),page);
});

// A term is defined once, in the form a statute uses, and then used.
const vehicle={
  used:'say used|definition|quote a used car|subject 1|en a used car; a car|he רכב משומש; רכב; ; m|de ein Gebrauchtwagen; ein Auto; ; n',
  ours:'say used|term|subject 1|en a used car; a car|he רכב משומש; רכב; ; m|de ein Gebrauchtwagen; ein Auto; ; n',
  met:'say used|requirements|quote if these are met|context 1|en the conditions in section 4|he תנאי סעיף 4|de die Bedingungen des § 4'};
function defined(body,l='en',kind='used',other='sold') {
  const doc={inputs:['driven','licensed','red'].map(n=>input(n,'C')),types:{},relations:[define('used',{c:'C'},body),define(other,{c:'C'},call('used',role('c'))),define('kept',{c:'C'},['not',call('used',role('c'))])]};
  const words=['noun C|en the car; a car; car|he הרכב; רכב; רכב; m|de das Auto; ein Auto; Auto; n',vehicle[kind],
    'say driven|state|subject 1|en was driven; was not driven|he נסע; לא נסע|de wurde / gefahren; wurde / nicht gefahren',
    'say licensed|state|subject 1|en has a licence; has no licence; for which a licence was issued|he בעל רישיון; אינו בעל רישיון; שניתן עליו רישיון|de ist / angemeldet; ist / nicht angemeldet',
    'say red|state|subject 1|en is red; is not red|he אדום; אינו אדום|de ist / rot; ist / nicht rot',
    ...[other,'kept'].map(n=>'say '+n+'|state|subject 1|en may be '+n+'; may not be '+n+'|he '+(n==='kept'?'נשמר; לא נשמר':'נמכר; לא נמכר')+'|de wird / '+n+'; wird / nicht '+n)].join('\n');
  const record=compiled(words,doc),P=planner(doc,record,l);
  return Object.fromEntries(doc.relations.map(r=>{const p=P.provision(r),t=P.print(p);assert(t,l+' '+r.name);const back=P.read(t);assert.equal(back.length,1,t);assert.equal(back[0],P.meaning(r),t);return [r.name,t]}));
}
const driven=call('driven',role('c')),licensed=call('licensed',role('c')),red=call('red',role('c'));
test('a definition is printed as a definition, and its term is used',()=>{
  const x=defined(and(driven,licensed));
  assert.equal(x.used,'“used car” means a car that was driven and for which a licence was issued.');
  assert.match(x.sold,/is a used car\.$/);assert.match(x.kept,/is not a used car\.$/);
  assert.equal(defined(and(driven,licensed),'de').used,'„Gebrauchtwagen“ bedeutet: ein Auto, das gefahren wurde und das angemeldet ist.');
  assert.match(defined(driven,'de').kept,/kein Gebrauchtwagen ist/);
  assert.match(defined(and(and(driven,licensed),red),'de','met').kept,/die Bedingungen des § 4 nicht alle erfüllt sind/);
  assert.match(defined(driven,'en','ours').used,/^In these rules, “used car” means /);
  assert.match(defined(and(and(driven,licensed),red),'en','met').used,/^The conditions in section 4 are:\n/);
  assert.match(defined(and(and(driven,licensed),red),'en','met').kept,/not all met/);
});
test('two definitions never share their words',()=>{
  const o=(a,b)=>['or',a,b],n=a=>['not',a];
  const bodies=[driven,n(driven),and(driven,licensed),and(driven,n(licensed)),o(driven,licensed),and(and(driven,licensed),red),o(and(driven,licensed),red),and(driven,o(licensed,red)),and(o(driven,licensed),red),o(driven,and(licensed,red)),n(and(driven,licensed)),and(driven,n(o(licensed,red)))];
  for(const l of languages)for(const k of ['used','ours','met']){const seen=bodies.map(b=>defined(b,l,k).used);if(k!=='met')assert(seen.every(t=>/“used car”|״רכב משומש״|„Gebrauchtwagen“/u.test(t)),l+' '+k+'\n'+seen.join('\n'));assert.equal(new Set(seen).size,bodies.length,l+' '+k+'\n'+seen.join('\n'))}
});
test('the words that somebody wrote can be told from the grammar',()=>{
  const doc={inputs:[input('driven','C')],types:{},relations:[define('sold',{c:'C'},driven)]};
  const P=planner(doc,compiled('noun C|en the car; a car; car\nsay driven|state|subject 1|en was driven; was not driven\nsay sold|permission|quote may be sold|subject 1|en be sold',doc),'en');
  const parts=P.authored(P.print(P.provision(doc.relations[0])),['sold','driven']);
  assert.deepEqual(parts.filter(x=>!x.own).map(x=>x.t.trim()),['may','if','.']);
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
