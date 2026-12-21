// Compare the same provision before and after wording. Native inspection
// already checks the prose parse. These checks test the explanation a
// reader receives, including a comparison when only one call is printed.
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {readFileSync} from 'node:fs';
import {readingIndex,wordLinks} from '../lawbooks/reading.mjs';
import {bindingIndex} from '../lawbooks/scope.mjs';
import {checkedLayout,linkProjection} from '../views/wording.mjs';

const law=(...args)=>execFileSync('.lake/build/bin/law',args,{encoding:'utf8',maxBuffer:8<<20});
const tree=path=>JSON.parse(law('structure',path,'--origins'));
const stats={editions:0,calls:0,pages:0};

// A convention for the published examples. Both the bare and signed
// forms remain valid for other books. A signed row is independently
// checked against the declaration by the controlled publisher.
function checkRepeatedRoles(index,dictionary,seen=new Set()) {
  for (const {name,roles} of [...index.inputs,...index.rules]) {
    if (new Set(roles.map(([,sort])=>sort)).size===roles.length) continue;
    for (const key of [name,'!'+name]) {
      if (!Object.hasOwn(dictionary,key)) continue;
      const source=dictionary[key],where=source.file+':'+source.line;
      assert(roles.every(([field])=>field) && source.key.includes('('),
        where+' · name the fields of '+key+' because two arguments share a type');
      seen.add(where);
    }
  }
  return seen;
}

function checkSource(index) {
  ++stats.editions;
  stats.calls+=index.calls.length;
  assert.deepEqual(index.unresolved,[]);
  for (const rule of index.rules) {
    const {calls,unresolved}=bindingIndex(rule.node);
    assert.deepEqual(unresolved,[]);
    const fields=new Map(), inverse=new Set();
    for (const {node,args} of calls) {
      const call=index.at(node);
      assert.equal(call.name,node[1]);
      args.forEach((field,i)=>{
        const arg=call.args[i];
        assert.equal(index.at(node[2][i]),arg);
        if (!field) return assert.equal(arg.op,'value');
        const target=index.byId.get(arg.target);
        assert.equal(target.name,field.variable);
        assert.equal(target.scope,field.scope);
        if (!fields.has(field)) {
          assert(!inverse.has(target));
          fields.set(field,target);
          inverse.add(target);
        }
        assert.equal(fields.get(field),target);
      });
    }
  }
}
function page(index,base,edits,mentions) {
  const blocks=base.slice();
  for (const [i,b] of edits) blocks[i]=b;
  const links=linkProjection(index,blocks,mentions);
  assert.equal(checkedLayout(links,blocks).restored.size,0);
  for (const item of index.byId.values()) {
    if (item.op==='input'||item.op==='clause') continue;
    assert(links.words(item.id).length,'unprinted '+item.id);
  }
  for (const {parts} of blocks) for (const piece of parts) {
    if (!piece.node) continue;
    const items=links.meaning(piece);
    assert(items.length,'unlinked '+piece.node);
    for (const item of items) assert(links.words(item.id).includes(piece));
  }
  ++stats.pages;
  return {links,blocks};
}
function edition(path,terms) {
  const doc=tree(path),index=readingIndex(doc);
  checkSource(index);
  const {source,origins,concepts,...structure}=doc;
  const pages=new Map();
  for (const lang of ['en','he']) {
    const out=JSON.parse(law('inspect',path,lang,terms,'--styles','--structure'));
    assert.deepEqual(out.structure,structure);
    assert.deepEqual([out.source,out.origins,out.concepts],[source,origins,concepts]);
    for (const [keys,edits] of out.variants) {
      const result=page(index,out.blocks,edits,out.mentions);
      if (keys.length===3) pages.set(lang,{...result,mentions:out.mentions});
    }
  }
  function reject(damage) {
    for (const {blocks,mentions} of pages.values()) {
      const altered=structuredClone(blocks);
      damage(altered.flatMap(x=>x.parts),altered);
      assert.throws(()=>linkProjection(index,altered,mentions),/Projection at/);
    }
  }
  return {index,reject,...Object.fromEntries(pages)};
}

function test() {
  const base='checks/fixtures/reader/roles';
  const roles=edition(base+'.law',base+'.terms'), idx=roles.index;
  assert.equal(law('ask',base+'.law','split(Ada,Ring)').trim(),'always');
  assert.equal(law('ask',base+'.law','matched(Ada,Ring)').trim(),'never');
  const [hand,tell]=idx.calls.filter(c=>c.source.origin==='r0.c0');
  for (const key of ['handed','!handed']) {
    const source={key,file:base+'.terms',line:6};
    assert.throws(()=>checkRepeatedRoles(idx,{[key]:source}),/roles.terms:6.*share a type/);
  }
  assert.deepEqual([hand.args[2].field,tell.args[1].field],['recipient','recipient']);
  assert.equal(hand.args[2].name,tell.args[1].name);
  assert.notEqual(hand.args[2].target,tell.args[1].target);
  assert.equal(idx.rules[0].coverage.name,'known');
  assert.equal(idx.byId.get('r2.c0.body.l').ground,'r0.c0.label');
  roles.reject(ps=>ps.find(p=>p.node===hand.args[2].id).target=tell.args[1].target);
  roles.reject(ps=>ps.find(p=>p.kind==='application').target='r1.c0.label');
  roles.reject(ps=>ps.find(p=>p.kind==='none').kind='some');
  roles.reject(ps=>ps.find(p=>p.kind==='and').kind='or');
  roles.reject(ps=>ps.find(p=>p.kind==='implicit').antecedent='r1.c0.body.l.3');
  roles.reject(ps=>ps.find(p=>p.kind==='implicit').antecedent='r1.head.1');
  roles.reject(ps=>ps.find(p=>p.node==='r1.c1.body.2').slot=1);
  roles.reject((ps,blocks)=>{
    const clause=blocks.find(b=>b.origin==='r1.c1');
    clause.parts=clause.parts.filter(p=>p.node!=='r1.c1.body.2');
  });
  for (const change of [
    p=>{p.antecedent=hand.args[2].id}, // both x:Person, two different counts
    p=>{p.antecedent=tell.args[1].id}, // refers to itself
    p=>{p.antecedent='r1.head.1'},     // later paragraph
    p=>{p.target=hand.args[2].target},
    p=>{p.slot=3}
  ]) {
    const bad=structuredClone(roles.he.blocks);
    const term=bad.flatMap(b=>b.parts).find(p=>p.node===tell.args[1].id);
    change(term);
    assert.throws(()=>checkedLayout(roles.he.links,bad),/changed (antecedent|participant)/);
  }
  const draftLayout=structuredClone(roles.he.blocks);
  const damaged=draftLayout.find(b=>b.origin==='r1.c0');
  damaged.parts=damaged.parts.filter(p=>p.kind!=='and');
  const safe=checkedLayout(roles.he.links,draftLayout);
  assert.deepEqual([...safe.restored],['r1']);
  safe.blocks.forEach((b,i)=>assert.equal(b,b.origin.startsWith('r1')?
    roles.he.blocks[i]:draftLayout[i]));
  damaged.parts[0].covers=['r2.c0.body'];
  assert.throws(()=>checkedLayout(roles.he.links,draftLayout),/outside paragraph/);
  const event=edition('examples/typed/delivery.law','views/typed');
  const [delivery]=event.index.calls;
  assert.equal(event.index.declaration(delivery.name).category,'Event');
  assert.equal(event.index.rules[0].category,'Obligation');
  assert.deepEqual(delivery.args.map(x=>x.sort),['Sender','Recipient','Parcel','Date']);
  event.reject(ps=>ps.find(p=>p.kind==='type').target='type.Amount');
  const proof=edition('examples/parts/survival.parts','@');
  const part=proof.he.blocks.flatMap(b=>b.parts).find(p=>p.mention?.slots[0]===2);
  const [claim]=proof.he.links.meaning(part);
  assert.equal(claim.name,'order_claim');
  assert.notEqual(claim.target,part.target);
  proof.reject(ps=>ps.find(p=>p.mention).mention.slots.reverse());
  const register=edition('books/inquiry.law','views/inquiry');
  const now=register.index.calls.find(c=>c.purpose==='current'&&c.name==='extract');
  const later=register.index.byId.get(now.peer);
  assert.deepEqual(register.en.links.words(now.id),register.en.links.words(later.id));
  assert.deepEqual(register.he.links.words(now.args[0].id),register.he.links.words(later.args[0].id));
  assert.notEqual(now.args[0].id,later.args[0].id);
  const comparison=edition('examples/properties/grants.parts','views/grants');
  const a=comparison.index.calls.find(c=>c.purpose==='current'&&c.name==='passed');
  const b=comparison.index.byId.get(a.peer);
  assert.deepEqual([a.args[0].name,b.args[0].name],['p','q']);
  comparison.reject((ps,blocks)=>{
    for (const block of blocks)
      block.parts=block.parts.filter(p=>!p.node.startsWith(b.id)&&p.kind!=='counterpart');
  });
  const fragment=readingIndex(tree('examples/properties/charter.law'));
  assert.deepEqual(fragment.unresolved.map(e=>e.name),['passed','passed']);
  assert.equal(fragment.calls.find(c=>c.purpose==='alternative').args[0].target,'r0.head.2');
  const renamed=edition('library/legal/notice.parts','@');
  const library=renamed.index.declaration('חובה.met');
  assert.equal(library.library.identity,'duty.performance@1');
  assert(library.source.line>0 && library.source.parts.length);
  assert.deepEqual(library.clauses[0].body.source.parts,library.source.parts);
  const draft=tree('books/inquiry.law');
  assert.equal(readingIndex({...draft,source:'original'}).rules[0].source.line,undefined);
  const pair=draft.relations.find(r=>r.name==='safe').clauses[0].body[4][0];
  pair[1]=pair[0];
  const reused=readingIndex(draft);
  assert.equal(reused.at(pair[0]),null);
  assert.equal(reused.occurrences(pair[0]).length,2);
  assert.throws(()=>wordLinks(reused).attach({},now),/Foreign/);
  const dupe=tree('books/watch.law');
  dupe.inputs.push(structuredClone(dupe.inputs[0]));
  dupe.types.categories=[['assigned','Event'],['assigned','Obligation']];
  const incomplete=readingIndex(dupe);
  assert.equal(incomplete.declaration('assigned'),null);
  assert.equal(incomplete.inputs[0].category,null);
  assert.equal(incomplete.calls[0].target,undefined);
  assert(incomplete.calls[0].args[0].target);
  assert(incomplete.unresolved.some(x=>x.kind==='predicate'));
}

function collection(file) {
  const signed=new Set();
  for (const book of JSON.parse(readFileSync(file)).content) for (const ed of book.editions) {
    const idx=readingIndex(ed.structure);
    checkSource(idx);
    for (const [lang,style] of Object.entries(ed.styles)) {
      checkRepeatedRoles(idx,style.dictionary,signed);
      for (const edits of Object.values(style.versions))
        page(idx,ed[lang],edits.map(([i,j])=>[i,style.blocks[j]]),style.mentions);
    }
  }
  console.log(signed.size+' vocabulary rows with repeated types checked against field names.');
}
if (process.argv.length>2) collection(process.argv[2]);
else test();
console.log('Rule and word links · '+stats.calls+' calls in '+stats.editions+' editions, '+stats.pages+' projections.');
