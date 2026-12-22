// Realize a licensed sentence using the book's own predicate phrases.
// Every emitted word inherits a controlled occurrence. A suffix may
// represent several silent arguments, which remain independently bound.
import {lexicalEntry,lexicalForm,provisionPlan} from './provision.mjs';
import {distinctIntroductions,subjectPlan} from './subjects.mjs';
import {declarations} from './declarations.mjs';
import {adjacentMentions,nameParticipant} from './identity.mjs';
import {eventSentence,nounSentence,captionedGrounds} from './introductions.mjs';
import {classifiedSentences} from './classification.mjs';

const englishProvision={
  classNoun:phrase=>phrase.match(/^ is (an? .+)$/u)?.[1],
  start:s=>s[0].toUpperCase()+s.slice(1),
  demonstrative:(name,plain,features,competes)=>{
    const noun=plain.replace(/^an? /,'');
    if (features==='Noun phrase · singular definite' && noun!==plain && name==='the '+noun && !competes(noun))
      return 'that '+noun;
  },
  joinSubjects:' and ', relativeSubject:word=>' '+word+' ', eventJoin:', and ',
  witnesses:n=>n===1?'there is ':'there are ',
  exists:'there is ', such:' such that ', all:'all of the following hold —',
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
  classNoun:phrase=>phrase.match(/^ (?:היא|הוא) (.+)$/u)?.[1],
  start:s=>s,
  demonstrative:(name,plain,features,competes)=>{
    if (name!=='ה'+plain || plain.includes(' ') || competes(plain) || competes(name)) return;
    if (features==='Noun phrase · feminine singular definite') return plain+' זו';
    if (features==='Noun phrase · masculine singular definite') return plain+' זה';
  },
  joinSubjects:' ו', relativeSubject:word=>' '+word, eventJoin:', ו',
  witnesses:()=> 'יש ',
  exists:'יש ', such:' כך ש', all:'מתקיימים כל התנאים הבאים —',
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

// A declared grammatical subject can fill a gap in a relative and then
// in the main predicate. Only the subject moves. Keep every other field
// in its checked display position, including fields before it in the law.
function realizeSubjects(projection,clause,block,explicit,style,forms,grammar,formSource,types,full) {
  if (!forms?.nouns || !types || !grammar.relativeSubject || block.parts.some(p=>p.mention)) return;
  const {dictionary,subjects}=style;
  const {index}=projection;
  function resolve(node,path) {
    const call=index.byId.get(clause.body.id+path);
    if (call?.node!==node || !lexicalEntry(dictionary,'subject '+call.name) ||
        !lexicalEntry(dictionary,call.name)?.key?.includes('(')) return;
    const fields=new Set([call.id,...call.args.map(x=>x.id)]);
    // The controlled printer puts inherited fields before the spoken
    // phrase. Their slots can occur on either side of the subject.
    const pieces=block.parts.filter(p=>fields.has(p.node));
    const hidden=pieces.filter(p=>p.kind==='implicit' && !p.antecedent);
    const short='short '+call.name;
    if (hidden.some((p,i)=>{
      const field=call.args[p.slot-1], binder=index.byId.get(p.target);
      return pieces[i]!==p || binder?.scope!=='head' || field?.id!==p.node ||
        field.target!==p.target || field.field!==binder.name;
    })) return;
    const [subject,verb,...rest]=pieces.slice(hidden.length);
    if (subject?.kind!=='role' && subject?.kind!=='implicit' || verb?.node!==call.id ||
        !verb.text.trim() || !verb.pattern.startsWith('$'+subject.slot+' ') ||
        rest.some(p=>p.kind==='implicit')) return;
    if (!!hidden.length!==!!verb.change?.rules?.includes('headings')) return;
    if (hidden.length && (!lexicalEntry(dictionary,short) || !verb.change?.keys?.includes(short))) return;
    const position=subject.slot-1;
    if (lexicalEntry(subjects,call.name)!==subject.slot ||
        call.args[position]?.id!==subject.node) return;
    const {roles}=index.byId.get(call.target);
    if (roles.some(([,sort])=>types.carrier(sort)===null)) return;
    return {position,roles,hidden,subject,verb,rest,lexicalKeys:[call.name,'subject '+call.name]};
  }
  const plan=subjectPlan(clause.node,resolve,types.comparable);
  if (!plan) return;
  const [a,b]=plan.groups;
  const independent=b && a.field[1]===b.field[1];
  const expanded=explicit.parts.slice(1).map(p=>p.text).join('').trim();
  const word=(p,text,extra={})=>({...p,text,layout:true,expanded,formSource,...extra});
  const parts=[block.parts[0]], names=[], rows=[], dot=block.parts.at(-1);
  const blank={node:'',kind:'',text:' '};
  const join=(path,text,binding)=>word(projection.words(clause.body.id+path)[0],text,{binding});
  for (const [i,group] of plan.groups.entries()) {
    const witness=plan.kind==='witness';
    const quantifier=witness?clause.id+'.w':clause.body.id+group.path.slice(0,-2);
    const id=witness?clause.witnesses[0].id:quantifier+'.l';
    const binder=block.parts.find(p=>p.node===id);
    if (binder?.kind!=='role' || group.main.frame.subject.target!==id ||
        group.relative && group.relative.frame.subject.target!==id) return;
    const name=binder.text.replace(/^‹|›$/g,'');
    const noun=lexicalEntry(forms.nouns,name);
    // The noun that directly governs a verb can be more general than
    // the introduction needed to resume a role by its definite name.
    // "A person handed…" works. "A person … the sender handed…" does not.
    const introduction=full?noun?.introduce:(noun?.subjectHead??noun?.introduce);
    if (!lexicalForm(introduction) || group.relative && !lexicalForm(noun.relative)) return;
    names.push(introduction);
    const binding=group.relative?'commonSubject':independent?'independentSubjects':'oneSubject';
    // In the longer reading the list is inside the binder when the
    // individual must be shared, outside when the two choices are free.
    // Every use, including the grammatical subject, stays visible.
    if (full) {
      if (group.main.frame.subject.kind==='implicit'||group.relative?.frame.subject.kind==='implicit') return;
      const complete=({frame:f})=>[...f.hidden,f.subject,f.verb,...f.rest,dot];
      const marker=block.parts.find(p=>p.node===quantifier);
      const where=witness?marker:block.parts.find(p=>p.node===quantifier&&p.kind==='where');
      if (!marker||!where) return;
      const start=[word(marker,grammar.exists,{binding}),
        word(binder,'‹'+introduction+'›',{grammar:'',binding}),word(where,grammar.such,{binding})];
      if (group.relative) rows.push({kind:'and',parts:[...start,join(group.path,grammar.all,binding)],
        items:[{parts:complete(group.relative)},{parts:complete(group.main)}]});
      else rows.push({parts:[...start,...complete(group.main)]});
      continue;
    }
    // Repeating an indefinite noun in one sentence can still suggest
    // a single participant. Give each same-sort introduction its own row.
    const line=independent?[]:parts;
    if (!independent) line.push(i?join('',grammar.joinSubjects):blank);
    line.push(word(binder,'‹'+introduction+'›',{grammar:'',covers:[quantifier],binding}));
    const predicate=({hidden,subject,verb,rest,lexicalKeys})=>{
      line.push(...hidden,{...subject,text:'',kind:'implicit',antecedent:id},
        word(verb,verb.text.trimStart(),{covers:[subject.node],binding,lexicalKeys}),...rest);
    };
    if (group.relative) {
      line.push(join(group.path,grammar.relativeSubject(noun.relative),binding));
      predicate(group.relative.frame);
    }
    line.push(blank);
    predicate(group.main.frame);
    if (independent) rows.push({parts:[...line,dot]});
  }
  if (!distinctIntroductions(plan.groups,names)) return;
  if (rows.length) {
    const list=rows.length===1?rows[0]:{kind:'and',parts:[
      join('',grammar.all,independent?'independentSubjects':undefined)],items:rows};
    list.parts.unshift(block.parts[0],blank);
    const flatten=r=>r.parts.concat(r.items?.flatMap(flatten)??[]);
    return {...block,rows:list,parts:flatten(list),introduced:true};
  }
  parts.push(dot);
  return {...block,parts,introduced:true};
}

// A witness may be a date, amount, recipient or other non-subject. The
// quantifier still scopes over the whole clause. Introduce the binder
// once, leaving every subsequent occurrence and every operator in place.
function introduceWitnesses(clause,block,original,explicit,forms,grammar,formSource) {
  const {witnesses,id}=clause;
  if (!forms?.nouns || !grammar.witnesses || !witnesses.length ||
      witnesses.length>2 || block.rows || block.introduced) return;
  const {parts}=block;
  const marker=parts.find(p=>p.kind==='witness'&&p.node===id+'.w');
  if (!marker || parts[0]?.kind!=='label') return;
  const labels=witnesses.map(w=>parts.find(p=>p.node===w.id&&p.kind==='role'));
  if (labels.some(p=>!p)) return;
  const names=labels.map(p=>lexicalEntry(forms.nouns,p.text.replace(/^‹|›$/g,''))?.introduce);
  // Two roles can range over the same domain. They still need different
  // expressions here, even when the eventual values happen to coincide.
  if (!names.every(lexicalForm) ||
      new Set(names.map(s=>s.normalize('NFC').toLowerCase().trim().replace(/\s+/gu,' '))).size!==names.length) return;
  const from=parts.indexOf(labels.at(-1))+1;
  // Layout may already have shortened an equality in the body. Compose
  // with that work only when the entire introduction is still intact.
  const prefix=parts.slice(0,from+2);
  if (prefix.some((p,i)=>p!==original.parts[i]) || parts[from]?.text!==',' ||
      parts[from+1]?.text!==' ' || labels.some(p=>!parts.slice(from).some(q=>q.target===p.node))) return;
  const expanded=explicit.parts.slice(1).map(p=>p.text).join('').trim();
  const word=(p,text)=>({...p,text,expanded,layout:true,formSource,binding:'witnessScope'});
  const intro=[parts[0],parts[1],word(marker,grammar.witnesses(labels.length))];
  for (const [i,p] of labels.entries()) {
    if (i) intro.push(word(marker,grammar.joinSubjects));
    intro.push(word(p,'‹'+names[i]+'›'));
  }
  intro.push(word(marker,grammar.such));
  return {...block,parts:[...intro,...parts.slice(from+2)],witnessScope:true};
}

// A demonstrative keeps the noun. It never licenses a bare pronoun or
// the omission of some other argument. Its article can differ from the
// definite form, especially after a Hebrew preposition.
function pointBack(pairs,block,explicit,forms,grammar,formSource) {
  const choices=[];
  const tokens=s=>' '+s.normalize('NFC').toLowerCase().replace(/[^\p{L}\p{M}\p{N}]+/gu,' ').trim()+' ';
  for (const {prior,p,literals} of pairs) {
    const name=p.text.replace(/^‹|›$/g,'');
    const noun=lexicalEntry(forms.nouns,name);
    if (noun?.demonstrative!==true || !lexicalForm(noun.introduce)) continue;
    // A literal such as “another notice” vetoes a reference even if
    // there is only one formal notice. Text can never establish identity.
    const competes=word=>literals.some(w=>tokens(w.text).includes(tokens(word)));
    const form=grammar.demonstrative(name,noun.introduce,p.grammar,competes);
    if (lexicalForm(form) && !choices.some(x=>x.p.target===p.target)) choices.push({prior,p,form});
  }
  if (choices.length!==1) return;
  const [{prior,p,form}]=choices;
  const expanded=explicit.parts.slice(1).map(w=>w.text).join('').trim();
  const word={...p,text:'‹'+form+'›',grammar:p.grammar.replace(/ definite$/,' demonstrative'),
    antecedent:prior.node,expanded,layout:true,formSource};
  return {...block,parts:block.parts.map(w=>w===p?word:w)};
}

// Compose before the final checkedLayout pass. Unsupported books keep
// their existing layout. The explicit text is still the recovery target.
export function composeProvisions(projection,blocks,edition,lang,options) {
  const grammar=options.grammar??({en:englishProvision,he:hebrewProvision})[lang];
  const forms=edition.forms?.[lang];
  if (!projection || !grammar) return blocks;
  const {index}=projection, result=blocks.slice();
  const types=edition.structure && declarations(edition.structure);
  const styles=edition.styles[lang], replacements=new Map(styles.versions['']);
  const explicit=i=>replacements.has(i)?styles.blocks[replacements.get(i)]:edition[lang][i];
  const full=options.coordinate===false;
  const context={projection,style:styles,forms,grammar,formSource:edition.formsSource,types,explicit};
  let rule;
  index.paragraphs.forEach((paragraph,i)=>{
    const {head}=paragraph;
    if (head) rule=head;
    if (paragraph.op==='clause') {
      if(result[i].attached||result[i].introduction)return;
      const sentence=(!full&&eventSentence(context,paragraph,i))||
        realizeSubjects(projection,paragraph,projection.blocks[i],explicit(i),
          styles,forms,grammar,edition.formsSource,types,full)||
        (!full&&nounSentence(context,paragraph,i));
      if (sentence) {
        if (!full) options.available?.();
        if (full || options.shorten) result[i]=sentence;
      }
      if (!sentence)
        result[i]=introduceWitnesses(paragraph,result[i],projection.blocks[i],explicit(i),
          forms,grammar,edition.formsSource)??result[i];
      if (forms?.nouns && grammar.demonstrative && result[i]===projection.blocks[i] &&
          !result[i].parts.some(p=>p.mention)) {
        const pairs=adjacentMentions(projection,rule,paragraph,types,styles.dictionary);
        const named=pointBack(pairs,result[i],explicit(i),forms,grammar,edition.formsSource);
        if (named) {
          options.available?.();
          if (options.shorten) result[i]=named;
        }
      }
      return;
    }
    if (!head || full) return;
    const statements=classifiedSentences(context,head,i);
    if(statements){
      options.available?.();
      if(options.shorten)statements.forEach((b,j)=>result[i+j]=b);
      return;
    }
    const cases=captionedGrounds(context,head,i);
    if(cases){
      options.available?.();
      if(options.shorten)cases.forEach((b,j)=>result[i+1+j]=b);
      return;
    }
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
