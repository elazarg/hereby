#!/usr/bin/env node
// One entry per declaration, used by both publishers. A record must fail
// loudly when it no longer fits the book.
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {mkdtempSync,writeFileSync,rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {fileURLToPath} from 'node:url';
import {structure} from './examples.mjs';
import {planner} from './planner.mjs';
import {resolve,signature,fingerprint} from './contract.mjs';
import {toTerms} from './terms.mjs';
const root=fileURLToPath(new URL('../../',import.meta.url));

const person={en:{the:'the person',a:'a person',bare:'person'},he:{the:'האדם',a:'אדם',bare:'אדם',g:'m'},
  de:{the:{nom:'der Mensch',acc:'den Menschen',dat:'dem Menschen'},a:{nom:'ein Mensch',acc:'einen Menschen',dat:'einem Menschen'},bare:'Mensch',g:'m'}};
const item={en:{the:'the item',a:'an item',bare:'item'},he:{the:'הדבר',a:'דבר',bare:'דבר',g:'m'},de:{the:'die Sache',a:'eine Sache',bare:'Sache',g:'f'}};
const senses={handover:{kind:'event',roles:['sender','item','recipient'],subject:'sender',
  en:{yes:'handed over {item} to {recipient}',no:'did not hand over {item} to {recipient}'},
  he:{yes:'מסר את {item} ל־{recipient}',no:'לא מסר את {item} ל־{recipient}'},
  de:{yes:['übergab','{recipient:dat} {item:acc}'],no:['übergab','{recipient:dat} {item:acc} nicht']}}};
const record=(doc,name,fields)=>{const d=[...doc.inputs,...doc.relations].find(d=>d.name===name);
  return {senses,nouns:{Person:person,Item:item,'דבר':item},declarations:{[name]:{signature:signature(d),sense:'handover',fields}}}};
// Ask about one call alone.
const say=(doc,contract,name,args,language)=>{
  const d=doc.inputs.find(d=>d.name===name),sort=a=>d.roles[args.indexOf(a)][1],roles=['p','q','i'].map(a=>[a,sort(a)]);
  const rule={name:'q',roles,clauses:[{label:'a',witnesses:[],body:['call',name,args.map(a=>['role',a])]}]};
  const p=planner({...doc,relations:[rule],inputs:doc.inputs},contract,language);
  return p.print(p.provision(rule)).split(/ if | אם |, wenn /u)[1];
};

const lost=structure('cases/il-lost/parties.law'),gifts=structure('examples/parts/responses.law'),keys=structure('examples/challenges/keys.law');
const a=record(lost,'handover',{sender:'sender',item:'item',recipient:'recipient'});
const b=record(gifts,'delivered',{sender:'sender',item:'item',recipient:'receiver'});
for(const [language,words] of [['en','handed over the item to'],['he','מסר את הדבר ל'],['de','übergab']]) {
  // The fields come in a different order in each book.
  const x=say(lost,a,'handover',['i','p','q'],language),y=say(gifts,b,'delivered',['p','q','i'],language);
  assert(x.includes(words),x);assert(y.includes(words),y);
  assert.equal(x,y);
  assert.notEqual(x,say(lost,a,'handover',['i','q','p'],language));
}
console.log('ok  one sense, two books: '+say(gifts,b,'delivered',['p','q','i'],'en'));

const why=(doc,c)=>resolve(doc,c).notes.map(n=>n.status+' '+n.why).join();
assert.match(why(keys,record(keys,'handover',{sender:'sender',item:'item',recipient:'recipient'})),/disabled sense handover needs a field for item/);
assert.match(why(keys,record(keys,'handover',{sender:'sender',item:'at',recipient:'nobody'})),/needs a field for recipient/);
const partial=structuredClone(a);partial.senses.handover.roles=['sender','recipient'];
delete partial.declarations.handover.fields.item;
assert.match(why(lost,partial),/leaves a field unused/);
console.log('ok  custody at a time cannot borrow the words for an item');

const changed=structuredClone(lost);changed.inputs.find(d=>d.name==='handover').roles.reverse();
assert.match(why(changed,a),/disabled interface changed/);
const drive=structure('examples/reading/drive.law'),wider=structure('examples/reading/wider.law');
const rule=drive.relations[0],words={signature:signature(rule),fingerprint:fingerprint(rule,drive),kind:'permission',subject:1,quote:'Use',en:{to:'drive {2}'},he:{to:'לנהוג ב־{2}'}};
assert.equal(why(drive,{declarations:{may_drive:words}}),'');
assert.match(why(wider,{declarations:{may_drive:words}}),/review the definition changed/);
console.log('ok  a renamed field disables an entry, a changed rule asks for review');

// The checks cannot know that a translator exchanged two people.
const reversed=record(gifts,'delivered',{sender:'receiver',item:'item',recipient:'sender'});
assert.equal(why(gifts,reversed),'');
assert.notEqual(say(gifts,b,'delivered',['p','q','i'],'en'),say(gifts,reversed,'delivered',['p','q','i'],'en'));
console.log('ok  a reversed record passes and reads differently. Only a reader can catch it');

// The same record drives the controlled publisher.
const contract={nouns:{Person:person,Vehicle:{en:{the:'the vehicle',a:'a vehicle',bare:'vehicle'},he:{the:'הרכב',a:'רכב',bare:'רכב',g:'m'}}},
  declarations:{may_drive:words,
    owns:{signature:signature(drive.inputs[0]),kind:'state',subject:1,en:{yes:'owns {2}',no:'does not own {2}'},he:{subject:2,yes:'שייך ל־{1}',no:'אינו שייך ל־{1}'}},
    registered:{signature:signature(drive.inputs[1]),kind:'state',subject:1,en:{yes:'is registered',no:'is not registered'},he:{yes:'רשום',no:'אינו רשום'}},
    exempt:{signature:signature(drive.inputs[2]),kind:'state',subject:1,en:{yes:'is exempt',no:'is not exempt'},he:{yes:'פטור',no:'אינו פטור'}}}};
const dir=mkdtempSync(tmpdir()+'/terms-');
try {
  writeFileSync(dir+'/t',toTerms(drive,contract));
  for(const [language,expected,mine] of [['en','may drive','The person may drive the vehicle if all of these hold:'],['he','רשאי','האדם רשאי לנהוג ברכב אם מתקיימים כל אלה:']]) {
    const page=JSON.parse(execFileSync(root+'.lake/build/bin/law',['inspect',root+'examples/reading/drive.law',language,dir+'/t'],{encoding:'utf8'}));
    const text=page.blocks.flatMap(b=>b.parts).map(p=>p.text).join('');
    assert(text.includes(expected),text);
    const p=planner(drive,contract,language);
    assert.equal(p.print(p.provision(rule)).split('\n')[0],mine);
  }
} finally {rmSync(dir,{recursive:true})}
console.log('ok  the controlled publisher accepts the same record');
