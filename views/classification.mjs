// R(k,x,v) if k=K and Class(x) and v=V can be stated as a sentence
// about members of Class, under K. The assignments can occur in either
// order. Use the declared fields, never the order of words or tests.
import {lexicalEntry,lexicalForm} from './provision.mjs';
import {conjuncts} from './reading.mjs';

export function fixedField(index,test) {
  if(test.op!=='equal')return;
  const arg=index.byId.get(test.id+'.1'),term=index.byId.get(test.id+'.2');
  if(arg?.op==='role'&&term?.op==='value'&&arg.sort===term.sort)return {test,arg,term};
}

export function classifiedFields(index,clause) {
  if(clause?.op!=='clause'||clause.witnesses.length)return;
  const head=index.byId.get(clause.id.split('.')[0])?.head;
  if(!head||head.coverage||head.binders.length!==3)return;
  const fields=new Map(),joins=[];
  for(const {node:test,join} of conjuncts(index,clause.body)){
    if(join)joins.push(join.id);
    const fixed=fixedField(index,test);
    const arg=fixed?.arg??test.args?.[0];
    if(arg?.op!=='role'||fields.has(arg.target))return;
    if(!fixed&&(test.op!=='call'||test.args.length!==1||arg.sort!==arg.expected))return;
    fields.set(arg.target,fixed??{test,arg,term:arg});
  }
  if(joins.length!==2)return;
  const ordered=head.binders.map(b=>fields.get(b.id));
  if(ordered.some(f=>!f)||ordered.filter(f=>f.test.op==='call').length!==1)return;
  return {head,joins,slots:ordered.map(f=>f.term.id),
    byName:new Map(ordered.map((f,i)=>[head.binders[i].name,f]))};
}

export function classifiedSentences(context,head,at) {
  const {projection,style,forms,grammar,formSource,explicit}=context;
  const spec=lexicalEntry(forms?.predications,head.name);
  const named=name=>lexicalEntry(style.dictionary,name)?.key?.includes('(');
  if(!spec||!grammar.classNoun||!grammar.start||!named(head.name)||!head.clauses.length||
     !Array.isArray(forms.classifiers)||!lexicalForm(spec.title))return;
  const {context:selector,subject,object}=spec;
  if(new Set([selector,subject,object]).size!==3)return;
  const one=id=>projection.words(id).find(p=>p.node===id);
  const word=one(head.id),start=grammar.start;
  const blocks=projection.blocks;
  const sentences=[],seen=new Set();
  // A caption replaces the selector in the sentence. Every result, the
  // class restriction and the caption keep the controlled wording too.
  function line(i,make){
    const block=blocks[i];
    const expanded=explicit(i).parts.slice(i===at?0:1).map(p=>p.text).join('').trim();
    const phrase=(p,text,extra)=>({...p,text,layout:true,expanded,formSource,...extra});
    const parts=[block.parts[0],...make(phrase),block.parts.at(-1)];
    sentences.push({...block,parts,attached:true});
  }
  if(!word||blocks[at].parts.some(p=>p.mention))return;
  line(at,phrase=>[phrase(word,spec.title,{lexicalKeys:[head.name],covers:head.binders.map(b=>b.id)})]);
  for(const [i,clause] of head.clauses.entries()){
    const shape=classifiedFields(projection.index,clause);
    if(!shape)return;
    const {byName,slots,joins}=shape;
    const key=byName.get(selector),test=byName.get(subject),out=byName.get(object);
    if(key?.term.op!=='value'||out?.term.op!=='value'||test?.test.op!=='call'||
       seen.has(key.term.name)||!forms.classifiers.includes(test.test.name)||!named(test.test.name))return;
    seen.add(key.term.name);
    const frame=lexicalEntry(spec.frames,key.term.name);
    if(!lexicalForm(frame?.verb)||frame.prefix!==undefined&&!lexicalForm(frame.prefix))return;
    const block=blocks[at+i+1];
    if(block.origin!==clause.id||block.parts.some(p=>p.mention||p.kind==='implicit'))return;
    const call=one(test.test.id),arg=one(test.arg.id),value=one(key.term.id);
    if(!call||!arg||block.parts[block.parts.indexOf(arg)+1]!==call||projection.words(call.node).length!==1)return;
    const noun=grammar.classNoun(call.text);
    if(!lexicalForm(noun))return;
    line(at+i+1,phrase=>{
      const parts=[phrase(value,value.text,{topic:true,citation:spec.citation===true,binding:'caseCondition',
        covers:[key.arg.id,key.test.id]})];
      // An optional nominal prefix describes the selected value, never
      // another participant or an additional condition.
      if(frame.prefix)parts.push(phrase(value,start(frame.prefix),{lexicalKeys:[head.name]}));
      parts.push(phrase(call,frame.prefix?noun:start(noun),{lexicalKeys:[test.test.name],
        binding:'classification',covers:[arg.node]}));
      parts.push(phrase(word,' '+frame.verb+' ',{node:joins[0],lexicalKeys:[head.name],
        covers:[joins[1]],resultSlots:slots}));
      const result=one(out.term.id);
      parts.push(phrase(result,result.text,{covers:[out.arg.id,out.test.id]}));
      return parts;
    });
  }
  return sentences;
}
