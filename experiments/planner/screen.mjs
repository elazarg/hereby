#!/usr/bin/env node
// Which phrases tell the reader something that the rule does not know?
//   screen.mjs WORDS STRUCTURE.json [--list]
// An input is a question for somebody outside the system. Its phrase may be
// as long as that question is. But a thing that two phrases mention is one
// thing to the reader, and must be a field for the rule to know that. And
// a conclusion may not add an amount or a condition of its own.
// The screen reads the English words and only counts. What it flags is a
// suspect for somebody to look at: "the court" may always be one court. A
// phrase that passes has not been proved faithful.
import {readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {compile} from './words.mjs';

const ends=new Set('a an and any are as at be been before but by can could did do does each every for from had has have if in into is it its may more must no not of off on or over shall should so than that the their them then there these they this those to under until up was were when where which who whom whose will with within without would'.split(' '));
const plain=new Set(['public','annual','same','other','others','following','first','second','third','number','amount','sum','rate','day','date','time','period','year','kind','case','matter','purpose','purposes','rule','rules','condition','conditions','requirement','requirements']);
const amounts=/\b(?:one|two|three|four|five|six|seven|eight|nine|ten|twelve|half|\d[\d,.]*)\s+(?:times|percent|years?|months?|weeks?|days?|hours?|shekels?|metres?|members?|people|persons)\b/giu;
const tests=/\b(?:if|unless|except|provided that|only when|and|or)\b/iu;
// What a phrase says, apart from its blanks.
const said=w=>[w.by?.text,w.about,...(w.term?[w.term,w.genus]:[[w.yes].flat().join(' '),w.to,w.as])].filter(x=>typeof x==='string');
const clean=t=>t.replace(/\{[^}]*\}/gu,' | ').replace(/\b(?:sub)?sections? [\d(][\w()]*(?:(?:,| and| or| to) [\d(][\w()]*)*/gu,' § ');
// "the vehicle licence was" gives vehicle, vehicle licence.
function things(t) {
  const out=[];
  for(const m of clean(t).matchAll(/\bthe ((?:[\p{L}'’-]+ ?){1,4})/giu)) {
    const words=[];
    for(const w of m[1].trim().split(' ')){if(ends.has(w.toLowerCase()))break;words.push(w.replace(/['’]s?$/u,''));if(/['’]/u.test(w))break}
    const next=clean(t).slice(m.index).split(/\s+/u)[words.length+1];
    // A proper name means the same thing everywhere. "The amount of" is
    // about whatever follows it.
    if(!words.length||/^\p{Lu}/u.test(words[0]))continue;
    out.push(words.map((_,i)=>words.slice(0,i+1).join(' ').toLowerCase()).filter((k,i)=>!(plain.has(k)||i===words.length-1&&next==='of')));
  }
  return out;
}
export function screen(doc,record) {
  const inputs=new Set(doc.inputs.map(d=>d.name)),rows=Object.entries(record.declarations).filter(([,e])=>e.en).map(([name,e])=>({name,kind:e.kind,input:inputs.has(name),texts:said(e.en)}));
  const uses=new Map(),count=(k,n)=>{if(!uses.has(k))uses.set(k,new Set());uses.get(k).add(n)};
  for(const r of rows){for(const t of r.texts)for(const ks of things(t))for(const k of ks)count(k,r.name);for(const t of r.texts)for(const [a] of clean(t).matchAll(amounts))count('#'+a.toLowerCase(),r.name)}
  // Whom the book names itself, such as the police, is somebody it knows.
  const known=new Set(Object.values(record.values??{}).flatMap(vs=>Object.values(vs)).map(v=>v.en?.toLowerCase().replace(/^the /u,'')));
  const shared=k=>!known.has(k)&&(uses.get(k)?.size??0)>1;
  for(const r of rows) {
    const why=new Set(),notes=new Set();
    for(const t of r.texts) {
      for(const ks of things(t)){const k=ks.filter(shared).at(-1);if(k)why.add('mentions “the '+k+'”, as do '+(uses.get(k).size-1)+' others, but it is no field')}
      for(const [a] of clean(t).matchAll(amounts))if(!r.input||shared('#'+a.toLowerCase()))why.add('has the amount “'+a+'” in its words');else notes.add('asks about “'+a+'”');
      // "This Law, except section 6" is the name of what applies.
      const m=r.kind!=='applicability'&&clean(t).match(tests);
      if(m)(r.input||!/if|unless|except|provided|only when/iu.test(m[0])?notes:why).add((r.input?'one question with “':'has “')+m[0]+'” in its words');
    }
    r.why=[...why];r.notes=[...notes];
  }
  const by=new Map(rows.map(r=>[r.name,r])),called=x=>Array.isArray(x)?[...(x[0]==='call'?[x[1]]:[]),...x.flatMap(called)]:[];
  const rules=doc.relations.filter(r=>r.clauses.length&&by.has(r.name)).map(r=>({name:r.name,failing:[...new Set([r.name,...called([r.coverage,r.clauses.map(c=>c.body)])])].filter(n=>by.get(n)?.why.length)}));
  return {rows,rules};
}
if(process.argv[1]&&import.meta.url===pathToFileURL(process.argv[1]).href) {
  const [words,file,list]=process.argv.slice(2),doc=JSON.parse(readFileSync(file,'utf8')),{record}=compile(readFileSync(words,'utf8'),doc),{rows,rules}=screen(doc,record);
  const bad=rows.filter(r=>r.why.length);
  console.log(JSON.stringify({phrases:rows.length,failing:bad.length,rules:rules.length,failingRules:rules.filter(r=>r.failing.length).length,longQuestions:rows.filter(r=>!r.why.length&&r.notes.length).length}));
  if(list)for(const r of rows)if(r.why.length||r.notes.length)console.log((r.why.length?'FAIL ':'note ')+r.texts.join(' · ')+'\n     '+[...r.why,...r.notes].join('\n     '));
}
