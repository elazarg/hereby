// A node can have several visible pieces around its arguments. The same
// node occurs in both languages, even if the arguments trade places.
const glossary = {
  claim: ['Mentioned claim', 'This is the proposition the surrounding phrase refers to.'],
  input: ['Input phrase', 'The record supplies the answer to this test.'],
  rule: ['Defined rule', 'The whole phrase refers to a conclusion defined by the labeled grounds in this book.'],
  heading: ['Conclusion', 'This introduces the rule and its roles. Any one applicable ground establishes the conclusion.'],
  scope: ['Scope', 'Outside this condition the result awaits an answer from the provider.'],
  assume: ['Assumption', 'Only records satisfying this condition are considered.'],
  label: ['Ground label', 'This is the name of a clause. Its words identify the ground for explanations and repeal. The test follows the label.'],
  witness: ['Witness', 'At least one assignment to these roles must work. Each working assignment can appear as a separate ground.'],
  role: ['Role', 'All highlighted uses of this role refer to the same bound variable.'],
  value: ['Fixed value', 'A named member of a finite domain.'],
  type: ['Domain', 'The type declaration lists all its members.'],
  and: ['Conjunction', 'Both sides must hold in the same record.'],
  or: ['Alternative', 'At least one side must hold. Both may hold.'],
  neg: ['Negation', 'The entire condition in parentheses must be false.'],
  some: ['Existential test', 'At least one value of the role must satisfy the condition.'],
  allRecords: ['Every admissible record', 'Check the condition in all records allowed by the assumptions and any matching reports. The same provisions stay in force.'],
  someRecords: ['Some admissible record', 'At least one record allowed by the assumptions and any matching reports must satisfy the condition.'],
  matching: ['Matching reports', 'Keep only records giving the same answers to the corresponding questions. The underlying facts can differ.'],
  counterpart: ['Corresponding questions', 'Compare the first test here with the second test in the alternative record. They must both be true or both be false.'],
  allCases: ['All admissible alternatives', 'Vary the findings behind the named inputs together. The condition must hold in every setting allowed by the assumptions.'],
  someCases: ['Some admissible alternative', 'At least one allowed setting of these findings must satisfy the condition.'],
  report: ['Observed answer', 'Match this report in both records. A no answer carries information too. Follow the next phrase to see how this answer is obtained.'],
  whether: ['Input in question', 'A settled input stays fixed. Every other use of the same finding changes with it.'],
  holds: ['Scope', 'The condition in parentheses is tested in each alternative.'],
  clause: ['Clause reference', 'This names a specific ground for the following conclusion.'],
  application: ['Clause application', 'Follow the label to the clause. It must be enabled and applicable to these arguments.'],
  supports: ['Ground', 'At least one witness for this particular clause must work.'],
  every: ['Universal test', 'Every value of the role must satisfy the condition.'],
  none: ['Negated existential', 'No value of the role may satisfy the condition.'],
  where: ['Binding scope', 'The condition in parentheses tests each assignment of the preceding roles.'],
  same: ['Equality', 'Both terms must identify the same value.'],
  different: ['Inequality', 'The terms must identify different values.'],
  count: ['Count', 'Count each value meeting the condition once, regardless of how many grounds support it.'],
  size: ['Domain size', 'Count all members of the named type.'],
  sum: ['Sum', 'Add the amount once for each tuple satisfying the condition.'],
  over: ['Index of a sum', 'The sum ranges over this role and the amount role.'],
  number: ['Number', 'A fixed nonnegative integer.'],
  mul: ['Multiplication', 'Multiply the quantities on both sides in the same record.'],
  sub: ['Subtraction', 'Subtract the right side from the left. The difference between two dates is a duration.'],
  add: ['Addition', 'Add the quantities on both sides.'],
  eq: ['Numeric equality', 'The two quantities must be equal.'],
  ge: ['Inclusive comparison', 'The left side must be greater than or equal to the right side.'],
  gt: ['Strict comparison', 'The left side must be greater than the right side. Equality fails.'],
  le: ['Inclusive comparison', 'The left side must be less than or equal to the right side.'],
  lt: ['Strict comparison', 'The left side must be less than the right side. Equality fails.']
};
const popup=byId('popup'), reading=byId('text'), source=byId('source');
const reference=byId('reference'),supplement=byId('supplement');
const panes=[reading,supplement];
const mobile=matchMedia('(max-width:740px)');
let words=[], lines=[], active=null, pinned=false;
let aligned={}, displayed={};
const trail=[];
let origins = {}, signatures = {};
const implicit=new Map();
const shortRoleLanguages=new Set();
const inherited=(id,lang)=>implicit.get(lang+'|'+id);
// A left-to-right call can still display adjacent right-to-left values
// in reverse order. Isolate each identifier and keep the exact copy text.
function formalText(element,text){
  element.dir='ltr';
  element.replaceChildren();
  for(const piece of (text??'').split(/([\s,():·]+)/u)){
    if(!piece)continue;
    if(/^[\s,():·]+$/u.test(piece))element.append(piece);
    else add(element,'bdi',piece);
  }
  return element;
}
function owner(key){
  const where=origins[key]||origins[key.split('.')[0]]||'';
  return where.replaceAll('../','');
}
const parentOf = id => id.slice(0,id.lastIndexOf('.'));
const category = k => ['input','rule','role','value','label','claim'].includes(k)? k : k==='type'?'value':'logic';
const findWord = (id,lang) => words.find(w=>w.lang===lang &&
  (w.part.node===id || (id&&w.part.binds===id)));
const sourceFor = key => lines.find(line=>line.dataset.origin===key);
function displayedValue({part,lang,items}){
  if(part.kind==='value')return part;
  if(part.fixed){
    const value=items.find(x=>x.op==='value'&&x.parent===part.fixed);
    return displayed[lang].projection.words(value.id)[0];
  }
}
// A pronoun or suffix can carry several bound arguments. Keep the
// reverse path from a participant even if it has no span in that call.
function implicitUses(part,lang){
  const hidden=new Map();
  if(part?.kind!=='role')return hidden;
  const layout=displayed[lang];
  if(!layout)return hidden;
  for(const term of layout.index.uses(part.target)){
    if(term.op!=='role'||!term.slot)continue;
    const call=layout.index.byId.get(term.parent);
    if(call?.op!=='call')continue;
    for(const piece of layout.projection.words(term.id)){
      if(!inherited(piece.node,lang))continue;
      const dest=findWord(parentOf(piece.node),lang);
      if(dest)hidden.set(term.id,{term,dest});
    }
  }
  return hidden;
}
const uses = word => {
  const seen=new Set();
  const {part:p,lang}=word;
  return words.filter(w=>{
    const q=w.part;
    if(lang!==w.lang || !p.target || seen.has(q.node))return false;
    if(!!p.mention!==!!q.mention)return false;
    if(p.kind==='value'){
      const value=displayedValue(w);
      if(value?.code!==p.code || value.target!==p.target || (q.fixed&&q.target!==q.node))return false;
    }else if(p.target!==q.target)return false;
    seen.add(q.node);
    return true;
  });
};
function paragraph(pair,block,lang,other) {
  const cell=add(pair,'div','',block.kind==='heading'?'headline':block.kind);
  setLanguage(cell,lang);
  const seen=new Set();
  const join=byId('typeset').checked&&byId('hideTerms').checked&&locales[lang].joinRoles;
  const display=join?join(block.parts):block.parts;
  let index=0;
  function render(parent,row){
    for(const p of row.parts){
      const i=index++;
      if(p.kind==='implicit'){
        implicit.set(lang+'|'+p.node,p);
        continue;
      }
      if(!p.node){
        if(p.text==='\n  ')parent.append(' ',document.createElement('br'));
        else parent.append(p.text);
        continue;
      }
      const text=display[i].text.trim();
      if(!text){parent.append(p.text);continue}
      if(p.text.startsWith(' '))parent.append(' ');
      const el=add(parent,'span',text,'word '+category(p.kind));
      if(text.startsWith('‹') && text.endsWith('›')){
        el.replaceChildren();
        add(el,'span','‹','delimiter');
        el.append(text.slice(1,-1));
        add(el,'span','›','delimiter');
      }
      if(p.change||p.antecedent)el.classList.add('rephrased');
      if(p.topic)el.classList.add('caseTopic');
      if(p.citation)el.classList.add('caseCitation');
      const word={el,part:p,lang,origin:block.origin,items:displayed[lang]?.meaning(p)??[]};
      if(p.kind==='label')el.dir='auto';
      el.word=word; words.push(word);
      el.dataset.node=p.node;el.dataset.kind=p.kind;
      const tabKey=p.node+'-'+p.kind+'-'+(p.grammar||'');
      word.index=seen.has(tabKey)||text==='.'?-1:0;
      seen.add(tabKey);
      if(other){
        if(!other.some(q=>q.node===p.node && q.kind===p.kind && q.text===p.text &&
            (!['input','rule','role','value'].includes(p.kind) || q.code===p.code)))
          el.classList.add('edited');
      }
      if(p.kind==='label')parent.append(' ',document.createElement('br'));
      if(p.text.endsWith(' '))parent.append(' ');
    }
    if(row.items){
      const list=add(parent,'ul','','conditions '+row.kind);
      for(const item of row.items)render(add(list,'li',''),item);
    }
  }
  render(cell,block.rows||block);
}
function setInspection(enabled){
  for(const {el,part} of words){
    if(enabled){
      el.tabIndex=el.word.index;
      el.setAttribute('role','button');
      el.setAttribute('aria-haspopup','dialog');
      el.setAttribute('aria-label',part.text.trim()+' · '+glossary[part.kind][0]+' · '+part.code);
    }else{
      for(const key of ['tabindex','role','aria-haspopup','aria-label'])el.removeAttribute(key);
    }
  }
}
// Link the language-independent rules to the selected controlled words
// before applying layout. Earlier publications only supply printer IDs.
function alignRules(edition,shown) {
  if(!edition.structure)return {};
  const lines=edition.source.split('\n');
  const source=edition.origins.map((id,i)=>[id,lines[i]]);
  const index=ruleWords.readingIndex(edition.structure,
    {source,origins:Object.entries(edition.parts??{}),concepts:edition.concepts});
  return Object.fromEntries(Object.entries(shown).map(([lang,blocks])=>
    [lang,ruleWords.linkProjection(index,blocks,edition.styles[lang].mentions)]));
}
function showBook(book,edition) {
  styledBook=book;styledEdition=edition;
  const shown=displayBlocks(edition);
  aligned=alignRules(edition,shown);
  styleSummary(edition,shown);
  for(const lang of Object.keys(shown))shown[lang]=valueClauses(shown[lang],lang,edition);
  byId('compactGuide').hidden=!book.audit||!Object.keys(shown).some(l=>activeRules(l).includes('headings'));
  trail.length=0;
  dismiss(); clearJump();
  for(const pane of panes)pane.replaceChildren();
  source.replaceChildren();
  words=[];lines=[];implicit.clear();
  origins=edition.parts;
  signatures=edition.signatures;
  const alternative=edition.amendment?.sameSource ? book.editions[0] :
    book.diff && book.editions.find(e=>e!==edition);
  const other=alternative&&displayBlocks(alternative);
  const otherLinks=other&&alignRules(alternative,other);
  if(other)for(const lang of Object.keys(other))other[lang]=valueClauses(other[lang],lang,alternative);
  const names=new Map(Object.keys(shown).map(l=>[l,roleNames(edition,book.nouns,l)]));
  const shorten=byId('shortRoles');
  shortRoleLanguages.clear();
  function layout(blocks,e){
    for(const [lang,list] of Object.entries(blocks)){
      const heads=new Map(list.filter(b=>b.kind==='heading').map(b=>[b.origin+'.head',b]));
      const adapter=view?.layouts?.[lang];
      const standardLayout=(block,lang,tree)=>{
        const form=shortReference(block,tree,heads.get(tree.heading),locales[lang].anaphora);
        if(form&&e===edition)shortRoleLanguages.add(lang);
        return (shorten?.checked&&form)||conditionLayout(block,lang,tree);
      };
      const basic=clauseLayout(e,list,lang,adapter?undefined:standardLayout);
      const links=e===edition?aligned[lang]:otherLinks[lang];
      const typeset=byId('typeset').checked;
      const coordinate=activeRules(lang).includes('coordination');
      blocks[lang]=adapter && typeset ?
        adapter.blocks(basic,e,{roleNames,nameBindings,compact:activeRules(lang).includes('headings'),
          links}) : typeset ? ruleWords.composeProvisions(links,basic,e,lang,{
            coordinate,shorten:shorten?.checked??true,prefix:t('prefix',lang),
            available:()=>{if(e===edition)shortRoleLanguages.add(lang)}
          }) : basic;
      if(blocks[lang].length!==list.length||blocks[lang].some((b,i)=>
        b.origin!==list[i].origin||b.kind!==list[i].kind))
        throw Error('Layout changed paragraph identities in '+lang);
    }
  }
  layout(shown,edition);
  if(other)layout(other,alternative);
  displayed={};
  for(const [lang,links] of Object.entries(aligned)){
    displayed[lang]=ruleWords.checkedLayout(links,shown[lang]);
    shown[lang]=displayed[lang].blocks;
  }
  let number=0,clause=0,count=0;
  const groups=new Map();
  const structure=edition[book.language]??edition[Object.keys(shown)[0]];
  for(const [i,block] of structure.entries()){
    const id=referenceKey(block);
    const main=edition.primary.includes(id);
    if(!groups.has(id)){
      const box=add(main?reading:supplement,'section','','ruleGroup');
      box.dataset.key=id;
      groups.set(id,box);
    }
    const pair=add(groups.get(id),'div','','pair');
    pair.dataset.kind=block.kind;
    pair.dataset.origin=block.origin;
    if(block.kind==='heading'){
      if(main&&!edition.citations)pair.dataset.number=++number;
      clause=0;
    }
    if(block.kind==='clause'&&!(main&&edition.citations))pair.dataset.index=++clause;
    if(block.kind==='heading')count=structure.filter(b=>b.origin.startsWith(block.origin+'.c')).length;
    if(block.kind==='clause'&&count===1)pair.classList.add('only');
    for(const lang of Object.keys(shown)){
      const line=shown[lang][i];
      paragraph(pair,line,lang,other?.[lang][i]?.parts);
      const cell=pair.lastElementChild;
      const annotate=view?.layouts?.[lang]?.annotate;
      const standard=()=>annotateLayout(line,cell,lang,count);
      if(annotate)annotate(line,cell,standard);
      else standard();
      const compact=nameBindings(line,names.get(lang),locales[lang]);
      if(compact){
        const full=add(cell,'div','','binding');
        while(cell.firstChild!==full)full.append(cell.firstChild);
        const brief=add(cell,'div',compact.text,'substitution');
        const keys=add(brief,'div','','assumptionLinks');
        for(const {text,origin} of compact.bound.values()){
          const link=add(keys,'button',text.replace(/[‹›]/g,'')+' ↗','textAction');
          link.title=t('unique',lang);
          link.onclick=()=>navigate(link,findWord(origin,lang));
        }
      }
    }
  }
  // Source order can differ from dependency order. Keep every definition
  // with its grounds and every occurrence at its original address.
  if(edition.citations)for(const id of edition.primary)reading.append(groups.get(id));
  if(view?.decorate)Array.from(reading.children).forEach(view.decorate);
  byId('claimKey').hidden=byId('claimGuide').hidden=!words.some(w=>w.part.mention);
  edition.source.split('\n').slice(0,-1).forEach((text,i)=>{
    const line=add(source,'span',text,'src-line');
    line.dataset.origin=edition.origins[i];
    line.dataset.line=i+1;
    line.title=owner(line.dataset.origin);
    line.tabIndex=-1;
    lines.push(line);
  });
}
function highlight(word){
  clearRoleColors();
  const p=word?.part;
  // The explicit negator has its own span. A direct negative folds
  // both that span and the positive predicate into one expression.
  const split=p?.kind==='neg' && p.node.endsWith('.not');
  const scope=split?parentOf(p.node):p?.node;
  const direct=part=>part?.change?.rules.includes('negatives');
  const args=p?.mention?.slots.map(i=>parentOf(p.node)+'.'+i);
  const selected=new Set(word?.items);
  const carried=new Set(Array.from(implicitUses(p,word?.lang).values(),x=>x.dest.part.node));
  const bindings=new Set();
  if(p)for(const item of implicit.values())if(parentOf(item.node)===p.node)bindings.add(item.target);
  for(const w of words){
    const {el,part:q,items}=w;
    const covered=(p?.covers||q.covers)&&!p?.mention&&!q.mention&&items?.some(x=>selected.has(x));
    const hot=p && (p.node===q.node || covered || (split && direct(q) && scope===q.node) ||
      (direct(p) && q.node===scope+'.not'));
    const value=p?.kind==='value'&&displayedValue(w);
    const related=carried.has(q.node)||!!(p?.binds&&p.binds===q.target)||!!(q.binds&&q.binds===p?.target)||
      !!(p?.target && !!p.mention===!!q.mention &&
      (p.kind==='value'?value?.code===p.code&&value.target===p.target:p.target===q.target));
    const operand=args?args.includes(q.node):p && p.kind!=='heading' &&
      (q.node.startsWith(scope+'.') || (split && q.node===scope));
    el.classList.toggle('hot',!!hot);
    el.classList.toggle('related',!!related&&!hot);
    el.classList.toggle('operand',(!!operand||bindings.has(q.node))&&!hot&&!related);
  }
}
// The quoted proposition shares arguments with the surrounding test, but
// the two occurrences have separate destinations and different truth conditions.
function showClaim(word){
  const {part:p,lang}=word;
  const claim=p.mention?word:findWord(p.node+'.claim',lang);
  const panel=byId('claimView'), other=byId('otherPhrase');
  panel.hidden=other.hidden=!claim;
  panel.replaceChildren();
  if(!claim)return;
  const outer=findWord(parentOf(claim.part.node),lang);
  const partner=p.mention?outer:claim;
  setLanguage(panel,lang);
  add(panel,'small',t(p.mention?'claimMeaning':'mentioned',lang));
  if(!p.mention && claim.part.target)formalText(add(panel,'code',''),claim.part.code);
  for(const language of view.parallel?Object.keys(styledEdition.styles):[lang]){
    const row=add(panel,'div',findWord(claim.part.node,language).part.mention.meaning);
    setLanguage(row,language);
  }
  if(p.mention){
    add(panel,'small',t(outer.part.node===outer.part.target?'conclusion':'tested',lang));
    formalText(add(panel,'code',''),outer.part.code);
  }
  other.textContent=t(p.mention?'openOuter':'openClaim',lang);
  other.onclick=()=>{
    inspect(partner,true);
    focusOn(other);
  };
  return outer;
}
// Explain the two evaluations even when there is just one printed test.
// A shared phrase carries both occurrence IDs. Different subjects keep
// separate slots. A shortened threshold can likewise cover two counts.
function showScope({part,lang,items}) {
  const box=byId('scopeView'), links=displayed[lang];
  box.replaceChildren();
  box.hidden=true;
  if(!links||!items?.length||part.mention)return;
  const {index,projection}=links;
  if(part.fixed){
    const guard=index.byId.get(part.fixed);
    const [identity]=projection.words(guard.id);
    const [role]=projection.words(part.target);
    setLanguage(box,lang);
    box.hidden=false;
    add(box,'small',t('fixedByRule',lang));
    const list=add(box,'dl','');
    add(list,'dt',role.text);
    formalText(add(list,'dd','','term'),identity.code);
    const link=add(box,'button',t('conditionSource',lang),'textAction');
    link.onclick=()=>navigate(findWord(part.node,lang).el,null,guard.source.origin);
    return;
  }
  const pairs=new Set(),counts=new Set();
  function pair(call){
    if(call?.peer)pairs.add(call.purpose==='current'?call:index.byId.get(call.peer));
  }
  for(const item of items){
    if(item.op==='count')counts.add(item);
    if(item.op==='across'&&part.kind==='matching'){
      for(const call of index.calls)if(call.parent===item.id)pair(call);
    }else pair(item.op==='call'?item:index.byId.get(item.parent));
  }
  if(!pairs.size&&!counts.size)return;
  setLanguage(box,lang);
  box.hidden=false;
  if(pairs.size)add(box,'small',t('matchAnswers',lang));
  for(const here of pairs){
    const list=add(box,'dl','');
    for(const test of [here,index.byId.get(here.peer)]){
      const piece=projection.words(test.id).find(p=>['rule','input'].includes(p.kind));
      add(list,'dt',t(test===here?'currentRecord':'otherRecord',lang));
      const row=formalText(add(list,'dd','','term'),piece.code);
      row.dataset.occurrence=test.id;
    }
  }
  if(counts.size)add(box,'small',t('countOnce',lang));
  for(const count of counts){
    const list=add(box,'dl','');
    const name=projection.words(count.binders[0].id).find(p=>p.kind==='role');
    const condition=projection.words(count.id+'.r')[0];
    add(list,'dt',name.text.replace(/[‹›]/g,''));
    const row=formalText(add(list,'dd','','term'),condition.code);
    row.dataset.occurrence=count.id;
  }
}
// Structural references are independent of the displayed language and
// of which grounds happen to be live in the example record.
function showReferences(word){
  const box=byId('references'),{part:p,lang}=word;
  box.replaceChildren();
  box.hidden=true;
  if(p.mention)return;
  const graph=styledEdition.references;
  if(p.kind==='role'&&!p.fixed){
    const matches=implicitUses(p,lang);
    if(!matches.size)return;
    setLanguage(box,lang);
    const group=add(box,'div','');
    add(group,'small',t('implicitRoles',lang));
    for(const {term,dest} of matches.values()){
      const link=formalText(add(group,'button',''),(term.field||'$'+term.slot)+' · '+dest.part.code);
      link.onclick=()=>navigate(word.el,dest);
    }
    box.hidden=false;
    return;
  }
  if(p.kind==='value'||p.fixed){
    // Follow the typed constant to its actual occurrences. Repeated uses
    // in one definition share a link. Next use visits each occurrence.
    const matches=new Map();
    const value=displayedValue(word);
    for(const ref of uses({part:value,lang})){
      const rule=graph[ref.origin.split('.')[0]+'.head'];
      if(rule&&!matches.has(rule.name))matches.set(rule.name,ref);
    }
    if(!matches.size)return;
    setLanguage(box,lang);
    const group=add(box,'div','');
    add(group,'small',t('fixedUses',lang));
    for(const [name,ref] of matches){
      const link=add(group,'button',name);
      link.dir='ltr';
      link.title=phrase(styledEdition,lang,name);
      link.onclick=()=>navigate(word.el,ref,ref.part.node);
    }
    box.hidden=false;
    return;
  }
  if(!['input','rule'].includes(p.kind))return;
  const current=graph[p.target];
  const users=Object.keys(graph).filter(id=>graph[id].reads.includes(p.target));
  function row(title,ids){
    if(!ids.length)return;
    const group=add(box,'div','');
    add(group,'small',t(title,lang));
    for(const id of ids){
      const rule=graph[id];
      const name=rule?.name||id.slice('input.'.length);
      const link=add(group,'button',name);
      link.dir='ltr';
      // For inputs go to the actual test in this definition. That keeps
      // its arguments, polarity and current wording available to inspect.
      const dest=rule?findWord(id,lang):words.find(w=>w.lang===lang&&
        w.part.kind==='input'&&w.part.target===id&&
        w.part.node.startsWith(parentOf(p.target)+'.'));
      link.title=rule?phrase(styledEdition,lang,name):dest?.part.code||name;
      link.onclick=()=>navigate(word.el,dest,id);
    }
  }
  setLanguage(box,lang);
  row('reads',current?.reads||[]);
  row('readBy',users);
  // These are declared bindings, not inferred correspondences between
  // names. A single provider can fill several ports in opposite orders.
  const name=current?.name??p.target.slice('input.'.length);
  const library=displayed[lang]?.index.byId.get(p.target)?.library;
  for(const concept of styledEdition.concepts??[]){
    if(!concept.fields?.length)continue;
    const inputs=new Map(concept.inputs);
    for(const [port,fields] of concept.fields){
      const provider=inputs.get(port);
      const directlyRead=library===concept&&current?.reads.some(id=>
        (graph[id]?.name??id.slice('input.'.length))===provider);
      if(!provider||provider!==name&&!directlyRead)continue;
      const group=add(box,'details','','fieldMap');
      const summary=add(group,'summary',t('fieldMap',lang)+' ');
      add(summary,'bdi',concept.name+'.'+port+' → '+provider).dir='ltr';
      for(const [formal,local] of fields){
        const pair=add(group,'div','');
        pair.dir='ltr';
        add(pair,'bdi',formal);
        add(pair,'span','→');
        add(pair,'bdi',local);
      }
    }
  }
  box.hidden=!box.childElementCount;
}
function describe(word){
  const {part:p,origin,lang}=word;
  let [title,detail]=glossary[p.kind];
  const parent=p.slot && findWord(parentOf(p.node),lang);
  const outer=showClaim(word);
  showScope(word);
  showReferences(word);
  showRelationships(word,parent?.part||p);
  const provenance=byId('provenanceDetails'),plain=byId('relationships').hidden;
  const expanded=plain&&p.kind!=='value';
  provenance.classList.toggle('plain',expanded);
  provenance.open=expanded;
  const summary=provenance.querySelector('summary');
  summary.textContent=t('originDetails',lang);
  setLanguage(summary,lang);
  if(p.kind==='input'||p.kind==='rule'){
    if(p.code.startsWith('not ')){
      title+=' · negated';
      detail='The vocabulary maps this whole phrase to a negated '+(p.kind==='input'?'input test.':'rule reference.');
    }else if(p.target===p.node){
      title='Rule definition';
      detail='This phrase names the result. The labeled grounds below define when it holds.';
    }
  }
  if(p.kind==='report' && findWord(p.node+'.other',lang)){
    title='Question in the current record';
    detail='Compare this answer with the corresponding question about the other subject in the alternative record.';
  }
  if((p.kind==='input'||p.kind==='rule') && /\.view\.\d+\.(test|other)$/.test(p.node)){
    const other=p.node.endsWith('.other');
    const paired=other||findWord(parentOf(p.node)+'.other',lang);
    title+=paired?(other?' · alternative record':' · current record'):' · observed answer';
    detail+=paired?' The two marked questions must have the same answer across records.':
      ' Matching compares the answer to this test. Two records can agree here for different reasons.';
  }
  if(p.mention){
    title+=p.target?' · separate fact':' · wording only';
    detail=p.target?'The surrounding phrase mentions this claim. Its truth is a separate question.':'This book has no input or rule for the truth of this claim.';
    if(outer.part.code.startsWith('not '))detail='Only the surrounding test is negated. '+detail;
  }else if(outer){
    if(p.code.startsWith('not '))detail='The negation applies to the surrounding test. The claim itself stays positive.';
    else if(p.node!==p.target)detail=p.kind==='input'?'The record supplies the answer to this question about the claim.':'The grounds for this rule determine what is established about the claim.';
  }
  const evidence=byId('evidence');
  evidence.replaceChildren();
  if(p.kind==='input'){
    const table=styledEdition.tables[p.target.slice(6)];
    const policy={closed:'Unlisted rows count as false.',open:'Each unlisted row awaits its own finding.',
      required:'Every row read by the rules must be supplied.'};
    add(evidence,'small',table.policy+' input · whole table');
    add(evidence,'div',table.yes+' yes · '+table.no+' explicit no · '+table.varying+' varying · '+table.omitted+' unlisted');
    add(evidence,'div',policy[table.policy]);
    if(table.omitted)formalText(add(evidence,'code',''),'Example omission · '+table.examples[0]);
  }
  if(['role','type','value'].includes(p.kind)){
    const sort=p.kind==='value'?p.target.slice(5):p.kind==='role'?p.code.split(':').at(-1):p.code;
    const roster=styledEdition.rosters[sort];
    if(roster){
      add(evidence,'small',roster.carrier+' · '+roster.values.length+' possible values');
      add(evidence,'div',roster.values.join(', ')).dir='auto';
    }
  }
  evidence.hidden=!evidence.childElementCount;
  if(p.kind==='role' && p.target===p.node)
    detail='This introduces the role. Its type lists the possible values. Highlighted uses share this binding.';
  const library=displayed[lang]?.index.byId.get(p.target)?.library;
  const location=p.mention && !p.target?'':[library?.identity,owner(p.target||origin)].filter(Boolean).join(' · ');
  if(p.kind==='rule'){
    const requested=owner('supply.'+p.target.split('.')[0]);
    if(requested)detail+=' This definition supplies an input declared in '+requested+'.';
  }
  if(p.kind==='input'){
    const record=owner('fact.'+p.target.slice(6));
    if(record)detail+=' Observations come from '+record+'.';
  }
  if(p.change?.rules.includes('coordination')){
    title+=' · shared subject';
    detail='The preceding phrase supplies the subject. '+detail;
  }
  if(p.change?.rules.includes('headings')){
    title+=' · short wording';
    detail='The highlighted roles come from the heading. '+detail;
  }
  if(p.kind==='value'&&p.target.startsWith('type.'))title+=' · '+p.target.slice(5);
  if(p.typing)title+=' · '+p.typing;
  if(p.grammar)detail=p.grammar+'. '+detail;
  byId('kind').textContent=title;
  const label=word.el.closest('.pair').querySelector('.label');
  byId('groundName').hidden=!label;
  byId('groundName').textContent=label?.word.part.code||'';
  byId('groundName').dir='auto';
  byId('owner').hidden=!location;
  byId('owner').textContent=location;
  formalText(byId('code'),p.code);
  const explanation=byId('explanation');
  explanation.replaceChildren();
  if(parent&&!outer&&!p.mention&&p.node!==p.target){
    const field=signatures[parent.part.target]?.[p.slot-1]?.[0];
    explanation.append('Argument '+p.slot+(field?' ('+field+')':'')+' in ');
    formalText(add(explanation,'bdi',''),parent.part.code);
    explanation.append('. ');
  }
  explanation.append(detail);
  const separate=p.kind==='neg' && p.node.endsWith('.not');
  const opposite=view.parallel&&Object.keys(styledEdition.styles).find(l=>l!==lang);
  const folded=opposite && separate && findWord(parentOf(p.node),opposite)?.part;
  if(folded?.change?.rules.includes('negatives'))traceWording(folded,opposite);
  else traceWording(parent?.part||p,lang);
  if(p.expanded){
    const panel=byId('wording');
    panel.hidden=false;
    if(p.restriction)add(panel,'div',t('restriction',lang));
    if(p.binding)setLanguage(add(panel,'div',t(p.binding,lang)),lang);
    add(panel,'small',t('fullForm',lang));
    setLanguage(add(panel,'div',p.expanded),lang);
    if(p.formSource)add(panel,'div',p.formSource,'entry').dir='ltr';
    if(p.kind==='role'&&p.antecedent){
      const earlier=findWord(p.antecedent,lang);
      const link=add(panel,'button',locales[lang].anaphora.link+' '+earlier.part.text+' ↗','textAction');
      setLanguage(link,lang);
      link.onclick=()=>navigate(word.el,earlier);
    }
    if(p.assumption){
      const link=add(panel,'button',t('unique',lang)+' ↗','textAction');
      link.onclick=()=>navigate(word.el,findWord(p.assumption,lang));
    }
  }
  const patterns=byId('patterns');
  patterns.replaceChildren();
  const patternId=separate?parentOf(p.node):parent?parent.part.node:p.node;
  const pattern=findWord(patternId,lang)?.part;
  const fields=signatures[pattern?.target];
  const direct=plain&&!pattern?.mention&&fields?.length>1;
  for(const language of view.parallel?Object.keys(styledEdition.styles):[lang]){
    let template=findWord(patternId,language)?.part.pattern;
    if(!template)continue;
    const neg=findWord(patternId+'.not',language);
    if(neg)template=neg.part.text+' ('+template+')';
    const row=add(patterns,'div','');
    setLanguage(row,language);
    for(const bit of template.split(/(\$\d+)/)){
      if(!bit.startsWith('$'))row.append(bit);
      else{
        const slot=add(row,'bdi',bit,'role');
        slot.dir='ltr';
        if(direct)slot.dataset.linkedSlot=bit.slice(1);
        else if(Number(bit.slice(1))===p.slot)slot.style.background='#b7e6d9';
      }
    }
  }
  patterns.hidden=!!outer || !patterns.childElementCount;
  const slots=byId('slots');
  slots.replaceChildren();
  if(!patterns.hidden){
    for(let index=1; ;index++){
      const node=pattern?.resultSlots?.[index-1]??patternId+'.'+index;
      const hidden=inherited(node,lang);
      let source=hidden;
      while(source?.antecedent && inherited(source.antecedent,lang))source=inherited(source.antecedent,lang);
      let arg=findWord(source?.antecedent||source?.target||node,lang);
      // A noun can realize the classification and its subject together.
      // Keep the original argument code even when it has no separate span.
      if(!arg&&displayed[lang]&&(pattern?.resultSlots||pattern?.covers?.includes(node))){
        const {projection,words:realized}=displayed[lang];
        const term=projection.words(node).find(p=>p.node===node&&p.kind==='role');
        const phrase=realized(node).find(p=>p.covers?.includes(node)&&p.node!==patternId);
        if(term)arg={part:phrase?{...term,text:phrase.text}:term};
      }
      if(!arg)break;
      const row=add(slots,'div','');
      if(index===p.slot)row.className='current';
      const field=fields?.[index-1]?.[0];
      const label=formalText(add(row,'bdi',''),'$'+index+(field?' · '+field:''));
      if(direct)label.dataset.linkedSlot=index;
      const full=arg.part.antecedent&&findWord(arg.part.antecedent,lang);
      add(row,'bdi',(full||arg).part.text);
      if(hidden&&arg.part.binds===hidden.target&&arg.part.node===patternId){
        formalText(add(row,'bdi',''),hidden.code);
      }else if(hidden){
        row.classList.add('inherited');
        const reason=arg.part.binding==='eventWitness'?'fromEvent':hidden.antecedent?'fromSubject':'fromHeading';
        const button=add(row,'button',t(reason,lang)+' ↗');
        button.onclick=()=>navigate(word.el,arg);
      }else formalText(add(row,'bdi',''),arg.part.code);
    }
  }
  slots.hidden=!slots.childElementCount;
  const target=findWord(p.target,lang);
  const explore=byId('exploreRule');
  const head=target?.part;
  const name=head?.kind==='rule'&&head.node===head.target?styledEdition.references[head.node]?.name:null;
  explore.hidden=!name;
  explore.onclick=()=>{
    dismiss();
    openDesk('quick');
    view.query.choose(name);
  };
  const jump=byId('jump');
  jump.hidden=!p.target || target===word || p.node===p.target || p.covers?.includes(p.target)===true;
  jump.textContent=p.mention?'Go to fact definition':target?(p.kind==='role'?'Go to binding':'Go to rule'):(p.kind==='input'?'Go to input':'Go to type');
  byId('hint').textContent=jump.hidden?'Click to pin and inspect the source':'Click to pin · Ctrl / ⌘ + click or F12 to follow';
  byId('line').textContent='Source · '+sourceFor(origin).dataset.line;
  const refs=uses(word);
  byId('next').hidden=refs.length<2;
  byId('next').textContent='Next use · '+refs.length;
  const gloss=byId('gloss');
  const ui=locales[lang];
  setLanguage(gloss,lang);
  gloss.textContent=ui.gloss?.(p)||'';
  gloss.hidden=!gloss.textContent;
  explore.textContent=ui.ask;
  byId('close').setAttribute('aria-label',ui.dismiss);
  if(ui.jump){
    jump.textContent=ui.jump;
    byId('line').textContent=ui.line+' · '+sourceFor(origin).dataset.line;
    byId('next').textContent=ui.next+' · '+refs.length;
  }
}
function position(word,evt){
  popup.style.maxHeight=popup.style.top=popup.style.left='';
  const inDefinition=supplement.contains(word.el);
  popup.classList.toggle('inDefinition',inDefinition);
  if(mobile.matches&&inDefinition)return;
  const rects=Array.from(word.el.getClientRects());
  const box=rects.find(r=>evt && r.top<=evt.clientY && r.bottom>=evt.clientY) || rects[0];
  if(!box)return;
  // A verb can surround its arguments, even across a line break. Keep all
  // these spans clear. Logical operators can cover entire paragraphs.
  const id=word.part.slot?parentOf(word.part.node):word.part.node;
  const phrase=Array.from(word.el.closest('.pair').querySelectorAll('.word'))
    .filter(el=>el.word.lang===word.lang&&
      (el.word.part.node===id||el.word.part.slot&&parentOf(el.word.part.node)===id))
    .flatMap(el=>Array.from(el.getClientRects()));
  if(mobile.matches){
    const end=Math.max(box.bottom,...phrase.map(r=>r.bottom));
    const gap=popup.getBoundingClientRect().top-12;
    if(pinned&&end>gap)window.scrollBy(0,Math.min(end-gap+24,box.top-innerHeight*.2));
    return;
  }
  const start=Math.min(box.left,...phrase.map(r=>r.left));
  const end=Math.max(box.right,...phrase.map(r=>r.right));
  const above=Math.min(box.top,...phrase.map(r=>r.top))-20;
  const below=innerHeight-Math.max(box.bottom,...phrase.map(r=>r.bottom))-20;
  const {offsetWidth:w,offsetHeight:h}=popup;
  let left=Math.min(innerWidth-w-12,Math.max(12,box.left+(box.width-w)/2)),top;
  if(below>=h)top=innerHeight-below-10;
  else if(above>=h)top=above-h+10;
  else if(end+w+24<innerWidth||start>w+24){
    left=end+w+24<innerWidth?end+12:start-w-12;
  }else if(Math.max(above,below)>=220){
    popup.style.maxHeight=Math.max(above,below)+'px';
    top=above>=below?10:innerHeight-below-10;
  }else if(box.right+w+24<innerWidth)left=box.right+12;
  else if(box.left>w+24)left=box.left-w-12;
  top??=Math.min(innerHeight-h-10,Math.max(10,box.top-h/2));
  popup.style.left=left+'px';popup.style.top=top+'px';
}
byId('provenanceDetails').ontoggle=()=>{if(active)position(active)};
function inspect(word,lock,evt){
  active=word; pinned=lock;
  popup.scrollTop=0;
  highlight(word);describe(word);
  popup.classList.toggle('preview',!lock);
  popup.hidden=false;
  position(word,evt);
}
function dismiss(refocus=false){
  const was=active;
  active=null;pinned=false;popup.hidden=true;
  highlight(null);
  if(was && refocus)focusOn(was.el);
}
let navigating=false;
function focusOn(el){
  navigating=true;
  el.focus({preventScroll:true});
  navigating=false;
}
function clearJump(){
  byId('back').hidden=!trail.length;
  for(const el of document.querySelectorAll('.jump,.src-line.related'))el.classList.remove('jump','related');
}
function follow(word,mode){
  const {part:p,lang,origin}=word;
  let dest=null;
  if(mode==='next'){
    const refs=uses(word);
    const i=refs.findIndex(w=>w.part.node===p.node);
    dest=refs[(i+1)%refs.length];
  }else if(mode!=='source' && p.target!==p.node){
    dest=findWord(p.target,lang);
  }
  const key=mode==='source'||!p.target||p.target===p.node||p.covers?.includes(p.target)?origin:p.target;
  navigate(word.el,dest,key);
}
function navigate(from,dest,key){
  const tab=desk.open?desk.dataset.tab:null;
  if(tab)desk.close();
  if(dest&&!view.parallel)dest=findWord(dest.part.node,view.lang)||dest;
  const el=dest?dest.el:sourceFor(key);
  dismiss(); clearJump();
  if(!el)return;
  const details=byId('details');
  trail.push({el:from,y:scrollY,open:details.open,showText:view.showText,explain:view.explain,tab,
    ref:view.ref,refY:reference.scrollTop});
  if(dest){
    view.ref=supplement.contains(el)?el.closest('.ruleGroup').dataset.key:null;
    view.showText=false;
    if(!view.peek)view.explain=true;
    refreshSheet();
  }else{showReference(null);details.hidden=false}
  if(dest){
    for(const w of words)if(w.part.node===dest.part.node)w.el.classList.add('jump');
  }else{
    details.open=true;
    el.classList.add('jump');
    if(key.startsWith('input.')){
      const facts='fact.'+key.slice(6);
      for(const line of lines)if(line.dataset.origin===facts)line.classList.add('related');
    }
  }
  byId('back').hidden=false;
  const visible=el.getClientRects().length?el:el.closest('.pair');
  if(visible!==el){
    visible.tabIndex=-1;
    visible.classList.add('jump');
  }
  visible.scrollIntoView({block:'center'});
  focusOn(visible);
}
byId('back').onclick=()=>{
  const {el,y,open,showText,explain,tab,ref,refY}=trail.pop();
  dismiss();clearJump();
  if(trail.length && el.word){
    for(const w of words)if(w.part.node===el.word.part.node)w.el.classList.add('jump');
  }
  byId('details').open=open;
  byId('details').hidden=!open;
  Object.assign(view,{showText,explain,ref});
  refreshSheet();
  reference.scrollTop=refY;
  if(tab)openDesk(tab);
  window.scrollTo(0,y);
  focusOn(el);
};
byId('colors').onchange=()=>refreshSheet();
byId('jump').onclick=()=>follow(active,'definition');
byId('line').onclick=()=>follow(active,'source');
byId('next').onclick=()=>follow(active,'next');
byId('close').onclick=()=>dismiss(true);
for(const pane of panes){
  pane.addEventListener('pointerover',evt=>{
    if(!inspecting()||evt.pointerType==='touch'||pinned||mobile.matches)return;
    const word=evt.target.closest('.word')?.word;
    if(word&&!word.el.classList.contains('jump'))inspect(word,false,evt);
    else if(active)dismiss();
  });
  pane.addEventListener('pointerleave',()=>{if(!pinned && active)dismiss()});
  pane.addEventListener('focusin',evt=>{
    if(!navigating && evt.target.word && evt.target.matches(':focus-visible') && !mobile.matches)
      inspect(evt.target.word,false);
  });
  pane.addEventListener('click',evt=>{
    if(!inspecting())return;
    const word=evt.target.closest('.word')?.word;
    if(!word)return;
    if(evt.ctrlKey||evt.metaKey)follow(word,'definition');
    else if(active===word && pinned)dismiss();
    else {clearJump();inspect(word,true,evt)}
  });
}
document.addEventListener('pointerdown',evt=>{
  if(!evt.target.closest('.word') && !popup.contains(evt.target) && active)dismiss();
});
document.addEventListener('keydown',evt=>{
  if(desk.open)return;
  if(evt.key==='Escape'){
    if(active)dismiss(true);
    else if(trail.length)byId('back').click();
    else if(!reference.hidden)closeReference();
  }
  const word=evt.target.closest('.word')?.word;
  if(!word)return;
  if(evt.key==='F12'||(evt.key==='Enter'&&(evt.ctrlKey||evt.metaKey))){
    evt.preventDefault();follow(word,'definition');
  }else if(evt.key==='Enter'||evt.key===' '){
    evt.preventDefault();clearJump();inspect(word,true);focusOn(byId('close'));
  }
});
document.addEventListener('focusin',evt=>{
  if(!navigating && active && !evt.target.word && !popup.contains(evt.target))dismiss();
});
window.addEventListener('scroll',()=>{if(!pinned && active)dismiss()},{passive:true});
window.addEventListener('resize',()=>{if(active)position(active)});
