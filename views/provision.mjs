// A provision can introduce two participants, restrict the second by
// its relation to the first, and state one or more conditions on a
// participant. No phrase is allowed to introduce a new participant.
//
// Store the syntax of the *proposed sentence*. A relative has two gaps.
// A group of predicates has just one subject. Expand those dependencies
// and compare with the book before asking a language to realize the plan.

function fieldOrder(frame,first,second) {
  return frame.first===1 ? [first,second] : [second,first];
}

export function expandsTo(plan,rule) {
  if (!plan || rule.coverage || rule.clauses.length!==1) return false;
  const [clause]=rule.clauses;
  if (clause.witnesses.length || clause.label.name!==plan.label ||
      rule.id!==plan.head.id || rule.name!==plan.head.name || rule.category!==plan.category ||
      ![1,2].includes(plan.head.first)) return false;
  const {subject,object,relation,conditions}=plan;
  if (rule.binders.length!==2 || !fieldOrder(plan.head,subject,object)
      .every((term,i)=>term===rule.binders[i].id)) return false;

  // Recover *ordered* argument lists. In particular, the omitted object
  // of a relative comes from the noun to which the relative attaches.
  const role=id=>['role',rule.binders.find(b=>b.id===id)?.name];
  const call=(p,args)=>['call',p.name,args.map(role)];
  function tests(tree) {
    return tree.op==='predicate' ? call(tree,[conditions.subject]) :
      [tree.op,tests(tree.left),tests(tree.right)];
  }
  let body=tests(conditions.tree);
  if (relation) {
    if (![1,2].includes(relation.first)) return false;
    const args=fieldOrder(relation,subject,object);
    body=['and',call(relation,args),body];
  }
  return JSON.stringify(body)===JSON.stringify(clause.body.node);
}

export function lexicalEntry(lexicon,key) {
  return lexicon && Object.hasOwn(lexicon,key) ? lexicon[key] : undefined;
}

export function lexicalForm(word) {
  return typeof word==='string' && word.trim() && !/[‹›\r\n]/.test(word);
}

// Use only positive, named vocabulary rows. A positional translation can
// survive a transposition of two fields of the same sort undetected.
// Keep the word order of the actual language, including inverted relations.
function frame(projection,dictionary,x) {
  const row=lexicalEntry(dictionary,x.name);
  if (!row?.key?.includes('(')) return;
  const predicates=projection.words(x.id);
  if (predicates.length<1 || predicates.length>2) return;
  const [p,tail]=predicates;
  if (predicates.some(w=>!['input','rule'].includes(w.kind) || w.mention ||
      w.change?.rules.includes('headings') || w.pattern!==p.pattern || !w.text.trim())) return;
  const args=x.binders??x.args;
  if (args.length===1 && !tail && p.pattern==='$1 '+p.text.trim())
    return {id:x.id,name:x.name,word:p};
  if (args.length!==2) return;
  for (const first of [1,2]) {
    // A verb can surround its second argument. Require both halves
    // in their original positions, even if they later come together.
    if (p.pattern==='$'+first+p.text+'$'+(3-first)+(tail?.text??''))
      return {id:x.id,name:x.name,word:p,tail,first};
  }
}

// The vocabulary supplies noun forms and a licensing relation between a
// verb and a controller. It has no access to connectives or ground labels.
export function provisionPlan(projection,rule,dictionary,forms) {
  if (!forms || rule.coverage || rule.clauses.length!==1 || rule.binders.length!==2 ||
      !['Permission','Obligation'].includes(rule.category)) return;
  const [clause]=rule.clauses;
  if (clause.witnesses.length) return;
  const head=frame(projection,dictionary,rule);
  if (!head) return;
  const [actor,theme]=fieldOrder(head,...rule.binders);
  if (actor.sort===theme.sort) return;
  const subject=actor.id,object=theme.id;
  const participants=[subject,object].map(id=>{
    const [word]=projection.words(id);
    const definite=word.text.replace(/^‹|›$/g,'');
    const noun=lexicalEntry(forms.nouns,definite);
    if (lexicalForm(noun?.introduce) && (!noun.subject || lexicalForm(noun.subject)))
      return {id,word,definite,introduce:noun.introduce,subject:noun.subject};
  });
  if (!participants.every(Boolean)) return;
  const [a,b]=participants;
  if (a.definite===b.definite || a.introduce===b.introduce) return;

  const {index}=projection, child=(x,k)=>index.byId.get(x.id+'.'+k);
  const lexical=x=>x.op==='call'&&frame(projection,dictionary,x);
  const plan={head,category:rule.category,label:clause.label.name,participants,subject,object};
  let test=clause.body;
  if (test.op==='and') {
    const first=child(test,'l'), verb=lexical(first);
    if (verb?.first) {
      const key=verb.word.text.trim()+(verb.tail?' … '+verb.tail.text.trim():'');
      const entry=lexicalEntry(forms.relatives,key);
      if (!['first','last'].includes(entry?.controller)) return;
      const controller=entry.controller==='first'?verb.first:3-verb.first;
      // The participant being referred to may differ from the one
      // controlling agreement. In "das ihr gehört", das governs gehört.
      const agreement=entry.agreement??entry.controller;
      if (!['first','last'].includes(agreement)) return;
      const agreeing=agreement===entry.controller?a:b;
      const relative=agreeing.subject&&lexicalEntry(entry.forms,agreeing.subject);
      if (!lexicalForm(relative) || !a.subject || a.subject===b.subject) return;
      plan.relation={...verb,first:controller,key,relative,cases:entry.cases,join:test.id};
      test=child(test,'r');
    }
  }
  const conditions={};
  function predicates(x) {
    if (x.op==='call') {
      const atom=lexical(x);
      if (!atom || x.args.length!==1 || x.args[0].op!=='role') return;
      const term=x.args[0];
      if (![subject,object].includes(term.target)) return;
      conditions.subject??=term.target;
      if (conditions.subject!==term.target) return;
      return {op:'predicate',...atom};
    }
    // Keep mixed conjunctions and alternatives in the explicit layout.
    if (!['and','or'].includes(x.op) || x.op!==test.op) return;
    const left=predicates(child(x,'l')),right=predicates(child(x,'r'));
    if (left&&right) return {op:x.op,id:x.id,left,right};
  }
  conditions.tree=predicates(test);
  if (!conditions.tree) return;
  plan.conditions=conditions;
  return expandsTo(plan,rule) ? plan : undefined;
}
