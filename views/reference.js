// All occurrences stay in the same inspector index. A reference is another
// viewport on that index, with its own scroll position.
const referenceKey=block=>block.kind==='assume'?'assume':block.origin.split('.')[0];

function showReference(key){
  view.ref=key;
  const open=key!=null;
  reference.hidden=!open;
  browseTree.layout();
  byId('definitions').setAttribute('aria-expanded',open);
  byId('definitionList').hidden=!!key;
  byId('refIndex').hidden=!key;
  for(const group of supplement.children)group.hidden=group.dataset.key!==key;
  if(open)reference.scrollTop=0;
}
function referenceMenu(){
  const {e,lang}=view;
  setLanguage(reference,lang);
  const button=byId('definitions');
  button.querySelector('span').textContent=t('definitions');
  button.title=t('definitions');
  button.setAttribute('aria-label',button.title);
  button.hidden=!supplement.childElementCount;
  byId('referenceTitle').textContent=t('definitions');
  byId('closeReference').setAttribute('aria-label',t('dismiss'));
  byId('refIndex').textContent=t('index');
  const list=byId('definitionList');
  if(list.edition!==e||list.lang!==lang){
    list.replaceChildren();
    list.edition=e;list.lang=lang;
    const sections=new Map();
    for(const group of supplement.children){
      const id=group.dataset.key;
      const label=id==='assume'?'assumptions':owner(id).startsWith('library ·')?'libraryGroup':
        owner(id).startsWith('book ·')?'supporting':'implementation';
      if(!sections.has(label)){
        const box=add(list,'section','');
        add(box,'h3',t(label));
        sections.set(label,box);
      }
      const block=e[lang].find(b=>b.origin===id);
      const name=block?headingName(e,block):null;
      const link=add(sections.get(label),'button',name?phrase(e,lang,name):t('assumptions'));
      link.dataset.key=id;
      link.onclick=()=>{
        dismiss();
        showReference(id);
        focusOn(byId('refIndex'));
      };
    }
  }
  showReference(view.ref);
}
function closeReference(){
  dismiss();
  if(trail.length&&trail.at(-1).ref==null&&view.ref)byId('back').click();
  else{
    trail.length=0;clearJump();
    showReference(null);
    focusOn(byId('definitions'));
  }
}
byId('definitions').onclick=()=>{
  if(!reference.hidden){closeReference();return}
  dismiss();showReference('');
  focusOn(byId('closeReference'));
};
byId('closeReference').onclick=closeReference;
byId('refIndex').onclick=()=>{
  const id=view.ref;
  dismiss();showReference('');
  focusOn(Array.from(byId('definitionList').querySelectorAll('button')).find(el=>el.dataset.key===id));
};

// Modifier preview never reflows prose or commits the inspection switch.
const inspecting=()=>view.explain||view.peek;
function syncInspection(){
  const enabled=inspecting();
  byId('guidance').hidden=!enabled;
  byId('guidance').textContent=t(view.showText?'explainText':'explainModel');
  for(const pane of panes)pane.classList.toggle('quiet',!enabled||!byId('colors').checked);
  byId('reader').classList.toggle('inspecting',enabled);
  for(const el of reading.querySelectorAll('.locator button'))el.disabled=!enabled;
  setInspection(enabled);
}
function preview(enabled){
  if(!view||view.peek===enabled)return;
  view.peek=enabled;
  if(!inspecting()){
    dismiss();
    for(const el of document.querySelectorAll('.word.jump'))el.classList.remove('jump');
  }
  syncInspection();
  if(enabled&&!view.explain&&!mobile.matches){
    const word=document.querySelector('.word:hover')?.word;
    if(word)inspect(word,false);
  }
}
document.addEventListener('keydown',evt=>{
  if((evt.key==='Control'||evt.key==='Meta')&&!desk.open&&!byId('reader').hidden)preview(true);
});
document.addEventListener('keyup',evt=>{
  if(!evt.ctrlKey&&!evt.metaKey)preview(false);
});
window.addEventListener('blur',()=>preview(false));
