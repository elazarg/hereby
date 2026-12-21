// Every block set is generated and checked by the printer. The browser only
// selects a checked set for each language. No text is rewritten here.
const wordingRules={
  negatives:'Use direct negatives',
  headings:'Carry roles from the heading',
  coordination:'Share a repeated subject'
};
const presets={explicit:[],direct:['negatives'],compact:Object.keys(wordingRules)};
const styleControls={};
let styledBook,styledEdition;
const activeRules=lang=>Object.keys(wordingRules).filter(key=>styleControls[lang].checks[key].checked);
function storedStyle(lang) {
  const query=new URLSearchParams(location.search).get(lang);
  let saved;
  try{saved=localStorage.getItem('law.style.'+lang)}catch{}
  const raw=query??saved??'compact';
  if(Object.hasOwn(presets,raw))return presets[raw];
  const rules=raw.split(',');
  return rules.every(k=>Object.hasOwn(wordingRules,k))?rules:presets.compact;
}
function displayBlocks(edition) {
  const blocks={};
  for(const lang of Object.keys(edition.styles)){
    const styles=edition.styles[lang];
    const list=edition[lang].slice();
    for(const [i,j] of styles.versions[activeRules(lang).join(',')])list[i]=styles.blocks[j];
    blocks[lang]=list;
  }
  return blocks;
}
function changesOf(blocks){
  const changed=new Map();
  for(const {parts} of blocks)for(const p of parts)if(p.change)changed.set(p.node,p.change);
  return changed;
}
function styleSummary(edition,shown){
  for(const lang of Object.keys(edition.styles)){
    const {preset,examples,checks}=styleControls[lang];
    const selected=activeRules(lang).join(',');
    preset.value=Object.keys(presets).find(k=>presets[k].join(',')===selected)||'custom';
    const changes=changesOf(shown[lang]);
    const available=new Set();
    for(const block of [...edition[lang],...edition.styles[lang].blocks])
      for(const part of block.parts)for(const rule of part.change?.rules||[])available.add(rule);
    for(const [k,input] of Object.entries(checks)){
      const possible=available.has(k);
      input.closest('label').classList.toggle('unused',!possible);
      input.title=possible?'':'No example in this edition';
    }
    examples.textContent=changes.size?changes.size+(changes.size===1?' change':' changes')+' ↗':'Full wording';
    examples.disabled=!changes.size;
    let i=0;
    examples.onclick=()=>{
      const node=[...changes.keys()][i++%changes.size];
      const dest=findWord(node,lang);
      if(dest){navigate(examples,dest);inspect(dest,true)}
    };
  }
}
function updateStyle(lang) {
  const value=activeRules(lang).join(',')||'explicit';
  try{localStorage.setItem('law.style.'+lang,value)}catch{}
  const url=new URL(location.href);
  if(url.searchParams.has(lang)){
    url.searchParams.set(lang,value);
    history.replaceState(null,'',url);
  }
  showBook(styledBook,styledEdition);
  refreshSheet();
  byId('switches').querySelector('input')?.dispatchEvent(new Event('change'));
}
for(const [lang,{name:title}] of Object.entries(locales)){
  const box=add(byId('level'),'div','');
  const label=add(box,'label',title+' ');
  const preset=add(label,'select','');
  preset.id='style-'+lang;
  preset.setAttribute('aria-label',title+' reading style');
  for(const key of [...Object.keys(presets),'custom']){
    const option=add(preset,'option',key[0].toUpperCase()+key.slice(1));
    option.value=key;
    option.disabled=key==='custom';
  }
  const examples=add(box,'button','','changes');
  examples.title='Inspect the next wording change in '+title;
  const panel=add(byId('ruleList'),'fieldset','');
  add(panel,'legend',title);
  const checks={}, initial=storedStyle(lang);
  for(const [key,description] of Object.entries(wordingRules)){
    const label=add(panel,'label',''), input=add(label,'input','');
    input.type='checkbox';input.value=key;input.checked=initial.includes(key);
    label.append(description);
    checks[key]=input;
    input.onchange=()=>updateStyle(lang);
  }
  styleControls[lang]={preset,checks,examples};
  preset.onchange=()=>{
    for(const [key,box] of Object.entries(checks))box.checked=presets[preset.value].includes(key);
    updateStyle(lang);
  };
}
byId('markChanges').onchange=evt=>panes.forEach(p=>p.classList.toggle('markChanges',evt.target.checked));
byId('hideTerms').onchange=evt=>{
  panes.forEach(p=>p.classList.toggle('hideTerms',evt.target.checked));
  showBook(view.book,view.e);
  refreshSheet();
};

function traceWording(p,lang) {
  const panel=byId('wording');
  panel.replaceChildren();
  panel.hidden=!p.change&&!p.lexicalKeys;
  if(panel.hidden)return;
  if(p.change){
    add(panel,'small',p.change.rules.map(k=>wordingRules[k]).join(' · '));
    const phrase=add(panel,'div',p.change.expanded);
    setLanguage(phrase,lang);
  }
  const entries=styledEdition.styles[lang].dictionary;
  for(const key of new Set([...(p.change?.keys??[]),...(p.lexicalKeys??[])])){
    const row=entries[key];
    const line=add(panel,'div',row.file+' · line '+row.line+' · '+row.key,'entry');
    line.dir='ltr';
  }
}
