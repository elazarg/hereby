// A presentation pass over occurrence IDs from the checked printer. Each
// emitted phrase keeps the operator or predicate it came from. Decline an
// idiom unless the structure matches and the locale has the required forms.
// H(x, v) <- G(x) and F(x, v) can be printed as "H of x ... if G, F of x".
// Only a bare value carried unchanged through *every* clause qualifies.
function valueClauses(blocks,lang){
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
    if(terms.some(p=>p.node===id))return terms;
  }
  const plain=text=>({node:'',kind:'',text});
  function clause(block,role,single){
    const {parts,origin}=block,id=origin+'.body';
    const join=parts.findIndex(p=>p.node===id&&p.kind==='and');
    if(join<0||parts[0].kind!=='label'||parts.filter(p=>p.target===role).length!==1)return;
    const guard=parts.slice(1,join).filter(p=>p.node);
    if(!guard.length||!guard.every(p=>p.node===id+'.l'||p.node.startsWith(id+'.l.'))||
      !guard.some(p=>p.node===id+'.l'&&['same','input','rule'].includes(p.kind)))return;
    const value=nominal(parts.slice(join+1,-1).filter(p=>p.node),id+'.r',role);
    if(!value)return;
    const subject=guard[0].text.replace(/[‹›]/g,'');
    const verb=grammar.identity.get(subject);
    if(verb&&guard[1]?.kind==='same')guard[1]={...guard[1],text:' '+verb+' '};
    const intro={...parts[join],text:t('prefix',lang)+' '};
    const body=single?[...value,plain(', '),intro,...guard]:[intro,...guard,plain(' — '),...value];
    return [parts[0],plain(' '),...body,parts.at(-1)];
  }
  for(const [i,head] of blocks.entries()){
    if(head.kind!=='heading')continue;
    const role=head.parts.at(-2).node;
    const noun=nominal(head.parts.slice(1,-1),head.origin+'.head',role);
    if(!noun)continue;
    const forms=[[head.parts[0],...noun,head.parts.at(-1)]];
    const belongs=b=>b?.origin.startsWith(head.origin+'.');
    const single=!belongs(blocks[i+2]);
    for(let j=i+1;belongs(blocks[j]);j++){
      forms.push(blocks[j].kind==='clause'&&clause(blocks[j],role,single));
    }
    if(forms.length<2||forms.some(p=>!p))continue;
    forms.forEach((parts,j)=>{
      const block=blocks[i+j];
      const expanded=block.parts.slice(j?1:0).map(p=>p.text).join('').trim();
      const ending=single?grammar.copula.trim():t('valueIntro',lang);
      result[i+j]={...block,valueHead:j===0?ending:null,parts:parts.map(p=>p.node?{...p,expanded}:p)};
    });
  }
  return result;
}

// For a single ground with two independent alternatives, repeat the
// conditional at the disjunction. Only positive atoms joined by AND
// inside a branch can safely lose all grouping punctuation here.
function alternativeLayout(block,lang){
  const {parts,origin}=block,body=origin+'.body';
  const token=parts.find(p=>p.node===body&&p.kind==='or');
  const join=locales[lang].orIf;
  if(!token||!join||parts[0].kind!=='label'||
     parts.some(p=>p.node&&p!==token&&p.kind!=='label'&&
       (!p.node.startsWith(body+'.')||p.mention||p.antecedent||
        !['input','rule','role','value','and'].includes(p.kind)||p.code.startsWith('not '))))return;
  const atoms=side=>parts.filter(p=>p.node.startsWith(body+'.'+side));
  const left=atoms('l'),right=atoms('r');
  if(!left.length||!right.length)return;
  const expanded=parts.slice(1).map(p=>p.text).join('').trim();
  return {...block,parts:[parts[0],parts[1],...parts.slice(2).filter(p=>
    p.node||!['(',')'].includes(p.text.trim())).filter((p,i,a)=>
      !(p.text===' '&&a[i+1]===token)).map(p=>p===token?{...p,text:join,expanded}:p)]};
}

// A lone negative condition can supply "unless" at the sentence boundary.
// Keep the printed negation's own identity, separate from the positive call.
function clauseLayout(edition,blocks,lang){
  const functions=functionsOf(edition,lang);
  const lines=blocks.map(block=>phrasesFor(block,lang,functions));
  if(!byId('typeset').checked||!locales[lang].unless)return lines;
  const styles=edition.styles[lang],explicit=new Map(styles.versions['']);
  for(const [i,block] of lines.entries()){
    const head=lines[i-1];
    if(block.kind!=='clause'||head.kind!=='heading'||lines[i+1]?.kind==='clause')continue;
    const alternatives=alternativeLayout(block,lang);
    if(alternatives){lines[i]=alternatives;continue}
    const full=explicit.has(i)?styles.blocks[explicit.get(i)]:edition[lang][i];
    const id=block.origin+'.body',parts=full.parts;
    const neg=parts.findIndex(p=>p.node===id+'.not'&&p.kind==='neg');
    if(neg<0||parts.slice(1,neg).some(p=>p.node)||parts[neg+1]?.text.trim()!=='('||
       parts.at(-2).text.trim()!==')'||!parts.some(p=>p.node===id&&['input','rule'].includes(p.kind)))continue;
    const expanded=parts.slice(1).map(p=>p.text).join('').trim();
    lines[i-1]={...head,unless:true};
    lines[i]={...block,parts:[...parts.slice(0,neg),{...parts[neg],text:t('unless',lang)+' ',expanded},
      ...parts.slice(neg+2,-2),parts.at(-1)]};
  }
  return lines;
}

function phrasesFor(block,lang,functions=new Map()){
  const {parts,origin}=block;
  const ui=locales[lang],grammar=ui.quantity;
  if(!grammar||block.kind!=='clause'||!byId('typeset').checked)return block;
  const at=(id,kind)=>parts.find(p=>p.node===id&&(!kind||p.kind===kind));
  const under=id=>parts.filter(p=>p.node===id||p.node.startsWith(id+'.'));
  const type=p=>p?.code.split(':').at(-1);
  const clean=p=>p.text.replace(/[‹›]/g,'').trim();
  const emit=(p,text)=>({...p,text,layout:true});
  const body=origin+'.body';
  const isComparison=p=>['gt','ge','lt','le','eq'].includes(p.kind);
  const comparison=id=>parts.find(p=>p.node===id&&isComparison(p));
  const constant=id=>{
    const p=at(id,'number');
    return p&&!at(id+'.l','type')?p.code:null;
  };
  function times(id){
    if(at(id,'mul'))return {factor:constant(id+'.l'),term:id+'.r'};
    return {factor:'1',term:id};
  }
  function call(id,allowNegative=false){
    const p=at(id);
    if(!p||!['rule','input'].includes(p.kind)||p.mention||at(id+'.not')||(!allowNegative&&p.code.startsWith('not ')))return;
    const args=under(id).filter(q=>q.slot>0).sort((a,b)=>a.slot-b.slot);
    if(args.some((arg,i)=>arg.slot!==i+1||!['role','value'].includes(arg.kind)))return;
    const form=grammar.frames.get(p.pattern);
    const fill=text=>text?.replace(/\$(\d+)/g,(_,slot)=>clean(args[Number(slot)-1]));
    return {p,args,form,fill};
  }
  // Remove a trailing preposition and its argument as a unit. Retain
  // every other slot, including its original navigation target.
  function withoutLast(id,suffix,binding){
    const pred=call(id),terms=under(id);
    const last=terms.pop(),connector=terms.pop();
    if(!pred||!last||last.target!==binding||last!==pred.args.at(-1)||
      connector?.node!==id||!connector.text.endsWith(suffix)||
      terms.some(p=>p.kind==='implicit'||p.target===binding))return;
    const text=connector.text.slice(0,-suffix.length);
    if(text)terms.push(emit(connector,text));
    if(terms.some(p=>p.node===id))return terms;
  }
  // ∃t,u. A(t) ∧ B(u) ∧ t < u [∧ C]. Both events still have to
  // occur. Neither variable can escape into another test or argument.
  function events(){
    const x=at(origin+'.w.0','role'),y=at(origin+'.w.1','role');
    if(!x||!y||at(origin+'.w.2')||x.typing!==y.typing||
      !/^point \S+ = (tick|day)$/.test(x.typing))return;
    const segment=comparison(body+'.r')?body:body+'.l';
    const op=comparison(segment+'.r');
    if(!op||!grammar.timeOrder?.[op.kind]||!at(segment,'and')||!at(segment+'.l','and')||
      at(op.node+'.l','role')?.target!==x.node||at(op.node+'.r','role')?.target!==y.node)return;
    if([x,y].some(v=>parts.filter(p=>p.target===v.node).length!==3))return;
    const first=withoutLast(segment+'.l.l',grammar.timeSuffix,x.node);
    const second=withoutLast(segment+'.l.r',grammar.timeSuffix,y.node);
    if(!first||!second)return;
    const tail=segment===body?[]:parts.slice(parts.indexOf(at(body,'and')),-1);
    if(segment!==body&&(!at(body,'and')||tail.some(p=>p.kind==='implicit')))return;
    if(tail.length)tail[0]=emit(tail[0],' '+tail[0].text.trim()+' ');
    return [...first,emit(op,grammar.timeOrder[op.kind]),...second,...tail];
  }
  // A sum of one amount is that amount. This relies on an exact-one
  // assumption for every key, never on a sample containing a single row.
  function amountName(id){
    const amount=at(id+'.amount','role'),test=call(id+'.r');
    if(!at(id,'sum')||!amount||at(id+'.l')||!functions.has(test?.p.target)||
      test.args.length!==2||!test.args[0].target.startsWith(origin.split('.')[0]+'.head.'))return;
    const words=withoutLast(id+'.r',grammar.copula,amount.node);
    if(words)return words.map(p=>({...p,assumption:functions.get(test.p.target)}));
  }
  function totals(op){
    if(op?.kind!=='gt'||at(origin+'.w'))return;
    const left=times(body+'.l'),first=amountName(left.term);
    if(!first)return;
    let second;
    if(left.factor==='1')second=amountName(body+'.r');
    else{
      const limit=constant(body+'.r');
      if(!/^\d+$/.test(limit)||!/^0*[1-9]\d*$/.test(left.factor)||
        BigInt(limit)%BigInt(left.factor)!==0n)return;
      // The derived bound belongs to the comparison. A click should
      // explain the scaling rather than identify "60" as the literal 120.
      const threshold=BigInt(limit)/BigInt(left.factor);
      return [...first,emit(op,grammar.larger+threshold)];
    }
    if(second)return [...first,emit(op,grammar.larger),...second];
  }
  function universal(){
    const x=at(body+'.l','role'),test=call(body+'.r');
    if(!at(body,'every')||at(origin+'.w')||!x||test?.args.length!==1||test.args[0].target!==x.node)return;
    const term=grammar.each?.get(clean(x));
    if(term)return under(body+'.r').map(p=>p===test.args[0]?
      {...emit(at(body,'every'),term),grammar:p.grammar}:p);
  }
  // Compare by target and by binding, allowing a renamed count variable.
  // Equal cardinalities in this particular record would not suffice.
  function group(id,binder,allowNegative=false){
    const test=call(id,allowNegative);
    if(!test||!binder||test.args[0]?.target!==binder.node)return;
    const args=test.args.slice(1).map(a=>[a.target,a.code]);
    if(test.args.slice(1).some(a=>a.target===binder.node))return;
    return {...test,key:JSON.stringify([type(binder),test.p.target,args])};
  }
  function fraction(op,guard){
    if(at(origin+'.w'))return;
    const left=times(op.node+'.l'),right=times(op.node+'.r');
    const scale=grammar.fractions[left.factor+'/'+right.factor]?.[op.kind];
    if(!scale||!at(left.term,'count'))return;
    const x=at(left.term+'.l','role'),test=left.term+'.r';
    if(at(right.term,'size')&&!guard){
      const domain=at(right.term+'.l','type');
      const effect=group(test,x);
      if(!domain||type(x)!==domain.code||!effect?.form?.before)return;
      return [emit(effect.p,effect.form.before),emit(op,scale),emit(domain,grammar.domain(clean(domain)))];
    }
    if(!at(right.term,'count')||!at(test,'and'))return;
    const population=group(right.term+'.r',at(right.term+'.l','role'));
    const restriction=group(test+'.l',x),effect=group(test+'.r',x);
    if(!population?.form?.group||population.key!==restriction?.key||!effect?.form?.plural)return;
    const shared=population.args.length===2&&effect.args.length===2&&
      population.args[1].target===effect.args[1].target&&population.args[1].code===effect.args[1].code;
    const phrase=[emit(op,scale),emit(population.p,population.fill(population.form.group)),
      emit(effect.p,shared&&effect.form.shared||effect.fill(effect.form.plural))];
    // A weak threshold can pass for zero voters. Retain the existential
    // guard and never infer that guard from the comparison.
    if(guard){
      const witness=group(guard+'.r',at(guard+'.l','role'));
      if(!at(guard,'some')||witness?.key!==population.key||!witness.form?.exists)return;
      phrase.unshift(emit(witness.p,witness.fill(witness.form.exists)),emit(at(body,'and'),grammar.and));
    }else if(op.kind!=='gt')return;
    return phrase;
  }
  function cardinal(op){
    if(!at(op.node+'.l','count')||constant(op.node+'.r')!=='1')return;
    const x=at(op.node+'.l.l','role'),pred=group(op.node+'.l.r',x);
    if(!pred||!x)return;
    const noun=grammar.unit.get(type(x))?.[op.kind];
    if(!noun||!pred.p.pattern.startsWith('$1 '))return;
    return [emit(op,noun),emit(pred.p,pred.fill(pred.p.pattern.slice(3)))];
  }
  // One selected value must exist. Never turn "there is a bound and
  // this term satisfies it" into a vacuously true conditional.
  function bound(op){
    if(op.node!==body+'.r'||!at(body,'and')||!at(body+'.l','and'))return;
    const witness=at(origin+'.w.0','role');
    if(!witness||at(origin+'.w.1')||at(op.node+'.r','role')?.target!==witness.node)return;
    const value=call(body+'.l.r'),test=body+'.l.l';
    if(!value?.form?.exists||value.args.at(-1)?.target!==witness.node||
      value.args.slice(0,-1).some(a=>a.target===witness.node))return;
    const subject=at(test+'.1','role'),object=at(test+'.2','value');
    if(!at(test,'same')||!subject||subject.target===witness.node||!object||!grammar.identity.has(clean(subject)))return;
    const left=times(op.node+'.l'),amount=at(left.term,'role');
    const comparison=grammar.bound[left.factor]?.[op.kind];
    if(!comparison||!amount||amount.target===witness.node||type(amount)!==type(witness))return;
    const exists=value.fill(value.form.exists);
    return [subject,emit(at(test,'same'),grammar.identity.get(clean(subject))),object,
      emit(at(body+'.l','and'),grammar.and),emit(value.p,exists),emit(at(body,'and'),grammar.and),
      amount,emit(op,comparison)];
  }
  function comparisonWords(op){
    const cardinality=cardinal(op);
    if(cardinality)return cardinality;
    const left=times(op.node+'.l'),x=at(left.term,'role'),y=at(op.node+'.r','role');
    const half=grammar.half[op.kind];
    if(left.factor==='2'&&half&&x&&y&&type(x)===type(y))return [x,emit(op,half),y];
    // A sum of counts is not necessarily a count of a union.
    if(!at(op.node+'.l','add')||op.kind!=='eq'||!at(op.node+'.r','size'))return;
    const totals=[];
    for(const side of ['l','r']){
      const id=op.node+'.l.'+side;
      const pred=group(id+'.r',at(id+'.l','role'),true);
      if(!at(id,'count')||!pred?.form?.count)return;
      totals.push(emit(pred.p,pred.fill(pred.form.count)));
    }
    return [totals[0],emit(at(op.node+'.l','add'),grammar.plus),totals[1],
      emit(op,grammar.equalTotal),at(op.node+'.r.l','type')];
  }
  function replace(list,id,tokens){
    const inside=p=>p.node===id||p.node.startsWith(id+'.');
    const start=list.findIndex(inside),end=list.findLastIndex(inside);
    // A comparison ends in a numeral or role. Do not consume trailing
    // parentheses belonging to a surrounding quantifier.
    const sequence=tokens.flatMap((p,i)=>i?[{node:'',kind:'',text:' '},p]:[p]);
    return [...list.slice(0,start),...sequence,...list.slice(end+1)];
  }
  const root=comparison(body);
  const tail=at(body,'and')&&comparison(body+'.r');
  const ratio=root?fraction(root):tail&&fraction(tail,body+'.l');
  const limit=tail&&bound(tail);
  const wording=events()||totals(root)||universal();
  let result=parts;
  if(wording){
    result=[parts[0],{node:'',kind:'',text:' '},...wording.map(p=>({...p,layout:true})),parts.at(-1)];
  }else if(ratio||limit){
    const tokens=ratio||limit;
    // Keep the label. The entire clause body, including any closing
    // punctuation of a count, is consumed.
    result=[parts[0],{node:'',kind:'',text:' '},...tokens.flatMap((p,i)=>
      i?[{node:'',kind:'',text:' '},p]:[p]),parts.at(-1)];
  }else{
    for(const p of parts){
      if(!isComparison(p))continue;
      const tokens=comparisonWords(p);
      if(tokens)result=replace(result,p.node,tokens);
    }
  }
  if(result===parts)return block;
  const expanded=parts.slice(1).map(p=>p.text).join('').trim();
  return {...block,parts:result.map(p=>p.layout?{...p,expanded}:p)};
}
