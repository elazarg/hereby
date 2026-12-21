import assert from 'node:assert/strict';
import {valueUses} from './scope.mjs';
import {compoundInputs, unnamedPositions, reviewInputs} from './distinctions.mjs';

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

const delivered={name:'sent_or_delivered',roles:[['','Person'],['','Item'],['to','Person']],mode:'open'};
const fields=unnamedPositions(delivered.roles);
assert.deepEqual(fields,[{sort:'Person',positions:[0,2],unnamed:[0]}]);
assert.deepEqual(unnamedPositions([['from','Person'],['','Item'],['to','Person']]),[]);
assert.deepEqual(unnamedPositions([['','Sender'],['','Recipient']]),[]);
assert.deepEqual(unnamedPositions([['','Person'],['','Item'],['','Person'],['','Item']]),[
  {sort:'Person',positions:[0,2],unnamed:[0,2]},
  {sort:'Item',positions:[1,3],unnamed:[1,3]}
]);
const delivery=(a,b)=>['call',delivered.name,[['role',a],['value','book'],['role',b]]];
const forward=delivery('x','y'),back=delivery('y','x');
const review=reviewInputs({...doc,inputs:[...doc.inputs,delivered],
  relations:[{name:'exchange',coverage:forward,clauses:[
    {label:'Both',body:['and',forward,['not',back]]},
    {label:'One',body:['some','x','Person',back]}
  ]}]},['or']);
assert.deepEqual([...review.positions.keys()],[delivered.name]);
const rows=review.positions.get(delivered.name);
assert.equal(rows,review.compounds.get(delivered.name));
assert.deepEqual(rows.groups,fields);
assert.deepEqual(rows.uses.map(x=>x.occurrence),[0,0,1,0]);
assert.deepEqual(rows.uses.map(x=>x.args),[forward,forward,back,back].map(x=>x[2]));
assert.deepEqual(rows.uses[2].path,[['and',1],['not',0]]);
assert.equal(rows.uses[3].clause,1);
assert.equal(reviewInputs({...doc,inputs:[delivered]}).positions.get(delivered.name).uses.length,0);
console.log('Partly named slots, permutations, constants and separate occurrence numbering passed.');

// The name of one object can be shared by unrelated sorts.
const fixed=['value','Bank'];
const fixedCall=['call',delivered.name,[fixed,fixed,['role','who']]];
const fixedDoc={
  format:'hereby.structure/1',
  inputs:[delivered],
  assumptions:[['every','p','Person',['equal',fixed,['role','p']]]],
  relations:[{name:'test',roles:[['who','Person']],coverage:fixedCall,clauses:[
    {label:'Identity',witnesses:[['x','Item']],body:['equal',['role','x'],fixed]},
    {label:'Count',witnesses:[],body:['compare','=',
      ['count','s','Site',['equal',['role','s'],fixed]],['value','1']]},
    {label:'No declaration',witnesses:[],body:['call','external',[fixed]]},
    {label:'Name only',witnesses:[],body:['equal',fixed,fixed]}
  ]}]
};
const constants=valueUses(fixedDoc);
assert.deepEqual(constants.map(row=>[row.sort,row.value,row.position]),[
  ['Person','Bank',0],['Person','Bank',0],['Item','Bank',1],['Item','Bank',1],['Site','Bank',1]
]);
assert.equal(constants[0].assumption,0);
assert(constants[1].coverage);
assert.equal(constants[1].node,constants[2].node);
assert.equal(constants[4].clause,1);
assert.deepEqual(constants[4].path,[['compare',0],['count','body']]);
console.log('Constant uses carry the declared or locally bound sort, including in coverage and counts.');
