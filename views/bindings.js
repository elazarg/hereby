// A layout hint, not a functional dependency. Only split the left spine
// of a top-level conjunction. The leading positive calls must introduce
// all the witnesses. Never split a nested test or a shared subject.
function bindingBoundary(block){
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
// Recognize exactly ∀x. count y. R(x,y) = 1. Match operator and binder
// identities, not printed words or the cardinality of the current record.
function functionsOf(edition,lang){
  const keys=new Map();
  for(const block of edition[lang]){
    if(block.kind!=='assume')continue;
    const node=block.origin+'.body';
    const at=(path,kind)=>block.parts.find(p=>p.node===node+path&&p.kind===kind);
    if(!at('','every')||!at('.r','eq')||!at('.r.l','count')||at('.r.r','number')?.code!=='1')continue;
    const test=at('.r.l.r','input');
    if(!test||test.code.startsWith('not ')||at('.r.l.r.not','neg')||
        at('.r.l.r.1','role')?.target!==node+'.l'||
        at('.r.l.r.2','role')?.target!==node+'.r.l.l'||
        block.parts.some(p=>p.node===test.node+'.3'))continue;
    keys.set(test.target,block.origin);
  }
  return keys;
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
