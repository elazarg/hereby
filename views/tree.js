// The panel has a physical side, independent of each book's reading direction.
// The normal links still work in a new tab, offline and on project Pages.
const browseTree=(()=>{
  const panel=byId('libraryTree'),toggle=byId('browse'),side=byId('treeSide');
  const shade=byId('treeShade'),main=document.querySelector('main');
  const narrow=matchMedia('(max-width:1120px)');
  const branches=new Map(),items=new Map();
  const labels={
    en:{browse:'Browse',title:'Contents',side:'Browsing panel',left:'Left',right:'Right',
      moveLeft:'Move left',moveRight:'Move right',rules:'Rules'},
    he:{browse:'עיון',title:'תוכן העניינים',side:'מיקום תוכן העניינים',left:'שמאל',right:'ימין',
      moveLeft:'העברה לשמאל',moveRight:'העברה לימין',rules:'כללים'}
  };
  const stored=key=>{try{return localStorage.getItem('law.tree.'+key)}catch{return null}};
  const save=(key,value)=>{try{localStorage.setItem('law.tree.'+key,value)}catch{}};
  let expanded=stored('open')==='true',drawer=false,selected=null;
  side.value=stored('side')==='right'?'right':'left';
  function localize(lang){
    const text=labels[lang];
    setLanguage(panel,lang);
    toggle.title=text.title;
    toggle.setAttribute('aria-label',text.title);
    toggle.querySelector('span').textContent=text.browse;
    byId('treeHeading').textContent=text.title;
    byId('closeTree').setAttribute('aria-label',t('dismiss',lang));
    byId('treeChoice').querySelector('span').textContent=text.side;
    for(const option of side.options)option.textContent=text[option.value];
    byId('moveTree').textContent=side.value==='left'?text.moveRight:text.moveLeft;
  }
  function layout(){
    const mobile=narrow.matches;
    // Give an open definition the space normally occupied by the tree.
    const open=mobile?drawer:expanded&&(reference.hidden||byId('reader').hidden);
    panel.hidden=!open;
    document.body.dataset.side=side.value;
    document.body.classList.toggle('docked',open&&!mobile);
    shade.hidden=!(open&&mobile);
    main.inert=!shade.hidden;
    toggle.setAttribute('aria-expanded',open);
  }
  side.onchange=()=>{
    save('side',side.value);
    localize(panel.lang);
    layout();
  };
  byId('moveTree').onclick=()=>{
    side.value=side.value==='left'?'right':'left';
    side.onchange();
  };
  function setOpen(open){
    if(narrow.matches)drawer=open;
    else{
      expanded=open;
      save('open',expanded);
      if(open&&!reference.hidden)closeReference();
    }
    layout();
    if(!open)toggle.focus({preventScroll:true});
    else{
      byId('closeTree').focus({preventScroll:true});
      reveal();
    }
  }
  toggle.onclick=()=>setOpen(panel.hidden);
  shade.onclick=byId('closeTree').onclick=()=>setOpen(false);
  narrow.addEventListener('change',()=>{drawer=false;layout()});
  document.addEventListener('keydown',evt=>{
    if(evt.key==='Escape'&&!desk.open&&(drawer||panel.contains(evt.target))){
      evt.stopImmediatePropagation();
      setOpen(false);
    }
    if(drawer)evt.stopPropagation();
  },true);
  function reveal(){
    if(panel.hidden||!selected)return;
    const row=selected.getBoundingClientRect();
    if(row.top<byId('treeHeading').parentElement.offsetHeight||row.bottom>panel.clientHeight)
      panel.scrollTop+=row.top-panel.clientHeight/3;
  }
  function showRules(item,open){
    item.button.setAttribute('aria-expanded',open);
    item.links.hidden=!open;
  }
  for(const [id,title] of regions){
    const group=add(byId('branches'),'details','');
    const summary=add(group,'summary','');
    add(summary,'bdi',title);
    const list=data.filter(b=>b.region===id);
    add(summary,'span',list.length);
    branches.set(id,group);
    for(const book of list){
      const wrap=add(group,'div','','treeBook');
      const row=add(wrap,'div','','treeRow');
      const button=add(row,'button','');
      const link=add(row,'a',book.titles[book.language]);
      setLanguage(link,book.language);
      link.href=linkTo(book,0);
      link.title=book.document?.title||book.title;
      const links=add(wrap,'div','','treeRules');
      links.id='contents-'+book.id;
      button.setAttribute('aria-controls',links.id);
      button.setAttribute('aria-label',labels[book.language].rules+' · '+link.textContent);
      const item={wrap,button,link,links};
      items.set(book,item);
      button.onclick=()=>showRules(item,links.hidden);
      showRules(item,false);
    }
  }
  function entries(book,item,edition){
    if(item.edition===edition)return;
    item.edition=edition;
    const e=book.editions[edition],lang=book.language;
    item.links.replaceChildren();
    setLanguage(item.links,lang);
    for(const [i,id] of e.primary.entries()){
      const head=e[lang].find(b=>b.origin===id);
      const name=headingName(e,head);
      const link=add(item.links,'a','');
      link.href=linkTo(book,edition)+'?rule='+encodeURIComponent(name);
      link.dataset.rule=name;
      const label=e.citations?ruleLocations(book,e,id,lang):i+1;
      add(link,'span',label||'•').dir=locales[lang].dir;
      add(link,'span',phrase(e,lang,name));
    }
  }
  panel.addEventListener('click',evt=>{
    const link=evt.target.closest('a');
    if(!link||evt.ctrlKey||evt.metaKey||evt.shiftKey||evt.altKey)return;
    if(narrow.matches)setOpen(false);
    if(link.href===location.href){
      evt.preventDefault();
      route();
    }
  });
  function select(book,region){
    drawer=false;
    if(!book)localize('en');
    const {params}=routeParts();
    selected=null;
    for(const [id,group] of branches){
      const current=id===(book?.region||region);
      if(current)group.open=true;
      group.classList.toggle('current',current);
    }
    for(const [b,item] of items){
      const current=b===book;
      entries(b,item,current?view.which:0);
      item.wrap.classList.toggle('current',current);
      if(current){
        item.link.setAttribute('aria-current','page');
        showRules(item,true);
        selected=item.link;
      }else item.link.removeAttribute('aria-current');
      for(const a of item.links.children){
        if(current&&a.dataset.rule===params.get('rule')){
          a.setAttribute('aria-current','location');
          selected=a;
        }else a.removeAttribute('aria-current');
      }
    }
    layout();
    reveal();
  }
  return {select,layout,localize};
})();
