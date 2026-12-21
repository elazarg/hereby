// Both the bilingual desk and the single-book page use this component.
// A guide can select the starting result, watches and initial reading.
function mountExplorer(panel,model,{base,slug,params,preset={},jump,phrases=new Map(),editions=[],onUpdate,onAddress}){
  const {relations,params:inputs}=model;
  const relation=name=>relations.find(r=>r.name===name);
  if(!relations.length){add(panel,'p','This book defines no results.');return}
  const {selectors,groups}=readingControls(model,editions);
  const comparisons=groups.flatMap(g=>g.pairs.map(pair=>({...pair,group:g})));
  const initial=inputs.map(p=>p.initial);
  const defaults=initial.slice();
  if(preset.initialReading)groups[0].set(defaults,preset.initialReading);
  const pins=defaults.slice();
  for(const [i,g] of groups.entries()){
    const requested=params.get('reading.'+g.topic.issue.id);
    if(requested!==null)g.set(pins,requested);
    else if(i===0&&preset.initialReading){
      if(params.has('both'))g.set(pins,'');
      else if(slug)g.set(pins,slug);
    }
  }
  const start=relation(preset.relation)||relations[0];
  let table=relation(params.get('explore'))||start;
  const watch=new Set(preset.watch||[]);
  const entries=inputs.map((p,i)=>({...p,i}));
  const describe=p=>p.kind==='fixed'?p.name+'('+p.args.join(', ')+')':
    p.kind==='finding'?'?'+p.name:p.kind==='provider'?p.name+' awaiting '+p.key:p.name;
  const atom=(r,row)=>r.name+'('+row.args.join(', ')+')';
  const describeRole=([role,type])=>role+' · '+type;
  const values=j=>[...new Set(table.rows.map(r=>r.args[j]))];
  const caption={yes:'Yes',no:'No',depends:'Depends'};
  const button=(box,title,click,cls='')=>{
    const el=add(box,'button',title,cls);
    el.onclick=()=>click(el);
    return el;
  };
  const menu=(box,title,items,value,change)=>{
    const label=add(box,'label',title);
    const el=add(label,'select','');
    el.setAttribute('aria-label',title);
    for(const [v,text] of items)add(el,'option',text).value=v;
    el.value=value;
    el.onchange=()=>change(el.value);
    return el;
  };
  function address(){
    const args=new URLSearchParams();
    if(onAddress||!preset.relation||table!==start)args.set('explore',table.name);
    let alt='';
    for(const [i,g] of groups.entries()){
      const id=g.get(pins);
      if(id===g.get(defaults))continue;
      if(i===0&&preset.initialReading){
        if(!id)args.set('both','1');
        else alt='/'+encodeURIComponent(id);
      }else args.set('reading.'+g.topic.issue.id,id);
    }
    if(check.value==='readings')args.set('compare','readings');
    const url=base+alt+(args.size?'?'+args:'');
    if(onAddress)onAddress(url);
    else history.replaceState(null,'',url);
  }

  const head=add(panel,'div','','exp-head');
  add(head,'small','Explore the book');
  const status=add(head,'span','');
  button(head,'Reset',()=>{
    pins.splice(0,pins.length,...defaults);
    watch.clear();
    for(const name of preset.watch||[])watch.add(name);
    check.value='';choose(start);
    refresh();
  },'exp-link');
  if(model.warning)add(panel,'p','Settled inputs are locked in this book. '+model.warning,'exp-warn');
  const controls=add(panel,'div','','exp-controls');
  const sync=[];
  const encode=v=>v===undefined?'open':v?'yes':'no';
  function choice(box,p){
    const el=menu(box,describe(p),[['open','Open'],['yes','Yes'],['no','No']],
      encode(pins[p.i]),v=>{pins[p.i]=v==='open'?undefined:v==='yes';refresh()});
    sync.push(()=>el.value=encode(pins[p.i]));
    if(p.uses?.length){
      el.title=p.uses.join('\n');
      add(el.parentNode,'span',p.uses.join(' · '),'exp-uses');
    }
  }
  // Exactly-one unary relations have one selector in domain order.
  const fields=new Set(model.fields.flat());
  for(const ids of model.fields){
    if(ids.some(i=>selectors.has(i)))continue;
    const el=menu(controls,inputs[ids[0]].name,ids.map(i=>[i,inputs[i].args[0]]),ids.find(i=>pins[i]),v=>{
      for(const i of ids)pins[i]=i===Number(v);
      refresh();
    });
    sync.push(()=>el.value=ids.find(i=>pins[i]));
  }
  const readingMenus=new Map();
  for(const g of groups){
    if(!g.ids.length)continue;
    const {issue}=g.topic;
    const options=[['',g.options.length===2?'Both readings':'All readings'],...g.options.map(o=>[o.id,o.title])];
    const el=menu(controls,issue.question,options,g.get(pins),v=>{g.set(pins,v);refresh()});
    readingMenus.set(g,el);
    const partial=add(el,'option','Partial selection');
    partial.disabled=true;partial.hidden=true;
    sync.push(()=>{
      const id=g.get(pins);
      if(!id&&g.ids.some(i=>pins[i]!==undefined))el.selectedIndex=el.options.length-1;
      else el.value=id;
    });
  }
  const open=entries.filter(p=>!('initial' in p)&&!selectors.has(p.i)&&p.kind!=='provider');
  const inline=open.length<=4;
  if(inline)for(const p of open)choice(controls,p);
  const drawers=add(panel,'div','','exp-drawers');
  function drawer(title,list){
    if(!list.length)return;
    const details=add(drawers,'details','');
    const summary=add(details,'summary',title+' · '+list.length);
    const body=add(details,'div','','exp-drawer');
    if(list.length>12){
      const find=add(body,'input','');
      find.type='search';find.placeholder='Filter '+title.toLowerCase();
      find.setAttribute('aria-label',find.placeholder);
      find.oninput=()=>{
        for(const label of body.querySelectorAll('label'))
          label.hidden=!label.textContent.toLowerCase().includes(find.value.toLowerCase());
      };
    }
    for(const p of list){
      if(!('initial' in p)){choice(body,p);continue}
      const label=add(body,'label','');
      const box=add(label,'input','');
      box.type='checkbox';
      box.checked=pins[p.i];
      label.append(describe(p));
      box.onchange=()=>{pins[p.i]=box.checked;refresh()};
      sync.push(()=>box.checked=pins[p.i]);
    }
    sync.push(()=>{
      const n=list.filter(p=>pins[p.i]!==p.initial).length;
      summary.textContent=title+' · '+list.length+(n?' ('+n+' set)':'');
    });
  }
  if(!inline)drawer('Open inputs',open);
  drawer('Provider answers',entries.filter(p=>p.kind==='provider'));
  drawer('Settled facts',entries.filter(p=>p.kind==='fixed'&&!selectors.has(p.i)&&!fields.has(p.i)));
  drawer('Provisions in force',entries.filter(p=>p.kind==='provision'));
  const help=add(drawers,'details','');
  add(help,'summary','How this works');
  add(help,'p','Yes holds in every matching record. No holds in none. Depends means both answers occur. An open finding varies everywhere it is used. Selecting it filters the displayed records. Rules about alternatives still consider their own readings.');
  add(help,'p','Always yes and Always no find rows that contradict the selected claim. If … then … changes one role while keeping all other arguments and the record the same. Apply sets enough choices to replay a witness. Other choices can remain open.');
  add(help,'p','Edits to settled facts and provisions apply across all readings. Provider answers matter only outside the declared scope. The source below keeps the original record. Edits are local to this view and reset on reload.');
  const error=add(panel,'div','','exp-warn');error.setAttribute('role','alert');
  const queryBar=add(panel,'div','','exp-controls exp-query');
  const pick=menu(queryBar,'Result',relations.map(r=>[r.name,r.name]),table.name,name=>choose(relation(name)));
  const check=menu(queryBar,'Check',[['','Show answers'],['never','Always no'],['always','Always yes'],['compare','If … then …']],'',()=>{
    selected=null;configure();address();draw();
  });
  let pairIndex=0;
  if(comparisons.length){
    add(check,'option','Compare readings').value='readings';
    if(params.get('compare')==='readings')check.value='readings';
  }
  const pin=button(queryBar,'',()=>{
    if(watch.has(table.name))watch.delete(table.name);else watch.add(table.name);
    draw();
  },'exp-link');
  button(queryBar,'Read rule ↗',el=>jump(el,'rule',table.name),'exp-link');
  const wording=add(panel,'div','','exp-wording');
  const filters=add(panel,'div','','exp-controls exp-filter');
  const result=add(panel,'div','','exp-results');
  const detail=add(panel,'div','','exp-detail');
  const watched=add(panel,'div','','exp-watch');
  let ask,selected,filter=[],axis=-1,from,to;
  const axes=()=>table.roles.map((role,j)=>[j,describeRole(role)]).filter(([j])=>values(j).length>1);
  function choose(r,args){
    table=r;
    pick.value=r.name;
    filter=args||[];selected=null;axis=-1;
    if(args)check.value='';
    if(check.value!=='readings')check.value='';
    configure();address();draw();
  }
  function configure(){
    selected=null;
    wording.textContent=phrases.get(table.name)||'';
    filters.replaceChildren();
    const options=axes();
    check.querySelector('[value=compare]').disabled=!options.length;
    const paired=check.value==='readings';
    pin.hidden=paired;
    for(const [g,el] of readingMenus)el.parentNode.hidden=paired&&comparisons[pairIndex].group===g;
    if(paired){
      const {a,b,group,right}=comparisons[pairIndex];
      if(comparisons.length>1){
        menu(filters,'Readings',comparisons.map(({a,b,group},i)=>
          [i,group.topic.issue.id+' · '+a.title+' vs '+b.title]),pairIndex,v=>{
            pairIndex=Number(v);configure();draw();
          });
      }
      add(filters,'p',a.title+' vs '+b.title+' · '+(right===model?
        'One book with both readings in scope. Only the selected reading changes.':
        'Two fixed editions. Each rule sees only the readings in its own edition.')+
        ' All other inputs are held equal.','exp-reading-scope');
    }
    if(check.value==='compare'){
      if(axis<0)axis=options[0][0];
      const vals=values(axis);
      from=from&&vals.includes(from)?from:vals[0];
      to=to&&vals.includes(to)&&to!==from?to:vals.find(v=>v!==from);
      menu(filters,'Change role',options,axis,v=>{axis=Number(v);from=to=null;configure();draw()});
      menu(filters,'If yes for',vals.map(v=>[v,v]),from,v=>{from=v;configure();draw()});
      menu(filters,'Then yes for',vals.filter(v=>v!==from).map(v=>[v,v]),to,v=>{to=v;selected=null;draw()});
    }
    table.roles.forEach((role,j)=>{
      if(check.value==='compare'&&j===axis)return;
      const choices=values(j);
      menu(filters,describeRole(role),[['','All'],...choices.map(v=>[v,v])],filter[j]||'',v=>{
        filter[j]=v;selected=null;draw();
      });
    });
  }
  function grounds(box,row,query=ask){
    let found=false;
    for(const g of row.grounds){
      const answer=query(g.port);
      if(!answer.yes)continue;
      const args=g.witnesses.map(([k,v])=>k+' = '+v).join(', ');
      const label=g.label+(args?' · '+args:'')+(answer.no?' (sometimes)':'');
      button(box,label+' ↗',el=>jump(el,'label',g.label),'exp-link exp-ground');
      found=true;
    }
    return found;
  }
  function example(box,title,path){
    if(!path?.length)return;
    const line=add(box,'div','','exp-example');
    add(line,'strong',title+'  ');
    add(line,'span',path.map(([i,v])=>describe(inputs[i])+' = '+(v?'yes':'no')).join(' · '));
    button(line,'Apply',()=>{for(const [i,v] of path)pins[i]=v;refresh()},'exp-link');
  }
  function explain(r,row){
    detail.replaceChildren();
    const answer=ask(row.port);
    add(detail,'strong',atom(r,row)+'  ·  '+caption[answer.kind]);
    button(detail,'Read rule ↗',el=>jump(el,'rule',r.name),'exp-link');
    example(detail,'Yes if',answer.yes);
    example(detail,'No if',answer.no);
    if(!grounds(detail,row))
      add(detail,'span',answer.yes?'No direct clause establishes this answer. Check the provider’s scope.':'No successful clause application.');
    detail.hidden=false;
  }
  function inspectRow(r,row){
    selected={r,row};
    try{explain(r,row)}catch(e){
      detail.hidden=true;error.hidden=false;error.textContent=e.message;
      return;
    }
    for(const el of result.querySelectorAll('[data-port]'))
      el.setAttribute('aria-pressed',Number(el.dataset.port)===row.port);
  }
  function cell(parent,r,row,compact){
    const a=ask(row.port);
    const title=atom(r,row)+' · '+caption[a.kind];
    const el=button(parent,compact?({yes:'✓',no:'–',depends:'?'})[a.kind]:caption[a.kind],
      ()=>inspectRow(r,row),'exp-cell exp-'+a.kind);
    el.dataset.port=row.port;el.title=title;el.setAttribute('aria-label',title);
    el.setAttribute('aria-pressed',selected?.row===row);
  }
  function matrix(rows){
    const last=table.roles.length-1;
    const columns=last<0?[]:[...new Set(rows.map(row=>row.args[last]))];
    const wide=last>0&&columns.length>1;
    const grid=add(add(result,'div','','exp-scroll'),'table','','exp-grid');
    grid.setAttribute('aria-label',table.name);
    const head=add(add(grid,'thead',''),'tr','');
    const body=add(grid,'tbody','');
    if(wide){
      add(head,'th',table.roles[last][1]+' →');
      for(const val of columns)add(head,'th',val);
      const groups=new Map();
      for(const row of rows){
        const args=row.args.slice(0,-1),id=JSON.stringify(args);
        if(!groups.has(id)){
          const tr=add(body,'tr','');
          add(tr,'th',args.join(' · ')).scope='row';
          groups.set(id,tr);
        }
        cell(add(groups.get(id),'td',''),table,row,true);
      }
    }else{
      add(head,'th',table.name);
      add(head,'th','Answer');
      add(head,'th','Direct grounds');
      for(const row of rows){
        const tr=add(body,'tr','');
        add(tr,'th',row.args.join(' · ')||atom(table,row)).scope='row';
        cell(add(tr,'td',''),table,row,false);
        grounds(add(tr,'td',''),row);
      }
    }
    if(wide)add(result,'p','✓ Yes    – No    ? Depends    ·    Select a cell to inspect it.','exp-legend');
  }
  function exceptions(rows){
    const mode=check.value;
    const index=new Map(rows.map(row=>[JSON.stringify(row.args),row]));
    const summary=add(result,'div','','exp-summary');
    const examples=add(result,'div','','exp-exceptions');
    let count=0,total=0;
    for(const row of rows){
      let other,expr=mode==='never'?row.port:['!',row.port];
      if(mode==='compare'){
        if(row.args[axis]!==from)continue;
        const args=row.args.slice();args[axis]=to;
        other=index.get(JSON.stringify(args));
        // Both predicates are tested in the *same* admissible record.
        expr=['&',row.port,['!',other.port]];
      }
      total++;
      const path=ask(expr).yes;
      if(!path)continue;
      count++;
      const line=add(examples,'div','','exp-counter');
      const link=(row,v)=>button(line,atom(table,row)+' = '+v,()=>inspectRow(table,row),'exp-link');
      link(row,mode==='always'?'no':'yes');
      if(other){line.append('  but  ');link(other,'no')}
      example(line,'When',path);
      if(mode!=='always'){
        // Only show grounds compatible with the exhibited counterexample.
        const witness=pins.slice();
        for(const [i,v] of path)witness[i]=v;
        grounds(line,row,path.length?investigate(model,witness):ask);
      }
    }
    summary.textContent=total===0?'No matching rows.':(count?count+' counterexample'+(count===1?'':'s'):'No counterexamples')+
      ' among '+total+(mode==='compare'?' paired':'')+' row'+(total===1?'':'s')+' across matching records.';
    summary.classList.toggle('found',count>0);
  }
  function compareReadings(rows){
    const {a,b,group,right}=comparisons[pairIndex];
    const paired=pairReadings(model,pins,group.topic,a,right,b);
    if(!paired.common)throw Error('No common admissible record for these readings. Check the other inputs.');
    const summary=add(result,'div','','exp-summary');
    const list=add(result,'div','','exp-exceptions');
    const agreement=add(result,'details','','exp-agreement');
    const heading=add(agreement,'summary','');
    const same=add(agreement,'div','','exp-exceptions');
    const other=right.relations.find(r=>r.name===table.name);
    const ports=new Map(other.rows.map(row=>[JSON.stringify(row.args),row.port]));
    let count=0;
    for(const row of rows){
      const y=ports.get(JSON.stringify(row.args));
      if(y===undefined)throw Error('The two readings cover different rows.');
      const difference=paired.difference(row.port,y);
      if(!difference){
        const answer=paired.both(row.port,y);
        const item=add(same,'div','','exp-counter');
        add(item,'strong',atom(table,row));
        add(item,'span','Both · '+caption[answer.kind],'exp-badge exp-'+answer.kind);
        if(answer.kind==='depends'){
          example(item,'Yes if',answer.yes);
          example(item,'No if',answer.no);
        }
        continue;
      }
      count++;
      const item=add(list,'div','','exp-counter');
      add(item,'strong',atom(table,row));
      for(const [option,v] of [[a,difference.left],[b,!difference.left]]){
        const kind=v?'yes':'no';
        add(item,'span',option.title+' · '+caption[kind],'exp-badge exp-'+kind);
      }
      example(item,'One example',difference.path);
    }
    const stable=rows.length-count;
    agreement.hidden=!stable;
    agreement.open=stable<=6;
    heading.textContent='Same answer under both readings · '+stable;
    const total=rows.length+(rows.length===1?' matching row':' matching rows');
    summary.textContent=!rows.length?'No matching rows.':count?
      count+' of '+total+' can change with the reading.':
      'The readings agree on '+total+' wherever both apply.';
    summary.classList.toggle('found',count>0);
  }
  function watches(){
    if(!watch.size)return;
    add(watched,'small','Pinned results');
    for(const name of watch){
      const r=relation(name);
      if(!r)continue;
      const line=add(watched,'div','','exp-watch-line');
      const title=add(line,'div','');
      button(title,name,()=>choose(r),'exp-link');
      button(title,'×',()=>{watch.delete(name);draw()},'exp-remove').setAttribute('aria-label','Unpin '+name);
      if(phrases.has(name))add(title,'span',phrases.get(name));
      const items=add(line,'div','','exp-watch-items');
      for(const row of r.rows){
        const item=add(items,'div','');
        const answer=ask(row.port);
        button(item,(row.args.length?row.args.join(', ')+'  ·  ':'')+caption[answer.kind],
          ()=>inspectRow(r,row),'exp-badge exp-'+answer.kind);
        if(answer.yes)grounds(item,row);
      }
    }
  }
  function draw(){
    pin.textContent=watch.has(table.name)?'Unpin':'Pin result';
    result.replaceChildren();watched.replaceChildren();detail.hidden=true;
    error.hidden=true;
    try{
      if(check.value!=='readings'&&!ask(true).yes)throw Error('No admissible record. These settings violate the book’s assumptions. Change a selection or reset.');
      const rows=table.rows.filter(row=>filter.every((v,j)=>
        !v||(check.value==='compare'&&j===axis)||row.args[j]===v));
      if(check.value==='readings'){compareReadings(rows);return}
      if(check.value)exceptions(rows);
      else if(rows.length)matrix(rows);
      else add(result,'p','No matching rows.');
      if(selected)explain(selected.r,selected.row);
      watches();
    }catch(e){
      result.replaceChildren();watched.replaceChildren();detail.hidden=true;
      error.hidden=false;error.textContent=e.message;
    }
  }
  function refresh(){
    for(const f of sync)f();
    const edited=entries.filter(p=>p.initial!==undefined&&pins[p.i]!==p.initial).length;
    status.textContent=edited?edited+' changed cell'+(edited===1?'':'s')+' · Source unchanged':'Original facts and provisions';
    ask=investigate(model,pins);
    if(onUpdate){
      // Reconstruct exactly what the question link can reproduce.
      // A named reading is public. A partial assignment or changed
      // evidence must never be encoded as if it were a complete reading.
      const linked=defaults.slice(),readings=[];
      for(const g of groups){
        const id=g.get(pins);
        if(id===g.get(defaults))continue;
        readings.push(['reading.'+g.topic.issue.id,id]);
        g.set(linked,id);
      }
      onUpdate({ask,pins,groups,readings,modified:pins.some((v,i)=>v!==linked[i])});
    }
    address();draw();
  }
  configure();refresh();
  return (name,args)=>{if(relation(name))choose(relation(name),args)};
}
