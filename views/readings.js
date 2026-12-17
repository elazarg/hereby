// The reader and standalone explorer use the same attached catalogue.
// Quotations and attributions come from the editor of the manifest.
function showReadings(panel,model,jump){
  panel.replaceChildren();
  const topics=model.readings||[];
  panel.hidden=!topics.length;
  for(const {issue,variants} of topics){
    const box=add(panel,'details','','reading-note');
    const {passage}=issue;
    const heading=add(box,'summary','');
    add(heading,'span','Source & readings');
    add(heading,'strong',passage.citation);
    const scope=add(box,'div','','reading-source');
    add(scope,'small',issue.kind+' · '+passage.jurisdiction);
    add(scope,'div',issue.question);
    const quote=add(scope,'blockquote',passage.excerpt);
    quote.dir='auto';
    if(/^https?:\/\//i.test(passage.source)){
      const link=add(scope,'a',passage.citation+' ↗');
      link.href=passage.source;link.target='_blank';link.rel='noopener noreferrer';
    }else add(scope,'span',passage.citation+' · '+passage.source);
    add(scope,'span',passage.id+' / '+issue.id,'reading-id');
    const cards=add(box,'div','','reading-cards');
    for(const choice of issue.choices){
      const card=add(cards,'section','');
      const v=variants.find(v=>v.id===choice.id);
      add(card,'strong',choice.title);
      add(card,'p',choice.byWhom+' · '+choice.status,'reading-attribution');
      add(card,'p',choice.reason);
      add(card,'div',choice.reference,'reading-ref');
      if(choice.effective)add(card,'p',choice.effective);
      const encoding=!v?'Outside this edition':!v.settings.length?'Fixed in this edition':
        v.settings.map(([name,b])=>'?'+name+' = '+(b?'yes':'no')).join(' · ');
      add(card,'code',encoding);
      if(v)for(const label of choice.grounds){
        const link=add(card,'button',label+' ↗');
        link.onclick=()=>jump(link,'label',label);
      }
    }
  }
}

// Group declarations by issue and keep their assignments intact, even for
// an exactly-one input with more than two readings.
function readingControls(model,editions){
  const selectors=new Set();
  const groups=(model.readings||[]).map(t=>{
    const {issue,variants}=t;
    const title=id=>issue.choices.find(c=>c.id===id).title;
    const options=variants.map(v=>{
      const pins=v.settings.map(([name,value])=>{
        const i=model.params.findIndex(p=>p.kind==='finding'&&p.name===name);
        if(i<0)throw Error('Missing selector ?'+name);
        selectors.add(i);
        return [i,value];
      });
      return {...v,title:title(v.id),pins};
    });
    model.params.forEach((p,i)=>{
      if(p.kind==='fixed'&&t.cells.includes(p.name+'('+p.args.join(', ')+')'))selectors.add(i);
    });
    const pairs=[];
    for(const [j,a] of options.entries()){
      for(const b of options.slice(j+1))pairs.push({a,b,right:model});
      for(const index of t.partners||[]){
        const right=editions[index].explore;
        const b=right.readings.find(u=>u.issue.id===issue.id).variants[0];
        pairs.push({a,b:{...b,title:title(b.id)},right});
      }
    }
    const ids=options[0].pins.map(([i])=>i);
    return {topic:t,options,pairs,ids,
      set(pins,id){
        for(const i of ids)pins[i]=undefined;
        for(const [i,v] of options.find(o=>o.id===id)?.pins||[])pins[i]=v;
      },
      get(pins){
        return options.find(o=>o.pins.every(([i,v])=>pins[i]===v))?.id||'';
      }
    };
  });
  return {selectors,groups};
}
