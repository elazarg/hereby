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

// All cells, including the status of each minimum, come from the model.
// The first year on the axis alone cannot establish a statutory minimum.
function sentenceChart(model){
  const box=byId('diagram');
  box.replaceChildren();
  box.hidden=!model;
  if(!model)return;
  const {years,rows}=model;
  add(box,'p','Choose a year to compare. Green shows available terms.','legend');
  const axis=add(box,'div','','axis');
  add(axis,'span','Term in years');
  const ticks=years.map(y=>{
    const tick=add(axis,'button',y.toString());
    tick.setAttribute('aria-label',y+(y===1?' year':' years'));
    tick.onclick=()=>{selected=y;paint()};
    return tick;
  });
  const bars=rows.map(row=>{
    const line=add(box,'div','','termRow');
    const title=(row.stage==='attempt'?'Attempt':'Completed')+' · '+(row.actor==='principal'?'principal':'helper');
    add(line,'div',title,'rowTitle');
    const track=add(line,'div','','track');
    const cells=years.map(y=>{
      const mark=add(track,'span','');
      mark.onclick=()=>ticks[years.indexOf(y)].click();
      return mark;
    });
    const desc=add(line,'div','','termLabel');
    return {cells,desc};
  });
  const feedback=add(box,'div','','feedback');
  feedback.setAttribute('aria-live','polite');
  const info=add(box,'details','');
  add(info,'summary','What is in the statute, and what is assumed?');
  add(info,'p','§27 excludes the completed offence’s mandatory penalty or minimum for an attempt. §32(3) sets a floor of half the relevant minimum for assistance. §34D supplies a default for extending rules to other forms of participation.');
  const extract=add(info,'div','','extract');
  extract.lang='he';extract.dir='rtl';
  add(extract,'p','סעיף 27 · הוראה שבה נקבע לעבירה עונש חובה או שנקבע לה עונש מזערי, לא תחול על נסיון לעבור אותה.');
  add(extract,'p','מתוך סעיף 32(3) · עונשו לא יפחת ממחצית העונש המזערי');
  const attribution=add(info,'a','Penal Law · Hebrew text ↗');
  attribution.href='https://he.wikisource.org/wiki/חוק_העונשין#סעיף_27';
  attribution.target='_blank';attribution.rel='noopener noreferrer';
  add(info,'p','The helper assisted someone who tried to commit the offence. Both are assumed liable under otherwise identical circumstances. The hypothetical 4–12 year example uses ordinary finite terms, no special exceptions and only positive whole years. “No minimum” means these provisions supply none. The readings are hypotheses. The comparison concerns available sentences. A judge’s choice is a separate question.');
  let selected=years[0],available,helperMinimum;
  function paint(){
    const j=years.indexOf(selected);
    ticks.forEach((tick,i)=>tick.setAttribute('aria-pressed',i===j));
    bars.forEach(({cells},r)=>cells.forEach((el,i)=>{
      el.classList.toggle('chosen',i===j);
      el.classList.toggle('permitted',available[r][i]);
    }));
    const who=['Neither participant can receive','Only the principal can receive',
      'Only the helper can receive','Both participants can receive'][+available[2][j]+2*available[3][j]];
    feedback.replaceChildren();
    add(feedback,'strong',who+' '+selected+(selected===1?' year':' years')+' for the attempt. ');
    feedback.append(helperMinimum?'Halving the completed offence’s minimum gives the helper a '+helperMinimum+'-year minimum.':
      'The attempt has no statutory minimum to halve, so the helper has none either.');
    feedback.classList.toggle('exception',available[2][j]&&!available[3].slice(0,j+1).some(Boolean));
  }
  return read=>{
    available=rows.map(row=>row.cells.map(read));
    helperMinimum=null;
    rows.forEach((row,i)=>{
      const options=years.filter((_,j)=>available[i][j]);
      const floor=row.floors.some(read)?options[0]:null;
      if(row.stage==='attempt'&&row.actor==='helper')helperMinimum=floor;
      bars[i].desc.textContent=(floor?'Min '+floor:'No minimum')+' · Max '+options.at(-1);
    });
    paint();
  };
}
