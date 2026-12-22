/*share:sheet*/
const sheet=byId('sheet'),desk=byId('desk');
let view,scale=100;
const headingPart=block=>block.parts.find(p=>p.kind==='rule'&&p.node===p.target);
// A printed call can escape its name. Follow the compiled reference
// instead of trying to recover a relation from the display code.
const headingName=(e,block)=>e.references[headingPart(block)?.target]?.name;
function headOf(e,lang,name){
  return e[lang].find(block=>block.kind==='heading'&&headingName(e,block)===name);
}
function phrase(e,lang,name){
  const block=headOf(e,lang,name);
  const parts=locales[lang].joinRoles?.(block.parts)||block.parts;
  return parts.filter(p=>p.kind!=='heading').map(p=>p.text).join('').replace(/[‹›]/g,'').trim();
}
/*/share:sheet*/
function renderPassages(doc){
  const body=byId('passages');
  body.replaceChildren();
  if(!doc)return;
  setLanguage(body,doc.lang);
  for(const s of doc.sections){
    const section=add(body,'section','','passage');
    const head=add(section,'h2','');
    if(s.number)add(head,'bdi',s.number+(Number(s.number)?'.':''),'number').dir=locales[doc.lang].dir;
    add(head,'span',s.title);
    const content=add(section,'div','','body');
    for(const text of s.paragraphs)add(content,'p',text);
    const links=add(content,'div','','passageLinks');
    add(links,'span',t(s.links.length?'links':'none',doc.lang));
    for(const name of s.links){
      const target=headOf(view.e,doc.lang,name);
      const link=add(links,'button',phrase(view.e,doc.lang,name));
      link.onclick=()=>navigate(link,findWord(headingPart(target).node,doc.lang));
    }
  }
}

/*share:layout*/
function annotateLayout(block,cell,lang,count){
  const spans=Array.from(cell.querySelectorAll('.word'));
  const mark=(el,caption,cls)=>{
    if(!el)return;
    el.classList.add('layoutToken',cls);
    const printed=add(el,'span','','literal');
    while(el.firstChild!==printed)printed.append(el.firstChild);
    if(caption)add(el,'span',caption,'reflow');
  };
  if(block.kind==='heading'){
    const lead=spans.filter(el=>el.word.part.kind==='heading');
    mark(lead[0],null,'intro');
    const ending=block.valueHead||t(count>1?'one':'prefix',lang);
    mark(lead.at(-1),block.unless||block.attached?null:' '+ending+' ','if');
    if(lang==='en')cell.classList.add('sentence');
  }
  if(block.kind!=='clause'||block.introduced||block.witnessScope)return;
  const intro=spans.find(el=>el.word.part.kind==='witness');
  if(!intro)return;
  const boundary=bindingBoundary(block);
  if(!boundary){
    if(t('someValues',lang))mark(intro,t('someValues',lang),'exists');
    return;
  }
  const seam=spans.find(el=>el.word.part===boundary);
  mark(intro,t('match',lang),'bind');
  mark(seam,t('same',lang),'require');
  const last=spans.filter(el=>el.word.part.node.startsWith(block.origin+'.w.')).at(-1);
  const punctuation=last.nextSibling;
  if(punctuation?.nodeType===3&&punctuation.data===','){
    const end=document.createElement('span');
    end.className='literal';
    punctuation.replaceWith(end);end.append(punctuation);
    const split=document.createElement('br');split.className='reflow';end.after(split);
  }
}
/*/share:layout*/
// A source location identifies the passage used to model this paragraph.
// The order of rules, the order of alternatives and source numbers differ.
function locationText(doc,place,lang){
  const section=doc.sections[place.section];
  const part=place.part?.[lang]??place.part?.[doc.lang];
  return section.number+(part?'('+part+')':'');
}
function ruleLocations(book,e,id,lang){
  const doc=book.document,pins=e.citations;
  const places=pins[id]??Object.entries(pins).filter(([k])=>k.startsWith(id+'.c')).flatMap(([,v])=>v);
  const texts=places.map(p=>locationText(doc,p,lang));
  return [...new Set(texts.filter(Boolean))].join(', ');
}
function locateParagraphs(){
  const {book,e,lang}=view;
  reading.classList.toggle('cited',!!e.citations);
  if(!e.citations)return;
  const doc=book.document;
  for(const row of reading.querySelectorAll('.pair:is([data-kind=heading],[data-kind=clause])')){
    const places=e.citations[row.dataset.origin];
    if(!places)continue;
    let marker=row.querySelector('.locator');
    if(!marker){
      marker=add(row,'span','','locator');
      row.prepend(marker);
    }
    if(marker.dataset.lang===lang)continue;
    marker.dataset.lang=lang;
    marker.replaceChildren();
    marker.classList.remove('named');
    for(const place of places){
      const number=locationText(doc,place,lang);
      if(!number)continue;
      const work=doc.sections[place.section].work?.[lang];
      const caption=work&&locales[lang].provision?.(number,work);
      if(caption)marker.classList.add('named');
      const link=add(marker,'button','');
      add(link,'span',caption||number);
      link.dir=caption||place.part?locales[lang].dir:'ltr';
      link.title=(doc.translations[lang]??doc).sections[place.section].title;
      link.setAttribute('aria-label',caption||number+' · '+link.title);
      link.onclick=()=>{
        if(!inspecting())return;
        byId('readSource').click();
        const section=byId('passages').children[place.section];
        const destination=section.querySelectorAll('.body>p')[place.paragraph]??section;
        destination.scrollIntoView({block:'start'});
        destination.tabIndex=-1;
        destination.focus({preventScroll:true});
      };
    }
    if(marker.children.length>1)marker.classList.add('multiple');
  }
}
function refreshSheet(){
  const {book:b,lang,parallel,showText,explain,which}=view;
  const doc=b.document,ui=locales[lang];
  const translation=doc?.translations[lang],passage=translation||doc;
  if(passage&&byId('passages').lang!==passage.lang)renderPassages(passage);
  const literal=!byId('typeset').checked;
  const name=b.titles[lang];
  const title=showText?passage.title:name;
  setPageTitle(title);
  setLanguage(sheet,lang);
  setLanguage(byId('bookNav'),lang);
  setLanguage(desk,lang);
  browseTree.localize(lang);
  byId('homeLabel').textContent=ui.library;
  byId('readSource').hidden=!doc;
  byId('readModel').hidden=!doc;
  for(const [id,text,pressed] of [['readSource',translation?ui.translated:ui.source,showText],['readModel',ui.model,!showText],['insight',ui.inspect,explain]]){
    const button=byId(id);
    const short=id==='readSource'?(translation?ui.shortTranslation:ui.shortText):id==='readModel'?ui.shortRules:null;
    if(short){
      button.replaceChildren();
      add(button,'span',text,'longLabel');
      add(button,'span',short,'shortLabel');
    }else (id==='insight'?button.querySelector('span'):button).textContent=text;
    button.setAttribute('aria-pressed',pressed);
    button.setAttribute('aria-label',text);
  }
  byId('ask').querySelector('span').textContent=ui.ask;
  byId('ask').title=ui.shortcut;
  byId('ask').setAttribute('aria-label',ui.ask);
  byId('options').title=ui.options;
  byId('options').setAttribute('aria-label',ui.options);
  for(const option of byId('language').options){
    const l=option.value;
    if(l==='parallel')continue;
    const label=l===view.native?'original':showText&&doc.translations[l]?'draft':'translation';
    option.textContent=locales[l].name+' · '+t(label,view.native);
  }
  byId('language').value=parallel?'parallel':lang;
  byId('language').setAttribute('aria-label',ui.language);
  byId('languageLabel').textContent=parallel?ui.parallel:ui.name;
  byId('passages').hidden=!showText;
  reading.hidden=showText;
  locateParagraphs();
  for(const pane of panes){
    pane.classList.toggle('named',byId('nouns').checked&&!literal);
    pane.classList.toggle('parallel',parallel);
    for(const el of pane.querySelectorAll('.pair[data-index]')){
      const i=el.dataset.index;
      el.dataset.number=ui.letters?.[i-1]||i;
    }
    pane.classList.toggle('typeset',!literal);
    for(const el of pane.querySelectorAll('.pair>[lang]'))el.hidden=!parallel&&el.lang!==lang;
  }
  byId('reader').classList.toggle('explaining',explain);
  setLanguage(byId('guidance'),lang);
  sheet.classList.toggle('wide',parallel);
  byId('insight').title=showText?ui.explainText:ui.explainModel;
  referenceMenu();
  syncInspection();
  byId('paperTitle').textContent=title;
  byId('jurisdiction').textContent=showText?passage.jurisdiction:doc?ui.generated:ui.fiction;
  const cite=byId('citation');
  cite.hidden=!b.url;
  if(b.url){cite.textContent=ui.link+' ↗';cite.href=b.url}
  const sub=byId('subtitle');
  sub.replaceChildren();
  if(showText){
    if(translation)add(sub,'strong',ui.draft);
    add(sub,'span',doc.full?name:ui.label+' · '+name);
  }
  else if(lang!==view.native)add(sub,'span',ui.translation);
  if(!showText&&which){
    const editions=add(sub,'button',b.labels?.[which]||(which?'Amendment':'Original'),'editionLink');
    editions.dir='auto';editions.onclick=()=>openDesk('case');
  }
  sub.hidden=!sub.childElementCount;
  byId('imprint').textContent=showText?doc.credit:'';
  byId('imprint').hidden=!byId('imprint').textContent;
  byId('back').textContent='↩ '+ui.back;
  byId('print').textContent=ui.print;
  for(const key of ['shrink','enlarge','closeDesk']){
    const button=byId(key);
    button.title=key==='closeDesk'?ui.dismiss:ui[key];
    button.setAttribute('aria-label',button.title);
  }
  byId('layoutOption').querySelector('span').textContent=ui.typeset;
  byId('roleOption').querySelector('span').textContent=ui.anaphora?.option||'';
  byId('roleOption').hidden=!(parallel?Object.keys(view.e.styles):[lang]).some(l=>shortRoleLanguages.has(l));
  byId('nounOption').hidden=!panes.some(p=>p.querySelector('.substitution'));
  byId('nounOption').querySelector('span').textContent=ui.nouns;
  byId('showCode').textContent=ui.code;
  for(const tab of byId('tabs').children){
    tab.textContent=ui[tab.dataset.tab];
    if(tab.dataset.tab==='interview')tab.hidden=!view.e.interviews;
  }
}
/*share:navigation*/
function changeView(next){
  const anchor=Array.from(sheet.querySelectorAll('.passage,.pair')).find(el=>el.getBoundingClientRect().bottom>100);
  const y=anchor?.getBoundingClientRect().top;
  const index=anchor&&Array.from(anchor.parentNode.children).indexOf(anchor);
  const same=view.showText===next.showText||next.showText===undefined;
  dismiss();trail.length=0;clearJump();
  if(next.showText)view.ref=null;
  Object.assign(view,next);
  refreshSheet();
  if(same&&anchor&&scrollY>0){
    const target=anchor.isConnected?anchor:byId('passages').children[index];
    if(target)window.scrollBy(0,target.getBoundingClientRect().top-y);
  }
  else window.scrollTo(0,0);
}
/*/share:navigation*/
byId('readSource').onclick=()=>changeView({showText:true,ref:null,parallel:false,
  lang:view.book.document.translations[view.lang]?view.lang:view.native});
byId('readModel').onclick=()=>changeView({showText:false});
byId('language').onchange=evt=>{
  const chosen=evt.target.value;
  const translated=view.book.document?.translations[chosen];
  const showText=view.showText&&(chosen===view.native||!!translated);
  changeView({showText,parallel:chosen==='parallel',lang:chosen==='parallel'?view.native:chosen});
};
byId('insight').onclick=()=>changeView({explain:!view.explain});
byId('nouns').onchange=()=>changeView({});
byId('shortRoles').onchange=byId('typeset').onchange=()=>{
  showBook(view.book,view.e);
  refreshSheet();
};
byId('ask').onclick=()=>openDesk('quick');
byId('options').onclick=()=>openDesk('settings');
byId('closeDesk').onclick=()=>desk.close();
desk.onclick=evt=>{
  if(evt.target!==desk)return;
  const r=desk.getBoundingClientRect();
  if(evt.clientX<r.left||evt.clientX>r.right||evt.clientY<r.top||evt.clientY>r.bottom)desk.close();
};
byId('print').onclick=()=>{desk.close();window.print()};
for(const [id,step] of [['shrink',-10],['enlarge',10]]){
  byId(id).onclick=()=>{
    scale=Math.max(80,Math.min(160,scale+step));
    byId('reader').style.setProperty('--zoom',scale/100);
  };
}
byId('showCode').onclick=()=>navigate(byId('options'),null,lines[0].dataset.origin);
for(const button of byId('tabs').children)button.onclick=()=>openDesk(button.dataset.tab);

function openDesk(tab){
  dismiss();preview(false);
  if(tab==='interview'&&!view.e.interviews)tab='quick';
  if(tab==='lab'||tab==='quick')view.ensureExplorer();
  desk.dataset.tab=tab;
  byId('tabs').hidden=tab==='settings';
  for(const button of byId('tabs').children)button.setAttribute('aria-pressed',button.dataset.tab===tab);
  for(const key of ['settings','quick','lab','case','interview'])byId(key).hidden=key!==tab;
  if(tab==='interview'){
    view.interview??=makeInterview(byId('interview'),view);
    view.interview.open();
  }else if(routeParts().params.has('interview'))history.replaceState(null,'',view.base);
  byId('deskTitle').textContent=tab==='settings'?t('options'):byId('paperTitle').textContent;
  if(!desk.open)desk.showModal();
  desk.scrollTop=0;
  if(tab==='quick')view.query.open();
  if(tab==='lab')history.replaceState(null,'',view.address);
  view.deskHash=location.hash;
}
desk.addEventListener('close',()=>{
  // The close event is queued. A new deep link can arrive before hashchange.
  if(!view||desk.open||location.hash!==view.deskHash)return;
  const {id,params}=routeParts();
  if(id===view.book.id&&(params.has('explore')||params.has('case')||params.has('ask')||params.has('interview')))history.replaceState(null,'',view.base);
});
document.addEventListener('keydown',evt=>{
  if(desk.open||!view||byId('reader').hidden||evt.defaultPrevented||evt.altKey||evt.metaKey||evt.ctrlKey||
      evt.target.matches('input,select,textarea'))return;
  if(evt.code==='KeyQ'){evt.preventDefault();openDesk('quick')}
});
function startReader(book,e,which,params,slug,jump){
  const native=book.language;
  const base=linkTo(book,which);
  view={book,e,which,native,lang:native,explain:false,showText:false,parallel:false,ref:null,peek:false,base,
    interviewMode:params.get('interview')};
  byId('interview').replaceChildren();
  byId('details').hidden=true;
  const language=byId('language');
  language.replaceChildren();
  for(const lang of [native,...Object.keys(e.styles).filter(l=>l!==native)]){
    add(language,'option','').value=lang;
  }
  add(language,'option',t('parallel',native)).value='parallel';
  renderPassages(book.document);
  refreshSheet();
  const panel=byId('explorer');
  panel.choose=null;
  view.ensureExplorer=()=>{
    if(panel.choose)return;
    const phrases=new Map(e.explore.relations.map(r=>[r.name,phrase(e,'en',r.name)]));
    view.query=makeQuery(byId('quick'),e,jump);
    panel.choose=mountExplorer(panel,e.explore,{preset:e.start,base,slug,params,jump,phrases,editions:book.editions,
      onUpdate:view.query.update,onAddress:address=>{
        view.address=address;
        if(desk.open&&desk.dataset.tab==='lab'){
          history.replaceState(null,'',address);
          view.deskHash=location.hash;
        }
      }});
  };
  if(params.has('interview')&&e.interviews)openDesk('interview');
  else if(params.has('explore')||params.has('compare')||(slug&&!which&&e.start)||params.has('both'))openDesk('lab');
  else if(params.has('case'))openDesk('case');
  else if(params.has('ask')){
    openDesk('quick');
    view.query.enter(params.getAll('ask'));
  }else if(params.has('rule')){
    const block=headOf(e,native,params.get('rule'));
    if(block){
      if(e.primary.includes(block.origin)){
        findWord(headingPart(block).node,native).el.closest('.pair').scrollIntoView({block:'center'});
      }else showReference(block.origin);
      // Link to the first direct use within a rule by name, independently
      // of the paragraph numbers or the order of words in the projection.
      const test=params.get('inspect');
      const selected=test&&words.find(({part:p,lang,origin})=>
        lang===native&&origin.startsWith(block.origin+'.')&&!p.mention&&
        (p.kind==='rule'?e.references[p.target]?.name===test:
          p.kind==='value'?p.code===test:p.kind==='input'&&p.target==='input.'+test));
      if(selected){
        view.explain=true;
        refreshSheet();
        selected.el.scrollIntoView({block:'center'});
        inspect(selected,true);
      }
    }
  }
}
