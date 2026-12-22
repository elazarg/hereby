// Use the same sentence planner for a leading witness, a local
// quantifier, and two unrelated quantifiers that shadow the same name.
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {mkdtempSync,readFileSync,rmSync,writeFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {readingIndex} from '../views/reading.mjs';
import {checkedLayout,linkProjection} from '../views/wording.mjs';
import {distinctIntroductions,subjectsMatch,subjectPlan} from '../views/subjects.mjs';
import {composeProvisions} from '../views/realization.mjs';

const a=['x','Agent'], v=['role','x'], o=['role','item'];
const left=['call','receive',[o,v]],right=['call','sign',[v,o]];
const some=expr=>['some',...a,expr];
const both=['and',left,right], separate=['and',some(left),some(right)];
const make=(body=both,witnesses=[a])=>({label:'One',witnesses,body});
const frame=([,name])=>({
  position:name==='receive'?1:0,
  roles:name==='receive'?[['thing','Object'],['to','Agent']]:[['by','Agent'],['thing','Object']]
});
for (const clause of [make(),make(some(both),[]),make(separate,[]),make(left),make(some(right),[])]) {
  const plan=subjectPlan(clause,frame);
  assert(subjectsMatch(plan,clause));
  assert(!subjectsMatch(plan,{...clause,label:'Another'}));
  assert(!subjectsMatch(plan,make(['or',left,right])));
  for (const edit of [
    g=>g.path+='x',g=>g.main.path+='.r',g=>g.main.name='revoke',
    g=>g.main.position=1-g.main.position,g=>g.main.frame.roles[g.main.position][1]='Unknown',
    g=>g.field[0]='y',g=>g.main.args[0]=['value','item']
  ]) {
    const changed=structuredClone(plan);
    edit(changed.groups[0]);
    assert(!subjectsMatch(changed,clause));
  }
}
const pair=subjectPlan(make(separate,[]),frame);
assert(distinctIntroductions(pair.groups,['a judge','a judge']));
const benches=['District','Appeal'].map(sort=>({field:['j',sort]}));
assert(!distinctIntroductions(benches,['a judge',' A  Judge ']));
assert(!distinctIntroductions(benches,['שופט','שופט']));
assert(distinctIntroductions(benches,['a district judge','an appellate judge']));
assert(!subjectsMatch(pair,make(some(both),[])));
assert(!subjectsMatch(pair,make()));
assert(!subjectsMatch({...pair,groups:pair.groups.slice().reverse()},make(separate,[])));
for (const clause of [make(['or',left,right]),make(['not',left]),make(['every',...a,both],[]),
  make(['and',some(left),right],[]),make(['and',left,['not',right]]),
  make(['and',left,['call','sign',[['role','y'],o]]]),make(['call','sign',[v,v]]),
  make(both,[a,['y','Agent']]),make(both,[])]) assert.equal(subjectPlan(clause,frame),undefined);
assert.equal(subjectPlan(make(),()=>null),undefined);
assert.equal(subjectPlan(make(),node=>({...frame(node),position:0})),undefined);
assert.equal(subjectPlan(make(),frame,()=>true),undefined);

function exercise(path,terms,formsFile,expected) {
  const forms=JSON.parse(readFileSync(formsFile));
  for (const lang of ['en','he']) {
    const doc=JSON.parse(execFileSync('.lake/build/bin/law',
      ['inspect',path,lang,terms,'--styles','--structure'],{maxBuffer:4e6}));
    const index=readingIndex(doc.structure),dictionary=Object.fromEntries(doc.dictionary);
    const style={dictionary,subjects:Object.fromEntries(doc.subjects),versions:{'':[]}};
    const edition={[lang]:doc.blocks,structure:doc.structure,forms,styles:{[lang]:style}};
    for (const [keys,patches] of doc.variants) {
      const blocks=doc.blocks.slice();
      for (const [i,b] of patches) blocks[i]=b;
      const projection=linkProjection(index,blocks,doc.mentions);
      const render=(ed=edition,shorten=true)=>composeProvisions(projection,blocks,ed,lang,{shorten});
      assert(!render(edition,false).some(b=>b.introduced));
      assert(!render({...edition,forms:null}).some(b=>b.introduced));
      const result=checkedLayout(projection,render());
      assert.equal(result.restored.size,0);
      const sentences=result.blocks.filter(b=>b.introduced);
      function printable(row){
        const text=row.parts.filter(p=>p.kind!=='label').map(p=>p.text).join('').replace(/[‹›]/g,'').trim();
        return [text,...(row.items??[]).map(printable)].join('\n• ');
      }
      const text=sentences.map(b=>printable(b.rows??b));
      const target=keys.includes('headings') && expected.short ? expected.short : expected;
      assert.deepEqual(text,target[lang],keys.join(', '));
      if (terms==='@' && !keys.includes('coordination')) {
        // A bare subject can be called "a person" only if later words
        // do not presume a different noun for the very same binder.
        const explicit=checkedLayout(projection,composeProvisions(projection,blocks,edition,lang,{coordinate:false}));
        const handover=explicit.blocks.find(b=>b.origin===sentences.at(-1).origin);
        assert.match(printable(handover.rows??handover),lang==='en'
          ? /there is a sender such that the sender handed/
          : /יש מוסר כך שהמוסר מסר/);
        const fallback=structuredClone(edition);
        delete fallback.styles[lang].subjects.handover;
        const visible=render(fallback).find(b=>b.origin===handover.origin);
        assert(visible.witnessScope);
        assert.equal(printable(visible),printable(handover.rows??handover));
      }
      if (process.argv.includes('--show') && keys.length===3) console.log(text.join('\n'));
      for (const block of sentences) {
        const clause=index.byId.get(block.origin);
        for (const p of block.parts) {
          if (p.kind!=='implicit') continue;
          const arg=index.byId.get(p.node);
          if (!p.antecedent) {
            assert(expected.short && keys.includes('headings'));
            assert.equal(index.byId.get(arg.target).scope,'head');
            assert.equal(arg.target,p.target);
            assert.equal(arg.field,index.byId.get(arg.target).name);
            continue;
          }
          assert.equal(arg.target,p.antecedent);
          assert(result.words(arg.id).some(w=>w.text.trim() && result.meaning(w).includes(arg)));
          assert(block.parts.some(w=>w.node===arg.target&&w.kind==='role'));
        }
        for (const arg of clause.witnesses) assert(result.words(arg.id).some(w=>w.text.trim()));
        const inherited=block.parts.filter(p=>p.kind==='implicit'&&!p.antecedent);
        assert.deepEqual((result.silent.get(block)??[]).map(arg=>arg.id),inherited.map(p=>p.node));
      }
      if (target===expected.short) {
        const inherited=b=>b.parts.filter(p=>p.kind==='implicit'&&!p.antecedent).map(p=>p.slot);
        assert.deepEqual(sentences.map(inherited),[[1,2],[2]]);
        const copy=structuredClone(edition);
        delete copy.styles[lang].dictionary['short מעגן'];
        const fallback=checkedLayout(projection,render(copy));
        assert.equal(fallback.restored.size,0);
        assert.deepEqual(fallback.blocks.filter(b=>b.introduced).map(b=>b.origin),[sentences[1].origin]);
      }
      // Authorities are separate. Positional wording or a missing
      // subject entry cannot justify lifting that slot out of a call.
      if (terms==='views/inspection') {
        const [joint,separate]=sentences;
        assert(!joint.rows);
        assert.deepEqual(separate.rows.items.map(row=>row.parts[0].target),['r1.c0.body.l.l','r1.c0.body.r.l']);
        if (!keys.includes('coordination')) {
          const long=checkedLayout(projection,composeProvisions(projection,blocks,edition,lang,{coordinate:false}));
          assert.equal(long.restored.size,0);
          assert(!long.blocks.some(b=>b.parts.some(p=>p.kind==='implicit')));
          assert(long.blocks[1].rows.parts.some(p=>p.node==='r0.c0.w.0'));
          assert.deepEqual(long.blocks[3].rows.items.map(row=>row.parts[0].kind),['some','some']);
        }
        for (const key of ['subject signed','visited']) {
          const copy=structuredClone(edition);
          copy.styles[lang].dictionary[key]={key:'visited'};
          if(key.startsWith('subject'))delete copy.styles[lang].dictionary[key];
          assert(!render(copy).some(b=>b.introduced));
        }
        const copy=structuredClone(edition);
        copy.styles[lang].subjects.signed=2;
        assert(!render(copy).some(b=>b.introduced));
        copy.styles[lang].subjects=style.subjects;
        copy.structure.types={sorts:[['Examiner',['role','Person']],['Site',['role','Person']]]};
        assert.deepEqual(render(copy).filter(b=>b.introduced).map(b=>b.origin),['r1.c0']);
        copy.structure=doc.structure;
        for (const noun of Object.values(copy.forms[lang].nouns)) delete noun.relative;
        assert.deepEqual(render(copy).filter(b=>b.introduced).map(b=>b.origin),['r1.c0']);
        const other=structuredClone(render());
        const term=other[3].parts.find(p=>p.kind==='implicit');
        term.antecedent='r1.c0.body.r.l';
        assert.throws(()=>checkedLayout(projection,other),/antecedent/);
      }
    }
  }
}
const payments={
  en:['an examiner who visited the site signed the report for the site.',
      'all of the following hold —\n• an examiner visited the site.\n• an examiner signed the report for the site.'],
  he:['בוחן שביקר ב־האתר חתם על הדוח הנוגע ל־האתר.',
      'מתקיימים כל התנאים הבאים —\n• בוחן ביקר ב־האתר.\n• בוחן חתם על הדוח הנוגע ל־האתר.']
};
// A date or recipient need not be a grammatical subject. The introduction
// changes, but every term and operator in the body retains its exact text,
// order, and binder. Two explicit witnesses may denote the same value.
for(const lang of ['en','he']){
  for(const [name,book,terms] of [
    ['agency','examples/parts/agency.parts','@'],
    ['contracts','examples/parts/contracts.parts','@'],
    ['filing','examples/relations/attribution/filing.parts','views/filing']
  ]){
    const doc=JSON.parse(execFileSync('.lake/build/bin/law',
      ['inspect',book,lang,terms,'--structure'],{maxBuffer:4e6}));
    const index=readingIndex(doc.structure);
    const projection=linkProjection(index,doc.blocks,doc.mentions);
    const style={dictionary:Object.fromEntries(doc.dictionary),subjects:Object.fromEntries(doc.subjects),versions:{'':[]}};
    const forms=JSON.parse(readFileSync('views/'+name+'.forms.json'));
    const edition={[lang]:doc.blocks,structure:doc.structure,forms,styles:{[lang]:style}};
    const render=(coordinate=true)=>checkedLayout(projection,
      composeProvisions(projection,doc.blocks,edition,lang,{shorten:true,coordinate}));
    if(name==='filing'){
      const inline=render();
      assert.equal(inline.restored.size,0);
      const introduced=inline.blocks.filter(b=>b.introduction==='noun');
      assert.equal(introduced.length,2);
      for(const b of introduced){
        const first=b.parts.find(p=>p.binds);
        assert.equal(first.binds,index.byId.get(b.origin).witnesses[0].id);
        const uses=index.uses(first.binds);
        assert.equal(b.parts.filter(p=>p.antecedent===first.node&&p.target===first.target).length,uses.length-1);
      }
    }
    const layout=render(name!=='filing');
    assert.equal(layout.restored.size,0);
    const bound=layout.blocks.filter(b=>b.witnessScope);
    assert.equal(bound.length,2,name+' '+lang);
    for(const block of bound){
      const original=doc.blocks.find(b=>b.origin===block.origin);
      const body=b=>b.parts.filter(p=>p.node.startsWith(b.origin+'.body'));
      assert.deepEqual(body(block),body(original));
      const binders=index.byId.get(block.origin).witnesses;
      for(const {id} of binders){
        const words=layout.words(id).filter(p=>p.node===id);
        assert.equal(words.length,1);
        const [p]=words;
        assert(p.expanded.includes(lang==='en'?'For some':'לגבי'));
      }
    }
    if(name==='contracts'){
      const clause=bound[0].origin;
      const mutate=predicate=>doc.blocks.map(b=>b.origin!==clause?b:
        {...b,parts:b.parts.map(p=>predicate(p)?{...p,layout:true}:p)});
      const merged=parts=>composeProvisions(projection,parts,edition,lang,{shorten:true})
        .find(b=>b.origin===clause);
      // Another layout may edit the body but must leave the prefix whole.
      const body=mutate(p=>p.kind==='and');
      const composed=merged(body);
      assert(composed.witnessScope);
      assert.equal(composed.parts.find(p=>p.kind==='and'),body.find(b=>b.origin===clause).parts.find(p=>p.kind==='and'));
      assert(!merged(mutate(p=>p.kind==='witness')).witnessScope);
      const fields=Object.values(forms[lang].nouns);
      fields[1].introduce=' '+fields[0].introduce+' ';
      assert(!render().blocks.some(b=>b.witnessScope));
    }
    forms[lang].nouns={};
    assert(!render().blocks.some(b=>b.witnessScope));
  }
}
exercise('examples/reading/inspection.law','views/inspection','views/inspection.forms.json',payments);
// A dictionary location is not a license. Here both languages have
// exactly the same source rows but only one declares a subject.
const tmp=mkdtempSync(join(tmpdir(),'hereby-words-'));
try {
  const file=join(tmp,'terms');
  writeFileSync(file,readFileSync('views/inspection','utf8')
    .replace(/^(subject [^|]+\| \d+ \| )\d+$/gm,'$1-'));
  exercise('examples/reading/inspection.law',file,'views/inspection.forms.json',{...payments,he:[]});
} finally {
  rmSync(tmp,{recursive:true,force:true});
}
exercise('examples/parts/lost.parts','@','views/lost.forms.json',{
  en:['a person returned the lost item to the recipient, one of its owners.',
      'a person who took possession of the lost item on finding it returned the lost item to the recipient, one of its owners.',
      'a person handed the lost item to the recipient.'],
  he:['אדם השיב את האבידה לידי המקבל, אחד מבעליה.',
      'אדם שמצא ונטל את האבידה השיב את האבידה לידי המקבל, אחד מבעליה.',
      'אדם מסר את האבידה לידי המקבל.']
});
// The witness is slot 1 in the relative and slot 3 in the main clause.
// The heading supplies both parties for one verb and only the recipient for the other.
exercise('examples/contexts/gifts.parts','views/parties,views/delivery,views/order,views/brief-gifts',
  'views/gift.forms.json',{
    en:['a document that is in writing records the undertaking by the donor to the recipient.',
        'a document that is in writing contains a waiver by the donor of the right to withdraw from the undertaking to the recipient.'],
    he:['מסמך שנערך בכתב מעגן את ההתחייבות של הנותן כלפי המקבל.',
        'מסמך שנערך בכתב כולל ויתור של הנותן על רשותו לחזור בו מ־ההתחייבות כלפי המקבל.'],
    short:{
      en:['a document that is in writing records the undertaking.',
          'a document that is in writing contains a waiver by the donor of the right to withdraw from the undertaking.'],
      he:['מסמך שנערך בכתב מעגן את ההתחייבות.',
          'מסמך שנערך בכתב כולל ויתור של הנותן על רשותו לחזור בו מ־ההתחייבות.']
    }
  });
console.log('Subject gaps restored at the same fields and binders across inspection, return and documentation.');
