// Structural facts about a parsed book, conditional on the book being valid
// and the record satisfying its assumptions. This is deliberately incomplete.
// Positions and assumption indices are zero-based. A bound identifies ONE
// population. Two independently functional relations need not agree.
function split(node, op, out=[]) {
  if (node[0] === op) {
    split(node[1], op, out);
    split(node[2], op, out);
  } else out.push(node);
  return out;
}

function permutation(args, roles, fields) {
  if (!fields || args.length !== fields.length || args.length !== roles.length) return null;
  const order = args.map(([kind, x]) => kind === 'role' ? roles.findIndex(([y]) => y === x) : -1);
  if (new Set(order).size !== roles.length ||
      order.some((pos, i) => pos < 0 || roles[pos][1] !== fields[i][1])) return null;
  return order;
}

// Recognize unconditional bounds. An upper bound on a union covers
// each member. Existence in a union does not give a total member.
function bounds(doc, inputs) {
  const result = [];
  function visit(node, keys, assumption) {
    const [op, a, b, c] = node;
    if (op === 'and') {
      visit(a, keys, assumption);
      visit(b, keys, assumption);
      return;
    }
    if (op === 'every') {
      visit(c, [...keys, [a,b]], assumption);
      return;
    }
    if (op !== 'compare') return;
    const reverse = b[0] === 'value';
    const count = reverse ? c : b;
    const limit = reverse ? b : c;
    const test = reverse ? {'≥':'≤', '>':'<', '=':'='}[a] : a;
    if (count[0] !== 'count' || limit[0] !== 'value') return;
    const exact = test === '=' && limit[1] === '1';
    if (!exact && !(test === '≤' && limit[1] === '1') && !(test === '<' && limit[1] === '2')) return;
    const roles = [...keys, [count[1], count[2]]];
    if (new Set(roles.map(([x]) => x)).size !== roles.length) return;
    const members = [];
    for (const [tag, name, args] of split(count[3], 'or')) {
      if (tag !== 'call') return;
      const order = permutation(args, roles, inputs.get(name)?.roles);
      if (!order) return;
      members.push({name, value:order.indexOf(keys.length), keys:keys.map((_, i) => order.indexOf(i))});
    }
    result.push({id:result.length, assumption, exact, keys:keys.map(([,s])=>s), sort:count[2], members});
  }
  doc.assumptions.forEach((node,i)=>visit(node, [], i));
  return result;
}

const factKey = fact => [fact.bound.id, ...fact.keys, fact.value].join('/');
const index = facts => new Map(facts.map(fact => [factKey(fact), fact]));

// On the truth of a conjunction either conjunct supplies a necessary
// membership. For a disjunction the SAME membership must follow in
// every branch. Derived membership only establishes an upper bound.
function implications(body, roles, lookup, facts) {
  const [op, a, b] = body;
  if (op === 'and' || op === 'or') {
    const left = implications(a, roles, lookup, facts);
    const right = implications(b, roles, lookup, facts);
    if (op === 'and') return new Map([...left, ...right]);
    return intersect(left, right);
  }
  if (op !== 'call' || !facts.has(a)) return new Map();
  const order = permutation(b, roles, lookup.get(a).roles);
  if (!order) return new Map();
  return index([...facts.get(a).values()].map(fact => ({
    bound:fact.bound, total:false,
    value:order[fact.value], keys:fact.keys.map(i=>order[i]),
    via:[a,...fact.via]
  })));
}
function intersect(left, right) {
  const out = new Map();
  for (const [key, fact] of left) if (right.has(key)) {
    out.set(key, {...fact, via:[...new Set([...fact.via, ...right.get(key).via])]});
  }
  return out;
}

export function cardinality(doc) {
  if (doc.format !== 'hereby.structure/1') throw Error('Expected hereby.structure/1');
  const inputs = new Map(doc.inputs.map(r=>[r.name,r]));
  const lookup = new Map([...doc.inputs, ...doc.relations].map(r=>[r.name,r]));
  if (lookup.size !== doc.inputs.length + doc.relations.length) throw Error('Duplicate symbol');
  const constraints = bounds(doc, inputs);
  const facts = new Map();
  function insert(name, fact) {
    const key = factKey(fact);
    if (!facts.has(name)) facts.set(name, new Map());
    const entries = facts.get(name);
    if (entries.has(key)) return false;
    entries.set(key, fact);
    return true;
  }
  for (const bound of constraints) for (const member of bound.members) {
    insert(member.name, {bound, total:bound.exact && bound.members.length === 1,
      keys:member.keys, value:member.value, via:[]});
  }
  // Finite closure on permutations of signature positions. No evidence
  // is obtained by circular justification or from a provider fallback.
  let changed = !!constraints.length;
  while (changed) {
    changed = false;
    for (const r of doc.relations) {
      if (r.coverage || !r.clauses.length) continue;
      const names = new Set(r.roles.map(([v])=>v));
      if (names.size !== r.roles.length || r.clauses.some(c=>c.witnesses.some(([v])=>names.has(v)))) continue;
      let common;
      for (const c of r.clauses) {
        const found = implications(c.body, r.roles, lookup, facts);
        common = common ? intersect(common, found) : found;
        if (!common.size) break;
      }
      for (const fact of common.values()) {
        if (!fact.via.includes(r.name) && insert(r.name, fact)) changed = true;
      }
    }
  }
  function forRelation(name) {
    return [...(facts.get(name)?.values() || [])];
  }
  return {constraints, forRelation};
}

// A witness can serve as the value of a keyed call only if the key is
// fixed outside that witness's clause. Incidental co-occurrence, negative
// tests and alternatives are not evidence. Keep the actual arguments so
// that callers can compare keys after substituting the heading.
export function witnessBounds(rule, clause, cardinalities) {
  const head = new Map(rule.roles);
  const positive = split(clause.body, 'and').filter(x=>x[0] === 'call');
  return clause.witnesses.map(([variable,sort])=>{
    const facts = [];
    for (const [,name,args] of positive) {
      for (const fact of cardinalities.forRelation(name)) {
        const value = args[fact.value];
        if (fact.bound.sort !== sort || value?.[0] !== 'role' || value[1] !== variable) continue;
        const key = fact.keys.map(i=>args[i]);
        if (key.every(([kind,x],i)=>kind === 'value' ||
            (kind === 'role' && head.get(x) === fact.bound.keys[i]))) facts.push({name, key, fact});
      }
    }
    return {variable,sort,facts};
  });
}

// Review positive conjunctions of separate projections on the same
// argument tuple. The review is intentionally local. No unrolling of
// recursion, evaluation of guards, or claim that the book is incorrect.
export function reviewJoins(doc, cardinalities=cardinality(doc)) {
  const rules = new Map(doc.relations.map(r=>[r.name,r]));
  const result = [];
  function project(call) {
    const [,name,args] = call;
    const seen = new Set();
    let r = rules.get(name), actual = args;
    while (r && !r.coverage && r.clauses.length === 1 && !seen.has(r.name)) {
      seen.add(r.name);
      const c = r.clauses[0];
      if (actual.length !== r.roles.length || actual.some(x=>!x)) return [];
      const values = new Map(r.roles.map(([x],i)=>[x,actual[i]]));
      const substitute = term => term[0] === 'role' ? values.get(term[1]) : term;
      if (c.witnesses.length) {
        return witnessBounds(r,c,cardinalities).map(w=>({
          call, relation:r.name, label:c.label, variable:w.variable, sort:w.sort,
          guards:w.facts.map(({fact,key})=>({
            population:fact.bound.id, assumption:fact.bound.assumption, key:key.map(substitute)
          }))
        }));
      }
      if (c.body[0] !== 'call') break;
      actual = c.body[2].map(substitute);
      r = rules.get(c.body[1]);
    }
    return [];
  }
  function visit(node, location) {
    if (node[0] === 'or') {
      visit(node[1], location);
      visit(node[2], location);
    }
    if (node[0] !== 'and') return;
    const groups = new Map();
    for (const part of split(node,'and')) {
      if (part[0] !== 'call') { visit(part,location); continue; }
      const rule = rules.get(part[1]);
      if (!rule) continue;
      const signature = rule.roles.map(([,s])=>s);
      for (const arm of project(part)) {
        const key = JSON.stringify([signature,part[2],arm.sort]);
        const previous = groups.get(key) || [];
        for (const other of previous) {
          if (other.call === part || other.call[1] === part[1]) continue;
          const common = arm.guards.find(a=>other.guards.some(b=>
            a.population === b.population && JSON.stringify(a.key) === JSON.stringify(b.key)));
          result.push({...location, left:other, right:arm, common});
        }
        previous.push(arm);
        groups.set(key,previous);
      }
    }
  }
  for (const r of doc.relations) r.clauses.forEach((c,clause)=>
    visit(c.body,{relation:r.name,clause,label:c.label}));
  return result;
}
