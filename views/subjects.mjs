// An existential introduction can supply the grammatical subject of a
// predicate and of a relative clause. The surface may instead introduce
// two participants independently. The two binders remain distinct even
// when both authors chose the same variable name.
//
// The adapter supplies a checked declaration and its zero-based subject
// position for each occurrence. No inference from names or word order.
function subjectExpression(group) {
  const call=(predicate,suffix)=>{
    if(!predicate)return;
    const {args,position,name,frame,path}=predicate;
    if(path!==group.path+suffix||frame.position!==position||
       frame.roles.length!==args.length+1||frame.roles[position]?.[1]!==group.field[1])return;
    if(!Number.isInteger(position)||position<0||position>args.length)return;
    const terms=args.slice();
    terms.splice(position,0,['role',group.field[0]]);
    return ['call',name,terms];
  };
  const main=call(group.main,group.relative?'.r':'');
  return group.relative?['and',call(group.relative,'.l'),main]:main;
}

// Expand the gaps, restoring the original kind and extent of every
// binder. In particular "some x (P and Q)" and "(some x P) and
// (some x Q)" must never print from the same plan.
export function subjectsMatch(plan,clause) {
  if(!plan||plan.label!==clause.label)return false;
  const {kind,groups}=plan;
  if(kind!=='witness'&&kind!=='some'||!groups.length||groups.length>2)return false;
  if(kind==='witness'&&groups.length!==1)return false;
  const paths=kind==='witness'?['']:groups.length===1?['.r']:['.l.r','.r.r'];
  if(!groups.every((group,i)=>group.path===paths[i]))return false;
  const body=groups.map(group=>{
    const expression=subjectExpression(group);
    return kind==='witness'?expression:['some',...group.field,expression];
  });
  const restored=body.length===1?body[0]:['and',...body];
  const binders=kind==='witness'?[groups[0].field]:[];
  return JSON.stringify([binders,restored])===JSON.stringify([clause.witnesses,clause.body]);
}

export function subjectPlan(clause,resolve,comparable=(a,b)=>a===b) {
  const {witnesses,body,label}=clause;
  function introduce(field,expression,path){
    const [variable,sort]=field;
    function verb(node,suffix){
      if(node[0]!=='call')return;
      const [,name,terms]=node;
      const frame=resolve(node,path+suffix);
      if(!frame||frame.roles?.length!==terms.length)return;
      const {position,roles}=frame;
      if(!Number.isInteger(position)||roles[position]?.[1]!==sort)return;
      const subject=terms[position];
      if(subject[0]!=='role'||subject[1]!==variable)return;
      // A second use as object would need a reflexive. A competing
      // referent inside a relative could take the following verb.
      for(const [i,[op,value]] of terms.entries()){
        if(i===position)continue;
        if(op==='role'&&value===variable)return;
        if(suffix==='.l'&&comparable(roles[i][1],sort))return;
      }
      return {name,position,path:path+suffix,args:terms.filter((_,i)=>i!==position),frame};
    }
    const pair=expression[0]==='and';
    const relative=pair?verb(expression[1],'.l'):null;
    const main=pair?verb(expression[2],'.r'):verb(expression,'');
    if(!main||pair&&!relative)return;
    return {field,path,relative,main};
  }
  function local(node,path){
    if(node[0]!=='some')return;
    return introduce(node.slice(1,3),node[3],path+'.r');
  }
  const kind=witnesses.length?'witness':'some';
  if(witnesses.length>1)return;
  const groups=witnesses.length?[introduce(witnesses[0],body,'')]:
    body[0]==='and'?[local(body[1],'.l'),local(body[2],'.r')]:[local(body,'')];
  if(!groups.every(Boolean))return;
  const plan={kind,groups,label};
  return subjectsMatch(plan,clause)?plan:undefined;
}

// Two independent introductions of an examiner can reuse the noun.
// Reducing "district judge" and "appellate judge" to the same label
// would erase the distinction between their domains.
export function distinctIntroductions(groups,names) {
  const key=text=>text.normalize('NFC').toLowerCase().trim().replace(/\s+/gu,' ');
  return groups.length===names.length && (groups.length<2 ||
    groups[0].field[1]===groups[1].field[1] || key(names[0])!==key(names[1]));
}
