// The engine paired the records and replayed the witnesses at build time.
// The current answers use only the controls in the two editions.
function evaluate(tree, setting) {
  while(typeof tree === 'object') tree=setting(tree)?tree.yes:tree.no;
  return tree;
}

function showReview(e) {
  const panel=byId('impact'), report=e.amendment;
  panel.hidden=!report&&!e.safeguards;
  panel.replaceChildren();
  byId('beforeHeading').hidden=!report;
  if(panel.hidden)return;
  add(panel,'small','Across all admissible records');
  if(report){
    const rows=Object.values(report.rows);
    const changed=rows.filter(r=>r.witness);
    const grounds=rows.filter(r=>!r.witness&&r.grounds.length);
    const count=(n,word)=>n+' '+word+(n===1?'':'s');
    const summary=report.sameSource?'The words changed. The formal book, answers and grounds are identical.':
      'Both versions allow the same records. '+count(changed.length,'answer')+' can change.'+
      (grounds.length?' '+count(grounds.length,'answer')+' can stay the same with different grounds.':'');
    add(panel,'p',summary);
  }
  if(e.safeguards){
    const {exclusive,policy}=e.safeguards;
    const permits=reports=>evaluate(policy,node=>reports.includes(node.report));
    const rule=permits([])?'No report is needed.':
      permits(['approval'])?'Hearing whether a plan passed suffices.':
      permits(['vote.passed'])?'The registrar needs the list of approved plans. Knowing whether any plan passed is insufficient.':
      permits(['approval','vote.passed'])?'The registrar needs both reports.':
      'Even knowing exactly which plans passed, the registrar can have no permitted entry.';
    const check=exclusive?'At most one plan can pass.':'The one-plan safeguard fails in some records.';
    add(panel,'p',check+' '+rule,exclusive?'':'breach');
  }
}

function reviewRow(cell,r,read,apply) {
  cell.replaceChildren();
  const active=r.grounds.filter(g=>read(g.disagreement));
  if(active.length){
    const labels=flag=>active.filter(g=>read(g[flag])).map(g=>g.label).join(', ')||'—';
    add(cell,'span',labels('before')+' → '+labels('after'),'groundChange');
  }else if(!read(r.disagreement)&&r.witness){
    const link=add(cell,'button','Show a record where this changes','replay');
    link.onclick=()=>apply(r.witness.settings);
  }
}
