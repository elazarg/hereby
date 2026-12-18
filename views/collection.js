// Hash routes work from an offline copy too. The query before the hash
// belongs to the bilingual wording preferences.
const regions=new Map(data.map(b=>[b.region,b.regionName]));
const topics=new Map(data.map(b=>[b.topic,b.section]));
const search=byId('search'), sourced=byId('sourced'), pick=byId('pick');
const normalizeText=s=>s.toLowerCase().normalize('NFKD').replace(/\p{M}/gu,'').replace(/[’'״“”‹›]/g,'');
const indexed=data.map(book=>{
  const title=[book.title,book.regionName,book.question,book.hebrew,book.cite,book.section,book.id,book.note];
  if(book.document){
    for(const doc of [book.document,...Object.values(book.document.translations)]){
      title.push(doc.title,doc.jurisdiction);
      for(const s of doc.sections)title.push(s.title,...s.paragraphs);
    }
  }
  const entries=book.editions.map((e,i)=>{
    const body=[book.labels?.[i],e.source,...(e.answers||[]).map(([q])=>q)];
    for(const {issue} of e.explore.readings||[]){
      body.push(...Object.values(issue.passage),issue.id,issue.question);
      for(const choice of issue.choices)body.push(choice.title,choice.byWhom,choice.reason,choice.reference);
    }
    for(const lang of Object.keys(e.styles))
      for(const b of [...e[lang],...e.styles[lang].blocks])body.push(b.parts.map(p=>p.text).join(''));
    return normalizeText(body.join(' '));
  });
  return {book,title:normalizeText(title.join(' ')),entries};
});
let region='',topic='',collectionHash='#library',matches=data;
const routeParts=()=>{
  const [path,raw]=location.hash.slice(1).split('?');
  const [id,slug]=path.split('/');
  return {id,slug,params:new URLSearchParams(raw)};
};
const goBook=b=>linkTo(b,0);
const regionButtons=new Map();
for(const [id,title] of [['','All regions'],...regions]){
  const button=add(byId('regions'),'button',title);
  button.onclick=()=>{region=id;filterBooks()};
  regionButtons.set(id,button);
}
const topicButtons=new Map();
for(const [id,title] of [['','All topics'],...topics]){
  const button=add(byId('topics'),'button',title);
  button.onclick=()=>{topic=id;filterBooks()};
  topicButtons.set(id,button);
}
for(const [id,title] of topics){
  const group=add(pick,'optgroup','');
  group.label=title;
  for(const b of data.filter(x=>x.topic===id))add(group,'option',b.title).value=b.id;
}
pick.onchange=()=>{location.hash=pick.value};
function filterBooks(save=true){
  const params=new URLSearchParams();
  if(region)params.set('region',region);
  if(topic)params.set('topic',topic);
  if(search.value.trim())params.set('q',search.value.trim());
  if(sourced.checked)params.set('texts','1');
  collectionHash='#library'+(params.size?'?'+params:'');
  if(save)browseTree.select(null,region);
  if(save)history.replaceState(null,'',collectionHash);
  byId('home').href=collectionHash;
  const terms=normalizeText(search.value).split(/\s+/).filter(Boolean);
  regionButtons.forEach((button,id)=>button.setAttribute('aria-pressed',region===id));
  topicButtons.forEach((button,id)=>{
    button.setAttribute('aria-pressed',topic===id);
    button.hidden=!!(id&&region&&id!==topic&&!data.some(b=>b.topic===id&&b.region===region));
  });
  const list=byId('results');
  list.replaceChildren();
  matches=[];
  const groups=region?topics.keys():regions.keys();
  for(const group of groups){
    let started=false;
    for(const {book:b,title,entries} of indexed){
      if((region&&region!==b.region)||(group!==(region?b.topic:b.region)))continue;
      if((topic && b.topic!==topic)||(sourced.checked && !b.cite))continue;
      const index=entries.findIndex(body=>terms.every(term=>title.includes(term)||body.includes(term)));
      if(index<0)continue;
      matches.push(b);
      if(!started){
        started=true;
        add(list,'h2',region?b.section:b.regionName);
      }
      const row=add(list,'a','','bookRow');
      row.href=linkTo(b,index);
      const name=add(row,'div','','bookTitle');
      const native=b.language;
      const titleNode=add(name,'strong',b.titles[native]);
      setLanguage(titleNode,native);
      if(b.document)add(name,'bdi',b.document.title).lang=native;
      const question=add(row,'div',b.question,'prompt');
      if(index)add(question,'span','Matched in '+(b.labels?.[index]||'Amendment'),'match');
      const meta=add(row,'div','','meta');
      add(meta,'span',b.cite||'Fictional example');
      if(b.editions.length>1)add(meta,'span',b.editions.length+' editions');
      add(row,'span','→','arrow').setAttribute('aria-hidden','true');
    }
  }
  const n=matches.length;
  byId('count').textContent=(n===data.length?n:n+' of '+data.length)+' examples';
  byId('resetFilters').hidden=!params.size;
  if(!n)add(list,'p','No examples match. Try a shorter phrase or clear the filters.','empty');
}
search.oninput=sourced.onchange=()=>filterBooks();
byId('resetFilters').onclick=()=>{
  region='';topic='';search.value='';sourced.checked=false;filterBooks();search.focus();
};
let focusSearch=false;
document.addEventListener('keydown',evt=>{
  if(desk.open||evt.ctrlKey||evt.metaKey||evt.altKey||evt.target.matches('input,select,textarea'))return;
  if(evt.key==='/'){
    evt.preventDefault();
    if(byId('collection').hidden){focusSearch=true;location.hash=collectionHash}
    else search.select();
  }
});
search.onkeydown=evt=>{
  if(evt.key==='Enter'&&matches.length===1)byId('results').querySelector('a').click();
};
function openCollection(params){
  if(active)dismiss();
  trail.length=0;clearJump();
  region=regions.has(params.get('region'))?params.get('region'):'';
  topic=topics.has(params.get('topic'))?params.get('topic'):'';
  search.value=params.get('q')||'';
  sourced.checked=params.get('texts')==='1';
  byId('homeLabel').textContent='Library';
  document.title='Law · Library';
  filterBooks(false);
  if(focusSearch){search.select();focusSearch=false}
}
function bookHeader(book){
  byId('homeLabel').textContent=collectionHash==='#library'?'All examples':'Search results';
  byId('home').href=collectionHash;
  byId('section').textContent=book.section;
  byId('section').href='#library?topic='+book.topic;
  byId('hebrew').textContent=book.hebrew;
  const provenance=byId('provenance');
  provenance.replaceChildren();
  if(book.cite){
    const a=add(provenance,'a',book.cite+' ↗');
    a.href=book.url;a.target='_blank';a.rel='noopener noreferrer';
  }else provenance.textContent='Fictional example';
  const sequence=matches.includes(book)&&matches.length>1?matches:data;
  const pos=sequence.indexOf(book);
  const next=byId('nextBooks');
  next.replaceChildren();
  for(const [key,delta,arrow] of [['previous',-1,'←'],['following',1,'→']]){
    const other=sequence[(pos+delta+sequence.length)%sequence.length];
    const link=byId(key);
    link.href=goBook(other);
    link.title=other.title;
    const end=add(next,'a',delta<0?arrow+' '+other.title:other.title+' '+arrow);
    end.href=link.href;
  }
}
function showDefinitions(e){
  const defs=byId('jumpList');
  defs.replaceChildren();
  add(defs,'option','Jump to a definition…').value='';
  const seen=new Set();
  for(const b of e.en)for(const p of b.parts){
    if(p.kind!=='rule'||p.node!==p.target||seen.has(p.node))continue;
    seen.add(p.node);
    add(defs,'option',p.code).value=p.node;
  }
  defs.onchange=()=>{
    if(defs.value)navigate(defs,findWord(defs.value,'en'));
    defs.value='';
  };
}
byId('toRules').onclick=()=>{
  desk.close();changeView({showText:false});
};
byId('toSource').onclick=()=>{
  const record=lines.find(line=>line.dataset.origin.startsWith('fact.'))||lines[0];
  navigate(byId('toSource'),null,record.dataset.origin);
};
function route(){
  if(desk.open)desk.close();
  const {id,slug,params}=routeParts();
  const b=data.find(x=>x.id===id);
  byId('collection').hidden=byId('languageNames').hidden=!!b;
  byId('reader').hidden=byId('bookNav').hidden=!b;
  byId('details').open=false;
  window.scrollTo(0,0);
  if(b){
    const which=Math.max(0,b.slugs?.indexOf(slug)??0);
    render(b,which);
  }else openCollection(params);
  browseTree.select(b,region);
}
