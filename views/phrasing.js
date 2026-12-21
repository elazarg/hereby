// A presentation pass over occurrence IDs from the checked printer. Each
// emitted phrase keeps the operator or predicate it came from. Decline an
// idiom unless the structure matches and the locale has the required forms.
function covering(p,...absorbed){
  return absorbed.length?{...p,covers:[...p.covers??[],...absorbed.map(q=>q.node)]}:p;
}

// H(x, v) <- G(x) and F(x, v) can be printed as "H of x ... if G, F of x".
// A constant can supply the value too. Require mutually exclusive cases
// before printing one result per case, and check the entire definition.
function valueClauses(blocks,lang,edition){
  const grammar=locales[lang].quantity;
  if(!grammar||!byId('typeset').checked)return blocks;
  const result=blocks.slice();
  function nominal(parts,id,role){
    const last=parts.at(-1),verb=parts.at(-2);
    if(last?.kind!=='role'||last.target!==role||verb?.node!==id||
      !['rule','input'].includes(verb.kind)||verb.code.startsWith('not ')||verb.mention||
      !verb.text.endsWith(grammar.copula)||parts.some(p=>p.kind==='implicit'||p.kind==='neg')||
      parts.filter(p=>p.target===role).length!==1)return;
    const text=verb.text.slice(0,-grammar.copula.length);
    const terms=parts.slice(0,-2);
    if(text)terms.push({...verb,text});
    if(terms.some(p=>p.node===id))return terms.map(p=>p.node===id?covering(p,last):p);
  }
  const plain=text=>({node:'',kind:'',text});
  function assignment(test){
    if(test.kind!=='same'||test.pieces.length!==3)return;
    const [x,v]=test.args;
    if(x.kind==='role'&&x.p.kind==='role'&&v.kind==='value'&&x.sort===v.sort&&
       test.pieces[0]===x.p&&test.pieces[2]===v.p)return {x:x.p,v:v.p};
  }
  function clause(block,role,single,cases){
    const {parts}=block;
    const tree=projectionTree(block,edition);
    if(tree?.body.kind!=='and'||tree.intro||parts.filter(p=>p.target===role).length!==1)return;
    const {l,r,p}=tree.body;
    let guard,value;
    if(r.kind==='call'){
      guard=conditionAtom(l,lang);
      value=nominal(r.pieces,r.p.node,role);
    }else{
      // H(k, x, v) <- k = K and P(x) and v = V. The output role
      // cannot also select a branch or occur in its prerequisite.
      const out=assignment(r);
      if(out?.x.target!==role||l.kind!=='and'||l.r.kind!=='call'||l.r.negative)return;
      const key=assignment(l.l);
      if(!key||key.x.target===role||!identityVerb(l.l,lang))return;
      cases.push(key);
      guard=[...conditionAtom(l.l,lang),plain(' '),l.p,plain(' '),...l.r.pieces];
      value=[covering(out.v,r.p,out.x)];
    }
    if(!guard||!value)return;
    const intro={...p,text:t('prefix',lang)+' '};
    const body=single?[...value,plain(', '),intro,...guard]:[intro,...guard,plain(' — '),...value];
    return [parts[0],plain(' '),...body,parts.at(-1)];
  }
  for(const [i,head] of blocks.entries()){
    if(head.kind!=='heading')continue;
    const role=head.parts.at(-2).node;
    const noun=nominal(head.parts.slice(1,-1),head.origin+'.head',role);
    if(!noun)continue;
    const forms=[[head.parts[0],...noun,head.parts.at(-1)]],cases=[];
    const belongs=b=>b?.origin.startsWith(head.origin+'.');
    const single=!belongs(blocks[i+2]);
    for(let j=i+1;belongs(blocks[j]);j++){
      forms.push(blocks[j].kind==='clause'&&clause(blocks[j],role,single,cases));
    }
    if(forms.length<2||forms.some(p=>!p))continue;
    if(cases.length&&(cases.length!==forms.length-1||
       cases.some(k=>k.x.target!==cases[0].x.target)||
       new Set(cases.map(k=>k.v.code)).size!==cases.length))continue;
    forms.forEach((parts,j)=>{
      const block=blocks[i+j];
      const expanded=block.parts.slice(j?1:0).map(p=>p.text).join('').trim();
      const ending=single?grammar.copula.trim():t('valueIntro',lang);
      result[i+j]={...block,valueHead:j===0?ending:null,parts:parts.map(p=>p.node?{...p,expanded}:p)};
    });
  }
  return result;
}

// The printer has already chosen the subject and its grammatical features.
// For two descriptions, "the applicant is the filer" asserts identity
// only when both are definite. Keep equality explicit for bare variables.
function identityVerb(t,lang){
  if(t.kind!=='same')return;
  const [a,b]=t.args;
  if(a.kind!=='role'||t.pieces.length!==3||t.pieces[0]!==a.p||t.pieces[2]!==b.p)return;
  if(b.kind==='role'){
    const carrier=arg=>arg.p.typing?.match(/^role \S+ = (\S+)$/)?.[1];
    if(a.p.target===b.p.target||!carrier(a)||carrier(a)!==carrier(b)||
       ![a,b].every(arg=>arg.p.grammar?.endsWith(' singular definite')))return;
  }else if(b.kind!=='value')return;
  return locales[lang].identity?.get(a.p.grammar);
}

// The explicit negative includes the printer's grouping punctuation.
function conditionAtom(t,lang,emit=(p,text)=>({...p,text})){
  const verb=identityVerb(t,lang);
  if(verb)return [t.args[0].p,emit(t.p,' '+verb+' '),t.args[1].p];
  if(['call','same','different'].includes(t.kind))return t.pieces;
  if(t.kind==='neg'&&t.l.kind==='call')return t.pieces;
}

// A single ground can repeat "if" at its disjunction. Only positive
// conjunctions can lose all grouping punctuation inside each branch.
// Leave inherited subjects to the layout that knows their shared heading.
function alternativeLayout(block,lang,tree){
  const join=locales[lang].orIf;
  if(!join||tree?.body.kind!=='or'||tree.intro)return;
  function branch(t){
    if(t.kind==='call'&&!t.negative&&t.args.every(a=>a.p.kind!=='implicit'))return t.pieces;
    if(t.kind!=='and')return;
    const a=branch(t.l),b=branch(t.r);
    if(a&&b)return [...a,space,t.p,space,...b];
  }
  const space={node:'',kind:'',text:' '};
  const left=branch(tree.body.l),right=branch(tree.body.r);
  if(!left||!right)return;
  const {parts}=block;
  const expanded=parts.slice(1).map(p=>p.text).join('').trim();
  return {...block,parts:[parts[0],space,...left,{...tree.body.p,text:join,expanded},space,...right,parts.at(-1)]};
}

// A row can name a prerequisite before introducing alternatives. Never
// distribute that prerequisite or imply that the alternatives are exclusive.
function conditionLayout(block,lang,tree,accept=()=>true){
  const captions=locales[lang].conditions;
  if(!captions||tree.intro||!['and','or'].includes(tree.body.kind))return;
  const root=conditionGroup(tree.body,t=>accept(t)&&conditionAtom(t,lang));
  if(!root||root.tests.length===2&&root.tests.every(t=>t.leaf))return;
  const {parts}=block;
  const expanded=parts.slice(1).map(p=>p.text).join('').trim();
  const emit=(p,text)=>({...p,text,expanded,layout:true});
  const dot=parts.at(-1);
  function row(test){
    if(test.leaf)return {parts:[...conditionAtom(test.leaf,lang,emit),dot]};
    const {kind,p,tests,joins}=test;
    if(kind==='and'&&tests.length<=3&&tests.every(t=>t.leaf)){
      const terms=tests.flatMap((t,i)=>[...(i?[emit(joins[i-1],captions.join)]:[]),...conditionAtom(t.leaf,lang,emit)]);
      return {parts:[...terms,dot]};
    }
    if(kind==='and'&&tests.length===2&&tests[0].leaf&&tests[1].kind==='or'){
      const choices=row(tests[1]);
      return {...choices,parts:[...conditionAtom(tests[0].leaf,lang,emit),emit(p,captions.join),...choices.parts]};
    }
    return {kind,parts:[{...emit(p,captions[kind]),covers:joins.map(q=>q.node)}],items:tests.map(row)};
  }
  const rows=row(root);
  if(!rows.items)return;
  rows.parts.unshift(parts[0]);
  const flatten=r=>r.parts.concat(r.items?.flatMap(flatten)||[]);
  return {...block,rows,parts:flatten(rows)};
}

// Two adjoining tests may refer to the same role. A language must also
// license the surrounding words: an unmodelled noun can compete with it.
function shortReference(block,tree,head,forms){
  const {body,heading,intro}=tree;
  if(!head||!forms||intro||body.kind!=='and'||body.l.kind!=='call'||body.r.kind!=='call')return;
  const {l,r}=body;
  const from=forms.introduces.get(l.p.pattern),to=forms.resumes.get(r.p.pattern);
  if(!from||!to)return;
  const first=l.args[from.slot-1],again=r.args[to.slot-1];
  if(first?.kind!=='role'||again?.kind!=='role'||first.p.target!==again.p.target||
     first.p.text!==again.p.text||!first.p.target.startsWith(heading+'.'))return;
  // A short or coordinated form can omit words from the approved frame.
  for(const call of [l,r]){
    if(call.args.some(a=>a.p.kind!=='role')||
       call.args.filter(a=>a.p.target===first.p.target).length!==1||
       call.pieces.map(p=>p.slot?'$'+p.slot:p.text).join('')!==call.p.pattern)return;
  }
  const roles=head.parts.filter(p=>p.kind==='role');
  const candidates=roles.filter(p=>p.code.split(':').at(-1)===first.sort||p.text===first.p.text);
  if(candidates.length!==1||candidates[0].node!==first.p.target||candidates[0].text!==first.p.text)return;
  const noun=forms.nouns.get(first.p.text.replace(/[‹›]/g,''));
  if(!noun)return;
  const title=head.parts.find(p=>p.node===heading);
  // A second participant is safe in a licensed frame only when the same
  // heading roles occur exactly once in both calls. The item must still
  // have no competitor of its type, even when the nouns differ.
  const sameParticipants=[l,r].every(call=>call.args.length===roles.length&&
    roles.every(role=>call.args.some(a=>a.p.target===role.node)));
  const bare=sameParticipants&&from.bare&&to.bare&&forms.bareHeadings?.has(title?.pattern)&&noun.pronoun;
  const text=bare||noun.named;
  if(!text)return;
  const {parts}=block;
  const expanded=parts.slice(1).map(p=>p.text).join('').trim();
  const out=parts.slice(),i=parts.indexOf(again.p);
  // An inflected pronoun can absorb a preceding marker (Hebrew את).
  if(bare&&to.absorb){
    const prev=parts[i-1];
    if(prev.node!==r.p.node||!prev.text.endsWith(to.absorb))return;
    const stem=prev.text.slice(0,-to.absorb.length);
    if(!stem.trim())return;
    out[i-1]={...prev,text:stem,layout:true,expanded};
  }
  out[i]={...again.p,text:'‹'+text+'›',antecedent:first.p.node,layout:true,expanded};
  return {...block,parts:out};
}

function clauseLayout(edition,blocks,lang,layout){
  if(!byId('typeset').checked)return blocks;
  const fields=singleFields(edition,lang);
  const functions=functionsOf(edition,lang,fields);
  const styles=edition.styles[lang],explicit=new Map(styles.versions['']);
  const lines=blocks.slice();
  for(const [i,block] of blocks.entries()){
    if(block.kind!=='clause')continue;
    if(block.parts.some(p=>p.mention)){
      const tree=projectionTree(block,edition,{opaqueClaims:true});
      if(tree&&layout)lines[i]=conditionLayout(block,lang,tree)||block;
      continue;
    }
    const tree=projectionTree(block,edition);
    if(!tree)continue;
    const head=blocks[i-1];
    const single=head.kind==='heading'&&blocks[i+1]?.kind!=='clause';
    lines[i]=(single&&alternativeLayout(block,lang,tree))||layout?.(block,lang,tree)||
      phrasesFor(block,lang,tree,functions,fields);
    if(!single||tree.intro||lines[i]!==block)continue;
    // A short conjunction can contain the same named identity that a
    // longer list would render with a copula. Keep its occurrence ID.
    const {body}=tree;
    const copula=body.kind==='and'&&identityVerb(body.l,lang);
    if(copula){
      const expanded=block.parts.slice(1).map(p=>p.text).join('').trim();
      lines[i]={...block,parts:block.parts.map(p=>p===body.l.p?
        {...p,text:' '+copula+' ',expanded}:p)};
      continue;
    }
    // Keep the separate negation occurrence even for a direct negative.
    if(!locales[lang].unless)continue;
    const full=explicit.has(i)?styles.blocks[explicit.get(i)]:edition[lang][i];
    const root=projectionTree(full,edition)?.body;
    const guarded=root?.kind==='and'&&root.l.kind==='call'&&!root.l.negative;
    const test=guarded?root.r:root;
    if(test?.kind!=='neg'||test.l.kind!=='call'||test.l.negative||!test.p.node.endsWith('.not'))continue;
    const {parts}=full;
    const expanded=parts.slice(1).map(p=>p.text).join('').trim();
    // For A and not B, retain the positive prerequisite after "if".
    // The comma carries the conjunction and "unless" carries negation.
    const prefix=guarded?[...root.l.pieces,{...root.p,text:', ',expanded}]:[];
    if(!guarded)lines[i-1]={...head,unless:true};
    lines[i]={...block,wording:full,parts:[parts[0],parts[1],...prefix,{...test.p,text:t('unless',lang)+' ',expanded},
      ...test.l.pieces,parts.at(-1)]};
  }
  return lines;
}

function phrasesFor(block,lang,tree,functions=new Map(),fields=[]){
  const {parts}=block;
  const grammar=locales[lang].quantity;
  if(!tree||!grammar)return block;
  const {body,witnesses,heading}=tree;
  const clean=p=>p.text.replace(/[‹›]/g,'').trim();
  const emit=(p,text,also=[])=>covering({...p,text,layout:true},...also);
  const comparison=t=>t&&['gt','ge','lt','le','eq'].includes(t.kind)?t:undefined;
  const constant=t=>t.kind==='number'?t.p.code:null;
  function times(t){
    return t.kind==='mul'?{factor:constant(t.l),term:t.r}:{factor:'1',term:t};
  }
  const coefficient=t=>t.kind==='mul'?[t.p,t.l.p]:[];
  function call(t,allowNegative=false){
    if(t.kind!=='call'||(!allowNegative&&t.negative)||t.args.some(a=>a.p.kind==='implicit'))return;
    const args=t.args.map(a=>a.p);
    const form=grammar.frames.get(t.p.pattern);
    const fill=text=>text?.replace(/\$(\d+)/g,(_,slot)=>clean(args[Number(slot)-1]));
    return {p:t.p,args,form,fill};
  }
  // "Last" is the printed position. A language can place the time
  // last even when it is the first column of the event.
  function trailing(t,suffix,binding){
    if(!suffix||!call(t))return;
    const terms=t.pieces.slice();
    const last=terms.pop(),connector=terms.pop();
    if(!sameRole(t.args.find(a=>a.p===last),binding)||
      connector?.node!==t.p.node||!connector.text.endsWith(suffix)||
      terms.some(p=>p.target===binding.p.node))return;
    return {terms,last,connector,text:connector.text.slice(0,-suffix.length)};
  }
  // Remove a trailing preposition and its argument as a unit. Retain
  // every other slot, including its original navigation target.
  function withoutLast(t,suffix,binding){
    const end=trailing(t,suffix,binding);
    if(!end)return;
    const {terms,last,connector,text}=end;
    if(text)terms.push(emit(connector,text));
    if(terms.some(p=>p.node===t.p.node))
      return terms.map(p=>p.node===t.p.node?covering(p,binding.p,last):p);
  }
  // A single event with one time supplied only by this witness.
  // Keep its slot visible. The phrase also carries the declaration and
  // quantifier, so inspection can show exactly what "some time" means.
  function datedEvent(){
    if(!grammar.someTime||witnesses.length!==1||body.kind!=='call'||body.p.typing!=='Event')return;
    const [x]=witnesses;
    if(!/^point \S+ = (tick|day)$/.test(x.p.typing))return;
    const end=trailing(body,grammar.timeSuffix,x);
    if(!end)return;
    const {terms,last,connector,text}=end;
    const [at,time]=grammar.someTime;
    return [...terms,emit(connector,text+at),
      {...emit(last,'‹'+time+'›',[tree.intro,x.p]),grammar:'',binding:'witnessScope'}];
  }
  // ∃t,u. A(t) ∧ B(u) ∧ t < u [∧ C]. Both events still have to
  // occur. Neither variable can escape into another test or argument.
  function events(){
    const [x,y]=witnesses;
    if(witnesses.length!==2||x.p.typing!==y.p.typing||
      !/^point \S+ = (tick|day)$/.test(x.p.typing)||body.kind!=='and')return;
    const segment=comparison(body.r)?body:body.l;
    if(segment.kind!=='and'||segment.l.kind!=='and')return;
    const op=comparison(segment.r);
    if(!op||!grammar.timeOrder?.[op.kind]||!sameRole(op.l,x)||!sameRole(op.r,y))return;
    if([x,y].some(v=>parts.filter(p=>p.target===v.p.node).length!==3))return;
    // "A before B" can suggest the first B. Only use B as the temporal
    // reference if the book allows at most one time for this key.
    // The existential in the clause itself establishes occurrence.
    const reference=segment.l.r;
    if(reference.kind!=='call')return;
    const unique=fields.find(f=>f.target===reference.p.target&&f.arity===reference.args.length&&
      sameRole(reference.args[f.position],y));
    if(!unique)return;
    const first=withoutLast(segment.l.l,grammar.timeSuffix,x);
    const second=withoutLast(segment.l.r,grammar.timeSuffix,y);
    if(!first||!second)return;
    const tail=segment===body?[]:parts.slice(parts.indexOf(body.p),-1);
    if(tail.some(p=>p.kind==='implicit'))return;
    if(tail.length)tail[0]=emit(tail[0],' '+tail[0].text.trim()+' ');
    const order={...emit(op.p,grammar.timeOrder[op.kind],[segment.l.p,segment.p,op.l.p,op.r.p]),
      assumption:unique.origin};
    return [...first,order,...second,...tail];
  }
  // A sum of one amount is that amount. This relies on an exact-one
  // assumption for every key, never on a sample containing a single row.
  function amountName(t){
    if(t.kind!=='sum'||t.indices.length)return;
    const test=call(t.body);
    if(!test||!functions.has(test.p.target)||test.args.length!==2||
      !test.args[0].target.startsWith(heading+'.'))return;
    const words=withoutLast(t.body,grammar.copula,t.amount);
    if(words)return words.map(p=>({...(p.node===test.p.node?covering(p,t.p):p),
      assumption:functions.get(test.p.target)}));
  }
  function totals(op){
    if(op?.kind!=='gt'||witnesses.length)return;
    const left=times(op.l),first=amountName(left.term);
    if(!first)return;
    if(left.factor==='1'){
      const second=amountName(op.r);
      if(second)return [...first,emit(op.p,grammar.larger,coefficient(op.l)),...second];
      return;
    }
    const limit=constant(op.r);
    if(!limit||!/^0*[1-9]\d*$/.test(left.factor)||BigInt(limit)%BigInt(left.factor)!==0n)return;
    // The derived bound belongs to the comparison, not the literal.
    return [...first,emit(op.p,grammar.larger+BigInt(limit)/BigInt(left.factor),
      [...coefficient(op.l),op.r.p])];
  }
  function universal(){
    if(body.kind!=='every'||witnesses.length)return;
    const test=call(body.body);
    if(test?.args.length!==1||!sameRole(body.body.args[0],body.x))return;
    const term=grammar.each?.get(clean(body.x.p));
    if(term)return body.body.pieces.map(p=>p===test.args[0]?
      {...emit(body.p,term,[body.x.p,p]),grammar:p.grammar}:p);
  }
  // Equal targets and arguments modulo renaming the count variable.
  function group(t,binder,allowNegative=false){
    const test=call(t,allowNegative);
    if(!test||!sameRole(t.args[0],binder)||t.args.slice(1).some(a=>sameRole(a,binder)))return;
    const args=test.args.slice(1).map(a=>[a.target,a.code]);
    return {...test,key:JSON.stringify([binder.sort,test.p.target,args])};
  }
  function fraction(op,guard){
    if(witnesses.length)return;
    const left=times(op.l),right=times(op.r);
    const scale=grammar.fractions[left.factor+'/'+right.factor]?.[op.kind];
    if(!scale||left.term.kind!=='count')return;
    // The fraction expresses the comparison and both scaled operands.
    const threshold=emit(op.p,scale,
      [...coefficient(op.l),left.term.p,...coefficient(op.r),right.term.p]);
    const {x,body:test}=left.term;
    if(right.term.kind==='size'&&!guard){
      const domain=right.term.l.p;
      const effect=group(test,x);
      if(x.sort!==domain.code||!effect?.form?.before)return;
      return [emit(effect.p,effect.form.before,effect.args),threshold,
        emit(domain,grammar.domain(clean(domain)),[x.p])];
    }
    if(right.term.kind!=='count'||test.kind!=='and')return;
    const population=group(right.term.body,right.term.x);
    const restriction=group(test.l,x),effect=group(test.r,x);
    if(!population?.form?.group||population.key!==restriction?.key||!effect?.form?.plural)return;
    const shared=population.args.length===2&&effect.args.length===2&&
      population.args[1].target===effect.args[1].target&&population.args[1].code===effect.args[1].code;
    const phrase=[threshold,emit(population.p,population.fill(population.form.group),
      [right.term.x.p,...population.args,x.p,test.p,restriction.p,...restriction.args]),
      emit(effect.p,shared&&effect.form.shared||effect.fill(effect.form.plural),effect.args)];
    // A weak threshold can pass for zero voters. Retain the existential
    // guard and never infer that guard from the comparison.
    if(guard){
      if(guard.kind!=='some')return;
      const witness=group(guard.body,guard.x);
      if(witness?.key!==population.key||!witness.form?.exists)return;
      phrase.unshift(emit(witness.p,witness.fill(witness.form.exists),
        [guard.p,guard.x.p,...witness.args]),emit(body.p,grammar.and));
    }else if(op.kind!=='gt')return;
    return phrase;
  }
  function cardinal(op){
    if(op.l.kind!=='count'||constant(op.r)!=='1')return;
    const {x,body:test}=op.l,pred=group(test,x);
    const noun=grammar.unit.get(x.sort)?.[op.kind];
    if(!noun||!pred?.p.pattern.startsWith('$1 '))return;
    return [emit(op.p,noun,[op.l.p,x.p,op.r.p]),emit(pred.p,pred.fill(pred.p.pattern.slice(3)),pred.args)];
  }
  // One selected value must exist. Never turn "there is a bound and
  // this term satisfies it" into a vacuously true conditional.
  function bound(op){
    const [witness]=witnesses;
    if(body.l.kind!=='and'||witnesses.length!==1||!sameRole(op.r,witness))return;
    const {l:test,r:source}=body.l,value=call(source);
    if(test.kind!=='same'||!value?.form?.exists||!sameRole(source.args.at(-1),witness)||
      source.args.slice(0,-1).some(a=>sameRole(a,witness)))return;
    const [subject,object]=test.args;
    const verb=identityVerb(test,lang);
    if(!verb||sameRole(subject,witness))return;
    const {factor,term}=times(op.l);
    const comparison=grammar.bound[factor]?.[op.kind];
    if(!comparison||term.kind!=='role'||sameRole(term,witness)||term.sort!==witness.sort)return;
    return [subject.p,emit(test.p,verb),object.p,
      emit(body.l.p,grammar.and),emit(value.p,value.fill(value.form.exists),[witness.p,...value.args]),
      emit(body.p,grammar.and),term.p,emit(op.p,comparison,[...coefficient(op.l),op.r.p])];
  }
  function comparisonWords(op){
    const cardinality=cardinal(op);
    if(cardinality)return cardinality;
    const {factor,term:x}=times(op.l),y=op.r;
    const half=grammar.half[op.kind];
    if(factor==='2'&&half&&x.kind==='role'&&y.kind==='role'&&x.sort===y.sort)
      return [x.p,emit(op.p,half,coefficient(op.l)),y.p];
    // A sum of counts is not necessarily a count of a union.
    if(op.l.kind!=='add'||op.kind!=='eq'||op.r.kind!=='size')return;
    const totals=[];
    for(const t of [op.l.l,op.l.r]){
      if(t.kind!=='count')return;
      const pred=group(t.body,t.x,true);
      if(!pred?.form?.count)return;
      totals.push(emit(pred.p,pred.fill(pred.form.count),[t.p,t.x.p,...pred.args]));
    }
    return [totals[0],emit(op.l.p,grammar.plus),totals[1],emit(op.p,grammar.equalTotal,[op.r.p]),op.r.l.p];
  }
  const sequence=tokens=>tokens.flatMap((p,i)=>i?[{node:'',kind:'',text:' '},p]:[p]);
  const root=comparison(body);
  const tail=body.kind==='and'&&comparison(body.r);
  const ratio=root?fraction(root):tail&&fraction(tail,body.l);
  const limit=tail&&bound(tail);
  const wording=datedEvent()||events()||totals(root)||universal();
  let result=parts;
  function visit(t){
    if(!t)return;
    const verb=identityVerb(t,lang);
    if(verb){
      result=result.map(p=>p===t.p?emit(p,' '+verb+' '):p);
      return;
    }
    if(!comparison(t)){
      visit(t.l);visit(t.r);visit(t.body);
      return;
    }
    const tokens=comparisonWords(t);
    if(!tokens)return;
    const id=t.p.node,inside=p=>p.node===id||p.node.startsWith(id+'.');
    const start=result.findIndex(inside),end=result.findLastIndex(inside);
    result=[...result.slice(0,start),...sequence(tokens),...result.slice(end+1)];
  }
  if(wording||ratio||limit){
    const tokens=wording?wording.map(p=>({...p,layout:true})):sequence(ratio||limit);
    result=[parts[0],parts[1],...tokens,parts.at(-1)];
  }else visit(body);
  if(result===parts)return block;
  const expanded=parts.slice(1).map(p=>p.text).join('').trim();
  return {...block,parts:result.map(p=>p.layout?{...p,expanded}:p)};
}
