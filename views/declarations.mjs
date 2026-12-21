// Only explicit annotations in a parsed fragment. A missing roster is
// different from a supplied empty one. Conflicting declarations do not
// license a choice of carrier, category or vocabulary.
function index(entries){
  const byName=new Map();
  for(const [id,value] of entries??[])byName.set(id,byName.has(id)?null:value);
  return id=>byName.get(id);
}

export function declarations(doc){
  const domains=index(doc.types?.domains);
  const sort=index(doc.types?.sorts);
  const category=index(doc.types?.categories);

  function carrier(name){
    const spec=sort(name);
    if(spec===null||domains(name)===null)return null;
    if(spec?.[0]!=='role')return name;
    const base=spec[1];
    if(domains(name)!==undefined||sort(base)===null||sort(base)?.[0]==='role'||domains(base)===null)
      return null;
    return base;
  }
  const domain=name=>{
    const base=carrier(name);
    return base===null?undefined:domains(base);
  };
  const comparable=(a,b)=>a===b||carrier(a)!==null&&carrier(a)===carrier(b);
  return {domain,sort,category,carrier,comparable};
}
