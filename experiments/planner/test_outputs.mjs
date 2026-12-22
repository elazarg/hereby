#!/usr/bin/env node
// The page and the speech must carry the words and grouping of the text.
//   test_outputs.mjs   Uses the example books. Every phrase must also lead
//   back to the test in the rule that it states.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {readingIndex} from '../../lawbooks/reading.mjs';
import {planner} from './planner.mjs';
import {html,speech} from './outputs.mjs';
import {books,structure} from './examples.mjs';
import {fromTerms} from './terms.mjs';

// A browser starts a new line at each list item, also in copied text.
const plain=s=>s.replace(/<(div|li|ol)\b[^>]*>/g,'\n').replace(/<[^>]*>/g,'').replace(/&lt;/g,'<').replace(/&gt;/g,'>').replace(/&quot;/g,'"').replace(/&amp;/g,'&').replace(/\s+/g,' ').trim();
const flat=s=>s.replace(/\s+/g,' ').trim();
let checked=0,phrases=0;
export function verify(doc,contract,language) {
  const p=planner(doc,contract,language),index=readingIndex(doc),spoken=new Map();
  doc.relations.forEach((r,i)=>{
    const q=p.provision(r),text=p.print(q);
    if(!text)return;
    const page=html(p,q,'r'+i);
    // Tags leave the item numbers in the text.
    assert.equal(plain(page),flat(text));
    assert.equal((page.match(/<ol/g)??[]).length,(page.match(/<\/ol>/g)??[]).length);
    assert(!/<\/li>(?!<li>|<\/ol>)/.test(page),'text escaped from a list');
    for(const [,id] of page.matchAll(/data-node="([^"]+)"/g)) {
      const item=index.byId.get(id);
      assert(item,'no occurrence '+id+' in '+r.name);phrases++;
    }
    const heard=speech(p,q),shape=JSON.stringify([r.roles,r.coverage,r.clauses.map(c=>[c.witnesses,c.body])]);
    assert(!/[“”״„]/.test(heard));
    if(spoken.has(heard))assert.equal(spoken.get(heard),shape,heard);
    spoken.set(heard,shape);checked++;
  });
}
for(const [name,path] of books) {
  const doc=structure(path),vocabulary=fromTerms([readFileSync(new URL('../../views/'+name,import.meta.url),'utf8')],doc);
  for(const l of ['en','he']){verify(doc,vocabulary,l);verify(doc,{},l)}
}
// The same phrases grouped in two ways must differ on every medium.
const at=n=>['call',n,[]],body={a:['or',['and',at('a'),['or',at('b'),at('c')]],at('d')],b:['or',['and',at('a'),at('b')],['or',at('c'),at('d')]],c:['and',at('a'),['or',at('b'),['and',at('c'),at('d')]]]};
const inputs=['a','b','c','d'].map(name=>({name,roles:[],mode:'open'}));
for(const l of ['en','he','de']) {
  const p=planner({inputs,relations:[],types:{}},{},l),q=Object.values(body).map(b=>{
    const P=planner({inputs,relations:[{name:'r',roles:[],clauses:[]}],types:{}},{},l);
    const o=P.provision({name:'r',roles:[],clauses:[{label:'x',witnesses:[],body:b}]},{fluent:false});
    return [plain(html(P,o,'r0')),speech(P,o)];
  });
  assert.equal(new Set(q.map(x=>x[0])).size,3);assert.equal(new Set(q.map(x=>x[1])).size,3);
  if(l!=='de')console.log(q[0][1]+'\n');
}
console.log('ok  '+checked+' provisions on a page and aloud, '+phrases+' phrases linked');
