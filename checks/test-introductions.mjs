// A game with no documents or provisions. The answer changes if the
// target and legality tests are allowed to pick different events.
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {readingIndex} from '../views/reading.mjs';
import {linkProjection,checkedLayout} from '../views/wording.mjs';
import {composeProvisions} from '../views/realization.mjs';

const base='checks/fixtures/reading/archery';
const law=(cmd,...args)=>execFileSync('.lake/build/bin/law',[cmd,base+'.law',...args],{encoding:'utf8'}).trim();
for(const [query,answer] of [['scores(Alex)','never'],['point(Alex)','never'],['practice(Alex)','always'],
    ['award(ribbon,heats,Alex)','always'],['award(medal,heats,Alex)','never']])
  assert.equal(law('ask',query),answer,query);

for(const lang of ['he','en']){
  const doc=JSON.parse(law('inspect',lang,base+'.terms','--styles','--structure'));
  const index=readingIndex(doc.structure),he=lang==='he';
  const style={subjects:Object.fromEntries(doc.subjects),dictionary:Object.fromEntries(doc.dictionary),versions:{'':[]}};
  const frame={verb:he?'מקבל':'receives'};
  const forms={
    topics:{qualifies:'round',two_routes:'round'},
    events:{fired:{event:'shot',actor:'player',verb:he?'ירה':'shot'}},
    adjuncts:he?{'כוונה לעבר':'לעבר'}:{'was aimed at':'at'},
    nouns:he?{'הירייה':{introduce:'ירייה',resume:'ירייה זו'}}:
      {'the shot':{introduce:'a shot',resume:'that shot'}},
    classifiers:['winner'],
    predications:{award:{subject:'player',context:'round',object:'prize',
      title:he?'פרסים':'Prizes',frames:{heats:frame,final:frame}}}
  };
  const edition={structure:doc.structure,[lang]:doc.blocks,styles:{[lang]:style},forms:{[lang]:forms}};
  for(const [,patches] of doc.variants){
    const blocks=doc.blocks.slice();
    for(const [i,block] of patches)blocks[i]=block;
    const links=linkProjection(index,blocks,doc.mentions);
    const print=(change=()=>{},options={})=>{
      const e=structuredClone(edition);
      change(e.forms[lang],e.styles[lang]);
      const rendered=composeProvisions(links,blocks,e,lang,{shorten:true,...options});
      const layout=checkedLayout(links,rendered);
      assert.equal(layout.restored.size,0);
      return layout;
    };
    const result=print();
    const text=b=>b.parts.slice(1).map(p=>p.text+(p.topic?' · ':'')).join('').replace(/[‹›]/g,'').trim();
    const event=he?'הקשת ירה לעבר העיגול או לעבר הריבוע, וירייה זו הייתה חוקית.':
      'the archer shot at the circle or at the square, and that shot was legal.';
    const spoken=result.blocks.filter(b=>b.introduction==='event');
    assert.deepEqual(spoken.map(text),[(he?'הקשת מוכן וכן ':'the archer is ready and ')+event,event]);
    const cases=name=>index.declaration(name).clauses.map(c=>result.blocks.find(b=>b.origin===c.id));
    const topics=name=>cases(name).flatMap(b=>b.parts.filter(p=>p.topic).map(p=>p.code));
    assert.deepEqual(topics('qualifies'),['@heats','@final']);
    assert.deepEqual(topics('two_routes'),[]);
    assert(cases('practice').concat(cases('miss')).every(b=>!b.introduction));
    assert(!print(f=>f.topics.qualifies='player').blocks.some(b=>
      b.origin===index.declaration('qualifies').clauses[0].id&&b.parts.some(p=>p.topic)));
    for(const b of spoken){
      const clause=index.byId.get(b.origin);
      const [binder]=clause.witnesses.length?clause.witnesses:clause.body.binders;
      const verb=b.parts.find(p=>p.binds);
      assert.equal(verb.binds,binder.id);
      assert(result.meaning(verb).includes(binder));
      assert.equal(b.parts.filter(p=>p.kind==='or').length,1);
      assert.equal(b.parts.find(p=>p.kind==='role'&&p.antecedent).antecedent,binder.id);
      for(const arg of index.uses(binder.id))assert(result.words(arg.id).some(p=>p.text.trim()));
      assert(!result.silent.has(b));
    }
    const [first,second]=result.blocks.filter(b=>b.parts.some(p=>p.resultSlots));
    assert.equal(text(first),he?'מוקדמות · מנצח מקבל סרט.':'qualifying round · A winner receives a ribbon.');
    assert.equal(text(second),he?'גמר · מנצח מקבל מדליה.':'final · A winner receives a medal.');
    for(const b of [first,second]){
      const assertion=b.parts.find(p=>p.resultSlots);
      assert(result.meaning(assertion).includes(index.declaration('award')));
      assert.deepEqual(assertion.resultSlots.map(id=>index.byId.get(id).sort),['Prize','Stage','Archer']);
      assert(!result.silent.has(b));
    }
    // One misdeclared field or unsupported case blocks the entire definition.
    for(const change of [f=>delete f.predications.award.frames.final,
        f=>f.predications.award.context='player',f=>f.classifiers=[]])
      assert(!print(change).blocks.some(b=>b.attached));
    for(const change of [f=>f.events.fired.actor='shot',f=>delete f.adjuncts,
        f=>f.nouns={},(_,s)=>delete s.subjects.fired,(_,s)=>delete s.subjects.aimed,
        (_,s)=>delete s.subjects.legal,(_,s)=>s.dictionary.fired.key='fired'])
      assert(!print(change).blocks.some(b=>b.introduction==='event'));
    for(const options of [{shorten:false},{coordinate:false}])
      assert(!print(undefined,options).blocks.some(b=>b.introduction||b.attached));
    const bad=structuredClone(result.blocks);
    const forged=bad.find(b=>b.introduction==='event').parts.find(p=>p.binds);
    forged.binds=index.declaration('practice').clauses[0].witnesses[0].id;
    assert.throws(()=>checkedLayout(links,bad),/Invalid introduction/);
  }
}
console.log('Shared shots, distinct shots and round-dependent awards checked in both languages.');
