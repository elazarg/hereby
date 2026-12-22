#!/usr/bin/env node
// Build a reading test. Every rule is paired with a neighbour that differs
// by one edit, and with a case the two decide differently. A reader who
// guesses from the topic answers both alike and scores nothing.
//   quiz.mjs LANGUAGE OUT STRUCTURES_AND_RECORDS.json
// The JSON file lists {book,doc,record,provisions:[name]}.
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {planner} from './planner.mjs';
let seed=41;const rnd=n=>{seed=(seed+0x6D2B79F5)|0;let t=Math.imul(seed^seed>>>15,1|seed);t=t+Math.imul(t^t>>>7,61|t)^t;return ((t^t>>>14)>>>0)%n};
const logic=x=>x[0]==='and'||x[0]==='or';

// One edit at a time. Each returns every place it applies.
const edits={
  regroup(x) {
    const [op,a,b]=x,r=[];
    if(logic(x)&&logic(b)&&b[0]!==op)r.push([b[0],[op,a,b[1]],b[2]]);
    if(logic(x)&&logic(a)&&a[0]!==op)r.push([a[0],a[1],[op,a[2],b]]);
    return r;
  },
  connective:x=>logic(x)?[[x[0]==='and'?'or':'and',x[1],x[2]]]:[],
  denial:x=>x[0]==='not'?[x[1]]:x[0]==='call'?[['not',x]]:[],
};
// "The hearing was set for the date" only says which date is meant. An
// edit that parts it from the test of that date leaves two halves that
// nobody can judge.
const flat2=x=>x[0]==='and'?[...flat2(x[1]),...flat2(x[2])]:[x];
function loose(x,set=new Set(),out=new Set()) {
  if(x[0]==='and') {
    const ps=flat2(x),own=new Set(set);
    for(const p of ps)if(p[0]==='call')for(const a of p[2])if(a[0]==='role')own.add(a[1]);
    for(const p of ps)if(p[0]!=='call')loose(p,own,out);
  } else if(x[0]==='compare'){for(const y of [x[2],x[3]])if(y[0]==='role'&&!set.has(y[1]))out.add(y[1])}
  else for(const y of x.slice(1))if(Array.isArray(y)&&typeof y[0]==='string')loose(y,set,out);
  return out;
}
const sensible=(before,after)=>{const was=loose(before);return [...loose(after)].every(v=>was.has(v))};
function variants(x,edit) {
  const here=edits[edit](x);
  if(x[0]==='not'&&edit==='denial')return here;
  return [...here,...x.flatMap((y,i)=>Array.isArray(y)&&typeof y[0]==='string'&&i>0?variants(y,edit).map(z=>x.map((w,j)=>j===i?z:w)):[])];
}
// One candidate for every local participant, so "some" adds no choice.
function holds(x,facts) {
  const [op,a,b,c]=x;
  if(facts.has(JSON.stringify(x)))return facts.get(JSON.stringify(x));
  if(op==='and')return holds(a,facts)&&holds(b,facts);
  if(op==='or')return holds(a,facts)||holds(b,facts);
  if(op==='not')return !holds(a,facts);
  if(op==='some'||op==='every')return holds(c,facts);
  return facts.get(JSON.stringify(x));
}
const usable=x=>!Array.isArray(x)||!['count','across','applies','sum','size'].includes(x[0])&&x.every(usable);

const labels={en:{rule:'Rule',case:'Facts',only:x=>'There is just one candidate for '+x+'.',ask:'Under this rule alone, does the opening statement hold?'},
  he:{rule:'כלל',case:'עובדות',only:x=>'יש רק מועמד אחד להיות '+x+'.',ask:'לפי הכלל הזה בלבד, האם המשפט הפותח מתקיים?'},
  de:{rule:'Regel',case:'Tatsachen',only:x=>'Es gibt nur einen Kandidaten: '+x+'.',ask:'Gilt der Eingangssatz allein nach dieser Regel?'}};

export function pairs(language,books) {
const label=labels[language];seed=41;

// The law is taken to be in force. That is a condition of the whole law
// and would be the same line in every question about it.
const items=[];
for(const {book,doc,record,provisions} of books) {
 const p=planner(doc,record,language),shared=p.shared(doc.relations);
 for(const name of provisions) {
  const given=doc.relations.find(r=>r.name===name),original=p.without(given,shared(given));
  const clauses=original.clauses.filter(c=>c.body&&usable(c.body)&&JSON.stringify(c.body).split('"call"').length>3);
  if(!clauses.length)continue;
  const clause=clauses.toSorted((a,b)=>JSON.stringify(b.body).length-JSON.stringify(a.body).length)[0];
  const make=body=>({...original,coverage:null,clauses:[{...clause,body}]});
  for(const edit of Object.keys(edits)) {
    const choices=variants(clause.body,edit).filter(b=>sensible(clause.body,b));
    let made=null;
    for(let t=0;t<30&&choices.length&&!made;t++) {
      const [body]=choices.splice(rnd(choices.length),1),pair=[clause.body,body].map(make);
      const texts=pair.map(r=>[p.print(p.provision(r)),p.print(p.provision(r,{fluent:false,share:false}))]);
      if(texts.flat().includes(null))continue;
      const [A,B]=pair.map(r=>p.facts(r));
      const keys=[...new Set([...A.tests,...B.tests].map(t=>t.key))],tests=keys.map(k=>[...A.tests,...B.tests].find(t=>t.key===k));
      if(keys.length>12||tests.some(t=>!t.yes||!t.no))continue;
      // Role nouns may differ between the two. The facts must fit both.
      if(A.tests.some(t=>B.tests.find(u=>u.key===t.key)?.yes!==t.yes&&B.tests.some(u=>u.key===t.key)))continue;
      for(let k=0;k<400;k++) {
        const f=new Map(keys.map(k=>[k,!!rnd(2)]));
        const [x,y]=[holds(A.body,f),holds(B.body,f)];
        if(x!==y) {
          made={book,name,edit,texts,answers:[x,y],facts:[...tests.map(t=>'- '+(f.get(t.key)?t.yes:t.no)+'.'),...A.locals.map(l=>'- '+label.only(l))]};
          break;
        }
      }
    }
    if(made)items.push(made);
  }
 }
}
return items;
}
// "flat" is what a copied page used to give: the words without the numbers.
export const flat=s=>s.replace(/:\n\s*[\d.]+\) /g,': ').replace(/\n\s*[\d.]+\) /g,', ');

if(process.argv[1]&&import.meta.url===pathToFileURL(process.argv[1]).href) {
const [language,out,source]=process.argv.slice(2),label=labels[language],items=pairs(language,JSON.parse(readFileSync(source,'utf8')));
mkdirSync(out,{recursive:true});
// Neither sheet shows both rules of a pair.
const styles=['fluent','lists','flat','heading'],key=[];
for(const style of styles)for(const sheet of [0,1]) {
  const lines=items.map((it,i)=>{
    const side=(i+sheet)%2,text=style==='heading'?it.texts[side][0].split(language==='he'?/ אם | בכל אחד/u:/ if |, wenn /u)[0]:style==='flat'?flat(it.texts[side][0]):it.texts[side][style==='fluent'?0:1];
    key.push({style,sheet,item:i+1,pair:i,side,edit:it.edit,answer:it.answers[side]?'yes':'no'});
    return '## '+(i+1)+'\n'+label.rule+': '+text+'\n\n'+label.case+':\n'+it.facts.join('\n')+'\n';
  });
  writeFileSync(out+'/'+language+'-'+style+'-'+sheet+'.md',label.ask+'\n\n'+lines.join('\n'));
}
writeFileSync(out+'/key-'+language+'.json',JSON.stringify(key));
console.log(language+' · '+items.length+' pairs · '+Object.keys(edits).map(e=>e+' '+items.filter(i=>i.edit===e).length).join(', '));
}
