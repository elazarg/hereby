#!/usr/bin/env node
// Run the planner over the example books with their existing vocabulary.
//   examples.mjs [en|he] [NAME]   Names a book to print it. Otherwise count.
import {execFileSync} from 'node:child_process';
import {readFileSync,existsSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {planner} from './planner.mjs';
import {fromTerms} from './terms.mjs';
const root=fileURLToPath(new URL('../../',import.meta.url)),law=root+'.lake/build/bin/law';
export const books=[...readFileSync(root+'views/audit.py','utf8').matchAll(/^\s*\("([\w-]+)", "[^"]*",\s*"([^"]+\.(?:law|parts))"/gm)]
  .map(m=>[m[1],m[2]]).filter(([n])=>existsSync(root+'views/'+n));
export const structure=path=>JSON.parse(execFileSync(law,['structure',root+path],{encoding:'utf8',maxBuffer:1e8,timeout:60000}));
if(process.argv[1]===fileURLToPath(import.meta.url))main();
function main() {
const [language='en',only]=process.argv.slice(2);
let total=0,worded=0,declined=0,quoted=0;
for(const [name,path] of books) {
  if(only&&name!==only)continue;
  const doc=structure(path);
  const p=planner(doc,fromTerms([readFileSync(root+'views/'+name,'utf8')],doc),language);
  let bad=[];
  for(const r of doc.relations) {
    const q=p.provision(r),t=p.print(q);total++;
    if(!t){declined++;bad.push(r.name+' · '+q.declined)}
    else {if(q.worded)worded++;if(/[“״].*(condition|התנאי)|(condition|התנאי) [“״]/.test(t))quoted++}
    if(only)console.log((t??r.name+' declined · '+q.declined)+'\n');
  }
  if(!only)console.log(name.padEnd(14),String(doc.relations.length).padStart(3),bad.length?'declined '+bad.slice(0,3).join('; '):'');
}
console.log({provisions:total,worded,declined,'with an explicit fallback':quoted});
}
