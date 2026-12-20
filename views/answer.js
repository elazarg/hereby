// Consume a parsed "ask --full-json" or "why --json" without a book.
// readAnswer(result).at([{finding:'east',value:false}, ...]) takes one
// record on the free parameters. The compiler has already projected both
// trees. A missing setting yields {kind:'incomplete',missing:[...]}, a
// disallowed record yields {kind:'excluded'}, and an admitted record yields
// 'yes' or 'no' with active grounds if requested. Checking the trees against
// the book is a separate replay task.
function readAnswer(result){
  function requireField(ok,what){
    if(!ok)throw new TypeError('Invalid law answer or record · '+what);
  }
  const text=s=>typeof s==='string'&&s.length>0;
  const object=x=>x!==null&&typeof x==='object'&&!Array.isArray(x);
  // A caller may edit and re-read the same JSON. Keep the checked names
  // and witness bindings attached to their original slots.
  function retain(x){
    if(Array.isArray(x))return Object.freeze(x.map(retain));
    if(object(x))return Object.freeze(Object.fromEntries(Object.entries(x).map(([k,v])=>[k,retain(v)])));
    return x;
  }
  function key(x,fields=[]){
    requireField(object(x)&&fields.every(f=>Object.hasOwn(x,f)),'incomplete parameter or branch');
    const tags=Object.keys(x).filter(k=>!fields.includes(k));
    const tag=tags[0];
    requireField(tags.length===1&&['finding','pending','provision','provider'].includes(tag),'parameter identity');
    const value=x[tag];
    if(tag==='provider'){
      requireField(object(value)&&text(value.key)&&text(value.subject)&&Object.keys(value).length===2,'provider identity');
      return JSON.stringify([tag,value.key,value.subject]);
    }
    requireField(text(value),'parameter name');
    return JSON.stringify([tag,value]);
  }

  requireField(object(result)&&text(result.target)&&Array.isArray(result.parameters),'expected a complete answer');
  const fields=['target','all','some','vary','without','parameters','domain','condition','grounds'];
  requireField(Object.keys(result).every(k=>fields.includes(k)),'unexpected answer field');
  const {target,all,some,vary,without,parameters}=result;
  for(const option of [all,some,vary,without])
    requireField(Array.isArray(option)&&option.every(text),'question options');
  requireField(!all.length||!some.length,'mixed quantifiers');
  requireField(!vary.some(label=>without.includes(label)),'provision both varied and disabled');
  const hidden=new Set([...all,...some]);
  const slots=new Map();
  for(const p of parameters){
    const id=key(p);
    requireField(!slots.has(id),'duplicate parameter');
    requireField(!hidden.has(p.finding),'hidden finding in free parameters');
    requireField(!p.provision||vary.includes(p.provision),'unvaried provision');
    slots.set(id,slots.size);
  }

  // Check both branches, including those unreachable in the supplied record.
  function decision(x){
    if(typeof x==='boolean')return x;
    const slot=slots.get(key(x,['no','yes']));
    requireField(slot!==undefined,'undeclared decision input');
    return {slot,no:decision(x.no),yes:decision(x.yes)};
  }
  const domain=decision(result.domain),condition=decision(result.condition);
  const metadata=retain({target,parameters,all,some,vary,without});
  const providers=[], switches=new Map();
  for(const [i,p] of metadata.parameters.entries()){
    if(p.provider?.subject===target)providers.push(i);
    if(p.provision)switches.set(p.provision,i);
  }
  let applications;
  if(Object.hasOwn(result,'grounds')){
    // A direct ground is about one record before any quantification.
    requireField(!hidden.size&&Array.isArray(result.grounds),'grounds require an unquantified answer');
    const seen=new Set();
    applications=result.grounds.map(g=>{
      requireField(object(g)&&Object.keys(g).length===3,'direct application');
      const {label,witnesses,condition}=g;
      requireField(text(label)&&Array.isArray(witnesses)&&
        witnesses.every(w=>Array.isArray(w)&&w.length===2&&w.every(text))&&
        new Set(witnesses.map(w=>w[0])).size===witnesses.length,'ground bindings');
      const id=JSON.stringify([label,witnesses]);
      requireField(!seen.has(id),'duplicate ground');
      seen.add(id);
      return {label,witnesses:retain(witnesses),tree:decision(condition)};
    });
  }

  function at(settings=[]){
    requireField(Array.isArray(settings),'expected a list of settings');
    const bits=[];
    for(const s of settings){
      const i=slots.get(key(s,['value']));
      requireField(i!==undefined&&bits[i]===undefined&&typeof s.value==='boolean','unknown, duplicate or non-Boolean setting');
      bits[i]=s.value;
    }
    const missing=metadata.parameters.filter((_,i)=>bits[i]===undefined);
    if(missing.length)return {kind:'incomplete',missing};
    function evaluate(node){
      while(typeof node!=='boolean')node=bits[node.slot]?node.yes:node.no;
      return node;
    }
    if(!evaluate(domain))return {kind:'excluded'};
    const outcome={kind:evaluate(condition)?'yes':'no'};
    if(applications){
      outcome.grounds=applications.filter(g=>evaluate(g.tree)).map(({label,witnesses})=>({label,witnesses}));
      requireField(outcome.kind==='yes'||!outcome.grounds.length,'active ground for a negative answer');
      // Definition.publish can also receive a provider answer for this
      // exact target. A provider read by a premise cannot replace a ground.
      requireField(outcome.kind==='no'||outcome.grounds.length||providers.some(i=>bits[i]),
        'positive answer has neither a ground nor a provider');
      for(const {label} of outcome.grounds)
        requireField(!metadata.without.includes(label)&&(!metadata.vary.includes(label)||bits[switches.get(label)]),
          'active ground for a disabled provision');
    }
    return outcome;
  }
  return Object.freeze({...metadata,at});
}

if(typeof module!=='undefined')module.exports={readAnswer};
