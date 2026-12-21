// Interpreter for Law.Explore. A partially evaluated gate returns true,
// false, or the index of an unsettled parameter worth splitting on. The
// index is a hint, never a truth value. A split fixes *every* use of it.
function evaluateGate(expr,registers,model){
  if(typeof expr==='number')return registers[expr];
  if(typeof expr==='boolean')return expr;
  const op=expr[0];
  if(op==='!'){
    const value=evaluateGate(expr[1],registers,model);
    return typeof value==='boolean'?!value:value;
  }
  if(op==='&'||op==='|'){
    const stop=op==='|';
    let result=!stop;
    for(let i=1;i<expr.length;i++){
      const v=evaluateGate(expr[i],registers,model);
      if(v===stop)return stop;
      if(typeof v==='number')result=v;
    }
    return result;
  }
  return evaluateThreshold(expr,registers,model);
}

// A repeated read of a register has the same value at every occurrence.
// Trace copies and negations to the original input or gate. Different
// expressions can suggest the same split, so the hint cannot identify them.
function evaluateThreshold(expr,registers,model){
  const [op,raw,weights]=expr,threshold=BigInt(raw);
  let offset=0n,terms;
  for(let i=0;i<weights.length&&i+3<expr.length;i++){
    if(weights[i]==='0')continue;
    let term=expr[i+3];
    const v=evaluateGate(term,registers,model);
    if(v===false)continue;
    let weight=BigInt(weights[i]);
    if(v===true){offset+=weight;continue}
    if(typeof v!=='number')throw Error('Invalid comparison operand');
    // k·¬x = k − k·x. A composite gate is keyed by its array identity.
    while(true){
      if(typeof term==='number'&&model&&term>=model.params.length)
        term=model.code[term-model.params.length];
      else if(Array.isArray(term)&&term[0]==='!'){
        offset+=weight;
        weight=-weight;
        term=term[1];
      }else break;
    }
    terms??=new Map();
    const existing=terms.get(term);
    if(existing)existing.weight+=weight;
    else terms.set(term,{weight,split:v});
  }
  // Every completion lies in [lo,hi]. The endpoints and the integers
  // between them need not be attainable, so a crossing still needs search.
  let lo=offset,hi=offset,split;
  if(terms)for(const t of terms.values()){
    if(t.weight===0n)continue;
    if(t.weight<0n)lo+=t.weight;
    else hi+=t.weight;
    split??=t.split;
  }
  switch(op){
    case '<':return hi<threshold?true:lo>=threshold?false:split;
    case '<=':return hi<=threshold?true:lo>threshold?false:split;
    case '=':
      if(lo===hi)return lo===threshold;
      return threshold<lo||threshold>hi?false:split;
    case '>=':return lo>=threshold?true:hi<threshold?false:split;
    case '>':return lo>threshold?true:hi<=threshold?false:split;
    default:throw Error('Unknown comparison');
  }
}

function runCircuit(model,values){
  if(model.version!==1||values.length!==model.params.length)throw Error('Invalid program');
  const registers=values.map((v,i)=>v??i);
  const allowed=evaluateGate(model.allowed,registers,model);
  if(allowed===true)
    for(const expr of model.code)registers.push(evaluateGate(expr,registers,model));
  return {registers,allowed};
}

// Search separately per question. Independent unknowns in other output
// rows need no assignments. Share runs of the same prefix across queries.
// Each answer carries a sufficient set of choices for each possible value.
function investigate(model,pins,limit=65536){
  return searchCircuit(values=>runCircuit(model,values),pins,model.params.length+model.code.length,limit);
}

// Drop a choice only when every admissible completion still satisfies
// the entire request. The original path witnesses existence throughout.
function sufficientPath(ask,expr,path){
  if(!path)return null;
  for(const [i] of path){
    const rest=path.filter(([j])=>j!==i);
    const guard=rest.map(([j,v])=>v?j:['!',j]);
    if(!ask(['&',...guard,['!',expr]]).yes)path=rest;
  }
  return path;
}

// Ask for the image of this list of columns on one admissible record.
// Extend only attainable prefixes. Keep a sufficient path for each vector,
// never a Cartesian product of separately obtained examples. The output
// limit rejects the whole table so truncation cannot suggest an implication.
function jointAnswers(ask,ports,limit=128){
  if(ports.length>limit)throw new RangeError('Too many questions');
  let rows=[{answers:[],tests:[]}];
  for(const port of ports){
    const next=[];
    for(const row of rows)for(const value of [false,true]){
      const tests=[...row.tests,value?port:['!',port]];
      const path=ask(['&',...tests]).yes;
      if(!path)continue;
      if(next.length>=limit)throw new RangeError('Too many joint answers');
      next.push({answers:[...row.answers,value],tests,path});
    }
    rows=next;
  }
  return rows.map(({answers,path,tests})=>({
    answers,path,shorten:(search=ask)=>sufficientPath(search,['&',...tests],path)
  }));
}

class CircuitLimit extends Error {}

function searchCircuit(run,pins,size,limit){
  let remaining=limit,space=2000000;
  function visit(node,expr,path,answer){
    if(!node.run){
      if(--remaining<0||path.length>64)
        throw new CircuitLimit('Search limit reached. Set more of the open inputs and try again.');
      const values=pins.slice();
      for(const [i,v] of path)values[i]=v;
      node.run=run(values);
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
// Programs store raw identifiers. Reports and selector catalogues store
// Law.Atom.text, where an initial backslash has to survive one unescape.
function atomWord(s){return s.startsWith('\\')?'\\'+s:s}
function atomText(name,args){return atomWord(name)+'('+args.map(atomWord).join(', ')+')'}
function readingSelector(topic,p){
  return p.kind==='fixed'&&topic.cells.includes(atomText(p.name,p.args));
}

// Two executions share the *same* open parameter indices. A split on
// a fact therefore chooses it once, even across distinct implementations.
// Cross-edition comparisons are offered only for pairs checked by Lean.
function pairReadings(left,pins,topic,a,right,b){
  const key=p=>JSON.stringify([p.kind,p.name,p.key,p.args]);
  const ids=new Map(left.params.map((p,i)=>[key(p),i]));
  const project=(model,variant)=>{
    const settings=new Map(variant.settings);
    return model.params.map(p=>{
      if(p.kind==='finding'&&settings.has(p.name))return settings.get(p.name);
      if(readingSelector(topic,p))return p.initial;
      const i=ids.get(key(p));
      if(i!==undefined)return values=>values[i]??i;
      if(p.kind==='provision')return p.initial;
      throw Error('The two implementations need different input parameters.');
    });
  };
  const first=project(left,a),second=project(right,b);
  const bind=(order,values)=>order.map(p=>typeof p==='function'?p(values):p);
  const offset=left.params.length+left.code.length;
  const run=values=>{
    const l=runCircuit(left,bind(first,values));
    if(l.allowed!==true)return l;
    const r=runCircuit(right,bind(second,values));
    if(r.allowed!==true)return r;
    return {allowed:true,registers:l.registers.concat(r.registers)};
  };
  const ask=searchCircuit(run,pins,offset+right.params.length+right.code.length,65536);
  function witness(expr){
    return sufficientPath(ask,expr,ask(expr).yes);
  }
  return {
    common:!!ask(true).yes,
    both(x,y){return ask(['&',x,offset+y])},
    difference(x,y){
      const path=witness(['&',x,['!',offset+y]]);
      if(path)return {path,left:true};
      const reverse=witness(['&',['!',x],offset+y]);
      return reverse?{path:reverse,left:false}:null;
    }
  };
}

if(typeof module!=='undefined')module.exports={
  investigate,runCircuit,pairReadings,jointAnswers,atomWord,atomText,readingSelector
};
