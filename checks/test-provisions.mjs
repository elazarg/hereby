// Test independently of the DOM and of the example collection builder.
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {readFileSync} from 'node:fs';
import {readingIndex} from '../views/reading.mjs';
import {checkedLayout,linkProjection} from '../views/wording.mjs';
import {expandsTo,provisionPlan} from '../views/provision.mjs';
import {composeProvisions} from '../views/realization.mjs';

const law=(...args)=>execFileSync('.lake/build/bin/law',args,{encoding:'utf8'});
const dir='examples/reading/', fixture='checks/fixtures/reading/borrow';
const target='may_drive(Ari,Bus)';
assert.match(law('distinguish',dir+'drive.law',dir+'wider.law',target),
  /disagree when \(¬\?ari_owns_bus ∧ \?exempt_bus\)/);
for (const [book,person,result] of [['Algebra','Bo','always'],['Logic','Bo','never'],['Algebra','Ari','never']])
  assert.equal(law('ask',fixture+'.law','must_replace('+book+','+person+')').trim(),result);

function example(path,terms,file,lang) {
  const doc=JSON.parse(law('inspect',path,lang,terms,'--styles','--structure'));
  const index=readingIndex(doc.structure),rule=index.rules[0];
  const forms=file?JSON.parse(readFileSync(file)):{};
  const blocks=doc.blocks.slice();
  const changes=doc.variants.find(([keys])=>keys.length===3)[1];
  for (const [i,block] of changes) blocks[i]=block;
  const projection=linkProjection(index,blocks,doc.mentions);
  const dictionary=Object.fromEntries(doc.dictionary);
  const styles={[lang]:{dictionary,versions:{'':[]}}};
  const ed={[lang]:doc.blocks,styles,forms};
  const plan=()=>provisionPlan(projection,rule,dictionary,forms[lang]);
  const render=(options={})=>composeProvisions(projection,blocks,ed,lang,
    {prefix:lang==='he'?'אם':'if',shorten:true,...options});
  return {index,projection,blocks,rule,plan,render,forms:forms[lang],dictionary};
}

function sentence(sample,expected) {
  const {plan,render,blocks,projection,rule}=sample;
  const proposed=plan();
  assert(expandsTo(proposed,rule));
  assert.equal(render({shorten:false})[0],blocks[0]);
  const result=checkedLayout(projection,render());
  assert.equal(result.restored.size,0);
  assert.equal(result.silent.size,0);
  const words=result.blocks.flatMap(b=>b.parts).filter(p=>!['heading','label'].includes(p.kind));
  assert.equal(words.map(p=>p.text).join('').replace(/[‹›]/g,'').trim(),expected);
  for (const p of words) if (p.antecedent) {
    const [prior]=projection.words(p.antecedent);
    assert.equal(p.target,prior.target);
  }
  for (const call of projection.index.calls) for (const term of call.args) {
    assert(result.words(term.id).length,term.id);
    for (const w of result.words(term.id)) assert(result.meaning(w).includes(term));
  }
  for (const change of [
    p=>{p.category='Event'}, p=>{p.label='unrelated'}, p=>{p.head.name='different'},
    p=>{p.head.first=3-p.head.first}, p=>{p.relation.first=3-p.relation.first},
    p=>{p.conditions.subject=p.subject}, p=>{p.conditions.tree.op='and'},
    p=>{p.conditions.tree.right.name=p.conditions.tree.left.name}, p=>{delete p.relation}
  ]) {
    const altered=structuredClone(proposed);
    change(altered);
    assert(!expandsTo(altered,rule),'accepted a change in meaning');
  }
  assert(!planFor({...rule,coverage:{}}));
  assert(!planFor({...rule,clauses:rule.clauses.concat(rule.clauses)}));
  assert(!planFor({...rule,clauses:[{...rule.clauses[0],witnesses:[{}]}]}));
  function planFor(other) {
    return provisionPlan(projection,other,sample.dictionary,sample.forms);
  }
  const {nouns,relatives}=sample.forms;
  const [a,b]=Object.values(nouns);
  const relation=Object.values(relatives)[0];
  // Simulate a competing antecedent and then a stale word order.
  b.subject=a.subject;
  assert(!plan());
  delete b.subject;
  relation.controller=relation.controller==='first'?'last':'first';
  assert(!plan());
  relation.controller=relation.controller==='first'?'last':'first';
  assert(plan());
  sample.dictionary[rule.name].key=rule.name;  // a positional row
  assert.equal(render()[0],blocks[0]);
}

for (const lang of ['en','he']) {
  const drive=path=>example(dir+path+'.law','views/drive','views/drive.forms.json',lang);
  const wider=drive('wider');
  assert(!wider.plan());
  assert.deepEqual(wider.render(),wider.blocks);
  sentence(drive('drive'),lang==='en' ?
    'a person may drive a vehicle they own if it is registered or exempt from registration.' :
    'אדם רשאי לנהוג ברכב שבבעלותו אם הרכב רשום או פטור מרישום.');
  // A second book uses an event, an obligation and a different order
  // for both the action and the relative. No new production is supplied.
  sentence(example(fixture+'.law',fixture+'.terms',fixture+'.forms.json',lang),lang==='en' ?
    'a student must replace a book they borrowed if it is lost or damaged.' :
    'תלמיד חייב להחליף ספר ששאל אם הספר אבד או ניזוק.');
}

const filing='checks/fixtures/reading/filing';
assert.equal(law('ask',filing+'.law','effective(Brief,Clerk)').trim(),'never');
assert.equal(law('ask',filing+'.law','effective(Brief,Council)').trim(),'always');
assert.equal(law('ask',filing+'.law','alternative(Brief,Clerk)').trim(),'always');
for (const lang of ['he','en']) {
  const sample=example(filing+'.law',filing+'.terms',null,lang);
  const {projection,render,blocks}=sample;
  const layout=render(), result=checkedLayout(projection,layout);
  assert.equal(result.silent.size,0);
  assert.equal(result.restored.size,0);
  // The constant is first in the equality and the second argument
  // in the heading. It moves to the first argument of the call.
  const fixed=layout.flatMap(b=>b.parts.filter(p=>p.fixed));
  assert.equal(fixed.length,2);
  assert.deepEqual(fixed.map(p=>p.slot),[2,1]);
  assert.equal(fixed[0].text,lang==='he'?'‹המועצה›':'‹the council›');
  assert.equal(fixed[1].text,fixed[0].text);
  for (const p of fixed) {
    const value=result.meaning(p).find(x=>x.op==='value');
    assert.equal(value.name,'Council');
    assert.deepEqual(result.words(value.id),fixed);
    assert(result.meaning(p).some(x=>x.op==='equal'));
  }
  // Equality inside an alternative, a separate ground, or a role
  // absent from the rest of the condition must stay explicit.
  assert.deepEqual(layout.slice(2),blocks.slice(2));
  assert.deepEqual(render({shorten:false}),blocks);
  for (const damage of [p=>{p.text='‹other›'},p=>{p.target='r0.head.1'},
      p=>{delete p.fixed},p=>{p.fixed='r1.c0.body.l'}]) {
    const malformed=structuredClone(layout);
    damage(malformed[1].parts.find(p=>p.fixed));
    assert.throws(()=>checkedLayout(projection,malformed),/substitution|fixed participant/);
  }
  const p=blocks[0].parts.find(p=>p.node==='r0.head.2');
  p.grammar='Noun phrase · plural';
  assert.equal(render()[0],blocks[0]);
}
console.log('Composed provisions · two languages, two field orders, a separating case and fixed participants.');
