// What the words must not lose: whose kind a noun hides, which provision a
// date comes from, where each test stands, and what the words were
// written for. Each case was found by an outside review.
//   test_fidelity.mjs [K N]   only part K of N, to run the parts together
import assert from 'node:assert/strict';
import {planner} from './planner.mjs';
import {compile,vocabulary} from './words.mjs';
import {resolve} from './contract.mjs';
import {html} from './outputs.mjs';
import {readFileSync} from 'node:fs';
import {root,structure} from './model/solve.mjs';
const role=x=>['role',x],value=x=>['value',String(x)],call=(f,...u)=>['call',f,u],and=(a,b)=>['and',a,b];
const input=(name,...s)=>({name,mode:'open',roles:s.map(t=>['',t])});
const define=(name,roles,body,witnesses=[],label='a')=>({name,roles:Object.entries(roles),coverage:null,clauses:[{label,witnesses,body}]});
const compiled=(lines,doc,lock)=>{const {record,errors}=compile(lines,doc,lock);assert.deepEqual(errors,[]);return record};
const languages=['en','he','de'];
const say=(doc,record,name,l='en')=>{const P=planner(doc,record,l),p=P.provision(doc.relations.find(r=>r.name===name));return {text:P.print(p),page:html(P,p,'r'+doc.relations.findIndex(r=>r.name===name))}};
const [part,of]=(process.argv.length>2?process.argv.slice(2):[0,1]).map(Number);assert(part>=0&&part<of);let count=0;
const tried=[];const test=(name,f)=>{if(count++%of!==part)return;try{f();console.log('ok  '+name)}catch(e){tried.push(name);console.log('FAILED  '+name+'\n    '+String(e.message).split('\n').slice(0,6).join('\n    '))}};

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
  const P=planner(doc,compiled(words,doc),language),w=P.whole();return {P,w,doc,text:w.text.split('\n').slice(w.assumptions.length).join('\n')};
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
  assert.match(x.sold,/^A used car may be sold\.$/);assert.match(x.kept,/is not a used car\.$/);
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

// Whoever is mentioned first with "a" comes in there. The words must still
// say who is meant, and how far "there is" reaches.
function market(roles,body,language='en',witnesses=[]) {
  const doc={inputs:[input('registered','V'),input('bought','P','V'),input('sold','P','V'),input('seen','V','D'),input('late','P')],types:{},
    relations:[define('used',{v:'V'},call('registered',role('v'))),{...define('owes',{...roles,n:'Y'},body,witnesses),roles:[...Object.entries(roles),['n','Y']]}]};
  const words=['noun V|en the vehicle; a vehicle; vehicle|he הרכב; רכב; רכב; m|de das Auto; ein Auto; Auto; n','noun P|en the person; a person; person|he האדם; אדם; אדם; m|de die Person; eine Person; Person; f',
    'noun D|en the date; a date; date|he המועד; מועד; מועד; m|de das Datum; ein Datum; Datum; n','date D','unit Y|en years|he שנים|de Jahre',
    'say used|definition|quote a used car|subject 1|en a used car; a vehicle|he רכב משומש; רכב; ; m|de ein gebrauchtes Auto; ein Auto; ; n',
    'say registered|state|subject 1|en is registered; is not registered|he רשום; אינו רשום|de ist / gemeldet; ist / nicht gemeldet',
    'say bought|event|subject 1|en bought {2}; did not buy {2}|he רכש את {2}; לא רכש את {2}|de hat / {2:acc} gekauft; hat / {2:acc} nicht gekauft',
    'say sold|event|subject 1|en sold {2}; did not sell {2}|he מכר את {2}; לא מכר את {2}|de hat / {2:acc} verkauft; hat / {2:acc} nicht verkauft',
    'say seen|event|subject 1|en was seen on {2}; was not seen on {2}|he נראה ב־{2}; לא נראה ב־{2}|de wurde / am {2} gesehen; wurde / nicht am {2} gesehen',
    'say late|state|subject 1|en is late; is not late|he מאחר; אינו מאחר|de ist / spät; ist / nicht spät',
    'say owes|obligation|quote shall|subject 1|en pay for {'+(Object.keys(roles).length+1)+'}|he לשלם במשך {'+(Object.keys(roles).length+1)+'}|de für {'+(Object.keys(roles).length+1)+'} zahlen'].join('\n');
  const P=planner(doc,compiled(words,doc),language),r=doc.relations[1],q=P.provision(r),t=P.print(q);assert(t,language+' refused: '+q.declined);
  const back=P.read(t);assert.equal(back.length,1,t+back.join('\n'));assert.equal(back[0],P.meaning(r));return t;
}
const p=role('p'),v=role('v'),bought=call('bought',p,v),usedCar=call('used',v),soldIt=call('sold',p,v),lateP=call('late',p),or=(a,b)=>['or',a,b],neg=a=>['not',a],exists=(n,s,b)=>['some',n,s,b],years=n=>['equal',role('n'),value(n)];
test('somebody is brought in where they are first mentioned',()=>{
  const say=b=>market({p:'P'},and(b,years(7)));
  assert.equal(say(exists('v','V',bought)),'The person must pay for 7 years if the person bought a vehicle.');
  assert.equal(say(exists('v','V',and(bought,usedCar))),'The person must pay for 7 years if the person bought a used car.');
  assert.match(say(exists('v','V',and(and(bought,usedCar),neg(soldIt)))),/if the person bought a used car, unless the person sold the vehicle\.$/);
  // A denial or an alternative cannot bring anybody in for the others.
  for(const b of [and(neg(bought),usedCar),or(bought,and(soldIt,usedCar)),and(or(bought,soldIt),usedCar)])assert.match(say(exists('v','V',b)),/there is a vehicle such that/);
  assert.doesNotMatch(say(neg(exists('v','V',bought))),/did not buy a vehicle/);
});
test('rules about somebody new never share their words',()=>{
  const x=b=>exists('v','V',b),bodies=[x(bought),x(and(bought,usedCar)),x(and(bought,soldIt)),and(x(bought),x(soldIt)),x(and(and(bought,usedCar),soldIt)),and(x(and(bought,usedCar)),x(soldIt)),
    and(x(bought),x(and(soldIt,usedCar))),x(or(bought,soldIt)),or(x(bought),x(soldIt)),x(neg(bought)),neg(x(bought)),neg(x(and(bought,usedCar))),x(and(bought,neg(usedCar))),x(and(bought,or(soldIt,lateP))),and(x(bought),or(x(soldIt),lateP)),
    ['every','v','V',bought],x(and(bought,neg(soldIt))),and(x(bought),neg(x(soldIt))),x(exists('d','D',and(bought,call('seen',v,role('d'))))),x(and(bought,exists('d','D',and(call('seen',v,role('d')),usedCar))))];
  for(const l of languages){const seen=bodies.map(b=>market({p:'P'},and(b,years(7)),l)),twice=seen.filter((t,i)=>seen.indexOf(t)!==i);assert.deepEqual(twice,[],l)}
});
test('"a vehicle" is not "the vehicle" of the conclusion',()=>{
  for(const l of languages) {
    const own=market({p:'P',v:'V'},and(bought,years(7)),l),other=market({p:'P',v:'V'},and(exists('w','V',call('bought',p,role('w'))),years(7)),l);
    assert.notEqual(own,other,l);
  }
});
test('somebody new keeps the address of each test',()=>{
  const page=body=>{let out;const doc={inputs:[input('bought','P','V'),input('late','P'),input('registered','V')],types:{},relations:[define('used',{v:'V'},call('registered',v)),define('R',{p:'P'},body)]};
    out=say(doc,compiled('noun P|en the person; a person; person\nnoun V|en the vehicle; a vehicle; vehicle\nsay used|definition|quote a used car|subject 1|en a used vehicle; a vehicle\nsay registered|state|subject 1|en is registered; is not registered\nsay bought|event|subject 1|en bought {2}; did not buy {2}\nsay late|state|subject 1|en is late; is not late\nsay R|state|subject 1|en is listed; is not listed',doc),'R');return out.page};
  const has=(t,...ids)=>ids.forEach(([id,words])=>assert(t.includes('data-node="r1.c0.body'+id+'">'+words),id+'\n'+t));
  has(page(exists('v','V',and(bought,usedCar))),['.r.l','the person bought '],['.r.r','a used vehicle']);
  has(page(or(lateP,exists('v','V',bought))),['.l','the person is late'],['.r.r','bought a vehicle']);
  has(page(and(lateP,exists('v','V',and(bought,usedCar)))),['.l','the person is late'],['.r.r.l','bought '],['.r.r.r','a used vehicle']);
});
test('an amount moves to the conclusion only if every ground fixes it',()=>{
  assert.match(market({p:'P'},and(lateP,years(7))),/must pay for 7 years if the person is late/);
  assert.notEqual(market({p:'P'},and(lateP,years(7))),market({p:'P'},and(lateP,years(8))));
  assert.doesNotMatch(market({p:'P'},or(lateP,years(7))),/pay for 7/);
  assert.doesNotMatch(market({p:'P'},and(lateP,neg(years(7)))),/pay for 7/);
});

// A duty of whoever a term describes. `grounds` are bodies over the person
// p, the item i and the years n, each with its own vehicle v.
function duty(grounds,language='en',roles=[['p','P'],['i','I'],['n','Y']]) {
  const doc={inputs:[input('garage','P'),input('worked','P','V'),input('about','I','V'),input('got','P','I'),input('late','P'),input('sold','P','V')],types:{},
    relations:[define('mechanic',{g:'P',v:'V'},and(call('garage',role('g')),call('worked',role('g'),role('v')))),define('record',{i:'I',v:'V'},call('about',role('i'),role('v'))),
      {name:'keep',roles,coverage:null,clauses:grounds.map((body,k)=>({label:'g'+k,witnesses:JSON.stringify(body).includes('["role","v"]')?[['v','V']]:[],body}))}]};
  const words=['noun V|en the vehicle; a vehicle; vehicle|he הרכב; רכב; רכב; m|de das Auto; ein Auto; Auto; n','noun P|en the person; a person; person|he האדם; אדם; אדם; m|de die Person; eine Person; Person; f',
    'noun I|en the record; a record; record|he הרשומה; רשומה; רשומה; f|de die Akte; eine Akte; Akte; f','unit Y|en years|he שנים|de Jahre',
    ...['mechanic','garage'].map(n=>'role '+n+' 1|en the garage; a garage; garage|he המוסך; מוסך; מוסך; m|de die Werkstatt; eine Werkstatt; Werkstatt; f'),
    'say garage|term|subject 1|en a garage; a person|he מוסך; אדם; ; m|de eine Werkstatt; eine Person; ; f',
    'say mechanic|term|subject 1|en a garage that worked on {2}; a person|he מוסך שטיפל ב־{2}; אדם; ; m|de eine Werkstatt für {2:acc}; eine Person; ; f',
    'say record|term|subject 1|en a record on {2}; a record|he רשומה על {2}; רשומה; ; f|de eine Akte über {2:acc}; eine Akte; ; f',
    'say worked|event|subject 1|en worked on {2}; did not work on {2}|he טיפל ב־{2}; לא טיפל ב־{2}|de hat / an {2:dat} gearbeitet; hat / nicht an {2:dat} gearbeitet',
    'say about|state|subject 1|en concerns {2}; does not concern {2}|he עוסקת ב־{2}; אינה עוסקת ב־{2}|de betrifft / {2:acc}; betrifft / nicht {2:acc}',
    'say got|event|subject 1|en received {2}; did not receive {2}|he קיבל את {2}; לא קיבל את {2}|de hat / {2:acc} erhalten; hat / {2:acc} nicht erhalten',
    'say sold|event|subject 1|en sold {2}; did not sell {2}|he מכר את {2}; לא מכר את {2}|de hat / {2:acc} verkauft; hat / {2:acc} nicht verkauft',
    'say late|state|subject 1|en is late; is not late|he מאחר; אינו מאחר|de ist / spät; ist / nicht spät',
    'say keep|obligation|quote shall|subject 1|en keep {2} for {3}|he לשמור את {2} במשך {3}|de {2:acc} für {3} aufbewahren'].join('\n');
  const P=planner(doc,compiled(words,doc),language),r=doc.relations[2],q=P.provision(r),t=P.print(q);assert(t,language+' refused: '+q.declined);
  const back=P.read(t);assert.equal(back.length,1,t+back.join('\n'));assert.equal(back[0],P.meaning(r));return Object.assign(new String(t),{page:html(P,q,'r2')});
}
const mechanic=call('mechanic',p,v),record=call('record',role('i'),v),got=call('got',p,role('i')),all3=(...xs)=>xs.reduce(and);
test('a duty names whoever it is about',()=>{
  const both=duty([all3(mechanic,record,got,years(7)),all3(call('garage',p),lateP,years(5))]);
  assert.equal(String(both),'(1) A garage that worked on a vehicle must keep a record on the vehicle for 7 years if the garage received the record.\n(2) '+
    String(duty([all3(call('garage',p),lateP,years(5))])).replace(/^\(\d\) /u,''));
  // Without a further condition there is no "if".
  assert.equal(String(duty([all3(mechanic,record,years(7))])),'A garage that worked on a vehicle must keep a record on the vehicle for 7 years.');
  // An alternative or a denial does not say who the person is.
  for(const b of [all3(or(mechanic,call('sold',p,v)),got,years(7)),all3(neg(mechanic),call('sold',p,v),years(7))])assert.match(String(duty([b])),/^The person must/);
  // A ground that does not say it is about any person.
  assert.match(String(duty([all3(mechanic,got,years(7)),all3(lateP,years(7))])),/^\(1\) A garage that .*\n\(2\) The person must/);
});
test('duties of different people never share their words',()=>{
  const x=b=>['some','v','V',b],y=years(7),one=[all3(mechanic,record,got,y),all3(mechanic,record,y),all3(mechanic,got,y),all3(record,got,y),all3(x(mechanic),x(record),got,y),all3(mechanic,record,neg(got),y),
    all3(mechanic,record,call('sold',p,v),y),all3(x(mechanic),x(record),x(call('sold',p,v)),y),all3(x(and(mechanic,record)),x(call('sold',p,v)),y),all3(x(mechanic),x(and(record,call('sold',p,v))),y),all3(x(and(mechanic,call('sold',p,v))),x(record),y),
    all3(call('garage',p),record,got,y),all3(call('garage',p),mechanic,record,got,y),all3(mechanic,neg(record),got,y),all3(or(mechanic,record),got,y),all3(mechanic,or(record,got),y),all3(mechanic,record,got,years(5)),all3(mechanic,record,got,neg(y))];
  const sets=[...one.map(b=>[b]),[one[0],one[2]],[one[2],one[0]],[one[0],one[16]],[one[0],all3(lateP,y)]];
  for(const l of languages){const seen=sets.map(s=>String(duty(s,l))),twice=seen.filter((t,i)=>seen.indexOf(t)!==i);assert.deepEqual(twice,[],l)}
});
test('a term in the conclusion keeps the address of its test',()=>{
  const {page}=duty([all3(mechanic,record,got,years(7)),all3(call('garage',p),mechanic,lateP,years(5))]);
  assert.deepEqual([...page.matchAll(/data-node="r2\.(c\d[^"]*)">([^<]*)/gu)].map(m=>m[1]+' '+m[2]),['c0.body.l.l.l A garage that worked on a vehicle','c0.body.l.l.r a record on the vehicle','c0.body.l.r the garage received the record',
    'c1.body.l.l.l A garage','c1.body.l.l.r the garage is a garage that worked on a vehicle','c1.w.0  and ','c1.body.l.r is late']);
});

// A duty that counts from a date d. The rest is over the person p.
function counts(grounds,language='en',roles=[['p','P'],['n','Y'],['d','D']],end='from {3}|he לשלם במשך {2} מ{3}') {
  const doc={inputs:[input('got','P','V','D'),input('lost','P','V','D'),input('moved','P','D'),input('late','P'),input('red','V')],types:{},
    relations:[{name:'owes',roles,coverage:null,clauses:grounds.map((body,k)=>({label:'g'+k,witnesses:JSON.stringify(body).includes('["role","v"]')?[['v','V']]:[],body}))}]};
  const words=['noun V|en the letter; a letter; letter|he המכתב; מכתב; מכתב; m','noun P|en the person; a person; person|he האדם; אדם; אדם; m','noun D|en the date; a date; date|he המועד; מועד; מועד; m','date D','unit Y|en years|he שנים',
    'say got|event|subject 1|en received {2} on {3}; did not receive {2} on {3}|he קיבל את {2} ב־{3}; לא קיבל את {2} ב־{3}','say lost|event|subject 1|en lost {2} on {3}; did not lose {2} on {3}|he איבד את {2} ב־{3}; לא איבד את {2} ב־{3}',
    'say moved|event|subject 1|en moved on {2}; did not move on {2}|he עבר ב־{2}; לא עבר ב־{2}','say late|state|subject 1|en is late; is not late|he מאחר; אינו מאחר','say red|state|subject 1|en is red; is not red|he אדום; אינו אדום',
    'say owes|obligation|quote shall|subject 1|en pay for {2} '+end].join('\n');
  const P=planner(doc,compiled(words,doc),language),r=doc.relations[0],q=P.provision(r),t=P.print(q);assert(t,language+' refused: '+q.declined);
  const back=P.read(t);assert.equal(back.length,1,t+back.join('\n'));assert.equal(back[0],P.meaning(r));return Object.assign(new String(t),{page:html(P,q,'r0')});
}
{
  const d=role('d'),e=role('e'),y=years(7),v=role('v'),gotIt=call('got',p,v,d),lostIt=call('lost',p,v,d),moved=call('moved',p,d),red=call('red',v),day=b=>['some','e','D',b],mail=b=>['some','v','V',b];
  test('a date says what happened on it',()=>{
    assert.equal(String(counts([all3(moved,y)])),'The person must pay for 7 years from the date on which the person moved.');
    assert.equal(String(counts([all3(lateP,gotIt,y)])),'The person must pay for 7 years from the date on which the person received a letter if the person is late.');
    // Whoever the other tests mention too is not brought in on the side.
    assert.doesNotMatch(String(counts([all3(gotIt,red,y)])),/on which/);
    assert.doesNotMatch(String(counts([all3(neg(moved),y)])),/on which/);
    assert.doesNotMatch(String(counts([all3(or(moved,lateP),y)])),/on which/);
    // The words that follow a date in the middle would belong to the wrong thing.
    assert.doesNotMatch(String(counts([all3(moved,y)],'en',undefined,'from {3} in full')),/on which/);
    assert.match(counts([all3(lateP,moved,y)]).page,/data-node="r0\.c0\.body\.l\.r">the person moved<.*data-node="r0\.c0\.body\.l\.l">the person is late</);
  });
  test('rules that count from different events never share their words',()=>{
    const sets=[[all3(moved,y)],[all3(day(call('moved',p,e)),y)],[all3(moved,lateP,y)],[all3(or(moved,lateP),y)],[all3(gotIt,y)],[all3(or(gotIt,lostIt),y)],[all3(or(mail(gotIt),mail(lostIt)),y)],[all3(gotIt,lostIt,y)],[all3(mail(gotIt),mail(lostIt),y)],
      [all3(gotIt,red,y)],[all3(gotIt,day(call('lost',p,v,e)),y)],[all3(mail(gotIt),day(mail(call('lost',p,v,e))),y)],[all3(mail(gotIt),mail(red),y)],[all3(moved,neg(lateP),y)],[all3(neg(moved),lateP,y)],[all3(moved,mail(gotIt),y)],[all3(or(moved,mail(gotIt)),y)],
      [all3(moved,y),all3(gotIt,y)],[all3(gotIt,y),all3(moved,y)],[all3(moved,y),all3(lateP,y)],[all3(moved,years(5))]];
    for(const l of ['en','he']){const seen=sets.map(s=>String(counts(s,l))),twice=seen.filter((t,i)=>seen.indexOf(t)!==i);assert.deepEqual(twice,[],l)}
  });
}

// Terms that build on each other: a paid keeper is a keeper who is paid.
test('definitions that build on a relation never share their words',()=>{
  const k=role('k'),x=role('x'),keeps=call('keeper',k,x),paid=call('paid',k,x),gains=call('gains',k,x),uses=call('uses',k,x),lends=call('borrower',k,x);
  const bodies=[and(keeps,paid),and(keeps,or(paid,gains)),or(and(keeps,paid),gains),and(keeps,and(neg(lends),or(paid,gains))),and(keeps,or(neg(lends),or(paid,gains))),and(keeps,and(paid,gains)),or(keeps,paid),and(paid,gains),and(neg(keeps),paid),
    and(keeps,and(or(paid,gains),or(uses,paid))),and(keeps,neg(or(paid,gains))),and(lends,paid),and(keeps,or(and(paid,gains),uses)),and(keeps,call('late',k))];
  const words=['noun P|en the person; a person; person|he האדם; אדם; אדם; m|de die Person; eine Person; Person; f','noun V|en the vehicle; a vehicle; vehicle|he הרכב; רכב; רכב; m|de das Auto; ein Auto; Auto; n',
    'say keeper|term|subject 1|en a keeper of {2}; a person; ; p|he שומר של {2}; אדם; ; m|de eine Verwahrerin für {2:acc}; eine Person; ; f','say borrower|term|subject 1|en a borrower of {2}; a person; ; p|he שואל של {2}; אדם; ; m|de eine Entleiherin für {2:acc}; eine Person; ; f',
    'say target|term|subject 1|en a trustee of {2}; a person; ; p|he נאמן של {2}; אדם; ; m|de eine Treuhänderin für {2:acc}; eine Person; ; f','say holds|state|subject 1|en holds {2}; does not hold {2}|he מחזיק ב־{2}; אינו מחזיק ב־{2}|de hat / {2:acc} inne; hat / {2:acc} nicht inne',
    'say paid|state|subject 1|en is paid for {2}; is not paid for {2}|he מקבל תשלום על {2}; אינו מקבל תשלום על {2}|de wird / für {2:acc} bezahlt; wird / nicht für {2:acc} bezahlt','say gains|state|subject 1|en gains from {2}; does not gain from {2}|he נהנה מ{2}; אינו נהנה מ{2}|de hat / Nutzen durch {2:acc}; hat / keinen Nutzen durch {2:acc}',
    'say uses|state|subject 1|en uses {2}; does not use {2}|he משתמש ב־{2}; אינו משתמש ב־{2}|de benutzt / {2:acc}; benutzt / {2:acc} nicht','say late|state|subject 1|en is late; is not late|he מאחר; אינו מאחר|de ist / spät; ist / nicht spät'].join('\n');
  for(const l of languages) {
    const seen=bodies.map(b=>{const doc={inputs:['holds','paid','gains','uses'].map(n=>input(n,'P','V')).concat(input('late','P')),types:{},relations:[define('keeper',{k:'P',x:'V'},call('holds',k,x)),define('borrower',{k:'P',x:'V'},and(keeps,uses)),define('target',{k:'P',x:'V'},b)]};
      const P=planner(doc,compiled(words,doc),l),r=doc.relations[2],q=P.provision(r),t=P.print(q);assert(t,l+' refused '+JSON.stringify(b)+q.declined);assert.deepEqual(P.read(t),[P.meaning(r)],t);return t});
    const twice=seen.filter((t,i)=>seen.indexOf(t)!==i);assert.deepEqual(twice,[],l);
    if(l==='en')assert.deepEqual(seen.slice(0,2).concat(seen[3]),['keeper of the vehicle who is paid for the vehicle.','keeper of the vehicle who is paid for the vehicle or gains from the vehicle.','keeper of the vehicle who is not a borrower of the vehicle and who is paid for the vehicle or gains from the vehicle.'].map(x=>'In these rules, “trustee of a vehicle” means a '+x));
  }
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
const sent=['noun P|en the person; a person; person|he האדם; אדם; אדם; m','role transfer 1|en the sender; a sender; sender|he השולח; שולח; שולח; m','role transfer 2|en the recipient; a recipient; recipient|he הנמען; נמען; נמען; m',
  'say transfer|event|en sent a message to {2}; did not send a message to {2}|he שלח הודעה אל {2}; לא שלח הודעה אל {2}','say duty|obligation|quote must notify|en notify {2}|he להודיע ל{2:dat}'].join('\n');
test('the noun for a field expires with the order of the fields',()=>{
  const doc=(...fields)=>({inputs:[{name:'transfer',mode:'closed',roles:fields.map(f=>[f,'P'])}],types:{},relations:[define('duty',{p:'P',q:'P'},call('transfer',role('p'),role('q')))]});
  const old=doc('sender','recipient'),now=doc('recipient','sender');
  for(const lines of [sent,sent.split('\n').filter(l=>!l.startsWith('say transfer')).join('\n')]) {
    const {lock}=compile(lines,old);
    assert.match(say(old,compiled(lines,old,lock),'duty').text,/^The sender must notify the recipient/);
    for(const l of ['en','he'])assert.doesNotMatch(say(now,compiled(lines,now,lock),'duty',l).text??'',/sender must|השולח חייב/);
    assert.match(problems(now,compiled(lines,now,lock)),/transfer disabled the names of its fields were chosen for/);
  }
});
test('somebody who is not Ben can still be the first person again',()=>{
  const lines='noun P|en the reviewer; a reviewer; reviewer\nsay signed|event|en signed; did not sign\nsay approved|event|en approved; did not approve\nsay ok|condition|en the condition is satisfied';
  const text=(...more)=>{const doc={inputs:[input('signed','P'),input('approved','P')],types:{},relations:[define('ok',{},[call('signed',role('a')),call('approved',role('b')),...more].reduce(and),[['a','P'],['b','P']])]};return say(doc,compiled(lines,doc),'ok').text};
  const not=x=>['not',['equal',role('b'),x]];
  assert.match(text(),/possibly the same one/);assert.match(text(not(value('Ben'))),/possibly the same one/);assert.doesNotMatch(text(not(role('a'))),/possibly the same one/);
});
test('each paragraph says which ground it states',()=>{
  const at=root+'experiments/planner/model/used-car',doc=structure(at+'.law'),record=compiled(readFileSync(at+'.txt','utf8'),doc);
  for(const l of ['en','he'])for(const r of doc.relations.filter(r=>r.clauses.length>1)) {
    const {page}=say(doc,record,r.name,l),paragraphs=page.split('<div').filter(x=>x.includes('data-ground'));
    assert.equal(paragraphs.length,r.clauses.length);
    paragraphs.forEach((x,i)=>{assert(x.includes('data-ground="'+i+'"'));for(const [,c] of x.matchAll(/data-node="r\d+\.c(\d+)/g))assert.equal(Number(c),i)});
  }
});
const bailees=root+'experiments/planner/model/bailees',facts=()=>structure(bailees+'.law');
test('words are refused when two people change places in a rule',()=>{
  const doc=facts(),name='אחראי_לאי_הודעה';assert(vocabulary(bailees+'.txt',doc));
  // Nobody outside notices: every rule that uses it changes with it.
  const swap=xs=>[xs[1],xs[0],...xs.slice(2)],turn=x=>!Array.isArray(x)?x:x[0]==='call'&&x[1]===name?['call',name,swap(x[2])]:x.map(turn);
  const other={...doc,relations:doc.relations.map(r=>({...r,roles:r.name===name?swap(r.roles):r.roles,clauses:r.clauses.map(c=>({...c,body:turn(c.body)}))}))};
  assert.throws(()=>vocabulary(bailees+'.txt',other),/interface changed/);
});
test('what a book assumes is said, and is not taken for a rule',()=>{
  const doc=facts(),record=vocabulary(bailees+'.txt',doc),none={...doc,assumptions:[]},one={...doc,assumptions:doc.assumptions.slice(1)},two={...doc,assumptions:doc.assumptions.map(a=>JSON.parse(JSON.stringify(a).replace('"value","1"','"value","2"')))};
  assert.equal(doc.assumptions.length,3);
  for(const l of ['en','he']) {
    const [p,q,r,s]=[doc,none,one,two].map(d=>planner(d,record,l)),[x,y,z,w]=[p,q,r,s].map(p=>p.whole().text),said=p.whole().assumptions;
    assert(said.every(a=>a.worded));assert.equal(x,[...said.map(a=>a.text),y].join('\n'));assert.equal(new Set([x,y,z,w]).size,4);
    assert.deepEqual([x,y,z].map(t=>[...p.readWhole(t).assumptions]),[[0,1,2],[],[1,2]]);assert.equal(p.readWhole(w),null);
    // It is shown with the rules that rest on it, and with no others.
    const rests=n=>p.assumed([doc.relations.find(r=>r.name===n)]).length;
    assert.equal(rests('אחראי'),3);assert.equal(rests('שומר'),0);
  }
});
process.exitCode=tried.length?1:0;
