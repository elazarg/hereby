// Look up finite, declared output rows. A typo or a value outside the
// domain is never interpreted as a negative answer.
function parseQuestion(relations,text){
  const call=/^([^()\s]+)\s*\(([^()]*)\)$/.exec(text.trim());
  if(!call)return;
  const table=relations.find(r=>r.name===call[1]);
  const args=call[2].trim()?call[2].split(',').map(s=>s.trim()):[];
  if(!table||args.length!==table.roles.length||
      args.some((v,j)=>v!=='*'&&!table.rows.some(row=>row.args[j]===v)))return;
  return {table,args:args.map(v=>v==='*'?'':v)};
}

function makeQuery(box,e,jump){
  const {relations,params}=e.explore;
  box.replaceChildren();
  const context=add(box,'div','','qContext');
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
    return r.name+'('+r.roles.map(([name])=>name).join(', ')+')';
  }
  function call(r,values){
    return r.name+'('+values.map(v=>v||'*').join(', ')+')';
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
    const text=input.value.trim();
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
      add(b,'bdi',signature(r)).dir='ltr';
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
          add(line,'bdi',row.args.join(' · ')||call(table,[])).dir='ltr';
          add(line,'strong',t(a.kind),'verdict '+a.kind);
          line.title=t('why');
          details.ontoggle=()=>{
            if(!details.open||details.childElementCount>1)return;
            const info=add(details,'div','','qReasons');
            try{
              if(a.kind==='depends')for(const answer of ['yes','no']){
                add(info,'strong',t(answer+'If'));
                for(const [i,value] of a[answer]){
                  const p=params[i];
                  const line=add(info,'div','','qChoice');
                  if(p.kind==='provider')add(line,'span',t('outsideAnswer'));
                  add(line,'bdi',p.name).dir='ltr';
                  add(line,'strong',t(value?'yes':'no'));
                  if(p.kind==='provider'){
                    const scope=add(line,'span',t('missingCoverage')+' ','qUses');
                    add(scope,'bdi',p.key).dir='ltr';
                  }
                  if(p.uses?.length)add(line,'bdi',p.uses.join(' · '),'qUses').dir='ltr';
                }
              }
              for(const g of row.grounds){
                const hit=state.ask(g.port);
                if(!hit.yes)continue;
                const text=[g.label,...g.witnesses.map(([k,v])=>k+' = '+v),hit.no?t('sometimes'):''].filter(Boolean).join(' · ');
                button(info,text,el=>jump(el,'label',g.label),'textAction').dir='auto';
              }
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
  return {update:s=>{state=s},choose,enter:text=>{input.value=text;search()},open(){
    contextLine();
    input.placeholder=t('hint');
    input.setAttribute('aria-label',t('hint'));
    if(table)choose(table.name,args,false);else search();
    input.select();
  }};
}
