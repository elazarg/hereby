// Realize a licensed sentence using the book's own predicate phrases.
// Every emitted word inherits a controlled occurrence. A suffix may
// represent several silent arguments, which remain independently bound.
import {provisionPlan} from './provision.mjs';
import {nameParticipant} from './identity.mjs';

const englishProvision={
  opening:text=>text,
  relative:({actor,verb})=>({subject:actor.subject,verb}),
  // With singular "they" the verb itself would need a plural form.
  resume:(noun,other)=>noun.subject==='it' && other.subject && other.subject!=='it'
    ? 'it' : noun.definite,
  predicate:({full,prior},forms)=>{
    const adjective=s=>s.startsWith('is ') && Array.isArray(forms.adjectives) &&
      forms.adjectives.includes(s.slice(3));
    return prior && adjective(prior) && adjective(full) ? full.slice(3) : full;
  }
};
const hebrewProvision={
  // The object in the controlled wording is definite. An indefinite
  // direct object does not take את. With a prefix, join the new noun.
  opening:text=>text.replace(/ את $/,' ').replace(/([בלכמ])־$/,'$1'),
  relative:({verb})=>({verb}),
  resume:noun=>noun.definite,
  predicate:({full})=>full
};

function realizeProvision(projection,plan,head,clause,explicit,forms,grammar,prefix,formSource) {
  if ((plan.head.tail || plan.relation?.tail) && !grammar.split) return;
  const [actor,theme]=plan.participants;
  const one=id=>projection.words(id)[0];
  const text=parts=>parts.map(p=>p.text).join('').trim();
  const intro=text(explicit[0].parts);
  const body=text(explicit[1].parts.slice(1));
  const word=(p,value,options={})=>({...p,text:value,layout:true,expanded:body,formSource,...options});
  const noun=(p,value,antecedent)=>word(p,'‹'+value+'›',{antecedent});
  const silent=p=>({...p,text:'',kind:'implicit',antecedent:''});
  const punctuation=text=>({node:'',kind:'',text});
  const blank=punctuation(' ');
  const opening=head.parts.map(p=>{
    if (p===plan.head.word) return word(p,grammar.opening(p.text),{expanded:intro});
    if (p===plan.head.tail) return word(p,p.text,{expanded:intro});
    const person=plan.participants.find(a=>a.word===p);
    return person ? word(p,'‹'+person.introduce+'›',{expanded:intro,grammar:''}) : p;
  });

  const parts=[clause.parts[0]];
  if (plan.relation) {
    const r=plan.relation;
    const form=grammar.relative({actor,theme,verb:r.relative,cases:r.cases},forms);
    if (!form) return;
    const controller=one(r.id+'.'+r.first), object=one(r.id+'.'+(3-r.first));
    const covers=[];
    function refer(p,spelling,id) {
      if (spelling) parts.push(noun(p,spelling,id),blank);
      else {
        parts.push(silent(p));
        covers.push(p.node);
      }
    }
    parts.push(punctuation(form.before??' '));
    refer(object,form.object,theme.id);
    refer(controller,form.subject,actor.id);
    parts.push(word(r.word,form.verb,{covers}),punctuation(form.after??' '),
      word(one(r.join),prefix,{restriction:true}));
  }
  parts.push(blank);
  const {subject,tree}=plan.conditions;
  const referent=subject===actor.id ? actor : theme;
  const other=referent===actor ? theme : actor;
  let first;
  const start=test=>test.op==='predicate'?test:start(test.left);
  function condition(test,next) {
    if (test.op!=='predicate') {
      if (!condition(test.left,start(test.right))) return false;
      const join=one(test.id);
      parts.push(blank,join,blank);
      return condition(test.right,next);
    }
    const p=one(test.id+'.1'), inherited=p.kind==='implicit';
    const full=test.word.text.trim();
    const end=!next || one(next.id+'.1').kind!=='implicit';
    const verb=grammar.predicate({full,prior:inherited?first:undefined,end},forms);
    if (!verb || inherited&&!first) return false;
    // Preserve the controlled printer's decision to repeat the subject
    // or to inherit it from a particular preceding occurrence.
    if (inherited) {
      parts.push(p,word(test.word,verb,{covers:[p.node]}));
    } else {
      const subject=grammar.resume(referent,other);
      if (!subject) return false;
      first=full;
      parts.push(noun(p,subject,referent.id),blank,word(test.word,verb));
    }
    return true;
  }
  if (!condition(tree)) return;
  parts.push(clause.parts.at(-1));
  return [{...head,parts:opening,attached:!!plan.relation},{...clause,parts}];
}

// Compose before the final checkedLayout pass. Unsupported books keep
// their existing layout. The explicit text is still the recovery target.
export function composeProvisions(projection,blocks,edition,lang,options) {
  const grammar=options.grammar??({en:englishProvision,he:hebrewProvision})[lang];
  const forms=edition.forms?.[lang];
  if (!projection || !grammar) return blocks;
  const {index}=projection, result=blocks.slice();
  const styles=edition.styles[lang], replacements=new Map(styles.versions['']);
  const explicit=i=>replacements.has(i)?styles.blocks[replacements.get(i)]:edition[lang][i];
  index.paragraphs.forEach(({head},i)=>{
    if (!head) return;
    const fixed=nameParticipant(projection,head,projection.blocks[i],projection.blocks[i+1],styles.dictionary);
    if (fixed) {
      options.available?.();
      if (options.shorten) [result[i],result[i+1]]=fixed;
      return;
    }
    const plan=provisionPlan(projection,head,styles.dictionary,forms);
    if (!plan) return;
    const sentence=realizeProvision(projection,plan,projection.blocks[i],
      projection.blocks[i+1],[explicit(i),explicit(i+1)],forms,grammar,options.prefix,edition.formsSource);
    if (!sentence) return;
    options.available?.();
    if (options.shorten) [result[i],result[i+1]]=sentence;
  });
  return result;
}
