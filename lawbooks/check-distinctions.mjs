import assert from 'node:assert/strict';
import {compoundInputs} from './distinctions.mjs';

const input = name => ({name, roles:[['', 'Item']], mode:'open'});
const call = ['call','lost_or_stolen',[['role','x']]];
const doc = {
  format:'hereby.structure/1',
  inputs:[input('lost_or_stolen'),input('מסר_או_הודיע'),input('order'),input('or_else')],
  assumptions:[['every','x','Item',['not',call]]],
  relations:[{name:'due', coverage:call, clauses:[
    {label:'or',body:['or',call,['call','other',[]]]},
    {label:'and',body:['across',true,[call],['compare','=', ['count','x','Item',call], ['value','1']],[[call,call]]]}
  ]}]
};
const result = compoundInputs(doc,['or','או']);
assert.deepEqual([...result.keys()],['lost_or_stolen','מסר_או_הודיע']);
assert.equal(result.get('מסר_או_הודיע').uses.length,0);
const uses = result.get('lost_or_stolen').uses;
assert.equal(uses.length,7);
assert.equal(uses[0].assumption,0);
assert.equal(uses[1].coverage,true);
assert.deepEqual(uses[2].path,[['or',0]]);
assert.deepEqual(uses[4].path,[['across','body'],['compare',0],['count','body']]);
assert.deepEqual(uses[6].path,[['across',['alternative',0]]]);
assert.throws(() => compoundInputs({...doc,assumptions:[['unknown']]},['or']));
console.log('Compound names, independent alternatives and exact use sites passed.');
