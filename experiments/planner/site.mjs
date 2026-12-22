#!/usr/bin/env node
// Build the public page of examples and comparisons. Every sentence on it
// is printed by the planner during the build.
//   site.mjs JOURNAL OUT_DIR
import assert from 'node:assert/strict';
import {execFile,execFileSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import {existsSync,readFileSync,writeFileSync,mkdirSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {planner} from './planner.mjs';
import {compile,vocabulary} from './words.mjs';
import {pairs,flat} from './quiz.mjs';
import {html} from './outputs.mjs';
import {screen} from './screen.mjs';
import {readingIndex} from '../../lawbooks/reading.mjs';
const here=fileURLToPath(new URL('.',import.meta.url)),root=here+'../../',[journal,out]=process.argv.slice(2);
const read=f=>readFileSync(f,'utf8'),json=f=>JSON.parse(read(here+f));
const structure=(file,...args)=>JSON.parse(execFileSync(root+'.lake/build/bin/law',[...args,'structure',file],{encoding:'utf8',maxBuffer:1e9}));
const he=['--lexicon',root+'lexicons/he.txt'],pad=n=>String(n).padStart(2,'0');
const sample=(name,words)=>json(name).map((b,i)=>({book:b.book,provisions:b.provisions.map(p=>p.name),file:here+words+'/'+pad(i+1)+'.txt'}));
// The lock says which definition each line was written for.
const locked=f=>{const l=f.replace(/\.txt$/u,'.lock.json');return existsSync(l)?JSON.parse(read(l)):undefined};
const cache=new Map();
function load(b) {
  if(cache.has(b.file))return cache.get(b.file);
  const doc=structure(journal+'/'+b.book+'/rules.law',...he),{record,errors}=compile(read(b.file),doc,locked(b.file));
  assert.deepEqual(errors,[]);
  const r={...b,doc,record,law:read(journal+'/'+b.book+'/rules.law'),text:read(journal+'/'+b.book+'/text.he.txt')};
  cache.set(b.file,r);return r;
}
const first=sample('sample.json','words'),unseen=sample('transfer.json','words-transfer'),[car]=sample('whole.json','words-whole').map(load);

// --- Text to HTML -------------------------------------------------------
const esc=s=>s.replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
// Item numbers stay in the text, so a copied passage keeps its grouping.
const lines=(s,mark=x=>esc(x))=>'<div class="rule">'+s.split('\n').map((l,i)=>{
  const [,number='',rest]=l.trim().match(/^((?:\(\d+\)|\d+(?:\.\d+)*\))\s)?(.*)$/u),depth=number.startsWith('(')?0:number?number.split('.').length:0;
  return '<div'+(number?' class="item" style="--d:'+depth+'"':'')+'>'+(number?'<b>'+number+'</b>':'')+mark(rest,i)+'</div>';
}).join('')+'</div>';
const both=(a,b)=>'<div lang="he" dir="rtl">'+a+'</div><div lang="en" dir="ltr">'+b+'</div>';
const label=(a,b)=>'<span lang="he">'+a+'</span><span lang="en">'+b+'</span>';
const enacted=s=>'<blockquote lang="he-x-law" dir="rtl">'+s.split('\n').filter(l=>l.trim()).map(l=>'<p>'+esc(l)+'</p>').join('')+'</blockquote>';
const say=(b,name,language,options)=>{
  const p=planner(b.doc,b.record,language),r=b.doc.relations.find(r=>r.name===name),t=p.print(p.provision(r,options));
  assert(t,language+' '+name);return t;
};
const quote=(b,s)=>{assert(b.text.replace(/\s+/g,' ').includes(s.replace(/\s+/g,' ')),'not enacted: '+s);return enacted(s)};

// Words found in only one of two texts, to show what the edit changed.
function changed(a,b) {
  const cut=s=>s.split('\n').flatMap((l,i)=>l.trim().replace(/^(?:\(\d+\)|\d+(?:\.\d+)*\))\s/u,'').split(/(\s+)/u).filter(w=>w.trim()).map(w=>({w,i})));
  const x=cut(a),y=cut(b),t=Array.from({length:x.length+1},()=>new Uint16Array(y.length+1));
  for(let i=x.length-1;i>=0;i--)for(let j=y.length-1;j>=0;j--)t[i][j]=x[i].w===y[j].w?t[i+1][j+1]+1:Math.max(t[i+1][j],t[i][j+1]);
  for(let i=0,j=0;i<x.length&&j<y.length;){if(x[i].w===y[j].w){x[i++].same=y[j++].same=true}else if(t[i+1][j]>=t[i][j+1])i++;else j++}
  const paint=xs=>(_,line)=>{let s='',on=false;for(const {w,same} of xs.filter(z=>z.i===line)){if(!same&&!on)s+=' <mark>'+esc(w);else s+=(same&&on?'</mark> ':' ')+esc(w);on=!same}return (s+(on?'</mark>':'')).trim()};
  return [lines(a,paint(x)),lines(b,paint(y))];
}

// The declarations that a rule names.
const called=x=>Array.isArray(x)?[...(x[0]==='call'?[x[1]]:[]),...x.flatMap(called)]:[];

// --- 1. One rule at each stage ------------------------------------------
const stage='שמירה_במוסך',source=car.law.split('\n'),at=source.findIndex(l=>l.startsWith('הגדרה '+stage+'('));
const bare=language=>{const p=planner(car.doc,{},language);return p.print(p.provision(car.doc.relations.find(r=>r.name===stage)))};
const stages={
  law:quote(car,'(א) מוסך ישמור מידע על רכב שתוקן או טופל בו למשך שבע שנים מיום התיקון או הטיפול או מיום שהמידע הגיע לידיו.'),
  code:'<pre dir="rtl">'+esc(source.slice(at,at+2).join('\n'))+'</pre>',
  bare:both(lines(bare('he')),lines(bare('en'))),
  words:both(...['he','en'].map(l=>{const p=planner(car.doc,car.record,l),r=car.doc.relations.find(r=>r.name===stage),needs=p.shared(car.doc.relations)(r);assert.equal(needs.length,1);return lines(p.print(p.provision(p.without(r,needs))),x=>p.authored(x,[r.name,...called(r.clauses.map(c=>c.body))]).map(y=>y.own?'<span class="own">'+esc(y.t)+'</span>':esc(y.t)).join(''))}))};

// --- 2. A whole law -----------------------------------------------------
const marks=[...car.text.matchAll(/^(\d+)\. (.*)$/gmu)],english=['Definitions','Entitlement to information on a used vehicle','Duty to keep information','Proper disclosure','Penalties','Stating the kilometres on the vehicle licence','Implementation and regulations','Other laws preserved','Commencement'];
assert.equal(marks.length,english.length);
// A condition that another rule defines links to that rule.
const index=readingIndex(car.doc),planners=Object.fromEntries(['he','en'].map(l=>[l,planner(car.doc,car.record,l)]));
// The rules are numbered in the order of the statute. A condition that many
// of them share is said once, where the statute says it.
const section=r=>r.clauses[0].label.match(/^\d+/)[0],ordered=marks.flatMap(m=>car.doc.relations.filter(r=>section(r)===m[1]));
assert.equal(ordered.length,car.doc.relations.length);
const books=Object.fromEntries(['he','en'].map(l=>[l,planners[l].whole(ordered)]));
for(const l of ['he','en'])assert(books[l].entries.some(e=>e.governs)&&!books[l].before.length);
const place=(l,n)=>'#'+l+'-'+car.doc.relations.indexOf(ordered[n-1]);
const linked=(r,l)=>{
  const n=car.doc.relations.indexOf(r),p=planners[l],e=books[l].entries[ordered.indexOf(r)];
  const then=e.then?'<div>'+esc(e.then).replace(/\d+/g,k=>'<a href="'+place(l,Number(k))+'">'+k+'</a>')+'</div>':'';
  return html(p,e.provision,'r'+n).replace(/^<div class="provision"><div[^>]*>/,s=>s+'<b>'+e.number+'. </b>').replace(/<\/div>$/,then+'</div>').replace(/<span data-node="([^"]+)">([^<]*)<\/span>/g,(_,id,t)=>{
    const target=index.byId.get(id)?.target?.match(/^r(\d+)\.head$/)?.[1];
    return target&&target!==String(n)?'<a href="#'+l+'-'+target+'">'+t+'</a>':t;
  });
};
// How each sentence was made: the rule, and the words somebody wrote for it.
const letters=s=>(s.match(/\p{L}/gu)??[]).length,tally={he:[0,0],en:[0,0]};
const shown=(p,names,l,count)=>t=>p.authored(t,names).map(x=>{if(count){tally[l][1]+=letters(x.t);if(x.own)tally[l][0]+=letters(x.t)}return x.own?'<span class="own">'+esc(x.t)+'</span>':esc(x.t)}).join('');
const codeOf=r=>{const at=source.findIndex(l=>l.startsWith('הגדרה '+r.name+'('));assert(at>=0,r.name);let end=at+1;while(/^\s/.test(source[end]??''))end++;return source.slice(at,end).join('\n')};
const how=(r,l)=>{
  const p=planners[l],e=books[l].entries[ordered.indexOf(r)],names=[r.name,...called(r.clauses.map(c=>c.body))];
  return '<details class="how"><summary>'+(l==='he'?'איך נוצר המשפט':'How this was made')+'</summary><h4>'+(l==='he'?'הכלל':'The rule')+'</h4><pre lang="he-x-code" dir="rtl">'+esc(codeOf(r))+'</pre><h4>'+
    (l==='he'?'המשפט. המילים המסומנות נכתבו מראש לחוק הזה':'The sentence. Shaded words were written in advance for this law')+'</h4>'+lines(p.print(e.provision),shown(p,names,l,true))+'</details>';
};
const given=l=>books[l].assumptions.map(a=>'<p class="assumed">'+esc(a.text)+'</p>').join('');
const whole=both(given('he'),given('en'))+marks.map((m,i)=>{
  const rules=ordered.filter(r=>section(r)===m[1]);
  const cite=(r,l)=>{
    const needs=books[l].entries[ordered.indexOf(r)].needs.map(n=>ordered.findIndex(o=>o.name===n)+1);
    return '<small>§ '+esc(r.clauses[0].label.split(' ')[0])+needs.map(n=>' · <a href="'+place(l,n)+'">'+(l==='he'?'בכפוף לכלל ':'subject to rule ')+n+'</a>').join('')+'</small>';
  };
  const print=l=>rules.map(r=>'<div class="one" id="'+l+'-'+car.doc.relations.indexOf(r)+'">'+linked(r,l)+cite(r,l)+how(r,l)+'</div>').join('')||(l==='he'?'<p class="none">הקנס שבסעיף זה מנוסח יחד עם סעיף 4.</p>':'<p class="none">The fine in this section is printed with section 4.</p>');
  return '<section class="pair"><h3>'+label(m[1]+'. '+esc(m[2]),m[1]+'. '+english[i])+'</h3><div>'+enacted(car.text.slice(m.index+m[0].length,marks[i+1]?.index))+'</div><div>'+both(print('he'),print('en'))+'</div></section>';
}).join('');

// The four searches for pairs of rules are slow and need nothing from each
// other, so each runs in a process of its own: --pairs LANGUAGE BOOKS.
const [,,,,mode,...which]=process.argv,search=(l,from)=>pairs(l,from==='car'?[{...car,provisions:json('whole.json')[0].provisions.map(p=>p.name)}]:unseen.map(load));
if(mode==='--pairs'){writeFileSync(1,JSON.stringify(search(...which)));process.exit()}
const searched=(l,from)=>new Promise((done,fail)=>execFile(process.execPath,[fileURLToPath(import.meta.url),...process.argv.slice(2,4),'--pairs',l,from],{encoding:'utf8',maxBuffer:1e9},(e,out)=>e?fail(e):done(JSON.parse(out))));
const searches=Promise.all(['he','en'].map(async l=>{const [car,unseen]=await Promise.all([searched(l,'car'),searched(l,'unseen')]);return [l,{car,unseen}]}));

// --- 2b. The same sections with every participant in the rules ----------
const remodelled=(file,car,said)=>{
  const doc=structure(here+'model/'+file+'.law',...he),record=vocabulary(here+'model/'+file+'.txt',doc);
  const code=read(here+'model/'+file+'.law').split('\n'),screened=car.record?screen(car.doc,car.record):{rows:[]},mine=screen(doc,record);
  assert.deepEqual(mine.rows.filter(r=>r.why.length),[]);
  const pl=Object.fromEntries(['he','en'].map(l=>[l,planner(doc,record,l)])),bk=Object.fromEntries(['he','en'].map(l=>[l,pl[l].whole()]));
  const own=(name,l)=>{
    const e=bk[l].entries.find(e=>e.rule.name===name),p=pl[l],t=p.print(e.provision),names=[name,...called(e.rule.clauses.map(c=>c.body))];assert(t,name);
    const at=code.findIndex(x=>x.startsWith('הגדרה '+name+'('));let end=at+1;while(/^\s/.test(code[end]??''))end++;
    // What the facts are assumed to be is no part of the law, and is said apart.
    const given=pl[l].assumed([e.rule]).map(a=>'<p class="assumed">'+esc(a.text)+'</p>').join('');
    return lines(t)+given+'<details class="how"><summary>'+(l==='he'?'איך נוצר המשפט':'How this was made')+'</summary><h4>'+(l==='he'?'הכלל':'The rule')+'</h4><pre lang="he-x-code" dir="rtl">'+esc(code.slice(at,end).join('\n'))+'</pre><h4>'+
      (l==='he'?'המשפט. המילים המסומנות נכתבו מראש לחוק הזה':'The sentence. Shaded words were written in advance for this law')+'</h4>'+lines(t,x=>p.authored(x,names).map(y=>y.own?'<span class="own">'+esc(y.t)+'</span>':esc(y.t)).join(''))+'</details>';
  };
  const was=(name,l)=>lines(said(name,l));
  const card=(title,law,old,now)=>'<article class="finding"><h3>'+label(...title)+'</h3>'+quote(car,law)+both(...['he','en'].map(l=>'<div class="two"><div><h4>'+(l==='he'?'הכללים שפורסמו':'The published rules')+'</h4>'+old.map(n=>was(n,l)).join('')+'</div><div><h4>'+(l==='he'?'העותק הניסיוני':'The experimental copy')+'</h4>'+now.map(n=>own(n,l)).join('')+'</div></div>'))+'</article>';
  const alone=(title,law,now)=>'<article class="finding"><h3>'+label(...title)+'</h3>'+quote(car,law)+both(...['he','en'].map(l=>now.map(n=>own(n,l)).join('')))+'</article>';
  return {card,alone,whole:l=>lines(bk[l].text),flagged:String(screened.rows.filter(r=>r.why.length).length),phrases:String(screened.rows.length)};
};
const copy=(()=>{
  const {card,...counts}=remodelled('used-car',car,(name,l)=>planners[l].print(books[l].entries.find(e=>e.rule.name===name).provision));
  return {...counts,cards:[
    card(['מי זכאי למידע','Who is entitled to information'],'(א) מי שרכש רכב משומש זכאי לקבל מכל מוסך שבו תוקן או טופל הרכב ומכל מבטח שביטח את הרכב, כל מידע שיש בידיהם על הרכב.',['זכאי_למידע'],['זכאי_לקבל']),
    card(['מי רשאי לגבות תשלום','Who may charge'],'(ב) מוסך ומבטח רשאים לגבות תשלום בעד ההוצאות הכרוכות במסירת מידע כאמור בסעיף קטן (א).',['גביית_הוצאות_מותרת'],['רשאי_לגבות']),
    card(['מי שומר מידע, וכמה זמן','Who keeps information, and for how long'],'(א) מוסך ישמור מידע על רכב שתוקן או טופל בו למשך שבע שנים מיום התיקון או הטיפול או מיום שהמידע הגיע לידיו.\n\n(ב) מבטח ישמור מידע על רכב שביטח למשך שבע שנים מיום שהמידע נוצר על ידו או מיום שהגיע לידיו.',['שמירה_במוסך','שמירה_אצל_מבטח'],['חייב_לשמור']),
    card(['מהו מידע','What counts as information'],'"מידע" – מידע על תיקונים או טיפולים שבוצעו ברכב או כל מידע אחר שיש בו כדי להעיד על מצב הרכב ותקינותו',['מידע_מוסך','מבטח_הרכב'],['מידע_על_רכב','מוסך_הרכב','מבטח_הרכב'])].join('')};
})();
const bailees=(()=>{
  const b=unseen.map(load).find(b=>b.book==='חוק-השומרים'),pl=Object.fromEntries(['he','en'].map(l=>[l,planner(b.doc,b.record,l)]));
  const {card,whole,...counts}=remodelled('bailees',b,(name,l)=>pl[l].print(pl[l].provision(b.doc.relations.find(r=>r.name===name))));
  return {...counts,cards:[
    card(['מיהו שומר שכר','Who is a paid keeper'],'(ג) השומר נכס המקבל תמורה בעד השמירה או שיש לו בשמירתו טובת הנאה אחרת לעצמו, ואיננו שואל, הוא שומר שכר.',['שומר_שכר'],['שומר_שכר']),
    card(['שומר שידע על סכנה','A keeper who knew of a danger'],'(ד) שומר שנודע לו כי עלול להיגרם לנכס נזק שהוא אינו אחראי לו לפי סעיפים קטנים (א) עד (ג), ולא הודיע על כך לבעל הנכס תוך זמן סביר או לא נקט אמצעים סבירים להודיע לו, יהא אחראי לאותו נזק במידה שההודעה היתה מאפשרת לבעל הנכס למנוע את הנזק.',['אחריות_לאי_הודעה'],['אחראי_לאי_הודעה'])].join(''),
    whole:both('<details class="how"><summary>כל העותק הניסיוני של חוק השומרים</summary>'+whole('he')+'</details>','<details class="how"><summary>The whole experimental copy of the Bailees Law</summary>'+whole('en')+'</details>')};
})();

const lost=(()=>{
  const {alone,whole}=remodelled('lost-property',{text:read(journal+'/חוק-השבת-אבידה/text.he.txt')});
  return {
    good:alone(['סעיף 3: דבר שנמצא אצל אחר','Section 3: found on somebody else’s premises'],'המוצא אבידה ברשותו של אדם אחר חייב להודיע עליה לבעל הרשות ולמסרה לו לפי דרישתו',['חייב_להודיע_לבעל_הרשות','חייב_למסור_לבעל_הרשות']),
    clumsy:alone(['סעיף 2(א): להשיב או להודיע','Section 2(a): return it or tell the police'],'(א) המוצא אבידה ונוטלה (להלן – המוצא) חייב להשיבה לבעלה או להודיע עליה בהקדם למשטרה, זולת אם בנסיבות הענין יש להניח שבעל האבידה התייאש ממנה מחמת מיעוט שוויה.',['חייב_להשיב']),
    whole:both('<details class="how"><summary>כל הכללים שנכתבו לחוק השבת אבידה</summary>'+whole('he')+'</details>','<details class="how"><summary>All the rules written for the Restoration of Lost Property Law</summary>'+whole('en')+'</details>')};
})();

// --- 3. Tell two rules apart --------------------------------------------
// [collection, position of the pair, which of its rules to show]
const pick=[['car',12,0],['car',9,1],['unseen',20,1],['car',13,0],['unseen',6,0],['car',3,1],['unseen',30,0],['car',26,1]];
const made=Object.fromEntries(await searches);
const title=b=>b.replaceAll('-',' '),names={'חוק-מכירת-רכב-משומש-זכאות-למידע-וגילוי-נאות':'Used Vehicle Sale Law','חוק-חתימה-אלקטרונית':'Electronic Signature Law','חוק-השומרים':'Bailees Law','חוק-שחרור-על-תנאי-ממאסר':'Conditional Release from Prison Law','חוק-השימוש-בהיפנוזה':'Use of Hypnosis Law'};
const yes={he:['כן','לא'],en:['Yes','No']};
const quiz=pick.map(([from,i,side],n)=>{
  const answers=['he','en'].map(l=>made[l][from][i].answers[side]);assert.equal(answers[0],answers[1]);
  const block=l=>{
    const it=made[l][from][i],[shown,other]=changed(it.texts[side][0],it.texts[1-side][0]),h=l==='he';
    const word=a=>'<strong>'+yes[l][a?0:1]+'</strong>';
    return '<p class="from">'+(assert(names[it.book],it.book),h?title(it.book):names[it.book])+(side?(h?' · נוסח ששונה':' · altered version'):'')+'</p>'+shown+
      '<h4>'+(h?'העובדות':'The facts')+'</h4><ul>'+it.facts.map(f=>'<li>'+esc(f.replace(/^- /,''))+'</li>').join('')+'</ul>'+
      '<p class="ask">'+(h?'לפי הכלל הזה בלבד, האם המשפט הפותח מתקיים?':'Under this rule alone, does the opening statement hold?')+'</p>'+
      '<div class="answer"><button data-a="1">'+yes[l][0]+'</button><button data-a="0">'+yes[l][1]+'</button></div>'+
      '<div class="reveal" hidden><p>'+(h?'התשובה לכלל שלמעלה: ':'For the rule above the answer is ')+word(it.answers[side])+'. '+
      (h?'בכלל הבא שונה דבר אחד, ועל אותן עובדות התשובה היא ':'The next rule differs in one place. On the same facts its answer is ')+word(it.answers[1-side])+'.</p>'+other+'</div>';
  };
  return '<article class="question" data-answer="'+(answers[0]?1:0)+'"><h3>'+label('שאלה '+(n+1),'Question '+(n+1))+'</h3>'+both(block('he'),block('en'))+'</article>';
}).join('');

// --- 4. Numbers in the text ---------------------------------------------
const open=(n,...s)=>({name:n,mode:'open',roles:s.map((x,i)=>['f'+i,x])}),r=x=>['role',x],c=(f,...a)=>['call',f,a],and=(a,b)=>['and',a,b],or=(a,b)=>['or',a,b],not=x=>['not',x];
const person='noun P | he האדם; אדם; אדם; m | en the person; a person; person\n';
// Each rule is a book of its own, so both can have the same heading.
// The first test goes by a name in the language of the page.
function small(inputs,bodies,words,names={}) {
  const books=l=>bodies.map(body=>{
    const own=x=>JSON.parse(JSON.stringify(x).replaceAll('NAME',names[l]??'NAME'));
    const doc=own({inputs,relations:[{name:'result',roles:[['p','P']],coverage:null,clauses:[{label:'a',witnesses:[],body}]}],types:{}});
    const {record,errors}=compile(own(words),doc);assert.deepEqual(errors,[]);return {doc,record};
  });
  return (language,{check=true,...style}={})=>books(language).map(({doc,record})=>{const p=planner(doc,record,language,{check}),t=p.print(p.provision(doc.relations[0],style));assert(t);return t});
}
const door=small(['adult','passport','licence','ticket'].map(n=>open(n,'P')),
  [and(and(c('adult',r('p')),or(c('passport',r('p')),c('licence',r('p')))),c('ticket',r('p'))),and(c('adult',r('p')),or(or(c('passport',r('p')),c('licence',r('p'))),c('ticket',r('p'))))],
  person+['say result | state | he רשאי להיכנס; אינו רשאי להיכנס | en may enter; may not enter',
  'say adult | state | he בגיר; אינו בגיר | en is an adult; is not an adult','say passport | state | he נושא דרכון; אינו נושא דרכון | en has a passport; has no passport',
  'say licence | state | he נושא רישיון נהיגה; אינו נושא רישיון נהיגה | en has a driving licence; has no driving licence','say ticket | state | he מחזיק כרטיס; אינו מחזיק כרטיס | en has a ticket; has no ticket'].join('\n'));
const doors=l=>door(l,{fluent:false,share:false});
const numbered=l=>doors(l).map(x=>lines(x)),plain=l=>{const [a,b]=doors(l).map(flat);assert.equal(a,b);return lines(a)};

// --- 5. Two rules, one sentence -----------------------------------------
// Without the check the planner takes its first wording. Both rules of a
// pair then print the same words.
const collide=(name,note,get)=>({name,note,rows:Object.fromEntries(['he','en'].map(l=>{
  const [a,b]=get(l,{check:false}),after=get(l);assert.equal(a,b);assert.notEqual(after[0],after[1]);
  return [l,'<h4>'+(l==='he'?'בלי הבדיקה, שני הכללים':'Without the check, both rules')+'</h4>'+lines(a)+'<h4>'+(l==='he'?'עם הבדיקה':'With the check')+'</h4><div class="two">'+after.map(x=>lines(x)).join('')+'</div>'];
}))});
const room=small([open('NAME','P'),open('clean','P'),open('empty','P')],[c('NAME',r('p')),and(c('clean',r('p')),c('empty',r('p')))],
  'noun P | he החדר; חדר; חדר; m | en the room; a room; room\n'+['say result | state | he מוכן לאורח הבא; אינו מוכן לאורח הבא | en is ready for the next guest; is not ready for the next guest',
  'say NAME | state | he נקי וגם ריק; אינו נקי וגם ריק | en is clean and is empty; is not clean and is empty','say clean | state | he נקי; אינו נקי | en is clean; is not clean','say empty | state | he ריק; אינו ריק | en is empty; is not empty'].join('\n'),{he:'נקי וריק',en:'clean and empty'});
const permit=small([open('NAME','P','D'),open('ends','P'),open('longer','P','T')],
  [c('NAME',r('p'),['value','20250101']),and(c('ends',r('p')),not(c('longer',r('p'),['value','3'])))],
  'noun P | he ההיתר; היתר; היתר; m | en the permit; a permit; permit\ndate D\nunit T | he ימים | en days\n'+'say result | state | he מסתיים בקרוב; אינו מסתיים בקרוב | en is ending soon; is not ending soon'+
  '\nsay NAME | state | he פוקע ב־{2}, אלא אם ההיתר הוארך ב־3 ימים; אינו פוקע ב־{2} | en expires on {2}, unless the permit was extended by 3 days; does not expire on {2}\nsay ends | state | he פוקע ב־1 בינואר 2025; אינו פוקע ב־1 בינואר 2025 | en expires on 1 January 2025; does not expire on 1 January 2025\nsay longer | state | he הוארך ב־{2}; לא הוארך ב־{2} | en was extended by {2}; was not extended by {2}',{he:'פוקע אם לא הוארך',en:'expires if not extended'});
const collisions=[
  collide({he:'שאלה אחת או שתיים?',en:'One question or two?'},{he:'בכלל הראשון ״נקי וריק״ היא תשובה אחת שהבודק נותן. בכלל השני אלה שתי בדיקות, ואפשר לדעת רק אחת מהן.',en:'In the first rule “clean and empty” is a single answer the inspector gives. In the second there are two tests, and we may know the result of only one.'},room),
  collide({he:'של מי החריג?',en:'Whose exception is it?'},{he:'בכלל הראשון ההארכה היא חלק ממה שנמסר לנו על ההיתר. בכלל השני בודקים אותה בנפרד.',en:'In the first rule the extension is part of what we were told about the permit. In the second it is tested separately.'},permit)];

// --- 6. A game in three languages ---------------------------------------
const game=structure(root+'checks/fixtures/reading/archery.law'),{record:terms}=compile(read(here+'words-game/archery.txt'),game);
const archery=['he','en','de'].map(l=>{
  const p=planner(game,terms,l);
  return '<div lang="'+l+'-x-game" dir="'+(l==='he'?'rtl':'ltr')+'"><h4>'+{he:'עברית',en:'English',de:'Deutsch'}[l]+'</h4>'+['scores','practice','award'].map(n=>lines(p.print(p.provision(game.relations.find(r=>r.name===n))))).join('')+'</div>';
}).join('');

// --- 7. Questions the sentences raise -----------------------------------
const book=(set,n)=>load(set[n-1]),civil=book(first,6),bank=book(first,9),sign=book(unseen,5);
const finding=(status,b,law,gloss,name,note)=>'<article class="finding"><p class="status">'+label(status.he,status.en)+'</p><div class="two"><div><h4>'+label('החוק','The statute')+'</h4>'+quote(b,law)+'<p class="gloss" lang="en">'+esc(gloss)+'</p></div><div><h4>'+label('הכלל שלנו','Our rule')+'</h4>'+both(lines(say(b,name,'he')),lines(say(b,name,'en')))+'</div></div>'+both('<p>'+note.he+'</p>','<p>'+note.en+'</p>')+'</article>';
const gap={he:'חסר בכלל',en:'Missing from our rule'};
const findings=[
  finding(gap,civil,'דינו - מאסר שלושה חדשים או קנס, ואם נעברה העבירה בעת מצב מיוחד בעורף, דינו - מאסר שנה אחת או קנס.','Our translation: “… is liable to three months’ imprisonment or a fine, and if the offence was committed during a special situation on the home front, to one year’s imprisonment or a fine.”','חודשי_מאסר_או_קנס',
    {he:'החוק שואל מה היה המצב <em>כשנעברה העבירה</em>. הכלל שואל רק אם האזור נתון במצב מיוחד, ואין בו זמן.',en:'The statute asks about the situation <em>when the offence was committed</em>. The rule asks only whether the area is under a special situation. It has no time in it.'}),
  finding(gap,bank,'(א) בתאגיד בנקאי שהוא חברה ציבורית כהגדרתה בחוק החברות, יחולו לעניין מינוי דירקטורים, כהונתם והפסקת כהונתם, הוראות אלה:','Our translation: “In a banking corporation that is a public company as defined in the Companies Law, these provisions shall apply to the appointment of directors, their term and its termination:”','בחירה',
    {he:'הסעיף עוסק רק בתאגיד בנקאי שהוא חברה ציבורית. שני כללים סמוכים בודקים שהחברה ציבורית. הכלל הזה לא בודק.',en:'The section covers only a banking corporation that is a public company. Two neighbouring rules test for a public company. This one does not.'}),
  finding({he:'מה דעתכם?',en:'What do you think?'},car,'(ב) עוסק ברכב יפרט במדויק, בטופס הגילוי, את הפרטים שלהלן:','Our translation: “A vehicle dealer shall set out accurately, in the disclosure form, the following particulars:”','פירוט_מדויק',
    {he:'החוק דורש פירוט <em>מדויק</em>. הכלל בודק שהטופס מציין כל פרט. האם טופס עם מחיר שגוי עומד בכלל? אפשר לטעון שמי שעונה על השאלה ״האם הטופס מציין את הסכום״ כבר בודק שזה הסכום הנכון.',en:'The statute requires <em>accurate</em> particulars. The rule tests that the form states each one. Would a form with the wrong price pass? One could argue that whoever answers “does the form state the amount” already checks that it is the right amount.'}),
  finding({he:'אזעקת שווא',en:'False alarm'},sign,'(2) ימסור הודעה, מיד כשנודע לו על פגיעה בשליטתו באמצעי החתימה, לכל מי שסביר שיסתמך על חתימתו האלקטרונית עקב קשרים שגרתיים ביניהם, ולכל מי שידוע לו כי קרוב לודאי שיסתמך על חתימתו האלקטרונית.','Our translation: “(2) shall give notice, immediately on learning that control of the signature device was compromised, to anyone likely to rely on the owner’s electronic signature because of their regular dealings, and to anyone the owner knows is almost certain to rely on it.”','פטור_בעל',
    {he:'נראה היה שהכלל דורש הודעה גם כשדבר לא קרה. הוא לא. כלל אחר בספר קובע למי צריך להודיע, ורק אחרי שנודע לבעלים על הפגיעה. לכן צריך לקרוא גם את הכללים שהמשפט נשען עליהם.',en:'The rule seemed to demand notice even when nothing had happened. It does not. Another rule in the book says who must be notified, and only once the owner has learned of the problem. So check the rules a sentence relies on as well.'})].join('');

const share=Object.fromEntries(['he','en'].map(l=>[l,String(Math.round(100*tally[l][0]/tally[l][1]))]));console.log('written in advance, % of letters',share);
const fill={share,copy,bailees,lost,stages,whole,quiz,numbered:both('<div class="two">'+numbered('he').join('')+'</div>','<div class="two">'+numbered('en').join('')+'</div>'),plain:both(plain('he'),plain('en')),
  collisions:collisions.map(x=>'<article class="finding"><h3>'+label(x.name.he,x.name.en)+'</h3>'+both('<p>'+x.note.he+'</p>'+x.rows.he,'<p>'+x.note.en+'</p>'+x.rows.en)+'</article>').join(''),archery,findings};
mkdirSync(out,{recursive:true});
const page=read(here+'site/page.html').replace(/\{\{([\w.]+)\}\}/g,(_,k)=>{const v=k.split('.').reduce((o,x)=>o?.[x],fill);assert(typeof v==='string',k);return v});
const edition=createHash('sha256').update(quiz).digest('hex').slice(0,6);
assert(page.includes('Quiz EDITION'));
writeFileSync(out+'/index.html',page.replace('Quiz EDITION','Quiz '+edition));
console.log('wrote',Math.round(page.length/1024)+' KB,',pick.length,'questions,',car.doc.relations.length,'rules of one law');
