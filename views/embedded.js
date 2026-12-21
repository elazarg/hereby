// One projection surface per document. Application routes and source records
// stay with the host. Language adapters only see the checked display blocks.
function createHerebyProjection({layouts={}, onLayout=()=>{}}={}){
  const byId=id=>document.getElementById(id);
  const browseTree={layout:onLayout};
  /*PROJECTION*/

  const reader=byId('reader'), languages=byId('modelLanguage');
  const localToggle=byId('explainModel');
  const loaded=new WeakMap();
  function decode(version){
    if(!loaded.has(version)){
      const bytes=Uint8Array.from(atob(version.model),c=>c.charCodeAt(0));
      const stream=new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'));
      loaded.set(version,new Response(stream).json());
    }
    return loaded.get(version);
  }

  function refreshSheet(){
    const {lang,e,parallel,explain,toggle}=view;
    const ui=locales[lang];
    setLanguage(sheet,lang);
    for(const pane of panes){
      pane.classList.toggle('parallel',parallel);
      pane.classList.toggle('typeset',byId('typeset').checked);
      for(const el of pane.querySelectorAll('.pair[data-index]')){
        const i=el.dataset.index;
        el.dataset.number=ui.letters?.[i-1]||i;
      }
      for(const el of pane.querySelectorAll('.pair>[lang]'))el.hidden=!parallel&&el.lang!==lang;
    }
    reader.classList.toggle('explaining',explain);
    toggle.setAttribute('aria-pressed',String(explain));
    localToggle.textContent=ui.inspect;
    byId('back').textContent='↩ '+ui.back;
    byId('options').textContent=ui.options;
    byId('modelName').textContent=ui.generated;
    byId('instructions').textContent=ui.explainModel;
    byId('details').querySelector('summary').textContent=ui.code;
    for(const [code,control] of Object.entries(styleControls)){
      const hidden=!e.styles[code];
      control.preset.closest('div').hidden=hidden;
      Object.values(control.checks)[0].closest('fieldset').hidden=hidden;
    }
    referenceMenu();
    syncInspection();
    onLayout();
  }

  byId('options').onclick=()=>{
    dismiss();preview(false);
    desk.showModal();
  };
  byId('typeset').onchange=()=>{
    showBook(view.book,view.e);
    refreshSheet();
  };
  languages.onchange=()=>{
    const parallel=languages.value==='parallel';
    changeView({parallel,lang:parallel?view.native:languages.value});
  };
  desk.addEventListener('click',ev=>{
    if(ev.target.matches('.changes'))desk.close();
  },true);

  function unmount(){
    if(!view)return;
    if(desk.open)desk.close();
    view.toggle.onclick=null;
    dismiss();trail.length=0;clearJump();
    view=null;
    reader.hidden=reference.hidden=true;
    document.body.append(reader);
  }

  function mount(target,book,e,{language=book.language,toggle=localToggle,decorate,notice}={}){
    const available=Object.keys(e.styles);
    const native=book.language;
    if(!available.includes(native)||available.some(code=>!locales[code]||!Array.isArray(e[code])))
      throw Error('Missing original projection or unsupported language');
    const lang=available.includes(language)?language:native;
    unmount();
    view={book,e,lang,native,showText:false,parallel:false,ref:null,peek:false,explain:false,
          toggle,decorate,layouts};
    target.replaceWith(reader);
    reader.hidden=false;
    byId('details').hidden=true;byId('details').open=false;
    localToggle.hidden=toggle!==localToggle;
    toggle.onclick=()=>changeView({explain:!view.explain});
    languages.hidden=available.length===1;
    languages.setAttribute('aria-label',locales[lang].language);
    languages.replaceChildren();
    if(!languages.hidden){
      for(const key of [native,...available.filter(k=>k!==native),'parallel']){
        const name=key==='parallel'?locales[lang].parallel:locales[key].name;
        add(languages,'option',name).value=key;
      }
      languages.value=lang;
    }
    const box=byId('modelNotice');
    box.replaceChildren();
    notice?.(box);
    showBook(book,e);
    refreshSheet();
  }
  return {decode,mount,unmount};
}
