#!/usr/bin/env node
// Put full structures and records together for quiz.mjs.
//   prepare.mjs JOURNAL SAMPLE.json WORDS_DIR OUT.json
import {execFileSync} from 'node:child_process';
import {readFileSync,writeFileSync,existsSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {compile} from './words.mjs';
const root=fileURLToPath(new URL('../../',import.meta.url)),[journal,sample,words,out]=process.argv.slice(2);
writeFileSync(out,JSON.stringify(JSON.parse(readFileSync(sample)).map((b,i)=>{
  const doc=JSON.parse(execFileSync(root+'.lake/build/bin/law',['--lexicon',root+'lexicons/he.txt','structure',journal+'/'+b.book+'/rules.law'],{encoding:'utf8',maxBuffer:1e9}));
  const file=words+'/'+String(i+1).padStart(2,'0')+'.txt';
  return {book:b.book,doc,record:existsSync(file)?compile(readFileSync(file,'utf8'),doc).record:{},provisions:b.provisions.map(p=>p.name)};
})));
