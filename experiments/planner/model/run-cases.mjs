#!/usr/bin/env node
// Put the cases written from the statute to the actual engine.
//   run-cases.mjs [BOOK] [--show]
// The expected answers come from cases/BOOK.json, and the same facts in
// the words of the model from cases/BOOK.facts.
import assert from 'node:assert/strict';
import {execFile} from 'node:child_process';
import {existsSync,mkdtempSync,readFileSync,rmSync,writeFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {pathToFileURL} from 'node:url';
import {promisify} from 'node:util';
import {root,structure} from './solve.mjs';
import {calendar,tables} from './tables.mjs';
const run=promisify(execFile),model=root+'experiments/planner/model/';
const split=s=>s.match(/\??[^\s(]+\([^)]*\)/gu)??[],parsed=f=>{const [,name,args]=f.match(/^\??([^(]+)\(([^)]*)\)$/u);return {name,args:args.split(',')}};
export function records(text) {
  const out=new Map();let row;
  for(const line of text.split('\n')) {
    if(!line.trim()||line.startsWith('#'))continue;
    const [verb,...rest]=line.split(' ');
    if(verb==='lacks'&&row?.lacks){row.lacks+='. '+rest.join(' ');continue}
    if(!rest.length){assert(!out.has(verb),'twice '+verb);out.set(verb,row={});continue}
    assert(['ask','later','both','first','then','same','takes','misses','lacks'].includes(verb)&&!row[verb],line);row[verb]=rest.join(' ');
  }
  return out;
}
// The cases of a book, each with its two records and two questions.
export function load(book) {
  const facts=records(['','-more','-parts','-last','-review'].map(x=>model+'cases/'+book+x+'.facts').filter(f=>existsSync(f)).map(f=>readFileSync(f,'utf8')).join('\n')),cases=[book,book+'-more',book+'-parts',book+'-last',book+'-review'].map(f=>model+'cases/'+f+'.json').filter(f=>existsSync(f)).flatMap(f=>JSON.parse(readFileSync(f,'utf8')));
  assert.deepEqual([...facts.keys()],cases.map(c=>c.id));
  return cases.map(c=>{
    const f=facts.get(c.id),sides=[[f.first,f.ask],[f.then,f.later??f.ask]].map(([own,q])=>({facts:((f.both??'')+' '+(own??'')).trim(),question:q}));
    // If the model cannot tell the two apart, somebody must have meant it.
    const same=JSON.stringify([split(sides[0].facts).sort(),sides[0].question])===JSON.stringify([split(sides[1].facts).sort(),sides[1].question]);
    assert(same?f.same||f.misses:!f.same,c.id+(same?' has one record for both sides. Say why, with "same"':' says "same" and its two records differ'));
    // Where the statute has several readings, the model has one of them,
    // and must not slip into another.
    const readings=c.readings?.length??0,takes=Number(f.takes??0);assert(readings?takes>=1&&takes<=readings:!f.takes,c.id+' · "takes" says which of the '+readings+' readings the model follows');
    return {...c,sides,same:f.same,misses:f.misses,takes,expected:c.readings?.length?c.readings.map(r=>[r.answer,r.afterChange]):[[c.expect,c.expectAfter]]};
  });
}
// What the rules can reach from a question, and from what the book assumes.
export const reach=doc=>{
  const rules=new Map(doc.relations.map(r=>[r.name,r])),calls=x=>!Array.isArray(x)?[]:[...(x[0]==='call'?[x[1]]:[]),...x.flatMap(calls)];
  return names=>{const seen=new Set(),go=n=>{if(seen.has(n))return;seen.add(n);if(rules.has(n))calls([rules.get(n).coverage,rules.get(n).clauses.map(c=>c.body)]).forEach(go)};names.forEach(go);return seen};
};
// An unknown fact that no rule on the way to the answer asks for makes no
// difference. The others are tried both ways, and there is a limit to that.
const LIMIT=12;
function relevant(doc,open,question) {
  const calls=x=>!Array.isArray(x)?[]:[...(x[0]==='call'?[x[1]]:[]),...x.flatMap(calls)],near=reach(doc)([...split(question).filter(q=>q!=='or').map(q=>parsed(q).name),...calls(doc.assumptions)]);
  const out=open.filter(f=>near.has(parsed(f).name));
  if(out.length>LIMIT)throw Error('refused: '+out.length+' unknown facts matter here, and tables.mjs tries at most '+LIMIT);
  return out;
}
const choices=open=>open.reduce((all,f)=>all.flatMap(c=>[c,[...c,f]]),[[]]);
// A refusal is an answer, and any other error is a mistake of ours.
const refusing=f=>{try{return f()}catch(e){if(/^refused: /u.test(e.message))return e.message;throw e}};
// Is this what the case expects? A case with several readings names the one
// that the rules take, and slipping into another is a failure. A miss that
// we know of has to go on being one.
export function verdict(c,got) {
  const same=r=>r.join()===got.join();
  if(c.misses)return {ok:!c.expected.some(same)&&!got.some(g=>g.startsWith('refused')),missed:true};
  return {ok:same(c.expected[(c.takes||1)-1])};
}
// The dates that the periods of a book bring into a record, and the facts of
// the calendar about them.
export function dated(doc,facts,question) {
  if(!doc.inputs.some(d=>d.name===calendar))return facts;
  const {sorts}=members(doc,facts,question),ends=new Set(),open=facts.filter(f=>f[0]==='?').map(f=>f.slice(1)),known=facts.filter(f=>f[0]!=='?'),domain=Object.fromEntries([...sorts].map(([s,m])=>[s,[...m]]));
  for(const some of choices(relevant(doc,open,question))){const t=tables(doc,[...known,...some],domain);for(const q of question.split(' or ')){const {name,args}=parsed(q);t.ask(name,...args)}for(const [k,e] of t.ends)ends.add(calendar+'('+k+','+e+')')}
  return [...facts,...ends];
}
// Everybody and everything in a record, by kind.
export function members(doc,facts,question) {
  const sorts=new Map(),roles=new Map([...doc.inputs,...doc.relations].map(d=>[d.name,d.roles.map(r=>r[1])]));
  for(const d of [...doc.inputs,...doc.relations])for(const [,s] of d.roles)sorts.set(s,new Set());
  for(const f of [...facts,...split(question)]){const {name,args}=parsed(f);assert(roles.has(name),'no '+name);assert.equal(args.length,roles.get(name).length,f);args.forEach((a,i)=>sorts.get(roles.get(name)[i]).add(a))}
  // A rule can name a value, such as seven years.
  let env;const named=x=>{if(!Array.isArray(x))return;if(x[0]==='call')x[2].forEach((a,i)=>a[0]==='value'&&sorts.get(roles.get(x[1])[i]).add(a[1]));if(x[0]==='some'||x[0]==='every')env.set(x[1],x[2]);if(x[0]==='equal'&&x[1][0]==='role'&&x[2][0]==='value')sorts.get(env.get(x[1][1])).add(x[2][1]);x.forEach(named)};
  for(const r of doc.relations)for(const c of r.clauses){env=new Map([...r.roles,...c.witnesses]);named(c.body)}
  // A kind that is compared as a number needs a number to stand for nobody.
  for(const [k,s] of sorts)if(!s.size)s.add(/^(תאריך|יום_נבדק)$/u.test(k)?'20000101':'nobody');
  const known=new Set(facts.map(f=>f.replace(/^\?/u,'')));assert.equal(known.size,facts.length,'a fact is given twice: '+facts);
  return {sorts,roles,known};
}
// A duty that lasts for so many years from a date. The model says how many,
// so a shorter and a longer time are tried as well.
const after=(d,years)=>String(Number(d)+years*10000);
// What a record says about a question, by way of `ask`, which answers yes,
// no, undecided, or "refused: …" for a record that cannot be.
export async function answer(ask,facts,question) {
  const one=facts.match(/one (\S+) \| (\S+)/u);
  // Each possibility has to be a record that the engine accepts.
  if(one){const as=await Promise.all([one[1],one[2]].map(f=>answer(ask,facts.replace(one[0],f),question)));return as.find(a=>a.startsWith('refused'))??(as[0]===as[1]?as[0]:'undecided')}
  // “May they keep it” is asked as “must they hand it over”, turned round.
  if(question.startsWith('not ')){const a=await answer(ask,facts,question.slice(4));return {yes:'no',no:'yes'}[a]??a}
  if(!question.startsWith('keep '))return ask(split(facts),question);
  const day=question.match(/(\d{8})\)$/u)[1],years=Number(question.match(/,(\d+),\*/u)[1]);
  const spans=[years-1,years,years+1].flatMap(n=>[...new Set(facts.match(/\b\d{8}\b/gu))].filter(d=>d<=day&&day<after(d,n)).map(d=>[n,d]));
  const as=await Promise.all((spans.length?spans:[[years,day]]).map(([n,d])=>ask(split(facts),question.slice(5).replace(years+',*',n+','+d))));
  return as.find(a=>a.startsWith('refused'))??(as.includes('yes')?'yes':as.includes('undecided')?'undecided':'no');
}
let made=0;
// The dates of one record in the whole book, however many parts are tried.
const kept=new WeakMap();
const datesOf=(whole,facts,question)=>{const m=kept.get(whole)??kept.set(whole,new Map()).get(whole),k=facts.join(' ')+' | '+question;if(!m.has(k))m.set(k,dated(whole,facts,question).join().match(/\b\d{8}\b/gu));return m.get(k)};
// The same answers as the engine, for one record, without starting it.
// `whole` is the book before a part of it was taken out.
export const quick=(doc,whole)=>(facts,question)=>refusing(()=>{
  const dates=whole&&datesOf(whole,facts,question);
  const {sorts}=members(doc,facts,question),domain=Object.fromEntries([...sorts].map(([s,m])=>[s,[...m]])),open=facts.filter(f=>f[0]==='?').map(f=>f.slice(1)),known=facts.filter(f=>f[0]!=='?'),seen=new Set();
  for(const some of choices(relevant(doc,open,question))) {
    const e=tables(doc,[...known,...some],domain,dates&&[...new Set(dates)]);
    if(e.allowed())seen.add(question.split(' or ').some(q=>{const [,n,a]=q.match(/^([^(]+)\((.*)\)$/u);return e.ask(n,...a.split(','))}));
  }
  return !seen.size?'refused: no such record':seen.size>1?'undecided':seen.has(true)?'yes':'no';
});
// One record on the engine.
export const engine=(book,doc,tmp)=>async(given,question)=>{
  const facts=refusing(()=>dated(doc,given,question));if(typeof facts==='string')return facts;
  const {sorts,roles,known}=members(doc,facts,question),lines=[...sorts].map(([s,m])=>'type '+s+' = '+[...m].join(', '));
  facts.forEach((f,i)=>lines.push(f[0]==='?'?'vary '+f.slice(1)+' = unknown'+i:'yes '+f));
  // What the case does not mention is known not to hold.
  const tuples=ss=>ss.reduce((ts,s)=>ts.flatMap(t=>[...sorts.get(s)].map(x=>[...t,x])),[[]]);
  for(const d of doc.inputs)if(d.mode==='open')for(const t of tuples(roles.get(d.name))){const f=d.name+'('+t+')';if(!known.has(f))lines.push('no '+f)}
  lines.push('define the_question()','  under "the question" if '+question.replace(/\(([^)]*)\)/gu,(_,a)=>'('+a.split(',').map(x=>'@'+x).join(',')+')'));
  const at=join(tmp,String(made++));
  writeFileSync(at+'.law',lines.join('\n')+'\n');
  writeFileSync(at+'.parts','book '+model+book+'.law lexicon '+root+'lexicons/he.txt\nbook '+at+'.law\n');
  // An answer that may be yes or no is printed as the condition it turns on.
  try{const a=(await run(root+'.lake/build/bin/law',['ask',at+'.parts','the_question()'])).stdout.trim();assert(a);return a==='always'?'yes':a==='never'?'no':'undecided'}
  catch(e){return 'refused: '+String((e.stdout??'')+(e.stderr??e)).trim().split(' — ').at(-1)}
};

if(process.argv[1]&&import.meta.url===pathToFileURL(process.argv[1]).href) {
  const show=process.argv.includes('--show'),books=process.argv.slice(2).filter(a=>!a.startsWith('--')),tmp=mkdtempSync(join(tmpdir(),'cases-'));
  try {
    for(const book of books.length?books:['bailees','used-car']) {
      const doc=structure(model+book+'.law'),ask=engine(book,doc,tmp),own=quick(doc),large=new Set(),cases=load(book),out=[];
      for(let i=0;i<cases.length;i+=4)out.push(...await Promise.all(cases.slice(i,i+4).map(async c=>{
        const got=await Promise.all(c.sides.map(async s=>{
          const a=await answer(ask,s.facts,s.question);
          // The engine has a limit on its size. Then only tables.mjs answers.
          if(!/^refused: grounding needs/u.test(a))return a;
          large.add(c.id);return answer(own,s.facts,s.question);
        }));
        return {c,got,...verdict(c,got)};
      })));
      const wrong=out.filter(x=>!x.ok),missed=out.filter(x=>x.missed&&x.ok),open=out.filter(x=>x.ok&&!x.missed&&x.c.readings?.length);
      for(const {c,got} of wrong){process.exitCode=1;console.log('FAILED  '+book+' '+c.id+' · '+c.title+(c.misses&&!got.some(g=>g.startsWith('refused'))?' · is listed as a miss and is right now':'')+' · expected '+(c.takes?'reading '+c.takes+' of '+c.expected.length+', ':'')+c.expected[(c.takes||1)-1].join(' then ')+' · got '+got.join(' then '))}
      for(const {c,got} of open)console.log('  disputed  '+c.id+' · '+c.title+' · the model takes reading '+c.takes+' of '+c.readings.length+' ('+got.join(' then ')+')');
      for(const {c,got} of missed)console.log('  MISSED  '+c.id+' · '+c.title+' · expected '+c.expected[0].join(' then ')+', got '+got.join(' then ')+' · '+c.misses);
      for(const {c} of out)if(c.same)console.log('  one record  '+c.id+' · '+c.same);
      if(show)for(const {c,got} of out)console.log('  '+c.id+' '+got.join(' then '));
      if(large.size)console.log('  too large for the engine, answered by tables.mjs · '+[...large].join(', '));
      if(!wrong.length)console.log('ok  '+book+' · the rules give the expected answers in '+(cases.length-missed.length)+' of '+cases.length+' pairs of cases, '+open.length+' of them disputed'+(missed.length?'. The model cannot express the other '+missed.length:''));
    }
  } finally{rmSync(tmp,{recursive:true})}
}
