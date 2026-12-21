// Compare two compiler paths with graph traversal. The oracle has no rule
// evaluator and never uses the compiler's edge classification or schedule.
const assert=require('node:assert/strict');
const {execFileSync}=require('node:child_process');
const fs=require('node:fs'),os=require('node:os'),path=require('node:path');
const {runCircuit}=require('../runtime/circuit.js');

const nodes=['A','B','C'];
const findings=['first','second','third'];
const edges=nodes.flatMap(x=>nodes.map(y=>x+y));
const bits=(items,n)=>items.filter((_,i)=>n & (1<<i));
const worlds=Array.from({length:8},(_,i)=>bits(nodes,i));
const admitted=w=>!(w.includes('A') && w.includes('C'));
const source=graph=>`type Node = A, B, C
input seed(Node) closed
input step(Node,Node) closed
vary seed(A) = first
vary seed(B) = second
vary seed(C) = third
assume not seed(@A) or not seed(@C)
${graph.map(([a,b])=>'yes step('+a+','+b+')').join('\n')}
define reached(n:Node)
  under Start if seed(n)
  under Follow for p:Node if step(p,n) and reached(p)
define remaining(n:Node)
  under Outside if not reached(n)
define enough()
  under Threshold if count n:Node (reached(n)) >= 2
define certain()
  under Every if across every record matching (seed(@A)) (enough())`;

function closure(graph,seeds){
  const reached=new Set(seeds);
  for(const node of reached)
    for(const next of nodes)
      if(graph.includes(node+next))reached.add(next);
  return reached;
}

function expected(graph,seeds){
  const reached=closure(graph,seeds);
  const certain=worlds.filter(w=>admitted(w) && w.includes('A')===seeds.includes('A'))
                       .every(w=>closure(graph,w).size>=2);
  const results=new Map();
  for(const n of nodes){
    const reasons=[];
    if(seeds.includes(n))reasons.push('Start');
    for(const p of nodes)
      if(graph.includes(p+n)&&reached.has(p))reasons.push('Follow:p='+p);
    results.set('reached('+n+')',reasons);
    results.set('remaining('+n+')',reached.has(n)?[]:['Outside']);
  }
  results.set('enough()',reached.size>=2?['Threshold']:[]);
  results.set('certain()',certain?['Every']:[]);
  return results;
}

function compare(target,want,actual,grounds){
  const names=grounds.map(g=>g.label+g.witnesses.map(([k,v])=>':'+k+'='+v).join('')).sort();
  assert.deepEqual([actual,names],[want.length>0,[...want].sort()],target);
}

const dir=fs.mkdtempSync(path.join(os.tmpdir(),'components-'));
const book=path.join(dir,'graph.law');
function law(...args){return JSON.parse(execFileSync('.lake/build/bin/law',args,{encoding:'utf8'}));}
function tree(d,w){
  while(typeof d!=='boolean'){
    assert(findings.includes(d.finding));
    d=w.includes(nodes[findings.indexOf(d.finding)])?d.yes:d.no;
  }
  return d;
}

try{
  fs.writeFileSync(book,source([]));
  const m=law('explore',book);
  const rows=m.relations.flatMap(r=>r.rows.map(row=>[r.name+'('+row.args.join()+')',row]));
  assert.deepEqual(rows.map(([t])=>t).sort(),[...expected([],[]).keys()].sort());
  assert.equal(m.params.filter(p=>p.kind==='fixed'&&p.name==='step').length,9);
  let full=0,focused=0;
  // The editable program retains all potential edges. Run it on every graph.
  // For selected graphs, compile fresh source with fixed edges and ask each
  // question separately. Roster order differs from dependency order.
  for(let mask=0;mask<512;mask++){
    const graph=bits(edges,mask);
    const cases=[];
    if([0,1,10,34,98,511].includes(mask)){
      fs.writeFileSync(book,source(graph));
      for(const [target] of rows)cases.push([target,law('why',book,target,'--json')]);
    }
    for(const w of worlds){
      const params=m.params.map(p=>p.kind==='finding'?w.includes(nodes[findings.indexOf(p.name)]):
        p.kind==='fixed'?graph.includes(p.args.join('')):p.initial);
      const {registers,allowed}=runCircuit(m,params);
      assert.equal(allowed,admitted(w));
      for(const [,r] of cases)assert.equal(tree(r.domain,w),allowed);
      if(!allowed)continue;
      const answers=expected(graph,w);
      for(const [target,row] of rows){
        compare(target,answers.get(target),registers[row.port],row.grounds.filter(g=>registers[g.port]));
        full++;
      }
      for(const [target,r] of cases){
        compare(target,answers.get(target),tree(r.condition,w),r.grounds.filter(g=>tree(g.condition,w)));
        focused++;
      }
    }
  }
  console.log('Reachability, alternatives and grounds ·',full,'editable and',focused,'focused answers');
}finally{fs.rmSync(dir,{recursive:true,force:true});}
