#!/usr/bin/env node
// A second implementation of the query operations on a saved finite program.
// No compiler, file lookup from the book, or execution of supplied code.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const {createHash} = require('node:crypto');
const {runCircuit} = require('../views/circuit.js');

function key(p) {
  const kinds = ['pending','finding','provider','provision'].filter(k => Object.hasOwn(p,k));
  assert.equal(kinds.length,1,'expected one parameter identity');
  const kind = kinds[0], v = p[kind];
  const parts = kind === 'provider' ? [v.key,v.subject] : [v];
  assert(parts.every(x => typeof x === 'string'));
  return JSON.stringify([kind,...parts]);
}
const param = p => p.kind === 'provider' ? {provider:{key:p.key,subject:p.name}} : {[p.kind]:p.name};
const ground = g => JSON.stringify([g.label,g.witnesses]);
function unique(entries) {
  const m = new Map(entries);
  assert.equal(m.size,entries.length,'duplicate identity');
  return m;
}
function tree(node, state) {
  while(typeof node !== 'boolean') {
    const bit = state.get(key(node));
    assert.equal(typeof bit,'boolean','unbound decision input');
    node = bit ? node.yes : node.no;
  }
  return node;
}
function rows(m) {
  return unique(m.relations.flatMap(r => r.rows.map(a => [r.name+'('+a.args.join(', ')+')',a])));
}
// Follow register references backwards. A focused program can still contain
// intermediate calculations that never reach a returned tuple.
function keys(m,options={},ports=Array.from(rows(m).values(),a=>a.port)) {
  const seen = new Set(), stack = [m.allowed,...ports];
  while(stack.length) {
    const x = stack.pop();
    if(Array.isArray(x)) stack.push(...x.slice(['!','&','|'].includes(x[0]) ? 1 : 3));
    else if(typeof x === 'number' && !seen.has(x)) {
      seen.add(x);
      if(x>=m.params.length) stack.push(m.code[x-m.params.length]);
    }
  }
  return m.params.flatMap((p,i) => seen.has(i) &&
    (p.kind!=='provision' || options.vary?.includes(p.name)) ? [key(param(p))] : []);
}
function run(m,state,options={}) {
  const bits = m.params.map(p => state.get(key(param(p))) ??
    (p.kind==='provision' && !options.without?.includes(p.name)));
  const {allowed,registers} = runCircuit(m,bits);
  assert.equal(typeof allowed,'boolean');
  return allowed ? registers : null;
}
function each(keys,test) {
  assert(keys.length<=16,'independent replay limited to 16 joint parameters');
  for(let n=0;n<2**keys.length;n++)
    test(new Map(keys.map((k,i)=>[k,Boolean(n & (1<<i))])));
}
function sameKeys(actual,expected) {
  assert.deepEqual([...actual].sort(),[...expected].sort());
}
function binding(s) {
  const [l,r]=s.books.map(b=>keys(b.program));
  return {relation:s.result.relation,
    revisions:s.books.map(({source,interface:signature,libraries}) =>
      createHash('sha256').update(JSON.stringify([source,signature,libraries])).digest('hex')),
    shared:l.filter(k=>r.includes(k)).sort().map(k=>JSON.parse(k)),
    beforeOnly:l.filter(k=>!r.includes(k)).sort().map(k=>JSON.parse(k)),
    afterOnly:r.filter(k=>!l.includes(k)).sort().map(k=>JSON.parse(k))};
}
function question(op,r,m) {
  const outputs=rows(m), row=outputs.get(r.target);
  assert(row && outputs.size===1,'wrong target');
  const hidden=new Set([...r.all,...r.some].map(finding=>key({finding})));
  assert(!(r.all.length && r.some.length));
  for(const name of [...r.all,...r.some])assert(m.params.some(p=>p.kind==='finding'&&p.name===name),'unknown finding');
  for(const name of [...r.vary,...r.without])assert(m.provisions.includes(name),'unknown provision');
  assert(!r.vary.some(name=>r.without.includes(name)),'both varied and disabled');
  const ids=keys(m,r), visible=ids.filter(k=>!hidden.has(k));
  sameKeys(r.parameters.map(key),visible);
  const reasons=row.grounds.map(ground);
  if(op==='why') {
    assert.equal(hidden.size,0);
    sameKeys(r.grounds.map(ground),reasons);
  } else assert(!('grounds' in r));
  let count=0;
  each(visible,state=>{
    const answers=[];
    each(ids.filter(k=>hidden.has(k)),extra=>{
      const registers=run(m,new Map([...state,...extra]),r);
      if(!registers)return;
      answers.push(registers[row.port]);
      if(op==='why')for(const g of r.grounds)
        assert.equal(tree(g.condition,state),registers[row.grounds[reasons.indexOf(ground(g))].port]);
    });
    assert.equal(tree(r.domain,state),answers.length>0);
    if(!answers.length)return;
    count++;
    assert.equal(tree(r.condition,state),r.some.length?answers.some(Boolean):answers.every(Boolean));
  });
  assert(count>0,'empty answer domain');
  return {target:r.target,settings:count};
}
function review(r,programs) {
  const [left,right]=programs, [a,b]=programs.map(rows);
  const ids=[...new Set(programs.flatMap(m=>keys(m)))];
  const targets=unique(r.results.map(t=>[t.target,t]));
  sameKeys(targets.keys(),[...a.keys()].filter(k=>b.has(k)));
  sameKeys(r.removed,[...a.keys()].filter(k=>!b.has(k)));
  sameKeys(r.added,[...b.keys()].filter(k=>!a.has(k)));
  assert([...targets.keys(),...r.removed,...r.added].every(k=>k.startsWith(r.relation+'(')));
  const domain={common:0,lost:0,gained:0}, changes=new Set();
  const tests=[];
  for(const [t,x] of targets) {
    tests.push([x,a.get(t).port,b.get(t).port]);
    const [l,h]=[a,b].map(m=>unique(m.get(t).grounds.map(g=>[ground(g),g.port])));
    const reported=unique(x.grounds.map(g=>[ground(g),g]));
    for(const k of new Set([...l.keys(),...h.keys()])) {
      tests.push([reported.get(k),l.get(k),h.get(k)]);
      reported.delete(k);
    }
    assert.equal(reported.size,0,'unknown ground');
  }
  const read=(bits,port)=>port===undefined ? false : bits[port];
  each(ids,state=>{
    const l=run(left,state), h=run(right,state);
    assert.equal(tree(r.beforeDomain,state),!!l);
    assert.equal(tree(r.afterDomain,state),!!h);
    assert.equal(tree(r.domain,state),!!l&&!!h);
    assert.equal(tree(r.lost,state),!!l&&!h);
    assert.equal(tree(r.gained,state),!!h&&!l);
    if(l&&h)domain.common++; else if(l)domain.lost++; else if(h)domain.gained++;
    for(const [x,i,j] of tests) {
      const changed=!!l && !!h && read(l,i)!==read(h,j);
      if(!x){assert(!changed,'missing ground change');continue}
      if(l)assert.equal(tree(x.before,state),read(l,i));
      if(h)assert.equal(tree(x.after,state),read(h,j));
      assert.equal(tree(x.disagreement,state),changed);
      if(changed)changes.add(x);
    }
  });
  function replay(w,condition) {
    const state=unique(w.settings.map(p=>[key(p),p.value]));
    for(const [k,v] of state)assert(ids.includes(k)&&typeof v==='boolean','bad witness binding');
    assert(tree(condition,state),'witness outside difference');
    return programs.map(m=>run(m,state));
  }
  for(const [x,i,j] of tests)if(x) {
    if('label' in x)assert(changes.has(x),'spurious ground');
    if(!changes.has(x)){assert.equal(x.witness,null);continue}
    const required=new Set([...keys(left,{},[i]),...keys(right,{},[j])]);
    sameKeys(x.witness.settings.map(key),required);
    const [l,h]=replay(x.witness,x.disagreement);
    assert(l&&h);
    assert.equal(x.witness.before,read(l,i));
    assert.equal(x.witness.after,read(h,j));
    assert.notEqual(x.witness.before,x.witness.after);
  }
  for(const k of ['lost','gained']) {
    const w=r[k+'Witness'];
    if(!domain[k]){assert.equal(w,null);continue}
    sameKeys(w.settings.map(key),ids);
    const [l,h]=replay(w,r[k]);
    const outcomes=(bits,t)=>bits&&Object.fromEntries([...t].map(([k,a])=>[k,bits[a.port]]));
    assert.deepEqual(w.before,outcomes(l,a));
    assert.deepEqual(w.after,outcomes(h,b));
  }
  return {...domain,comparison:!domain.common?'disjoint':!targets.size?'no common tuples':
    changes.size?'changed':'agree on overlap',changedAnswers:r.results.filter(x=>changes.has(x)).length,
    changedGrounds:r.results.flatMap(x=>x.grounds).length,added:r.added,removed:r.removed};
}
function check(s,alignment) {
  assert.equal(s.format,'law.snapshot/1','unknown format');
  assert.equal(s.status,'ok','no answer to check');
  for(const b of s.books) {
    for(const field of ['source','interface'])assert(typeof b[field]==='string' && b[field].trim(),field);
    assert(Array.isArray(b.libraries) && b.libraries.every(x=>typeof x==='string'),'libraries');
  }
  const programs=s.books.map(b=>b.program);
  if(s.operation==='review') {
    assert.equal(programs.length,2);
    assert(alignment,'review the proposed alignment first');
    assert.deepEqual(binding(s),alignment,'alignment or revisions differ');
    for(const k of ['shared','beforeOnly','afterOnly'])
      sameKeys(s.result.alignment[k].map(key),alignment[k].map(v=>JSON.stringify(v)));
    return review(s.result,programs);
  }
  assert(['ask','why'].includes(s.operation)&&programs.length===1);
  return question(s.operation,s.result,programs[0]);
}
module.exports={binding,check};
if(require.main===module) {
  const load=p=>JSON.parse(fs.readFileSync(p,'utf8'));
  const [file,option]=process.argv.slice(2);
  try {
    const s=load(file);
    console.log(JSON.stringify(option==='--propose'?binding(s):check(s,option&&load(option)),null,2));
  } catch(e) {console.error(e.message);process.exitCode=1}
}
