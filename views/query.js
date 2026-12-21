// Look up finite, declared output rows. A typo or a value outside the
// domain is never interpreted as a negative answer.
const queryAtom=typeof module==='undefined'?atomText:require('./circuit.js').atomText;
function questionText(r,values){return queryAtom(r.name,values.map(v=>v||'*'))}
function trimQuestion(text){
  // Match Lean's Char.isWhitespace. A nonbreaking space can occur in a name.
  return text.replace(/^[ \t\r\n]+|[ \t\r\n]+$/g,'');
}
function parseQuestion(relations,text){
  const call=/^([^() \t\r\n]+)[ \t\r\n]*\(([^()]*)\)$/.exec(trimQuestion(text));
  if(!call)return;
  const name=s=>s.startsWith('\\')?s.slice(1):s;
  const table=relations.find(r=>r.name===name(call[1]));
  const args=trimQuestion(call[2])?call[2].split(',').map(s=>name(trimQuestion(s))):[];
  if(!table||args.length!==table.roles.length||
      args.some((v,j)=>v!=='*'&&!table.rows.some(row=>row.args[j]===v)))return;
  return {table,args:args.map(v=>v==='*'?'':v)};
}

function makeQuery(box,e,jump){
  const {relations,params}=e.explore;
  box.replaceChildren();
  const context=add(box,'div','','qContext');
  const joint=add(box,'section','','qJoint');
  const selected=new Map();
  const input=add(box,'input','','question');
  input.type='search';
  input.autocomplete='off';
  input.spellcheck=false;
  const output=add(box,'div','','qOutput');
  const index=new Map(relations.map(r=>[r,normalizeText([r.name,
    ...Object.keys(e.styles).map(lang=>phrase(e,lang,r.name))].join(' '))]));
  let state,table,args,limit;
  function button(parent,text,action,cls=''){
    const button=add(parent,'button',text,cls);
    button.onclick=()=>action(button);
    return button;
  }
  function signature(r){
    return queryAtom(r.name,r.roles.map(([name])=>name));
  }
  const call=questionText;
  // Isolating a whole call is insufficient. Two RTL arguments separated
  // by a neutral comma can still appear in the opposite order.
  function code(parent,text){
    const outer=add(parent,'bdi','');
    outer.dir='ltr';
    for(const part of text.split(/([\s,()·]+)/u)){
      if(!part)continue;
      if(/^[\s,()·]+$/u.test(part))outer.append(part);
      else add(outer,'bdi',part);
    }
    return outer;
  }
  function labelledQuestion(parent,r,row){
    const {lang}=view;
    const head=headOf(e,lang,r.name);
    const parts=locales[lang].joinRoles?.(head.parts)??head.parts;
    parent.title=call(r,row.args);
    const slots=parts.filter(p=>p.kind==='role').map(p=>p.slot);
    if(!row.args.every((_,i)=>slots.includes(i+1))){
      code(parent,parent.title);
      return;
    }
    for(const p of parts){
      if(p.kind==='heading')continue;
      parent.append(p.text.replace(/[‹›]/g,''));
      if(p.kind==='role'){
        const value=add(parent,'span',' (','qValue');
        add(value,'bdi',row.args[p.slot-1]);
        value.append(')');
      }
    }
  }
  function settings(parent,path){
    for(const [i,value] of path){
      const p=params[i];
      const line=add(parent,'div','','qChoice');
      add(line,'span',t(({provider:'outsideAnswer',pending:'awaiting',provision:'switch',fixed:'fact',finding:'finding'})[p.kind]));
      code(line,p.args?call(p,p.args):p.name);
      add(line,'strong',t(value?'yes':'no'));
      if(p.kind==='provider'){
        const scope=add(line,'span',t('missingCoverage')+' ','qUses');
        code(scope,p.key);
      }
      if(p.uses?.length)code(line,p.uses.join(' · ')).className='qUses';
    }
  }
  function saveQuestions(){
    const args=new URLSearchParams();
    if(!state.modified&&selected.size){
      for(const [key,id] of state.readings)args.set(key,id);
      for(const {r,row} of selected.values())args.append('ask',call(r,row.args));
    }
    history.replaceState(null,'',view.base+(args.size?'?'+args:''));
    view.deskHash=location.hash;
  }
  function toggle(r,row){
    if(!selected.delete(row.port))selected.set(row.port,{r,row});
    saveQuestions();
    compare();
    input.focus();
    input.select();
    desk.scrollTop=0;
  }
  function compare(){
    joint.replaceChildren();
    joint.hidden=!selected.size;
    for(const el of output.querySelectorAll('[data-contrast]')){
      const active=selected.has(Number(el.dataset.contrast));
      el.textContent=t(active?'dropQuestion':'addQuestion');
      el.setAttribute('aria-pressed',active);
    }
    if(!selected.size)return;
    add(joint,'h3',t('together'));
    const list=add(joint,'ol','');
    for(const {r,row} of selected.values()){
      const li=add(list,'li','');
      const name=call(r,row.args);
      const remove=button(li,'×',()=>toggle(r,row),'textAction');
      remove.setAttribute('aria-label',t('dropQuestion')+' · '+name);
      const link=button(li,'',()=>choose(r.name,row.args),'qLink');
      labelledQuestion(link,r,row);
    }
    if(selected.size===1){add(joint,'p',t('addAnother'));return}
    let rows;
    try{
      rows=jointAnswers(investigate(e.explore,state.pins),[...selected.keys()]);
    }catch(error){
      add(joint,'p',error instanceof RangeError?t('jointLimit'):error.message,'qNotice');
      return;
    }
    if(!rows.length){add(joint,'p',t('impossible'),'qNotice');return}
    const grid=add(add(joint,'div','','qScroll'),'table','');
    add(grid,'caption',t('jointHelp'));
    const header=add(add(grid,'thead',''),'tr','');
    let n=0;
    for(const {r,row} of selected.values()){
      const th=add(header,'th',String(++n));
      th.scope='col';th.title=call(r,row.args);th.setAttribute('aria-label',th.title);
    }
    add(header,'th',t('jointExample')).scope='col';
    const body=add(grid,'tbody','');
    for(const row of rows){
      const {answers}=row;
      const line=add(body,'tr','');
      for(const value of answers)add(line,'td',t(value?'yes':'no'),value?'answerYes':'');
      const last=add(line,'td','');
      const details=add(body,'tr','');
      details.hidden=true;
      const example=add(details,'td','','qEvidence');
      example.colSpan=selected.size+1;
      const expand=button(last,'+',()=>{
        details.hidden=!details.hidden;
        expand.textContent=details.hidden?'+':'−';
        expand.setAttribute('aria-expanded',!details.hidden);
        if(example.childElementCount)return;
        // A fresh search keeps the optional shortening work independent
        // of the ordinary question budget. The full path already suffices.
        let path=row.path;
        try{path=row.shorten(investigate(e.explore,state.pins))}catch(error){
          if(!(error instanceof CircuitLimit)){add(example,'span',error.message);return}
        }
        if(path.length)settings(example,path);
        else add(example,'span',t('jointEmpty'));
      },'textAction');
      expand.setAttribute('aria-label',t('jointExample')+' · '+answers.map(v=>t(v?'yes':'no')).join(', '));
      expand.setAttribute('aria-expanded','false');
    }
  }
  function contextLine(){
    context.replaceChildren();
    add(context,'span',t(state.modified?'modified':'record'));
    if(view.book.editions.length>1){
      add(context,'bdi',view.book.labels?.[view.which]||(view.which?'Amendment':'Original'));
    }
    // Several issues can offer identically named alternatives. Show a single
    // summary while all are open, and identify each issue after a selection.
    const {groups,pins}=state;
    if(!groups.length)return;
    if(groups.every(g=>!g.get(pins))){
      add(context,'bdi',t('alternatives'));
      return;
    }
    const citations=groups.map(g=>g.topic.issue.passage.citation);
    const unique=new Set(citations).size===groups.length;
    for(const group of groups){
      const id=group.get(pins);
      const choice=group.options.find(o=>o.id===id);
      const caption=choice?.title||t('alternatives');
      const {issue}=group.topic;
      const label=unique?issue.passage.citation:issue.question;
      add(context,'bdi',groups.length===1?caption:label+' · '+caption);
    }
  }
  function search(){
    output.replaceChildren();
    table=null;
    const text=trimQuestion(input.value);
    input.dir=/[()]/.test(text)?'ltr':'auto';
    const parsed=parseQuestion(relations,text);
    if(parsed)return choose(parsed.table.name,parsed.args,false);
    const [name]=text.split('(');
    const terms=normalizeText(name).split(/\s+/);
    const matches=relations.filter(r=>terms.every(term=>index.get(r).includes(term)));
    if(!matches.length||/[()]/.test(text)){
      add(output,'p',/[()]/.test(text)?t('invalid'):t('empty'),'qNotice');
    }
    if(!text){
      const r=relations.find(r=>r.name===e.start?.relation)||relations[0];
      const example=call(r,r.rows[0]?.args||[]);
      const line=add(output,'div','','qExample');
      add(line,'span',t('try'));
      button(line,example,()=>choose(r.name,r.rows[0]?.args),'textAction').dir='ltr';
    }
    if(matches.length)add(output,'h3',t('guide'));
    for(const r of matches){
      const b=button(output,'',()=>choose(r.name),'suggestion');
      add(b,'span',phrase(e,view.lang,r.name));
      code(b,signature(r));
    }
  }
  function choose(name,values,focus=true){
    table=relations.find(r=>r.name===name);
    args=values?values.slice():table.roles.map(()=>'');
    limit=12;
    if(focus){
      input.value=call(table,args);
      input.dir='ltr';
    }
    output.replaceChildren();
    const head=add(output,'div','','qHead');
    add(head,'strong',phrase(e,view.lang,name));
    button(head,t('follow'),el=>jump(el,'rule',name),'textAction');
    const filters=add(output,'div','','qFilters');
    const parts=headOf(e,view.lang,name).parts;
    table.roles.forEach(([role,type],i)=>{
      const local=parts.find(p=>p.slot===i+1)?.text.replace(/[‹›]/g,'').trim();
      const label=add(filters,'label',local||role);
      label.title=role+' · '+type;
      const select=add(label,'select','');
      select.setAttribute('aria-label',local||role);
      add(select,'option',t('all')).value='';
      for(const v of new Set(table.rows.map(row=>row.args[i])))add(select,'option',v).value=v;
      select.value=args[i];
      select.onchange=()=>{
        args[i]=select.value;
        input.value=call(table,args);
        limit=12;
        renderAnswers();
      };
    });
    const summary=add(output,'div','','qSummary');
    summary.setAttribute('role','status');
    const results=add(output,'div','','qResults');
    function renderAnswers(){
      results.replaceChildren();
      const rows=table.rows.filter(row=>args.every((v,i)=>!v||v===row.args[i]));
      summary.textContent=t('answers')+' · '+rows.length;
      try{
        if(!state.ask(true).yes)throw Error(t('impossible'));
        for(const row of rows.slice(0,limit)){
          const a=state.ask(row.port);
          const details=add(results,'details','','qRow');
          const line=add(details,'summary','');
          code(line,row.args.join(' · ')||call(table,[]));
          add(line,'strong',t(a.kind),'verdict '+a.kind);
          line.title=t('why');
          details.ontoggle=()=>{
            if(!details.open||details.childElementCount>1)return;
            const info=add(details,'div','','qReasons');
            try{
              if(a.kind==='depends')for(const answer of ['yes','no']){
                add(info,'strong',t(answer+'If'));
                settings(info,a[answer]);
              }
              for(const g of row.grounds){
                const hit=state.ask(g.port);
                if(!hit.yes)continue;
                const text=[g.label,...g.witnesses.map(([k,v])=>k+' = '+v),hit.no?t('sometimes'):''].filter(Boolean).join(' · ');
                button(info,text,el=>jump(el,'label',g.label),'textAction').dir='auto';
              }
              const active=selected.has(row.port);
              const pin=button(info,t(active?'dropQuestion':'addQuestion'),()=>toggle(table,row),'textAction');
              pin.dataset.contrast=row.port;
              pin.setAttribute('aria-pressed',active);
              button(info,t('result'),()=>check(row.args),'textAction');
            }catch(err){add(info,'p',err.message)}
          };
          if(rows.length===1)details.open=true;
        }
        if(rows.length>limit)button(results,t('more'),()=>{limit+=24;renderAnswers()},'textAction');
      }catch(err){
        results.replaceChildren();
        add(results,'p',err.message,'qNotice');
      }
    }
    function check(values){
      byId('explorer').choose(name,values);
      openDesk('lab');
    }
    renderAnswers();
    add(output,'p',t('help'),'qHelp');
    button(output,t('result'),()=>check(args),'checkResult');
    if(focus)focusOn(filters.querySelector('select')||head.querySelector('button'));
  }
  input.oninput=search;
  input.onkeydown=evt=>{
    if(evt.key==='ArrowDown'||evt.key==='Enter'){
      const first=output.querySelector('.suggestion,select,summary');
      if(!first)return;
      evt.preventDefault();
      if(evt.key==='Enter'&&first.matches('.suggestion')&&!/[()]/.test(input.value))first.click();
      else first.focus();
    }
  };
  function enter(questions){
    if(questions.length===1){input.value=questions[0];search();return}
    const all=new Map();
    for(const text of questions){
      const parsed=parseQuestion(relations,text);
      const row=parsed?.table.rows.find(r=>r.args.every((v,i)=>v===parsed.args[i]));
      if(!row){
        output.replaceChildren();
        add(output,'p',t('jointInvalid'),'qNotice');
        return;
      }
      all.set(row.port,{r:parsed.table,row});
    }
    for(const [port,item] of all)selected.set(port,item);
    compare();
  }
  return {update:s=>{state=s},choose,enter,open(){
    contextLine();
    if(selected.size)saveQuestions();
    compare();
    input.placeholder=t('hint');
    input.setAttribute('aria-label',t('hint'));
    if(table)choose(table.name,args,false);else search();
    input.select();
  }};
}
if(typeof module!=='undefined')module.exports={questionText,parseQuestion};
