#!/usr/bin/env node
// Can what happens later change what was true before?
//   future.mjs BOOK [SECONDS] [SEED] [--timeless]
// Two ways to look. A conclusion that rests on a dated event and has no date
// of its own holds always, also before the event. Those are listed, and
// BOOK.timeless says why each may stay. Then every conclusion that has a
// date is asked about records from the cases, and asked again without what
// happens after that date, and with something more happening after it.
import {existsSync,readFileSync} from 'node:fs';
import {root,structure} from './model/solve.mjs';
import {load,quick,reach} from './model/run-cases.mjs';
const [book,seconds='40',first='1']=process.argv.slice(2).filter(a=>!a.startsWith('--')),at=root+'experiments/planner/model/'+book,doc=structure(at+'.law');
const day=s=>/^(תאריך|יום_נבדק|Day|Date)$/u.test(s),dated=d=>d.roles.some(([,s])=>day(s));
let seed=Number(first);const random=n=>{seed=(seed+0x6D2B79F5)|0;let t=Math.imul(seed^seed>>>15,1|seed);t=t+Math.imul(t^t>>>7,61|t)^t;return ((t^t>>>14)>>>0)%n},pick=xs=>xs[random(xs.length)];
const lines=existsSync(at+'.timeless')?readFileSync(at+'.timeless','utf8').split('\n').filter(l=>l.trim()&&!l.startsWith('#')).map(l=>l.split(' | ')):[];
// "ahead NAME" is a fact whose date is known before it comes.
const ahead=new Set(lines.filter(l=>l[0].startsWith('ahead ')).map(l=>l[0].slice(6))),known=new Map(lines.filter(l=>!l[0].startsWith('ahead ')));
let bad=0;

const rules=new Map(doc.relations.map(r=>[r.name,r])),inputs=new Map(doc.inputs.map(d=>[d.name,d]));
const binds=x=>!Array.isArray(x)?false:(x[0]==='some'||x[0]==='every'||x[0]==='count')&&day(x[2])||x.some(binds);
// It is enough that one ground looks for a date and does not hand it on.
const lost=doc.relations.filter(r=>!dated(r)&&r.clauses.some(c=>c.witnesses.some(([,s])=>day(s))||binds(c.body))).map(r=>r.name);
for(const n of lost)if(!known.has(n)){bad++;console.log('TIMELESS  '+n+' rests on something dated, and holds before it too')}
for(const n of known.keys())if(!lost.includes(n)){bad++;console.log('STALE  '+n)}

const ask=quick(doc),cases=load(book),asked=doc.relations.filter(dated),until=Date.now()+Number(seconds)*1000,found=new Map(),tally=new Map();
const parse=f=>f.match(/^\??([^(]+)\((.*)\)$/u).slice(1),dates=t=>t.match(/\b\d{8}\b/gu)??[],later=(f,d)=>!ahead.has(parse(f)[0])&&dates(f).some(x=>x>d);
const next=d=>String(Number(d.slice(0,4))+(random(2)))+String(1+random(12)).padStart(2,'0')+String(1+random(28)).padStart(2,'0');
let n=0,yes=0;
while(asked.length&&Date.now()<until) {
  const side=pick(pick(cases).sides);if(/(?:^|\s)one /u.test(side.facts)||/^keep /u.test(side.question))continue;
  // Somebody else can also do something in this record, and another case of
  // the same kind can lend a few facts about its own people and things.
  let facts=side.facts.match(/\??[^\s(]+\([^)]*\)/gu);const by={},swap=new Map();
  if(random(2)){
    const other=pick(pick(cases).sides).facts.match(/\??[^\s(]+\([^)]*\)/gu)??[],kinds=fs=>{const m=new Map();for(const f of fs){const p=f.match(/^\??([^(]+)\((.*)\)$/u);if(p&&inputs.has(p[1]))p[2].split(',').forEach((x,i)=>m.set(x,inputs.get(p[1]).roles[i][1]))}return m},mine=[...kinds(facts)];
    for(const [x,s] of kinds(other)){const same=mine.filter(([,t])=>t===s);if(!day(s)&&same.length&&random(4))swap.set(x,pick(same)[0])}
    for(const f of other)if(random(3)&&!f.startsWith('?')){const p=f.match(/^([^(]+)\((.*)\)$/u);if(!p||!inputs.has(p[1]))continue;const g=p[1]+'('+p[2].split(',').map(x=>swap.get(x)??x)+')';if(!facts.includes(g)&&!facts.includes('?'+g))facts.push(g)}
    facts=[...new Set(facts)];
  }
  for(const f of facts){const [name,a]=parse(f);a.split(',').forEach((x,i)=>(by[inputs.get(name).roles[i][1]]??=new Set()).add(x))}
  const all=[...new Set(facts.flatMap(dates))].sort();if(!all.length)continue;
  // A question about the days of the record, or a little later.
  const fill=(d,when)=>{const as=d.roles.map(([,s])=>day(s)?when():by[s]?pick([...by[s]]):/^(שנים|חודשים)$/u.test(s)?'7':undefined);return as.includes(undefined)?undefined:d.name+'('+as+')'};
  const own=side.question.replace(/^not /u,''),q=random(2)&&!own.includes(' or ')&&dates(own).length?own:fill(pick(asked),()=>random(3)?pick(all):next(all[0]));
  if(!q)continue;
  const now=dates(q).sort().at(-1),before=facts.filter(f=>!later(f,now));
  let base;try{base=ask(before,q)}catch{continue}
  if(base.startsWith('refused'))continue;
  // What really comes later in this case, and then something made up.
  const more=[facts.filter(f=>later(f,now))],near=reach(doc)([parse(q)[0]]),events=doc.inputs.filter(d=>dated(d)&&d.name!=='כעבור'&&!ahead.has(d.name)&&near.has(d.name));
  if(!events.length)continue;
  for(let k=0;k<3;k++){const extra=[];for(let j=0;j<=random(2);j++){const d=pick(events),f=fill(d,()=>{let x;do x=next(now);while(x<=now);return x});if(f&&!facts.includes(f)&&!extra.includes(f))extra.push(f)}more.push(extra)}
  for(const extra of more.filter(e=>e.length)) {
    let a;try{a=ask([...before,...extra],q)}catch{continue}
    if(a.startsWith('refused'))continue;
    n++;if(base==='yes')yes++;const [name]=parse(q);tally.set(name,(tally.get(name)??0)+1);
    if(a!==base&&(!found.has(name)||found.get(name).size>before.length+extra.length))found.set(name,{q,base,a,before,extra,size:before.length+extra.length});
  }
}
for(const [name,f] of found){bad++;console.log('LATER  '+f.q+' is '+f.base+', and '+f.a+' once this happens: '+f.extra.join('  ')+'\n    '+f.before.join('  '))}
const never=asked.filter(r=>!tally.has(r.name)).map(r=>r.name);
console.log((bad?'FAILED  ':'ok  ')+book+' · '+n+' times something later was added, for '+tally.size+' of '+asked.length+' dated conclusions, '+yes+' times to a yes'+(never.length?' · never tried: '+never.join(', '):'')+' · '+lost.length+' conclusions without a date');
process.exitCode=bad?1:0;
