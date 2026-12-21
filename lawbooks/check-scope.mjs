import assert from 'node:assert/strict';
import {bindingIndex} from './scope.mjs';

const role=name=>['role',name], fixed=s=>['value',s];
const call=(...args)=>['call','receipt',args.map(x=>typeof x==='string'?role(x):x)];
const first=['a','Person'],second=['b','Person'],local=['p','Person'];
const ground=(body,witnesses=[])=>({label:'rule',body,witnesses});
const rule=(...clauses)=>({roles:[first,second],clauses});
const both=call('a','a'),reversed=call('b','a');
const equal=['equal',role('a'),role('b')];
const signature=rule(ground(['and',both,equal]),ground(['not',reversed]));
const r=bindingIndex({...signature,coverage:call('a',fixed('office'))});
const [a,b]=r.heading;
assert.deepEqual(r.unresolved,[]);
assert.equal(r.calls[0].args[0],a);
assert.equal(r.calls[0].args[1],null);
assert.equal(r.indexOf(both),1);
assert.equal(r.indexOf(reversed),2);
assert.equal(r.calls[1].args[0],a);
assert.equal(r.calls[1].args[1],a);
assert.equal(r.calls[2].args[0],b);
assert.equal(r.calls[2].args[1],a);
assert.equal(a.sites[0].location.coverage,true);
assert.deepEqual(a.sites.slice(1).map(s=>[s.location.clause,s.call,s.position]),[
  [0,1,0],[0,1,1],[0,undefined,0],[1,2,1]
]);
assert.equal(b.sites[0].node,equal);
assert.equal(b.sites[0].position,1);

const repeated=call('a','p');
const choice=['some',...local,repeated];
const localScopes=bindingIndex(rule(ground(repeated,[local]),ground(repeated,[local]),
  ground(['and',choice,choice])));
const choices=localScopes.calls.map(c=>c.args[1]);
assert.equal(new Set(choices).size,4);
assert.equal(localScopes.indexOf(repeated),null);
assert.deepEqual(choices.map(f=>f.scope),['witness','witness','some','some']);
assert(choices.every((f,i)=>f.sites.length===1&&f.sites[0].call===i));
assert.equal(localScopes.heading[1].sites.length,0);

const inner=call('a','p');
const reports=['across',true,[call('a','b')],['compare','>',['count','i','Item',inner],fixed('0')],
  [[call('b','a'),call('b','p')]]];
const sum=['sum',[local],['n','Amount'],['and',reports,['compare','>',role('n'),fixed('2')]]];
const other=bindingIndex(rule(ground(['compare','≥',sum,fixed('3')])));
assert.equal(other.indexOf(inner),1);
assert.deepEqual(other.calls.map(x=>x.path.at(-1)),[
  ['across',['source',0]],['count','body'],['across',['current',0]],['across',['alternative',0]]
]);
assert.equal(other.calls[3].args[1].scope,'sum');
assert.equal(other.calls[3].args[1],other.calls[1].args[1]);
assert.equal(other.fields.find(f=>f.variable==='n').sites[0].node[0],'compare');
assert.equal(other.fields.find(f=>f.variable==='i').sites.length,0);

const invalid=bindingIndex(rule(ground(call('a','missing'),[first])));
assert.deepEqual(invalid.unresolved.map(x=>x.variable),['a','missing']);
assert.deepEqual(invalid.calls[0].args,[null,null]);
console.log('Role links preserve coverage, argument positions, repeated uses, disjoint binders and test operands.');
