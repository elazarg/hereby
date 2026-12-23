#!/usr/bin/env node
// On a page, every test of a rule has an address that the rule book knows.
//   addresses.mjs [BOOK [LANGUAGE]]
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {planner} from '../planner.mjs';
import {vocabulary} from '../words.mjs';
import {html} from '../outputs.mjs';
import {readingIndex} from '../../../lawbooks/reading.mjs';
import {root,structure} from './solve.mjs';
const [only,tongue]=process.argv.slice(2);
for(const name of only?[only]:['used-car','bailees','lost-property']) {
  const at=root+'experiments/planner/model/'+name,doc=structure(at+'.law'),record=vocabulary(at+'.txt',doc),index=readingIndex(doc);
  let n=0;
  for(const l of tongue?[tongue]:['en','he']) {
    const p=planner(doc,record,l);
    doc.relations.forEach((r,i)=>{
      const ids=new Set([...html(p,p.provision(r),'r'+i).matchAll(/data-node="([^"]+)"/gu)].map(m=>m[1]));
      for(const id of ids)assert(index.byId.has(id),l+' '+r.name+' no occurrence '+id);
      // A denied test is linked as a whole. So is “is bound to an owner”, which
      // is one phrase for “there is an owner to whom … is bound”.
      for(const c of index.calls)if(c.id.startsWith('r'+i+'.')){n++;assert(ids.has(c.id)||['not','some'].includes(index.byId.get(c.id.slice(0,-2))?.op)&&ids.has(c.id.slice(0,-2)),l+' '+r.name+' no phrase for '+c.id)}
    });
  }
  console.log('ok  '+name+': all '+n+' tests of the copy have an address'+(tongue?' in '+tongue:''));
}
