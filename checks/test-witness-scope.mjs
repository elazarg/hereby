// Test the static explanation against admitted records of an actual book.
import {execFileSync} from 'node:child_process';
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import assert from 'node:assert/strict';
import {reviewInputs} from '../lawbooks/distinctions.mjs';
import {reviewJoins} from '../lawbooks/keys.mjs';

const dir=mkdtempSync(join(tmpdir(),'hereby-scope-'));
const source=readFileSync('examples/challenges/scope.law','utf8');
const path=join(dir,'scope.law');
const run=(op,...args)=>JSON.parse(execFileSync('.lake/build/bin/law',[op,path,...args],{encoding:'utf8'}));
const answer=name=>run('ask',name+'(port)','--full-json');
const fields=['va','vb','sa','sb'];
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
    writeFileSync(path,source+'\n'+assumptions);
    const joins=reviewJoins(run('structure'));
    assert.equal(joins.length,1);
    assert.equal(joins[0].relation,'team_eligible');
    assert.equal(!!joins[0].common,common);
    const joint=answer('eligible'),separate=answer('team_eligible');
    let admitted=0,different=0;
    for(let i=0;i<16;i++){
      const record=Object.fromEntries(fields.map((x,j)=>[x,!!(i&(1<<j))]));
      const accepted=evaluate(joint.domain,record);
      assert.equal(accepted,evaluate(separate.domain,record));
      if(!accepted)continue;
      admitted++;
      if(evaluate(joint.condition,record)!==evaluate(separate.condition,record))different++;
    }
    assert.equal(admitted,size);
    assert.equal(different,differences);
  }
}finally{rmSync(dir,{recursive:true})}
console.log('Independent uniqueness still permits two split records. A joint bound removes both.');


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
