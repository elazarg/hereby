// Interpreter for Law.Explore. A partially evaluated gate returns true,
// false, or the index of an unsettled parameter worth splitting on. The
// index is a hint, never a truth value. A split fixes *every* use of it.
function evaluateGate(expr, registers){
  if(typeof expr==='number')return registers[expr];
  if(typeof expr==='boolean')return expr;
  const op=expr[0];
  if(op==='!'){
    const value=evaluateGate(expr[1],registers);
    return typeof value==='boolean'?!value:value;
  }
  if(op==='&'||op==='|'){
    const stop=op==='|';
    let result=!stop;
    for(let i=1;i<expr.length;i++){
      const v=evaluateGate(expr[i],registers);
      if(v===stop)return stop;
      if(typeof v==='number')result=v;
    }
    return result;
  }
  const threshold=BigInt(expr[1]),weights=expr[2];
  let sum=0n;
  for(let i=0;i<weights.length&&i+3<expr.length;i++){
    if(weights[i]==='0')continue;
    const v=evaluateGate(expr[i+3],registers);
    if(typeof v==='number')return v;
    if(v)sum+=BigInt(weights[i]);
  }
  switch(op){
    case '<':return sum<threshold;
    case '<=':return sum<=threshold;
    case '=':return sum===threshold;
    case '>=':return sum>=threshold;
    case '>':return sum>threshold;
    default:throw Error('Unknown comparison');
  }
}

function runCircuit(model,values){
  if(model.version!==1||values.length!==model.params.length)throw Error('Invalid program');
  const registers=values.map((v,i)=>v??i);
  const allowed=evaluateGate(model.allowed,registers);
  if(allowed===true)
    for(const expr of model.code)registers.push(evaluateGate(expr,registers));
  return {registers,allowed};
}

// Search separately per question. Independent unknowns in other output
// rows need no assignments. Share runs of the same prefix across queries.
// Each answer carries a sufficient set of choices for each possible value.
function investigate(model,pins,limit=65536){
  let remaining=limit,space=2000000;
  function visit(node,expr,path,answer){
    if(!node.run){
      if(--remaining<0||path.length>64)
        throw Error('Search limit reached. Set more of the open inputs and try again.');
      const values=pins.slice();
      for(const [i,v] of path)values[i]=v;
      node.run=runCircuit(model,values);
    }
    const {allowed,registers}=node.run;
    if(allowed===false)return;
    const v=allowed===true?evaluateGate(expr,registers):allowed;
    if(typeof v==='boolean'){
      answer[v?'yes':'no']??=path;
      return;
    }
    for(const choice of [false,true]){
      const key=2*v+Number(choice);
      let child=node[key];
      if(!child){
        child={};
        const size=model.params.length+model.code.length;
        if(space>=size){node[key]=child;space-=size}
      }
      visit(child,expr,[...path,[v,choice]],answer);
      if(answer.yes&&answer.no)break;
    }
  }
  const root={};
  return expr=>{
    const answer={yes:null,no:null};
    visit(root,expr,[],answer);
    answer.kind=answer.yes?(answer.no?'depends':'yes'):(answer.no?'no':'empty');
    return answer;
  };
}
if(typeof module!=='undefined')module.exports={investigate,runCircuit};
