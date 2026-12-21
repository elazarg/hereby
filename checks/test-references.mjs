// Use an unrelated vocabulary so a reader can get “that notice” without
// a list of legal predicates or a rewrite of a particular sentence.
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {mkdtempSync,rmSync,writeFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {readingIndex} from '../views/reading.mjs';
import {checkedLayout,linkProjection} from '../views/wording.mjs';
import {composeProvisions} from '../views/realization.mjs';

const source=`type Paper = A, B
role Notice = Paper
role Order = Paper
input served(n:Notice) closed
input cancelled(n:Notice) closed
input filed(n:Notice) closed
input replaced(n:Notice) closed
input window() closed
input stayed(o:Order) closed
input mentions(n:Notice,other:Notice) closed
define effective(n:Notice)
under Chain if served(n) and not cancelled(n) and filed(n)
under Either if served(n) or filed(n)
under Negative if not cancelled(n) and filed(n)
under Nested if served(n) and some other:Notice (mentions(n,other))
under Witness for other:Notice if served(n) and mentions(n,other)
under Literal if served(n) and mentions(n,@A)
under Reflexive if served(n) and mentions(n,n)
under LiteralRival if replaced(n) and filed(n)
under Separate if served(n)
under Later if window() and served(n) and filed(n)
under Once if served(n) and filed(n) and served(n)
define repeat(n:Notice,other:Notice)
under Same if served(n) and filed(n)
under Different if served(n) and filed(other)
define tied(n:Notice,o:Order)
under Rival if served(n) and filed(n)
define paused(o:Order)
under Single if stayed(o)`;
const terms=`language | en | he
role n Notice | the notice | ההודעה
role other Notice | another notice | הודעה אחרת
role o Order | the order | הצו
value A | notice A | הודעה א
noun role n | singular definite | feminine singular definite
noun role o | singular definite | masculine singular definite
served(n:Notice) | $(n) was served | $(n) נמסרה
cancelled(n:Notice) | $(n) was cancelled | $(n) בוטלה
!cancelled(n:Notice) | $(n) was not cancelled | $(n) לא בוטלה
filed(n:Notice) | $(n) was filed | $(n) הוגשה
replaced(n:Notice) | another notice replaced $(n) | הודעה אחרת החליפה את $(n)
window() | the office was open | הלשכה היתה פתוחה
stayed(o:Order) | $(o) was stayed | ביצוע $(o) עוכב
mentions(n:Notice, other:Notice) | $(n) refers to $(other) | $(n) מפנה אל $(other)
effective(n:Notice) | $(n) is effective | $(n) בתוקף
repeat(n:Notice, other:Notice) | $(n) repeats $(other) | $(n) חוזרת על $(other)
tied(n:Notice, o:Order) | $(n) concerns $(o) | $(n) נוגעת ל־$(o)
paused(o:Order) | $(o) is suspended | $(o) מושהה`;
const form=introduce=>({introduce,demonstrative:true});
const forms={
  en:{nouns:{'the notice':form('a notice'),'the order':form('an order')}},
  he:{nouns:{'ההודעה':form('הודעה'),'הצו':form('צו')}}
};
function run(doc,lang) {
  const index=readingIndex(doc.structure);
  const style={dictionary:Object.fromEntries(doc.dictionary),versions:{'':[]}};
  const edition={structure:doc.structure,forms,formsSource:'terms.json',styles:{[lang]:style},[lang]:doc.blocks};
  for (const [keys,changes] of doc.variants) {
    const blocks=doc.blocks.slice();
    for (const [i,b] of changes) blocks[i]=b;
    const input=linkProjection(index,blocks,doc.mentions);
    const render=(ed=edition,shorten=true)=>composeProvisions(input,blocks,ed,lang,{shorten});
    assert.deepEqual(render(edition,false),blocks);
    const reading=checkedLayout(input,render());
    const refs=page=>page.flatMap(b=>b.parts.filter(p=>p.antecedent));
    assert.equal(reading.restored.size,0);
    const [notice,later,once,order]=refs(reading.blocks);
    assert.deepEqual(refs(reading.blocks).map(p=>p.text),lang==='he' ?
      ['‹הודעה זו›','‹הודעה זו›','‹הודעה זו›','‹צו זה›'] :
      ['‹that notice›','‹that notice›','‹that notice›','‹that order›']);
    assert.equal(notice.antecedent,'r0.c0.body.l.l.1');
    assert.equal(later.antecedent,'r0.c9.body.l.r.1');
    assert.equal(once.antecedent,'r0.c10.body.l.l.1');
    assert.equal(order.antecedent,'r3.head.1');
    for (const p of [notice,later,once,order]) {
      assert.equal(p.formSource,'terms.json');
      assert.equal(reading.meaning(p)[0].target,p.target);
      assert.equal(input.words(p.antecedent)[0].target,p.target);
      assert(p.expanded.includes(input.words(p.antecedent)[0].text));
    }
    const key=keys.includes('negatives')?'!cancelled':'cancelled';
    const changed=structuredClone(edition);
    changed.styles[lang].dictionary[key]={key};
    assert.deepEqual(refs(render(changed)).map(p=>p.node),[later.node,once.node,order.node]);
    delete changed.styles[lang].dictionary.filed;
    const noun=Object.values(changed.forms[lang].nouns)[1], original=noun.introduce;
    noun.introduce='unrelated';
    assert.deepEqual(refs(render(changed)),[]);
    noun.introduce=original;
    delete noun.demonstrative;
    assert.deepEqual(refs(render(changed)),[]);
    const corrupt=structuredClone(reading.blocks);
    refs(corrupt).at(-1).antecedent=notice.node;
    assert.throws(()=>checkedLayout(input,corrupt),/antecedent/);
  }
}
const dir=mkdtempSync(join(tmpdir(),'hereby-notices-'));
try {
  const file=join(dir,'notices.law'),table=join(dir,'terms');
  writeFileSync(file,source);
  writeFileSync(table,terms);
  for (const lang of ['en','he']) {
    const raw=execFileSync('.lake/build/bin/law',['inspect',file,lang,table,'--styles','--structure']);
    run(JSON.parse(raw),lang);
  }
} finally {
  rmSync(dir,{recursive:true,force:true});
}
console.log('Demonstratives · individual bindings, related types, polarity and scope');
