// Index direct uses of named inputs in parsed syntax. A marker in a name is
// a review prompt. Only syntax nodes introduce computational alternatives.
export function compoundInputs(doc, markers) {
  return reviewInputs(doc, markers).compounds;
}

// An ordered call is unambiguous to the evaluator. A human may have to
// look outside the declaration to tell which individual fills which slot.
// Positions are zero-based. Do not infer direction from the input name.
export function unnamedPositions(roles) {
  const groups = new Map();
  roles.forEach(([field,sort],i)=>{
    if (!groups.has(sort)) groups.set(sort,{sort,positions:[],unnamed:[]});
    const group = groups.get(sort);
    group.positions.push(i);
    if (!field) group.unnamed.push(i);
  });
  return [...groups.values()].filter(g=>g.positions.length>1 && g.unnamed.length);
}

// One traversal supplies both review views. A use keeps its full argument
// list and its occurrence number among calls to that input in the same
// clause, coverage guard or assumption. Rendering may change word order.
export function reviewInputs(doc, markers=[]) {
  if (doc.format !== 'hereby.structure/1') throw Error('Expected hereby.structure/1');
  const words = new Set(markers);
  const candidates = new Map(), compounds = new Map(), positions = new Map();
  for (const {name, roles, mode} of doc.inputs) {
    const tokens = name.split('_');
    const found = tokens.filter((s, i) => i > 0 && i < tokens.length - 1 && words.has(s));
    const groups = unnamedPositions(roles);
    if (!found.length && !groups.length) continue;
    if (candidates.has(name)) throw Error('Duplicate input ' + name);
    const entry = {name, roles, mode, markers:[...new Set(found)], groups, uses:[]};
    candidates.set(name,entry);
    if (found.length) compounds.set(name,entry);
    if (groups.length) positions.set(name,entry);
  }
  const occurrences = new Map();
  function visit(node, location, path = []) {
    if (!path.length) occurrences.clear();
    const [op, a, b, c, d] = node;
    const child = (key, value) => visit(value, location, [...path, [op, key]]);
    switch (op) {
      case 'call': {
        const entry = candidates.get(a);
        if (entry) {
          const occurrence = occurrences.get(a) || 0;
          entry.uses.push({...location, path, args:b, occurrence});
          occurrences.set(a,occurrence+1);
        }
        break;
      }
      case 'across':
        b?.forEach((x, i) => child(['source', i], x));
        child('body', c);
        d.forEach(([x, y], i) => {
          child(['current', i], x);
          child(['alternative', i], y);
        });
        break;
      case 'not': child(0, a); break;
      case 'applies': child('head', b); break;
      case 'some': case 'every': case 'count': case 'sum': child('body', c); break;
      case 'and': case 'or': case 'add': case 'sub': case 'mul':
        child(0, a); child(1, b); break;
      case 'compare': child(0, b); child(1, c); break;
      case 'role': case 'value': case 'equal': case 'size': case 'measured': break;
      default: throw Error('Unknown structure tag ' + op);
    }
  }
  doc.assumptions.forEach((node, assumption) => visit(node, {assumption}));
  for (const r of doc.relations) {
    if (r.coverage) visit(r.coverage, {relation:r.name, coverage:true});
    r.clauses.forEach((clause, index) =>
      visit(clause.body, {relation:r.name, clause:index, label:clause.label}));
  }
  return {compounds,positions};
}
