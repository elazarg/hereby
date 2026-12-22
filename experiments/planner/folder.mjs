#!/usr/bin/env node
// Print a folder of books with the vocabulary beside each, NAME.terms.
//   folder.mjs FOLDER [LANGUAGE] [NAME]
import {execFileSync} from 'node:child_process';
import {readdirSync,readFileSync,existsSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {planner} from './planner.mjs';
import {fromTerms} from './terms.mjs';
const law=fileURLToPath(new URL('../../.lake/build/bin/law',import.meta.url)),[folder,language='en',only]=process.argv.slice(2);
const count={books:0,unreadable:0,provisions:0,worded:0,printed:0},declined=[];
for(const f of readdirSync(folder).filter(f=>/\.(law|parts)$/.test(f)).sort()) {
  const base=f.replace(/\.\w+$/,'');
  if(only&&base!==only)continue;
  let doc;
  try{doc=JSON.parse(execFileSync(law,['structure',folder+'/'+f],{encoding:'utf8',maxBuffer:1e9,stdio:['ignore','pipe','ignore']}))}catch{count.unreadable++;continue}
  const terms=folder+'/'+base+'.terms',p=planner(doc,existsSync(terms)?fromTerms([readFileSync(terms,'utf8')],doc):{},language);
  count.books++;
  for(const r of doc.relations) {
    const q=p.provision(r),t=p.print(q);count.provisions++;
    if(t){count.printed++;if(q.worded)count.worded++;if(only)console.log(t+'\n')}else declined.push(f+' '+r.name+' · '+q.declined);
  }
}
console.log(JSON.stringify(count));declined.slice(0,20).forEach(x=>console.log(x));
