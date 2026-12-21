// Traverse one hereby.structure/1 expression. Path segments identify
// syntax, not rendered positions. Bound fields are in declaration order,
// outermost first. Return false from the visitor to omit the children.
export function walkExpression(root, visit) {
  walk(root,visit,(_,fields)=>fields);
}

// The same traversal can build the environment from declarations or
// from identities allocated at the exact point of each binding.
function walk(root, visit, introduce) {
  function descend(node, path, bound, parent) {
    if (visit(node, path, bound, parent) === false) return;
    const [op, a, b, c, d] = node;
    const child = (key, expr, fields) => descend(expr, [...path, [op, key]],
      fields ? bound.concat(introduce(node,fields,path)) : bound, node);
    switch (op) {
      case 'role': case 'value': case 'size': case 'measured': break;
      case 'call': b.forEach((x,i) => child(['argument',i],x)); break;
      case 'across':
        b?.forEach((x,i) => child(['source',i],x));
        child('body',c);
        d.forEach(([x,y],i) => {
          child(['current',i],x);
          child(['alternative',i],y);
        });
        break;
      case 'not': child(0,a); break;
      case 'applies': child('head',b); break;
      case 'some': case 'every': case 'count':
        child('body',c,[[a,b]]); break;
      case 'sum': child('body',c,a.concat([b])); break;
      case 'and': case 'or': case 'equal': case 'add': case 'sub': case 'mul':
        child(0,a); child(1,b); break;
      case 'compare': child(0,b); child(1,c); break;
      default: throw Error('Unknown structure tag ' + op);
    }
  }
  descend(root, [], []);
}

// Index a definition, including its coverage. Heading fields survive
// across all grounds. Allocate clause and nested variables afresh on
// every visit, even if two branches reuse an expression object.
// A site records an occurrence, never an inference that a call succeeds.
export function bindingIndex(rule) {
  const fields=[],calls=[],unresolved=[];
  const byNode=new WeakMap();
  function introduce(roles,scope,location,path) {
    return roles.map(([variable,sort],position)=>{
      const field={variable,sort,scope,position,location,path,sites:[]};
      fields.push(field);
      return field;
    });
  }
  const heading=introduce(rule.roles,'head',null,[]);
  function inspect(root,location,witnesses) {
    const visible=heading.concat(introduce(witnesses,'witness',location,[]));
    function resolve(term,locals,site){
      if(term[0]!=='role')return null;
      const matches=visible.concat(locals).filter(f=>f.variable===term[1]);
      if(matches.length!==1){
        unresolved.push({variable:term[1],...site});
        return null;
      }
      matches[0].sites.push(site);
      return matches[0];
    }
    walk(root,(node,path,locals,parent)=>{
      if(node[0]==='call'){
        const index=calls.length;
        const args=node[2].map((term,position)=>
          resolve(term,locals,{location,path,node,call:index,position}));
        calls.push({location,path,node,args});
        // Object identity is a convenience for parsed trees. A shared
        // subtree has several addresses and needs an explicit index.
        byNode.set(node,byNode.has(node)?null:index);
        return false;
      }
      if(node[0]==='role')resolve(node,locals,{location,path,node:parent,position:path.at(-1)?.[1]});
    }, (node,roles,path)=>introduce(roles,node[0],location,path));
  }
  if(rule.coverage)inspect(rule.coverage,{coverage:true},[]);
  rule.clauses.forEach((c,clause)=>inspect(c.body,{clause,label:c.label},c.witnesses));
  return {heading,fields,calls,unresolved,indexOf:node=>byNode.get(node)??null};
}

// Expose the same arguments a helper relation would need if the author
// moved this expression into a definition of its own. A sibling binder
// with the same spelling never turns a local occurrence into a free one.
export function capturedFields(expr, fields) {
  const names = new Set();
  walkExpression(expr, ([op,x], _, bound) => {
    if (op === 'role' && !bound.some(([name]) => name === x)) names.add(x);
  });
  const used = fields.filter(([name])=>names.has(name));
  if (new Set(used.map(([name])=>name)).size !== names.size || used.length !== names.size) return null;
  return used;
}

// Locate typed constants in calls and identity tests. A name embedded in
// a label or a bare number in an arithmetic comparison is not a reference
// to a particular member of a roster. No matching by display text.
export function valueUses(doc) {
  if (doc.format !== 'hereby.structure/1') throw Error('Expected hereby.structure/1');
  const uses = [];
  const symbols = new Map();
  for (const r of [...doc.inputs,...doc.relations])
    symbols.set(r.name,symbols.has(r.name)?null:r);
  function visit(root,fields,location) {
    walkExpression(root,(node,path,locals)=>{
      const [op,a,b] = node;
      function record(term,position,sort) {
        if (term[0] === 'value' && sort)
          uses.push({...location,node,path,position,sort,value:term[1]});
      }
      if (op === 'call') {
        const roles = symbols.get(a)?.roles;
        if (roles?.length === b.length)
          b.forEach((term,i)=>record(term,i,roles[i][1]));
        return false;
      }
      if (op === 'equal') {
        for (const [value,other,i] of [[a,b,0],[b,a,1]]) {
          if (value[0] !== 'value' || other[0] !== 'role') continue;
          const matches = fields.concat(locals).filter(([name])=>name===other[1]);
          if (matches.length===1) record(value,i,matches[0][1]);
        }
        return false;
      }
    });
  }
  doc.assumptions.forEach((node,assumption)=>visit(node,[],{assumption}));
  for (const r of doc.relations) {
    if (r.coverage) visit(r.coverage,r.roles,{relation:r.name,coverage:true});
    r.clauses.forEach((c,clause)=>visit(c.body,r.roles.concat(c.witnesses),
      {relation:r.name,clause,label:c.label}));
  }
  return uses;
}
