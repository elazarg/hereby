// Address the rule before choosing a language or a layout. The keys are
// local to one edition. Order comes from the syntax, never the visible words.
import {walkExpression} from './scope.mjs';

function childKey([op,key]) {
  if (Array.isArray(key)) {
    const [kind,i] = key;
    if (kind === 'argument') return String(i+1);
    if (kind === 'source') return 'l.'+i+'.test';
    return 'view.'+i+(kind === 'current' ? '.test' : '.other');
  }
  if (op === 'equal') return String(key+1);
  return key === 0 ? 'l' : 'r';
}

function locations({source,origins=[],concepts=[]}) {
  const lines=new Map(), parts=new Map(), libraries=new Map();
  // A host can keep the verbatim statute as a string next to the tree.
  // Only the keyed pairs describe positions in the canonical notation.
  if (Array.isArray(source)) source.forEach(([id,text],i)=>{
    if (id) lines.set(id,lines.has(id)?null:{line:i+1,text});
  });
  for (const [id,value] of origins) {
    if (!parts.has(id)) parts.set(id,[]);
    parts.get(id).push(value);
  }
  for (const lib of concepts)
    for (const name of lib.exports) libraries.set(name,lib);
  return {
    place:(origin,parent=origin)=>({origin,...lines.get(origin),parts:parts.get(parent)??[]}),
    library:name=>libraries.get(name)
  };
}

// Keep fragment failures local. Missing external definitions and rosters
// must not prevent inspection of the variables the author did supply.
// Even a complete index makes no claim about type checking or evaluation.
export function readingIndex(doc, provenance=doc) {
  if (doc.format !== 'hereby.structure/1') throw Error('Expected hereby.structure/1');
  const byId=new Map(), byNode=new WeakMap(), targets=new Map(), symbols=new Map();
  const categories=new Map(),inputNames=new Set(),duplicates=new Set();
  for (const [name,category] of doc.types?.categories??[])
    categories.set(name,categories.has(name)?null:category);
  for (const {name} of doc.inputs) {
    if (inputNames.has(name)) duplicates.add(name);
    inputNames.add(name);
  }
  const {place,library}=locations(provenance);
  const paragraphs=[], unresolved=[], calls=[];
  function add(id,op,source,fields={}) {
    if (byId.has(id)) throw Error('Duplicate occurrence '+id);
    const item={id,op,source,...fields};
    byId.set(id,item);
    if (item.node) {
      if (!byNode.has(item.node)) byNode.set(item.node,[]);
      byNode.get(item.node).push(item);
    }
    return item;
  }
  function link(item,target) {
    item.target=target.id;
    if (!targets.has(target.id)) targets.set(target.id,[]);
    targets.get(target.id).push(item);
  }
  function declare(row,id,op,origin) {
    const {name,roles}=row;
    const entry=add(id,op,place(origin),{name,roles,category:categories.get(name),
      library:library(name),node:row});
    if (entry.category===null) missing(entry,'category',name);
    if (symbols.has(name)) missing(entry,'declaration',name);
    symbols.set(name,symbols.has(name)?null:entry);
    return entry;
  }
  const inputs=doc.inputs.map((row,i)=>declare(row,duplicates.has(row.name)?'i'+i:'input.'+row.name,
    'input','input.'+row.name));
  const rules=doc.relations.map((row,i)=>declare(row,'r'+i+'.head','head','r'+i));

  function bind(id,scope,[name,sort],source) {
    return add(id,'binder',source,{name,sort,scope});
  }
  function missing(item,kind,name) {
    unresolved.push({id:item.id,kind,name});
  }
  function expression(root,id,source,outer) {
    const stack=[];
    walkExpression(root,(node,path,locals)=>{
      const [op,a,b]=node, depth=path.length, parent=stack[depth-1];
      const key=depth ? childKey(path.at(-1)) : '';
      const item=add(depth ? parent.id+'.'+key : id,op,source,{node,key,parent:parent?.id});
      stack[depth]=item;
      const resolve=name=>{
        const found=outer.concat(locals).filter(x=>x.name===name);
        return found.length===1 ? found[0] : null;
      };
      if (op==='call') {
        item.name=a;
        item.args=[];
        calls.push(item);
        const target=symbols.get(a);
        if (!target) missing(item,'predicate',a);
        else {
          link(item,target);
          if (target.roles.length!==b.length) missing(item,'arity',a);
        }
        if (parent?.op==='across' && key!=='r') {
          const [purpose,i]=path.at(-1)[1];
          item.purpose=purpose;
          if (purpose!=='source')
            item.peer=parent.id+'.view.'+i+(purpose==='current'?'.other':'.test');
        }
        if (parent?.op==='applies') {
          const label=parent.node[1];
          const matches=target?.node.clauses?.flatMap((c,i)=>c.label===label?[i]:[]);
          if (matches?.length===1) parent.ground=target.source.origin+'.c'+matches[0]+'.label';
          else missing(parent,'clause',label);
        }
      } else if (op==='role'||op==='value') {
        item.name=a;
        if (parent.op==='call'||parent.op==='equal') {
          item.slot=Number(key);
          if (parent.op==='call') {
            parent.args.push(item);
            const fields=byId.get(parent.target)?.roles;
            if (fields?.length===parent.node[2].length)
              [item.field,item.expected]=fields[item.slot-1];
          } else {
            const other=parent.node[3-item.slot];
            if (other[0]==='role') item.expected=resolve(other[1])?.sort;
          }
        }
        if (op==='role') {
          const binder=resolve(a);
          if (!binder) missing(item,'role',a);
          else { link(item,binder); item.sort=binder.sort; }
        } else if (item.slot) {
          item.sort=item.expected;
          if (!item.sort) missing(item,'value type',a);
        }
      }
    },([op,indices],fields,path)=>{
      const item=stack[path.length];
      item.binders=fields.map((field,i)=>{
        const key=op==='sum'&&i===indices.length ? 'amount' : i ? 'l.'+i : 'l';
        return bind(item.id+'.'+key,op,field,source);
      });
      return item.binders;
    });
    return byId.get(id);
  }
  doc.assumptions.forEach((node,i)=>{
    const id='a'+i, source=place(id);
    paragraphs.push(add(id,'assume',source,{body:expression(node,id+'.body',source,[])}));
  });
  for (const rule of rules) {
    const {source,node}=rule, id=source.origin;
    rule.binders=rule.roles.map((field,i)=>bind(rule.id+'.'+(i+1),'head',field,source));
    paragraphs.push(add(id,'heading',source,{head:rule}));
    if (node.coverage) {
      rule.coverage=expression(node.coverage,id+'.scope.test',source,rule.binders);
      paragraphs.push(add(id+'.scope','scope',source,{body:rule.coverage}));
    }
    rule.clauses=node.clauses.map((clause,i)=>{
      const key=id+'.c'+i, line=place(key,id);
      const label=add(key+'.label','label',line,{name:clause.label});
      const witnesses=clause.witnesses.map((f,j)=>bind(key+'.w.'+j,'witness',f,line));
      const body=expression(clause.body,key+'.body',line,rule.binders.concat(witnesses));
      const part=add(key,'clause',line,{label,witnesses,body,node:clause});
      paragraphs.push(part);
      return part;
    });
  }
  return {byId,inputs,rules,paragraphs,calls,unresolved,
    declaration:name=>symbols.get(name)??null,
    uses:id=>targets.get(id)??[],
    // A caller can intentionally reuse a subtree. Never silently choose
    // the last appearance of a shared object.
    at:node=>byNode.get(node)?.length===1 ? byNode.get(node)[0] : null,
    occurrences:node=>byNode.get(node)??[]};
}

// Only flatten a positive conjunction. Keep the original occurrence of
// every join, including in a right-nested formula, for reverse lookup.
export function conjuncts(index,root) {
  const steps=[];
  function walk(node,join) {
    if(node.op!=='and'){steps.push({node,join});return}
    walk(index.byId.get(node.id+'.l'),join);
    walk(index.byId.get(node.id+'.r'),node);
  }
  walk(root);
  return steps;
}

// A fragment renderer can attach its own token objects. One occurrence
// can be expressed by several words, a silent slot or a shared phrase.
export function wordLinks(index) {
  const terms=new Map(), meanings=new WeakMap();
  function attach(token,...items) {
    if (!meanings.has(token)) meanings.set(token,new Set());
    for (const item of items) {
      if (!item || index.byId.get(item.id)!==item) throw Error('Foreign occurrence');
      if (!terms.has(item.id)) terms.set(item.id,new Set());
      terms.get(item.id).add(token);
      meanings.get(token).add(item);
    }
  }
  return {attach,words:id=>[...terms.get(id)??[]],meaning:token=>[...meanings.get(token)??[]]};
}
