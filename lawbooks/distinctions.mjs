// Index direct uses of named inputs in parsed syntax. A marker in a name is
// a review prompt. Only syntax nodes introduce computational alternatives.
export function compoundInputs(doc, markers) {
  if (doc.format !== 'hereby.structure/1') throw Error('Expected hereby.structure/1');
  const words = new Set(markers);
  const candidates = new Map();
  for (const {name, roles, mode} of doc.inputs) {
    const tokens = name.split('_');
    const found = tokens.filter((s, i) => i > 0 && i < tokens.length - 1 && words.has(s));
    if (found.length) {
      if (candidates.has(name)) throw Error('Duplicate input ' + name);
      candidates.set(name, {name, roles, mode, markers: [...new Set(found)], uses: []});
    }
  }
  function visit(node, location, path = []) {
    const [op, a, b, c, d] = node;
    const child = (key, value) => visit(value, location, [...path, [op, key]]);
    switch (op) {
      case 'call':
        candidates.get(a)?.uses.push({...location, path, args:b});
        break;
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
  return candidates;
}
