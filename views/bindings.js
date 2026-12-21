// A partial view of the checked printer's tree (Law/Prose/Document.lean).
// Bind by occurrence, read arguments in signature order, keep pieces in
// display order. A failed match leaves the entire printed block available.
// This file has no DOM or locale dependencies.
function projectionTree(block,edition,{opaqueClaims=false}={}){
  const {origin,parts,kind}=block;
  if(kind!=='clause'&&kind!=='assume')return;
  const start=parts[0],end=parts.at(-1);
  if(kind==='clause'){
    if(start?.kind!=='label'||start.node!==origin+'.label'||end.node||end.text!=='.')return;
  }else if(![start,end].every(p=>p?.kind==='assume'&&p.node===origin))return;
  const pending=new Map(),position=new Map();
  for(let i=1;i<parts.length-1;i++){
    const p=parts[i];
    if(p.mention&&(!opaqueClaims||p.kind!=='claim')||p.antecedent||p.layout||p.expanded)return;
    if(!p.node){
      if(/[^ (),\n]/.test(p.text))return;
      continue;
    }
    position.set(p,i);
    if(!pending.has(p.node))pending.set(p.node,[]);
    pending.get(p.node).push(p);
  }
  // Distinguish an unsupported shape from a programming error.
  const mismatch=Symbol();
  function require(test){if(!test)throw mismatch}
  function take(id){
    const list=pending.get(id);
    require(list);
    pending.delete(id);
    return list;
  }
  function single(id,kind){
    const list=take(id);
    require(list.length===1&&(!kind||list[0].kind===kind));
    return list[0];
  }
  const sig=target=>edition.signatures?.[target];
  const scope=new Map();
  function bind(id){
    const p=single(id,'role');
    require(p.target===id&&p.slot===0&&p.code.includes(':'));
    const x={kind:'role',p,sort:p.code.split(':').at(-1)};
    scope.set(id,x);
    return x;
  }
  function term(id,slot=0,sort){
    const p=single(id);
    require(p.slot===slot);
    if(p.kind==='value'){
      require(slot&&(!sort||p.target==='type.'+sort));
      return {kind:'value',p,sort:p.target.slice(5)};
    }
    const binder=scope.get(p.target);
    require(binder&&(!sort||binder.sort===sort)&&binder.p.code===p.code);
    require(p.kind==='role'||(slot&&p.kind==='implicit'&&binder.heading));
    return {kind:'role',p,sort:binder.sort};
  }
  function atom(id,list){
    const p=list[0],test=p.kind==='same'||p.kind==='different';
    require(list.every(q=>q.kind===p.kind&&q.target===p.target&&q.code===p.code&&q.pattern===p.pattern));
    const fields=test?[[],[]]:sig(p.target);
    require(fields);
    const args=fields.map(([,sort],i)=>term(id+'.'+(i+1),i+1,sort));
    // A predicate can surround its arguments, or put the last one first.
    // The proposition mentioned inside a test is part of its wording,
    // never an extra condition. A list can carry the entire test intact.
    const claim=opaqueClaims&&pending.has(id+'.claim')?take(id+'.claim'):[];
    require(claim.every(p=>p.kind==='claim'&&p.mention&&!test));
    const pieces=list.concat(claim,args.map(a=>a.p)).sort((a,b)=>position.get(a)-position.get(b));
    const start=position.get(pieces[0]);
    require(pieces.every((q,i)=>position.get(q)===start+i));
    if(test)return {kind:p.kind,p,args,pieces};
    const name=p.kind==='rule'?edition.references?.[p.target]?.name:p.target.slice(6);
    require(name&&(p.kind==='rule'||p.target==='input.'+name));
    const negative=p.code.startsWith('not ');
    // Text.callText escapes reserved words and literal leading slashes.
    const call=(negative?p.code.slice(4):p.code).replace(/^\\/u,'');
    require(call.startsWith(name+'('));
    return {kind:'call',p,name,negative,args,pieces};
  }
  function domain(id){
    const p=single(id,'type');
    require(p.target==='type.'+p.code);
    return {kind:'type',p};
  }
  function negative(p,l){
    if(l.kind!=='call')return {kind:'neg',p,l};
    const first=position.get(p),last=position.get(l.pieces.at(-1))+1;
    require(position.get(l.pieces[0])===first+2&&parts[first+1].text.trim()==='('&&
      parts[last]?.text.trim()===')');
    return {kind:'neg',p,l,pieces:parts.slice(first,last+1)};
  }
  function read(id,quantity=false){
    if(quantity&&pending.get(id)?.[0].kind==='role')return term(id);
    const list=take(id),p=list[0],kind=p.kind,left=id+'.l',right=id+'.r';
    if(!quantity&&['rule','input','same','different'].includes(kind)){
      const a=atom(id,list);
      if(!pending.has(id+'.not'))return a;
      require(a.kind==='call'&&!a.negative);
      return negative(single(id+'.not','neg'),a);
    }
    if(quantity?kind==='count':['every','some','none'].includes(kind)){
      require(list.length===2&&list[1].kind==='where');
      const x=bind(left),body=read(right);
      scope.delete(left);
      return {kind,p,x,body};
    }
    if(quantity&&kind==='sum'){
      require(list.length>=2&&list.at(-1).kind==='where');
      const amount=bind(id+'.amount');
      const indices=list.slice(1,-1).map((op,i)=>{
        require(op.kind==='over');
        return bind(i?left+'.'+i:left);
      });
      const body=read(right);
      for(const x of [amount,...indices])scope.delete(x.p.node);
      return {kind,p,amount,indices,body};
    }
    require(list.length===1);
    if(!quantity&&kind==='neg')return negative(p,read(left));
    if(quantity&&kind==='size')return {kind,p,l:domain(left)};
    if(quantity&&kind==='number'){
      if(pending.has(left))return {kind:'measured',p,unit:domain(left)};
      require(/^\d+$/.test(p.code));
      return {kind,p};
    }
    const cmp=['ge','gt','le','lt','eq'].includes(kind);
    require(quantity?['mul','add','sub'].includes(kind):cmp||kind==='and'||kind==='or');
    return {kind,p,l:read(left,quantity||cmp),r:read(right,quantity||cmp)};
  }
  try{
    const witnesses=[];
    let heading,intro;
    if(kind==='clause'){
      heading=origin.split('.')[0]+'.head';
      const fields=sig(heading);
      require(fields);
      fields.forEach(([name,sort],i)=>scope.set(heading+'.'+(i+1),
        {heading:true,sort,p:{code:name+':'+sort}}));
      if(pending.has(origin+'.w')){
        intro=single(origin+'.w','witness');
        do witnesses.push(bind(intro.node+'.'+witnesses.length));
        while(pending.has(intro.node+'.'+witnesses.length));
      }
    }
    const body=read(origin+'.body');
    if(!pending.size)return {heading,intro,witnesses,body};
  }catch(error){
    if(error!==mismatch)throw error;
  }
}

function sameRole(arg,binder){
  return arg?.kind==='role'&&binder?.kind==='role'&&arg.p.target===binder.p.node&&
    arg.sort===binder.sort&&arg.p.code===binder.p.code;
}

// Flatten only adjacent equal operators. All other subtrees are indivisible.
// A locale can restrict the admissible leaves without re-reading any paths.
function conditionGroup(t,accept){
  if(t.kind!=='and'&&t.kind!=='or')return accept(t)?{leaf:t}:undefined;
  const {kind,p}=t,a=conditionGroup(t.l,accept),b=conditionGroup(t.r,accept);
  if(!a||!b)return;
  return {kind,p,
    tests:[...(a.kind===kind?a.tests:[a]),...(b.kind===kind?b.tests:[b])],
    joins:[...(a.kind===kind?a.joins:[]),p,...(b.kind===kind?b.joins:[])]};
}

// A layout hint, not a functional dependency. Only split the left spine
// of a top-level conjunction. The leading positive calls must introduce
// all the witnesses. Never split a nested test or a shared subject.
function bindingBoundary(block){
  if(block.introduced||block.witnessScope)return;
  const {parts,origin}=block;
  const ids=parts.filter(p=>p.kind==='role'&&p.node.startsWith(origin+'.w.')).map(p=>p.node);
  if(!ids.length)return;
  const pending=new Set(ids);
  const ops=[];
  for(let node=origin+'.body';;node+='.l'){
    const op=parts.find(p=>p.node===node&&p.kind==='and');
    if(!op)break;
    ops.unshift(op);
  }
  for(const [i,op] of ops.entries()){
    const id=i?ops[i-1].node+'.r':op.node+'.l';
    const args=parts.filter(p=>p.node===id||p.node.startsWith(id+'.'));
    if(args.some(p=>p.kind==='neg')||
        !args.some(p=>p.node===id&&['input','rule'].includes(p.kind)&&!p.code.startsWith('not ')))return;
    if(!args.some(p=>pending.has(p.target)))return;
    for(const p of args)pending.delete(p.target);
    if(!pending.size){
      if(!parts.some(p=>p.antecedent&&p.node.startsWith(op.node+'.r.')))return op;
      return;
    }
  }
}
// One occurrence at most for each key. Require an unfiltered count
// with a distinct binder per field, in any declared argument order.
// A sample containing one row gives no such guarantee.
function singleFields(edition,lang){
  const fields=[];
  for(const block of edition[lang]){
    if(block.kind!=='assume')continue;
    let q=projectionTree(block,edition)?.body;
    const keys=[];
    while(q?.kind==='every'){keys.push(q.x);q=q.body}
    if(q?.kind!=='eq'&&q?.kind!=='le')continue;
    const {l:count,r:n}=q;
    if(count.kind!=='count'||n.kind!=='number'||n.p.code!=='1')continue;
    const call=count.body;
    if(call.kind!=='call'||call.negative||call.p.kind!=='input'||call.args.length!==keys.length+1)continue;
    const position=call.args.findIndex(a=>sameRole(a,count.x));
    if(position<0||!keys.every(x=>call.args.some(a=>sameRole(a,x))))continue;
    fields.push({target:call.p.target,arity:call.args.length,position,total:q.kind==='eq',origin:block.origin});
  }
  return fields;
}
// Only a total function of a single first argument can license the
// definite noun or sum constructions below.
function functionsOf(edition,lang,fields=singleFields(edition,lang)){
  return new Map(fields.filter(f=>f.total&&f.arity===2&&f.position===1).map(f=>[f.target,f.origin]));
}
function roleNames(edition,nouns,lang){
  const names=new Map();
  for(const [target,origin] of functionsOf(edition,lang)){
    const noun=nouns[target.slice('input.'.length)];
    const template=noun?.[lang];
    if(template?.includes('$1'))names.set(target,{template,short:noun.short?.[lang],origin});
  }
  return names;
}

// Replace ∃y. R(x,y) ∧ P(y) by P(the R of x) only for total,
// single-valued R. All keys must come from the heading, all bound
// roles must remain visible in the test. No chained or implicit keys.
function nameBindings(block,names,locale={}){
  if(!names.size||block.kind!=='clause')return;
  const boundary=bindingBoundary(block);
  if(!boundary)return;
  const {parts,origin}=block;
  const ids=parts.filter(p=>p.node.startsWith(origin+'.w.'));
  const bound=new Map();
  const through=parts.indexOf(boundary);
  const prefix=parts.slice(0,through);
  const stem=origin.split('.')[0]+'.head.';
  for(const p of prefix){
    if(!p.node.startsWith(origin+'.body')||p.kind==='and'||p.kind==='role')continue;
    const entry=names.get(p.target);
    if(!entry||p.kind!=='input')return;
    const get=n=>prefix.find(q=>q.node===p.node+'.'+n);
    const key=get(1),arg=get(2);
    if(!key?.target.startsWith(stem)||!arg||get(3))return;
    if(!ids.some(i=>i.node===arg.target))return;
    bound.set(arg.target,{key:key.target,short:entry.short,text:entry.template.replaceAll('$1',()=>key.text),origin:entry.origin});
  }
  const tail=parts.slice(through+1);
  if(!ids.length||ids.some(i=>!bound.has(i.node)||!tail.some(p=>p.kind==='role'&&p.target===i.node)))return;
  if(tail.some(p=>p.antecedent||p.kind==='implicit'))return;
  // The short form needs one shared key, still named in this test.
  const keys=new Set(Array.from(bound.values(),b=>b.key));
  const short=keys.size===1&&tail.some(p=>keys.has(p.target));
  let text='';
  for(const p of tail){
    const role=bound.get(p.target);
    if(!role){text+=p.text;continue}
    const noun=short&&role.short||role.text;
    text=locale.joinNoun?locale.joinNoun(text,noun):text+noun;
  }
  text=text.trim().replace(/[‹›]/g,'');
  return {text,bound};
}
