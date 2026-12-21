// Traverse one hereby.structure/1 expression. Path segments identify
// syntax, not rendered positions. Bound fields are in declaration order,
// outermost first. Return false from the visitor to omit the children.
export function walkExpression(root, visit) {
  function walk(node, path, bound) {
    if (visit(node, path, bound) === false) return;
    const [op, a, b, c, d] = node;
    const child = (key, expr, fields) => walk(expr, [...path, [op, key]],
      fields ? bound.concat(fields) : bound);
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
  walk(root, [], []);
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
