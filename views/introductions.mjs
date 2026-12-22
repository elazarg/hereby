// Introduce an existential variable where it first participates in a
// positive assertion. The binder is in the syntax even if its first
// realization is a verb. Never pull it out of a choice or a negative.
import {lexicalEntry,lexicalForm} from './provision.mjs';
import {conjuncts} from './reading.mjs';
import {fixedField} from './classification.mjs';

function assertionChain({index},clause,caption){
  let binders=clause.witnesses,root=clause.body,marker=clause.id+'.w';
  const child=(x,key)=>index.byId.get(x.id+'.'+key);
  if(!binders.length && root.op==='some'){
    binders=root.binders;
    marker=root.id;
    root=child(root,'r');
  }
  if(!binders.length&&!caption)return;
  const steps=conjuncts(index,root);
  if(caption){
    if(steps.length<2||steps.shift().node!==caption.test)return;
    steps[0].join=undefined;
  }
  for(const step of steps){
    const {node}=step;
    step.calls=node.op==='or'?[child(node,'l'),child(node,'r')]:[node];
    if(step.calls.some(c=>c.op!=='call'))return;
  }
  return {binders,marker,steps};
}

// The printer can leave heading fields unspoken. It cannot supply a
// missing actor or event. Each overt argument must survive the rewrite.
function namedCall(projection,block,style,call){
  const {dictionary}=style,entry=lexicalEntry(dictionary,call.name);
  if(!entry?.key?.includes('('))return;
  const nodes=new Set([call.id,...call.args.map(a=>a.id)]);
  const words=block.parts.filter(p=>nodes.has(p.node));
  const inherited=words.filter(p=>p.kind==='implicit'&&!p.antecedent);
  if(inherited.some((p,i)=>{
    const a=call.args[p.slot-1],b=projection.index.byId.get(p.target);
    return p!==words[i]||b?.scope!=='head'||a?.target!==b.id||a.field!==b.name;
  }))return;
  const keys=[call.name],short='short '+call.name;
  if(inherited.length){
    if(!lexicalEntry(dictionary,short)||!words.some(p=>p.change?.keys?.includes(short)))return;
    keys.push(short);
  }
  return {inherited,spoken:words.slice(inherited.length),keys};
}

function eventFrame(projection,block,style,forms,binder,call,types){
  const spec=lexicalEntry(forms.events,call.name);
  if(!lexicalForm(spec?.verb))return;
  const actor=call.args.find(x=>x.field===spec.actor);
  const event=call.args.find(x=>x.field===spec.event);
  if(!actor||!event||actor.op!=='role'||event.target!==binder.id||
     lexicalEntry(style.subjects,call.name)!==event.slot||
     actor.target===event.target||actor.sort!==actor.expected||event.sort!==event.expected||
     types.comparable(actor.sort,event.sort))return;
  const frame=namedCall(projection,block,style,call);
  if(!frame)return;
  const roles=frame.spoken.filter(p=>p.node!==call.id);
  if(roles.length!==2||roles.some(p=>p.kind!=='role'))return;
  const who=roles.find(p=>p.node===actor.id),what=roles.find(p=>p.node===event.id);
  if(who&&what)return {...frame,who,what,verb:spec.verb};
}

// Only a grammatical subject coindexed with this event can disappear
// from an adjunct. If two alternatives attach, both must use the same
// preposition. Their disjunction is still a distinct visible operator.
function adjunct(projection,block,style,forms,binder,call){
  const frame=namedCall(projection,block,style,call);
  if(!frame)return;
  const [term,verb,...tail]=frame.spoken;
  if(term?.target!==binder.id||verb?.node!==call.id||
     lexicalEntry(style.subjects,call.name)!==term.slot||
     !tail.some(p=>p.kind==='role'||p.kind==='value')||
     tail.some(p=>p.target===binder.id||p.kind==='implicit'))return;
  const phrase=verb.text.trimStart();
  const matches=Object.entries(forms.adjuncts??{}).filter(([from,to])=>
    lexicalForm(from)&&lexicalForm(to)&&(phrase===from||phrase.startsWith(from+' ')));
  if(matches.length!==1)return;
  const [[from,prep]]=matches;
  return {...frame,term,verb,tail,prep,text:prep+phrase.slice(from.length)};
}

export function eventSentence(context,clause,i){
  const {projection,explicit,style,forms,grammar,formSource,types}=context;
  const block=projection.blocks[i];
  if(!types||!forms?.events||!grammar.eventJoin||block.parts.some(p=>p.mention))return;
  const chain=assertionChain(projection,clause);
  if(chain?.binders.length!==1)return;
  const {steps,binders:[binder],marker}=chain;
  if(steps.some(s=>s.calls.some(c=>c.args.some(a=>
      a.target!==binder.id&&types.comparable(a.sort,binder.sort)))))return;
  const one=id=>projection.words(id)[0];
  const mentions=call=>call.args.some(a=>a.target===binder.id);
  const first=steps.findIndex(step=>step.calls.some(mentions));
  if(first<0||steps[first].calls.length!==1)return;
  const call=steps[first].node;
  const event=eventFrame(projection,block,style,forms,binder,call,types);
  if(!event)return;
  const name=projection.words(binder.id).find(p=>p.node===binder.id);
  if(!name)return;
  const noun=lexicalEntry(forms.nouns,name.text.replace(/^‹|›$/g,''));
  const next=steps[first+1];
  let modifiers;
  if(next?.calls.every(mentions)){
    const group=next.calls.map(c=>adjunct(projection,block,style,forms,binder,c));
    if(group.every(m=>m&&m.prep===group[0].prep))modifiers=group;
  }
  const expanded=explicit(i).parts.slice(1).map(p=>p.text).join('').trim();
  const word=(p,text,options)=>({...p,text,layout:true,expanded,formSource,binding:'eventWitness',...options});
  const silent=p=>({...p,text:'',kind:'implicit',antecedent:binder.id});
  const blank={node:'',kind:'',text:' '};
  const parts=[block.parts[0],blank];
  for(const [i,{join,node,calls}] of steps.entries()){
    if(i===first+1&&modifiers){
      for(const [j,m] of modifiers.entries()){
        if(j)parts.push(blank,one(node.id));
        parts.push(blank,...m.inherited,silent(m.term),word(m.verb,m.text,{
          lexicalKeys:m.keys,covers:j?[m.term.node]:[m.term.node,join.id]}),...m.tail);
      }
      continue;
    }
    if(calls.length!==1)return; // never drop an alternative or its grouping
    const used=mentions(node);
    if(join){
      if(i>first&&used)parts.push(word(one(join.id),grammar.eventJoin));
      else parts.push(blank,one(join.id),blank);
    }
    if(i===first){
      const {who,what,inherited,keys}=event;
      parts.push(...inherited,who,blank,word(one(call.id),event.verb,{
        lexicalKeys:keys,binds:binder.id,covers:[marker,binder.id,what.node]}),silent(what));
      continue;
    }
    const words=block.parts.filter(p=>p.node===node.id||p.node.startsWith(node.id+'.'));
    if(!used){parts.push(...words);continue}
    // Resumption as a new subject requires an unambiguous referent.
    const subject=words.find(p=>p.kind!=='implicit');
    if(!lexicalForm(noun?.resume)||subject?.kind!=='role'||subject.target!==binder.id||
       words.filter(p=>p.target===binder.id).length!==1||
       !namedCall(projection,block,style,node)||
       lexicalEntry(style.subjects,node.name)!==subject.slot)return;
    parts.push(...words.map(p=>p===subject?
      word(p,'‹'+noun.resume+'›',{antecedent:binder.id}):p));
  }
  parts.push(block.parts.at(-1));
  return {...block,parts,introduction:'event'};
}

// Indefinites may occur in any spoken field, including the object of
// a verb. Introduce every binder exactly once and leave all subsequent
// references in place. An alternative or a shared noun needs more care.
export function nounSentence(context,clause,i,caption){
  const {projection,explicit,style,forms,grammar,formSource,types}=context;
  const block=projection.blocks[i];
  if(!types||(!forms?.nouns&&!caption)||!grammar.opening||block.parts.some(p=>p.mention||p.antecedent))return;
  const chain=assertionChain(projection,clause,caption);
  if(!chain||chain.steps.some(s=>s.calls.length!==1))return;
  const {steps,binders,marker}=chain;
  const first=new Map(),names=new Set(),changes=new Map(),body=[];
  const expanded=explicit(i).parts.slice(1).map(p=>p.text).join('').trim();
  const word=(p,text,extra)=>({...p,text,layout:true,expanded,formSource,binding:'witnessScope',...extra});
  const blank={node:'',kind:'',text:' '};
  for(const {node,join} of steps){
    const frame=namedCall(projection,block,style,node);
    if(!frame)return;
    if(join)body.push(blank,projection.words(join.id)[0],blank);
    body.push(...frame.inherited,...frame.spoken);
    for(const [i,p] of frame.spoken.entries()){
      const b=binders.find(x=>x.id===p.target);
      if(!b)continue;
      if(p.kind!=='role'||node.args.filter(a=>a.target===b.id).length!==1||
         node.args[p.slot-1]?.expected!==b.sort)return;
      const introduced=first.get(b.id);
      const name=p.text.replace(/^‹|›$/g,'');
      const noun=lexicalEntry(forms.nouns,name);
      // When the noun itself describes the role established by the
      // action, only the subject planner may substitute its neutral head.
      if(!lexicalForm(noun?.introduce)||noun.subjectHead||
         noun.resume!==undefined&&!lexicalForm(noun.resume))return;
      if(introduced){
        if(p.text!==introduced.text)return;
        const features=noun.resume?'Noun phrase · demonstrative':p.grammar;
        changes.set(p,word(p,'‹'+(noun.resume??name)+'›',{antecedent:introduced.node,grammar:features}));
        continue;
      }
      const key=text=>text.normalize('NFC').trim().toLowerCase().replace(/\s+/gu,' ');
      for(const text of new Set([name,noun.introduce,noun.resume].filter(Boolean).map(key))){
        if(names.has(text))return;
        names.add(text);
      }
      // Do not create an antecedent that might refer to an incumbent
      // participant. Distinct reviewed roles may share a carrier.
      if(steps.some(s=>s.node.args.some(a=>a.target!==b.id&&types.comparable(a.sort,b.sort)&&
         projection.words(a.id).some(q=>q.text===p.text))))return;
      const before=frame.spoken[i-1];
      if(before?.node===node.id){
        const text=grammar.opening(before.text);
        if(!text.trim()&&frame.spoken.filter(q=>q.node===node.id).length<2)return;
        if(text!==before.text)changes.set(before,word(before,text));
      }
      first.set(b.id,p);
      changes.set(p,word(p,'‹'+noun.introduce+'›',{binds:b.id,grammar:'',
        covers:clause.witnesses.length?[b.id]:[b.id,marker]}));
    }
  }
  if(first.size!==binders.length)return;
  const parts=[block.parts[0],blank];
  if(caption){
    const [value]=projection.words(caption.term.id);
    parts.push(word(value,value.text,{topic:true,binding:'caseCondition',
      covers:[caption.test.id,caption.arg.id,caption.join]}));
  }
  parts.push(...body.map(p=>changes.get(p)??p),block.parts.at(-1));
  return {...block,parts,introduction:caption?'case':'noun'};
}

// A field may name the case in a table of alternatives. Lift its initial
// equality into the caption only if all grounds use distinct keys, the
// selector has no other job and every remaining assertion can be printed.
export function captionedGrounds(context,head,at){
  const {projection,style,forms}=context;
  const field=lexicalEntry(forms?.topics,head.name);
  if(!field||head.coverage||head.clauses.length<2||
     !lexicalEntry(style.dictionary,head.name)?.key?.includes('('))return;
  const binder=head.binders.find(b=>b.name===field);
  if(!binder||projection.index.uses(binder.id).length!==head.clauses.length)return;
  const result=[],seen=new Set();
  for(const [i,clause] of head.clauses.entries()){
    const [first,next]=conjuncts(projection.index,clause.body);
    const fixed=fixedField(projection.index,first.node);
    if(!next||fixed?.arg.target!==binder.id||seen.has(fixed.term.name))return;
    seen.add(fixed.term.name);
    const line=nounSentence(context,clause,at+1+i,{...fixed,join:next.join.id});
    if(!line)return;
    result.push(line);
  }
  return result;
}
