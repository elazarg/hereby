// A named choice selects one assignment of the displayed findings. No
// rule or record is rewritten, including when a rule refers to alternatives.
function chooseRecord(e,choices,facts,update){
  const {title,options,slugs}=e.choice;
  const initial=slugs?Math.max(0,slugs.indexOf(routeParts().slug)):selections.get(e.choice)??0;
  const group=add(choices,'div','','choice');
  group.setAttribute('role','group');
  group.setAttribute('aria-label',title);
  add(group,'span',title);
  for(const [key] of e.findings)facts.set(key,{checked:false});
  function select(index){
    const names=options[index][1];
    for(const [key,value] of facts)value.checked=names.includes(key);
    group.querySelectorAll('button').forEach((btn,i)=>btn.setAttribute('aria-pressed',index===i));
  }
  options.forEach(([caption],i)=>{
    const btn=add(group,'button',caption);
    btn.onclick=()=>{
      select(i);
      selections.set(e.choice,i);
      if(slugs)history.replaceState(null,'','#'+styledBook.id+(slugs[i]?'/'+slugs[i]:''));
      update();
    };
  });
  select(initial);
}

function directGrounds(cell,grounds,read,allowed){
  cell.replaceChildren();
  if(!allowed)return;
  const applicable=grounds.filter(g=>read(g.condition));
  if(!applicable.length)return;
  for(const g of applicable){
    const binding=g.witnesses.map(([k,v])=>k+' = '+v).join(', ');
    const link=add(cell,'button',g.label+(binding?'  ·  '+binding:'')+' ↗');
    link.title='Go to this ground';
    link.onclick=()=>navigate(link,findWord(g.node,'en'));
  }
}
