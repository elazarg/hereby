#!/usr/bin/env node
// Print every rule of the annotated laws and let another planner read it.
// The second planner's book has a different body for every rule, so it can
// only learn the rule from the text. A sentence that quotes a commencement
// date fails here, because the other book has another date test.
//   reread.mjs JOURNAL [PART PARTS]
import {execFileSync} from 'node:child_process';
import {readFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {planner} from './planner.mjs';
import {compile} from './words.mjs';
const here=fileURLToPath(new URL('./',import.meta.url)),root=here+'../../',[journal,part=0,parts=1]=process.argv.slice(2),files=new Map();
for(const [sample,dir] of [['sample','words'],['transfer','words-transfer'],['whole','words-whole']])
  JSON.parse(readFileSync(here+sample+'.json')).forEach((b,i)=>files.set(b.book,here+dir+'/'+String(i+1).padStart(2,'0')+'.txt'));
const flip={and:'or',or:'and'},other=x=>flip[x[0]]?[flip[x[0]],...x.slice(1)]:['not',x];
const count={books:0,rules:0,printed:0,recovered:0},failed=[];
for(const [book,file] of [...files].filter((_,i)=>i%parts===Number(part))) {
  const doc=JSON.parse(execFileSync(root+'.lake/build/bin/law',['--lexicon',root+'lexicons/he.txt','structure',journal+'/'+book+'/rules.law'],{encoding:'utf8',maxBuffer:1e9}));
  const {record}=compile(readFileSync(file,'utf8'),doc),changed={...doc,relations:doc.relations.map(r=>({...r,clauses:r.clauses.map(c=>({...c,body:other(c.body)}))}))};
  count.books++;count.rules+=doc.relations.length;
  for(const language of ['he','en']) {
    const writer=planner(doc,record,language),reader=planner(changed,record,language);
    for(const r of doc.relations) {
      const text=writer.print(writer.provision(r));
      if(text===null){failed.push(language+' '+r.name+' · declined');continue}
      count.printed++;
      const found=reader.read(text);
      if(found.length===1&&found[0]===writer.meaning(r))count.recovered++;else failed.push(language+' '+r.name+' · '+found.length+' readings');
    }
  }
}
console.log(JSON.stringify(count));for(const f of failed)console.log(f);
