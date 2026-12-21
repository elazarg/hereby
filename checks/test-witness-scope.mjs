// Test the static explanation against admitted records of an actual book.
import {execFileSync} from 'node:child_process';
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import assert from 'node:assert/strict';
import {reviewInputs} from '../lawbooks/distinctions.mjs';
import {valueUses,bindingIndex} from '../lawbooks/scope.mjs';
import {reviewJoins} from '../lawbooks/keys.mjs';

const dir=mkdtempSync(join(tmpdir(),'hereby-scope-'));
const source=readFileSync('examples/challenges/scope.law','utf8');
const inline=`
define both_at_once(x:Site)
  under Joint if some p:Examiner (visited(x,p) and signed(x,p))
define separate_steps(x:Site)
  under Separate if some p:Examiner (visited(x,p)) and some p:Examiner (signed(x,p))
define final_check(x:Site)
  under Mixed if inspected(x) and some q:Examiner (signed(x,q))
`;
const path=join(dir,'scope.law');
const run=(op,...args)=>JSON.parse(execFileSync('.lake/build/bin/law',[op,path,...args],{encoding:'utf8'}));
const answer=name=>run('ask',name+'(port)','--full-json');
const fields=['va','vb','sa','sb'];
// The reading example declares the signer first, the visitor last.
// Its independent binders intentionally share even their spelling.
const projected=['grant','rebate'].map(name=>JSON.parse(execFileSync('.lake/build/bin/law',
  ['ask','examples/reading/inspection.law',name+'(port)','--full-json'],{encoding:'utf8'})));
function evaluate(tree,w){
  if(typeof tree==='boolean')return tree;
  assert(Object.hasOwn(w,tree.finding));
  return evaluate(w[tree.finding]?tree.yes:tree.no,w);
}
const atMost=expr=>'assume every x:Site (count p:Examiner ('+expr+') <= 1)\n';
try{
  for(const [assumptions,common,size,differences] of [
    ['',false,16,2],
    [atMost('visited(x,p)')+atMost('signed(x,p)'),false,9,2],
    [atMost('visited(x,p) or signed(x,p)'),true,7,0]
  ]){
    writeFileSync(path,source+inline+assumptions);
    const document=run('structure');
    const joins=reviewJoins(document);
    const bindings=name=>bindingIndex(document.relations.find(r=>r.name===name));
    for(const [name,count] of [['both_at_once',1],['separate_steps',2]]){
      const links=bindings(name);
      assert.equal(new Set(links.calls.map(s=>s.args[1])).size,count);
      assert(links.calls.every(s=>s.args[0]===links.heading[0]));
    }
    assert.deepEqual(joins.map(j=>j.relation).sort(),['final_check','separate_steps','team_eligible']);
    for(const j of joins)assert.equal(!!j.common,common);
    const joint=answer('eligible'),separate=answer('team_eligible');
    const inlineJoint=answer('both_at_once'),inlinePair=answer('separate_steps'),mixed=answer('final_check');
    let admitted=0,different=0;
    for(let i=0;i<16;i++){
      const record=Object.fromEntries(fields.map((x,j)=>[x,!!(i&(1<<j))]));
      const accepted=evaluate(joint.domain,record);
      for(const r of [separate,inlineJoint,inlinePair,mixed])assert.equal(accepted,evaluate(r.domain,record));
      if(!accepted)continue;
      admitted++;
      const one=evaluate(joint.condition,record),two=evaluate(separate.condition,record);
      assert.equal(one,evaluate(inlineJoint.condition,record));
      for(const r of [inlinePair,mixed])assert.equal(two,evaluate(r.condition,record));
      const renamed={visit_Ada:record.va,visit_Bo:record.vb,sign_Ada:record.sa,sign_Bo:record.sb};
      assert.deepEqual(projected.map(r=>evaluate(r.condition,renamed)),[one,two]);
      if(one!==two)different++;
    }
    assert.equal(admitted,size);
    assert.equal(different,differences);
  }

  // Separate witnesses can also be forced apart. In that case a joint
  // key makes this conjunction unsatisfiable, while other records remain.
  const stages=`
type Site = port
type Day = 1, 2
input inspection(Site,Day) open
vary inspection(port,1) = va
vary inspection(port,2) = vb
define phases(x:Site)
  under Stages if some d:Day (inspection(x,d) and d < 2) and some d:Day (inspection(x,d) and 2 <= d)
`;
  for(const common of [false,true]){
    writeFileSync(path,stages+(common?'assume every x:Site (count d:Day (inspection(x,d)) <= 1)\n':''));
    const [pair]=reviewJoins(run('structure'));
    assert(pair.disjoint);
    assert.equal(!!pair.common,common);
    const r=answer('phases');
    for(const va of [false,true])for(const vb of [false,true]){
      const record={va,vb};
      const admitted=evaluate(r.domain,record);
      assert.equal(admitted,!(common&&va&&vb));
      if(admitted)assert.equal(evaluate(r.condition,record),va&&vb);
    }
  }
}finally{rmSync(dir,{recursive:true})}
console.log('Named and inline choices agree. Two split records survive independent bounds.');
console.log('Two days pass independently. A common bound excludes their conjunction.');

// Field names are observable on an assembled book. Check that both people
// matter and that the example pairs agree after projecting the named role.
const returns='examples/relations/returns/open.parts';
const law=(...args)=>JSON.parse(execFileSync('.lake/build/bin/law',args,{encoding:'utf8'}));
const register=law('structure',returns);
const receipt=register.inputs.find(i=>i.name==='returned');
assert(!reviewInputs(register).positions.has(receipt.name));
assert.deepEqual(receipt.roles.map(([k])=>k),['actor','loan','recipient','at']);
for(const [name,index] of [['actor',0],['recipient',2]]){
  const {difference}=law('--backend','diagram','forget',returns,'handover.matched','returned.'+name,'--json');
  assert(difference,name+' should affect the answer');
  const {first,second,summary}=difference;
  assert.notEqual(first.holds,second.holds);
  assert.notDeepEqual(first.rows,second.rows);
  for(const {rows} of [first,second]){
    const projected=rows.map(row=>{
      const terms=row.match(/^returned\(([^)]+)\)$/)[1].split(', ');
      terms.splice(index,1);
      return 'returned('+terms.join(', ')+')';
    });
    assert.deepEqual(new Set(projected),new Set(summary));
  }
}
console.log('Two named participants, two independently replayed projections of a return.');

// One institution is a participant in distinct actions. Identity tests
// use the sort of their local variable. Callers supply it in several slots.
const lost=law('structure','examples/parts/lost.parts');
const police=valueUses(lost).filter(u=>u.sort==='Institution'&&u.value==='IsraelPolice');
const offices=lost.types.domains.find(([name])=>name==='Institution')[1];
assert(offices.includes('IsraelPolice'));
assert.deepEqual(police.map(u=>[u.relation,u.node[0]==='call'?u.node[1]:'equal',u.position]),[
  ['qualifying_act','finder_reported',2],
  ['qualifying_act','timely_notice',2],
  ['may_hand_to_authority','equal',1],
  ['must_hand_to_authority','equal',1],
  ['sale_notice_condition','advance_sale_notice',2],
  ['sale_notice_condition','authority_request',0]
]);
console.log('An institution is named in four calls and two identity tests in the assembled book.');
