// Realize a licensed sentence using the book's own predicate phrases.
// Every emitted word inherits a controlled occurrence. A suffix may
// represent several silent arguments, which remain independently bound.
import {provisionPlan} from './provision.mjs';
import {nameParticipant} from './identity.mjs';

const englishProvision={
  opening:text=>text,
  relative:(person,verb)=>({subject:person.subject,verb}),
  // With singular "they" the verb itself would need a plural form.
  resume:(noun,other)=>noun.subject==='it' && other.subject && other.subject!=='it'
    ? 'it' : noun.definite,
  coordinate:(first,next,forms)=>{
    const adjective=s=>s.startsWith('is ') && Array.isArray(forms.adjectives) &&
      forms.adjectives.includes(s.slice(3));
    return adjective(first)&&adjective(next) ? next.slice(3) : next;
  }
};
const hebrewProvision={
  // The object in the controlled wording is definite. An indefinite
  // direct object does not take את. With a prefix, join the new noun.
  opening:text=>text.replace(/ את $/,' ').replace(/([בלכמ])־$/,'$1'),
  relative:(_,verb)=>({verb}),
  resume:noun=>noun.definite,
  coordinate:(_,next)=>next
};

function realizeProvision(projection,plan,head,clause,explicit,forms,grammar,prefix,formSource) {
  const [actor,theme]=plan.participants;
  const one=id=>projection.words(id)[0];
  const text=parts=>parts.map(p=>p.text).join('').trim();
  const intro=text(explicit[0].parts);
  const body=text(explicit[1].parts.slice(1));
  const word=(p,value,options={})=>({...p,text:value,layout:true,expanded:body,formSource,...options});
  const noun=(p,value,antecedent)=>word(p,'‹'+value+'›',{antecedent});
  const silent=p=>({...p,text:'',kind:'implicit',antecedent:''});
  const blank={node:'',kind:'',text:' '};
  const opening=head.parts.map(p=>{
    if (p===plan.head.word) return word(p,grammar.opening(p.text),{expanded:intro});
    const person=plan.participants.find(a=>a.word===p);
    return person ? word(p,'‹'+person.introduce+'›',{expanded:intro,grammar:''}) : p;
  });

  const parts=[clause.parts[0],blank];
  if (plan.relation) {
    const r=plan.relation, form=grammar.relative(actor,r.relative);
    const controller=one(r.id+'.'+r.first), object=one(r.id+'.'+(3-r.first));
    const covers=[object.node];
    if (form.subject) parts.push(noun(controller,form.subject,actor.id),blank);
    else {
      parts.push(silent(controller));
      covers.push(controller.node);
    }
    parts.push(silent(object),word(r.word,form.verb,{covers}),blank,
      word(one(r.join),prefix,{restriction:true}),blank);
  }
  const {subject,tree}=plan.conditions;
  const referent=subject===actor.id ? actor : theme;
  const other=referent===actor ? theme : actor;
  let first;
  function condition(test) {
    if (test.op!=='predicate') {
      condition(test.left);
      const join=one(test.id);
      parts.push(blank,join,blank);
      condition(test.right);
      return;
    }
    const p=one(test.id+'.1');
    let verb=test.word.text.trim();
    // Preserve the controlled printer's decision to repeat the subject
    // or to inherit it from a particular preceding occurrence.
    if (p.kind==='implicit') {
      verb=grammar.coordinate(first,verb,forms);
      parts.push(p,word(test.word,verb,{covers:[p.node]}));
    } else {
      first=verb;
      parts.push(noun(p,grammar.resume(referent,other),referent.id),blank,word(test.word,verb));
    }
  }
  condition(tree);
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
    options.available?.();
    if (!options.shorten) return;
    [result[i],result[i+1]]=realizeProvision(projection,plan,projection.blocks[i],
      projection.blocks[i+1],[explicit(i),explicit(i+1)],forms,grammar,options.prefix,edition.formsSource);
  });
  return result;
}
