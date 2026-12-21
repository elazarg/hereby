// A ground of the form P(x) if x = c and Q(x) can be printed as
// P(c) if Q(c). Keep x as a role, with the reason for naming c. This
// does not use any facts about the example record or uniqueness in it.
export function fixedParticipant(projection,rule) {
  if (!rule || rule.coverage || rule.clauses.length!==1) return;
  const [clause]=rule.clauses;
  if (clause.witnesses.length) return;
  const {index}=projection;
  let guard=clause.body;
  while (guard.op==='and') {
    if (index.byId.get(guard.id+'.r').op!=='call') return;
    guard=index.byId.get(guard.id+'.l');
  }
  if (guard.op!=='equal' || !guard.parent) return;
  const args=[1,2].map(i=>index.byId.get(guard.id+'.'+i));
  const variable=args.find(x=>x.op==='role'), value=args.find(x=>x.op==='value');
  if (!variable || !value || variable.sort!==value.sort) return;
  const binder=rule.binders.find(x=>x.id===variable.target);
  if (!binder) return;
  // The remaining calls must make the link visible. A role used only
  // to select one branch (e.g. a stage or a date) stays explicit.
  const uses=index.uses(binder.id).filter(x=>x!==variable);
  if (!uses.length || uses.some(x=>index.byId.get(x.parent)?.op!=='call')) return;
  const [name]=projection.words(value.id);
  const sites=new Set([binder,...uses].map(x=>x.id));
  for (const id of sites) {
    const [p]=projection.words(id);
    if (p.kind!=='role' || !p.grammar || p.grammar!==name.grammar) return;
  }
  return {guard,variable,value,binder,name,sites,join:index.byId.get(guard.parent)};
}

export function nameParticipant(projection,rule,head,ground,dictionary) {
  const fixed=fixedParticipant(projection,rule);
  if (!fixed) return;
  const {guard,sites,name,join}=fixed;
  const parts=ground.parts;
  const cut=parts.findIndex(p=>p.node===join.id);
  if (cut<0 || parts.some(p=>p.mention || p.kind==='implicit' || (!p.node && /[()]/.test(p.text)))) return;
  // Do not carry positional prose across a substitution. The headings
  // and each call using the name have to bind their fields explicitly.
  for (const id of sites) {
    const x=projection.index.byId.get(id);
    const predicate=x.op==='binder'?rule:projection.index.byId.get(x.parent);
    if (!dictionary[predicate.name]?.key?.includes('(')) return;
  }
  const expanded=parts.slice(1).map(p=>p.text).join('').trim();
  const display=p=>sites.has(p.node)
    ? {...p,text:name.text,layout:true,fixed:guard.id,expanded} : p;
  return [{...head,parts:head.parts.map(display)},
    {...ground,parts:[parts[0],...parts.slice(cut+1).map(display)]}];
}

// A normal layout can absorb only local words. A fixed name may also
// refer from the heading back to its own ground. Recompute the binding
// from the tree and check every use before accepting that extra link.
export function fixedLinks(projection,blocks) {
  const matches=new Map(), counts=new Map(), links=new Map();
  for (const block of blocks) for (const p of block.parts) {
    if (!p.fixed) continue;
    const id=block.origin.split('.')[0]+'.head';
    if (!matches.has(id)) {
      const proof=fixedParticipant(projection,projection.index.byId.get(id));
      if (!proof) throw Error('No fixed participant at '+id);
      matches.set(id,proof);
      counts.set(id,new Set());
    }
    const {guard,join,variable,value,name,sites,binder}=matches.get(id);
    if (p.kind!=='role' || !sites.has(p.node) || p.target!==binder.id ||
        p.fixed!==guard.id || p.text!==name.text || counts.get(id).has(p.node))
      throw Error('Incorrect fixed participant at '+p.node);
    counts.get(id).add(p.node);
    links.set(p,[guard,join,variable,value]);
  }
  for (const [id,{sites}] of matches)
    if (counts.get(id).size!==sites.size) throw Error('Partial substitution at '+id);
  return links;
}

// Find adjacent mentions before asking a language how to refer back.
// A positive call can introduce a role for the next test, even in a
// longer conjunction. A single guard can refer to its own heading.
// No use in a sibling alternative, negation or quantifier supplies a name.
export function adjacentMentions(projection,rule,clause,types,dictionary) {
  if (!types || !rule || rule.coverage || clause.witnesses.length) return [];
  const {index,words}=projection, calls=[];
  function visit(t) {
    const child=suffix=>index.byId.get(t.id+'.'+suffix);
    if (t.op==='and') return visit(child('l')) && visit(child('r'));
    const atom=t.op==='not' ? child('l') : t;
    if (atom.op!=='call' || atom.args.some(x=>x.op!=='role')) return false;
    calls.push({frame:atom,negative:atom!==t});
    return true;
  }
  if (!visit(clause.body)) return [];
  if (calls.length===1) {
    if (rule.clauses.length!==1 || calls[0].negative) return [];
    calls.unshift({frame:rule});
  }
  function named(frame) {
    const negative=words(frame.id).some(w=>w.code.startsWith('not '));
    const key=(negative?'!':'')+frame.name;
    return dictionary?.[key]?.key?.includes('(');
  }
  if (!named(rule) || rule.binders.some(x=>!types.carrier(x.sort))) return [];
  function mention(frame,binder) {
    const args=(frame.binders??frame.args).filter(x=>x===binder||x.target===binder.id);
    if (args.length!==1) return;
    const [p]=words(args[0].id);
    if (p?.kind==='role' && p.target===binder.id) return p;
  }
  const unique=rule.binders.filter(binder=>!rule.binders.some(x=>x!==binder &&
    (types.comparable(x.sort,binder.sort) || words(x.id)[0]?.text===words(binder.id)[0]?.text)));
  const pairs=[];
  for (let i=1;i<calls.length;i++) {
    const {frame:first,negative}=calls[i-1], {frame:next}=calls[i];
    if (negative || !named(first) || !named(next)) continue;
    for (const binder of unique) {
      const a=mention(first,binder), b=mention(next,binder);
      if (!a || !b || a.text!==b.text || !a.grammar || a.grammar!==b.grammar) continue;
      pairs.push({prior:a,p:b,literals:[rule,first,next].flatMap(f=>words(f.id))});
    }
  }
  return pairs;
}
