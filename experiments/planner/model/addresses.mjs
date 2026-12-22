#!/usr/bin/env node
// On a page, every test of a rule has an address that the rule book knows.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {planner} from '../planner.mjs';
import {compile} from '../words.mjs';
import {html} from '../outputs.mjs';
import {readingIndex} from '../../../lawbooks/reading.mjs';
import {root,structure} from './solve.mjs';
for(const name of ['used-car','bailees']) {
  const at=root+'experiments/planner/model/'+name,doc=structure(at+'.law'),{record,errors}=compile(readFileSync(at+'.txt','utf8'),doc),index=readingIndex(doc);
  assert.deepEqual(errors,[]);let n=0;
  for(const l of ['en','he']) {
    const p=planner(doc,record,l);
    doc.relations.forEach((r,i)=>{
      const ids=new Set([...html(p,p.provision(r),'r'+i).matchAll(/data-node="([^"]+)"/gu)].map(m=>m[1]));
      for(const id of ids)assert(index.byId.has(id),l+' '+r.name+' no occurrence '+id);
      // A denied test is linked as a whole.
      for(const c of index.calls)if(c.id.startsWith('r'+i+'.')){n++;assert(ids.has(c.id)||index.byId.get(c.id.slice(0,-2))?.op==='not'&&ids.has(c.id.slice(0,-2)),l+' '+r.name+' no phrase for '+c.id)}
    });
  }
  console.log('ok  '+name+': all '+n+' tests of the copy have an address');
}
