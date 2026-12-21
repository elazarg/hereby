#!/usr/bin/env node
// A second implementation of the query operations on a saved finite program.
// No compiler, file lookup from the book, or execution of supplied code.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const {createHash} = require('node:crypto');
const {correspondence}=require('./correspondence.cjs');
const {runCircuit,atomText,atomWord} = require('../runtime/circuit.js');

// A parameter name, a decision and a witness binding are different wire
// types. Reject a second interpretation even when it changes no truth value.
function identity(p,fields) {
  assert(p && typeof p==='object' && !Array.isArray(p),'expected parameter object');
  const kinds=Object.keys(p).filter(k=>!fields.includes(k));
  assert(kinds.length===1&&fields.every(f=>Object.hasOwn(p,f)),'expected one parameter identity');
  const kind=kinds[0], v=p[kind];
  assert(['pending','finding','provider','provision'].includes(kind),'unknown parameter');
  if(kind==='provider')sameKeys(Object.keys(v),['key','subject']);
  const parts=kind==='provider'?[v.key,v.subject]:[v];
  assert(parts.every(x=>typeof x==='string'&&x.length),'empty parameter identity');
  return JSON.stringify([kind,...parts]);
}
const key=p=>identity(p,[]);
const branch=p=>identity(p,['no','yes']);
const setting=p=>identity(p,['value']);
const param = p => p.kind === 'provider' ? {provider:{key:p.key,subject:p.name}} : {[p.kind]:p.name};
const ground = g => JSON.stringify([g.label,g.witnesses]);
function unique(entries) {
  const m = new Map(entries);
  assert.equal(m.size,entries.length,'duplicate identity');
  return m;
}
// Replay visits only feasible paths. Even unreachable branches must be
// complete decisions over parameters declared by this question.
function decisions(keys,trees) {
  const allowed=new Set(keys);
  const todo=[...trees];
  while(todo.length) {
    const x=todo.pop();
    if(typeof x==='boolean')continue;
    assert(x&&typeof x==='object'&&Object.hasOwn(x,'no')&&Object.hasOwn(x,'yes'),'incomplete decision');
    assert(allowed.has(branch(x)),'undeclared decision input');
    todo.push(x.no,x.yes);
  }
}
function tree(node, state) {
  while(typeof node !== 'boolean') {
    const bit = state.get(branch(node));
    assert.equal(typeof bit,'boolean','unbound decision input');
    node = bit ? node.yes : node.no;
  }
  return node;
}
function rows(m) {
  return unique(m.relations.flatMap(r => r.rows.map(a => [atomText(r.name,a.args),a])));
}
function groundPorts(row) {
  return unique(row.grounds.map(g=>[ground(g),g.port]));
}
// Reject a damaged program before reducing a single boolean. In JavaScript
// a missing register can silently count as false, or disappear from an AND.
function validateProgram(m,inputsOnly=false) {
  assert.equal(m.version,1,'unknown program version');
  const n=m.params.length;
  unique(m.params.map(p=>[key(param(p)),p]));
  assert(Array.isArray(m.provisions)&&m.provisions.every(x=>typeof x==='string'),'provisions');
  const address=(x,end,start=0)=>{
    assert(Number.isSafeInteger(x)&&start<=x&&x<end,'invalid register address');
  };
  function expr(x,end) {
    if(typeof x==='boolean')return;
    if(!Array.isArray(x))return address(x,end);
    const [op,t,w]=x;
    if(op==='!') {
      assert.equal(x.length,2,'negation arity');
      return expr(t,end);
    }
    if(op==='&'||op==='|') {
      for(const child of x.slice(1))expr(child,end);
      return;
    }
    assert(['<','<=','=','>=','>'].includes(op),'unknown gate');
    assert(Array.isArray(w)&&w.length===x.length-3,'weight count');
    for(const value of [t,...w])
      assert(typeof value==='string'&&/^(0|-?[1-9][0-9]*)$/.test(value),'expected exact integer');
    for(const child of x.slice(3))expr(child,end);
  }
  expr(m.allowed,n);
  m.code.forEach((x,i)=>expr(x,inputsOnly?n:n+i));
  if(inputsOnly)assert(m.params.every(p=>p.kind==='finding'||p.kind==='pending'),'expected input parameters');
  const port=x=>address(x,n+m.code.length,n);
  function bindings(pairs) {
    unique(pairs.map(pair=>{
      assert(Array.isArray(pair)&&pair.length===2&&pair.every(x=>typeof x==='string'&&x),'invalid binding');
      return pair;
    }));
  }
  unique(m.relations.map(r=>[r.name,r]));
  for(const r of m.relations) {
    assert(typeof r.name==='string'&&r.name.length>0,'relation name');
    bindings(r.roles);
    if(inputsOnly)assert.deepEqual(r.rows,[],'admission program includes output rows');
    for(const row of r.rows) {
      assert(row.args.length===r.roles.length&&row.args.every(x=>typeof x==='string'),'tuple arity');
      port(row.port);
      for(const g of row.grounds) {
        port(g.port);
        assert(typeof g.label==='string'&&g.label.length>0,'ground label');
        bindings(g.witnesses);
      }
      groundPorts(row);
    }
  }
}
// Follow register references backwards. A focused program can still contain
// intermediate calculations that never reach a returned tuple.
function keys(m,options={},ports=[...rows(m).values()].flatMap(a=>[a.port,...a.grounds.map(g=>g.port)])) {
  const seen = new Set(), stack = [m.allowed,...ports];
  while(stack.length) {
    const x = stack.pop();
    if(Array.isArray(x)) stack.push(...x.slice(['!','&','|'].includes(x[0]) ? 1 : 3));
    else if(typeof x === 'number' && !seen.has(x)) {
      seen.add(x);
      if(x>=m.params.length) stack.push(m.code[x-m.params.length]);
    }
  }
  return m.params.flatMap((p,i) => seen.has(i) &&
    (p.kind!=='provision' || options.vary?.includes(p.name)) ? [key(param(p))] : []);
}
function run(m,state,options={}) {
  const bits = m.params.map(p => state.get(key(param(p))) ??
    (p.kind==='provision' && !options.without?.includes(p.name)));
  const {allowed,registers} = runCircuit(m,bits);
  assert.equal(typeof allowed,'boolean');
  return allowed ? registers : null;
}
function checkBound(keys) {
  assert(keys.length<=16,'independent replay limited to 16 joint parameters');
}
function each(keys,test) {
  checkBound(keys);
  for(let n=0;n<2**keys.length;n++)
    test(new Map(keys.map((k,i)=>[k,Boolean(n & (1<<i))])));
}
function sameKeys(actual,expected) {
  assert.deepEqual([...actual].sort(),[...expected].sort());
}
function success(s) {
  assert(['law.snapshot/1','law.snapshot/2'].includes(s.format),'unknown format');
  assert.equal(s.status,'ok','no answer to check');
  sameKeys(Object.keys(s),['books','format','operation','result','status']);
}
function binding(s) {
  success(s);
  const typed=s.format==='law.snapshot/2', domains=s.operation==='domains';
  assert(s.operation==='review'||(typed&&domains),'unknown comparison operation');
  assert.equal(s.books.length,2);
  for(const b of s.books) {
    assert.equal(Object.hasOwn(b,'declarations'),typed,'declaration version mismatch');
    assert.equal(Object.hasOwn(b,'roster'),domains,'roster operation mismatch');
    validateProgram(b.program,domains);
  }
  const [l,r]=s.books.map(b=>keys(b.program));
  const result={relation:s.result.relation,
    revisions:s.books.map(({source,interface:signature,libraries,declarations,program,roster}) => {
      const fields=[source,signature,libraries];
      if(typed)fields.push(declarations,program);
      if(domains)fields.push(roster);
      return createHash('sha256').update(JSON.stringify(fields)).digest('hex');
    }),
    shared:l.filter(k=>r.includes(k)).sort().map(k=>JSON.parse(k)),
    beforeOnly:l.filter(k=>!r.includes(k)).sort().map(k=>JSON.parse(k)),
    afterOnly:r.filter(k=>!l.includes(k)).sort().map(k=>JSON.parse(k))};
  if(typed)result.findings=correspondence(s,result);
  if(domains)result.operation='domains';
  return result;
}
// A consumer test can visit every projected setting, including exclusions.
// Give it the outcome from the register values independently of the answer trees.
function question(op,r,m,visit) {
  const fields=['all','some','vary','without','target','domain','condition','parameters'];
  if(op==='why')fields.push('grounds');
  sameKeys(Object.keys(r),fields);
  const outputs=rows(m), row=outputs.get(r.target);
  assert(row && outputs.size===1,'wrong target');
  for(const field of ['all','some','vary','without'])
    assert(Array.isArray(r[field])&&r[field].every(x=>typeof x==='string'),'invalid '+field+' options');
  const hidden=new Set([...r.all,...r.some].map(finding=>key({finding})));
  assert(!(r.all.length && r.some.length));
  for(const name of [...r.all,...r.some])assert(m.params.some(p=>p.kind==='finding'&&p.name===name),'unknown finding');
  for(const name of [...r.vary,...r.without])assert(m.provisions.includes(name),'unknown provision');
  assert(!r.vary.some(name=>r.without.includes(name)),'both varied and disabled');
  const ids=keys(m,r);
  checkBound(ids);
  const visible=ids.filter(k=>!hidden.has(k)), quantified=ids.filter(k=>hidden.has(k));
  sameKeys(r.parameters.map(key),visible);
  const applications=[];
  if(op==='why') {
    assert.equal(hidden.size,0);
    const ports=groundPorts(row);
    sameKeys(r.grounds.map(ground),ports.keys());
    for(const g of r.grounds) {
      sameKeys(Object.keys(g),['condition','label','witnesses']);
      applications.push([g.condition,ports.get(ground(g)),g.label]);
    }
  }
  decisions(visible,[r.domain,r.condition,...(r.grounds||[]).map(g=>g.condition)]);
  let count=0;
  each(visible,state=>{
    const answers=[];
    let grounds;
    each(quantified,extra=>{
      const registers=run(m,new Map([...state,...extra]),r);
      if(!registers)return;
      answers.push(registers[row.port]);
      if(visit&&op==='why')
        grounds=row.grounds.filter(g=>registers[g.port]).map(({label,witnesses})=>({label,witnesses}));
      let supported=false;
      for(const [condition,port,label] of applications) {
        const active=tree(condition,state);
        assert.equal(active,registers[port]);
        if(!active)continue;
        assert(!r.without.includes(label)&&(!r.vary.includes(label)||state.get(key({provision:label}))),
          'active ground for a disabled provision');
        supported=true;
      }
      if(op==='why'&&supported!==registers[row.port]) {
        assert(!supported,'active ground for a negative answer');
        assert(r.parameters.some(p=>p.provider?.subject===r.target&&state.get(key(p))),
          'positive answer has neither a ground nor a provider');
      }
    });
    assert.equal(tree(r.domain,state),answers.length>0);
    let kind='excluded';
    if(answers.length){
      count++;
      const verdict=r.some.length?answers.some(Boolean):answers.every(Boolean);
      assert.equal(tree(r.condition,state),verdict);
      kind=verdict?'yes':'no';
    }
    if(visit)visit(r.parameters.map(p=>({...p,value:state.get(key(p))})),grounds?{kind,grounds}:{kind});
  });
  assert(count>0,'empty answer domain');
  return {target:r.target,settings:count};
}
function replay(programs,ids,w,condition) {
  const state=unique(w.settings.map(p=>[setting(p),p.value]));
  for(const [k,v] of state)assert(ids.includes(k)&&typeof v==='boolean','bad witness binding');
  assert(tree(condition,state),'witness outside difference');
  return programs.map(m=>run(m,state));
}
// Validation guarantees that allowed reads only parameters. Addresses
// are the only numbers in an expression (weights are strings). Compact
// them once so each setting costs only the size of the admission test.
function admissionProgram(m) {
  const used=new Map();
  function compact(x) {
    if(Array.isArray(x))return x.map(compact);
    if(typeof x!=='number')return x;
    if(!used.has(x))used.set(x,used.size);
    return used.get(x);
  }
  const allowed=compact(m.allowed), params=[...used.keys()].map(i=>m.params[i]);
  return {version:m.version,params,allowed,code:[]};
}
function compareAdmission(r,programs,ids,outputs) {
  // Enumerate admission once. Its answer cannot depend on parameters
  // read only by particular outcomes.
  const [left,right]=programs.map(admissionProgram);
  const domain={common:0,lost:0,gained:0};
  const admission=[...new Set(programs.flatMap(m=>keys(m,{},[])))];
  ids??=admission;
  decisions(admission,[r.beforeDomain,r.afterDomain,r.domain,r.lost,r.gained]);
  each(admission,state=>{
    const l=run(left,state), h=run(right,state);
    assert.equal(tree(r.beforeDomain,state),!!l);
    assert.equal(tree(r.afterDomain,state),!!h);
    assert.equal(tree(r.domain,state),!!l&&!!h);
    assert.equal(tree(r.lost,state),!!l&&!h);
    assert.equal(tree(r.gained,state),!!h&&!l);
    if(l&&h)domain.common++; else if(l)domain.lost++; else if(h)domain.gained++;
  });
  assert(domain.common||(domain.lost&&domain.gained),'empty admission domain');
  // Only a full review counts the completions of outcome-only dimensions.
  for(const field of Object.keys(domain)) {
    const n=BigInt(domain[field]) << BigInt(ids.length-admission.length);
    domain[field]=n<=Number.MAX_SAFE_INTEGER?Number(n):n.toString();
  }
  for(const k of ['lost','gained']) {
    const w=r[k+'Witness'];
    if(!domain[k]){assert.equal(w,null);continue}
    sameKeys(w.settings.map(setting),ids);
    const [l,h]=replay(programs,ids,w,r[k]);
    if(outputs) {
      sameKeys(Object.keys(w),['settings','before','after']);
      const outcomes=(bits,t)=>bits&&Object.fromEntries([...t].map(([k,a])=>[k,bits[a.port]]));
      assert.deepEqual(w.before,outcomes(l,outputs[0]));
      assert.deepEqual(w.after,outcomes(h,outputs[1]));
    } else {
      sameKeys(Object.keys(w),['settings','beforeAdmitted','afterAdmitted']);
      assert.equal(w.beforeAdmitted,!!l);
      assert.equal(w.afterAdmitted,!!h);
    }
  }
  return domain;
}
// A domains snapshot has no output rows. Derive the atoms from the
// ordered carriers, including the single empty tuple at arity zero.
function product(book,relation,reported) {
  const {roster,program,declarations}=book;
  const headers=new Map(program.relations.map(r=>[r.name,r.roles]));
  const outputs=Object.entries(declarations.ports).filter(([,p])=>!p.input);
  sameKeys(headers.keys(),outputs.map(([name])=>name));
  for(const [name,p] of outputs)assert.deepEqual(headers.get(name),p.columns.roles,'output roles');
  const roles=headers.get(relation);
  assert(Array.isArray(roster)&&roster.length===roles.length,'roster arity');
  // Bound both the number and total size of generated strings by data
  // already present. A tiny forged roster can describe 2^n long tuples.
  const length=xs=>xs.reduce((n,s)=>n+s.length,0);
  let count=1;
  const sorts=new Map();
  for(const [i,axis] of roster.entries()) {
    assert(Array.isArray(axis)&&axis.length&&axis.every(x=>
      typeof x==='string'&&x.length&&!/[(),]/u.test(x)),'invalid carrier');
    assert.equal(new Set(axis).size,axis.length,'duplicate carrier value');
    const sort=roles[i][1];
    if(sorts.has(sort))assert.deepEqual(axis,sorts.get(sort),'inconsistent carrier');
    sorts.set(sort,axis);
    count*=axis.length;
    assert(count<=reported.length,'too many tuples for report');
  }
  assert.equal(count,reported.length,'tuple count');
  const fixed=atomWord(relation).length+2+2*Math.max(0,roster.length-1);
  const size=roster.reduce((n,xs)=>n+length(xs.map(atomWord))*(count/xs.length),count*fixed);
  assert.equal(size,length(reported),'tuple text size');
  const atoms=new Set(), args=[];
  for(let i=0;i<count;i++) {
    let n=i;
    for(let j=roster.length-1;j>=0;j--) {
      const xs=roster[j];
      args[j]=xs[n%xs.length];
      n=Math.floor(n/xs.length);
    }
    atoms.add(atomText(relation,args));
  }
  return atoms;
}
function domains(r,books) {
  sameKeys(Object.keys(r),['coverage','relation','alignment','beforeDomain','afterDomain','domain',
    'lost','gained','removed','added','commonTuples','lostWitness','gainedWitness']);
  assert.equal(r.coverage,'admission');
  for(const xs of [r.commonTuples,r.removed,r.added])
    assert(Array.isArray(xs)&&xs.every(x=>typeof x==='string'),'expected atom list');
  const a=product(books[0],r.relation,r.commonTuples.concat(r.removed));
  const b=product(books[1],r.relation,r.commonTuples.concat(r.added));
  sameKeys(r.commonTuples,[...a].filter(k=>b.has(k)));
  sameKeys(r.removed,[...a].filter(k=>!b.has(k)));
  sameKeys(r.added,[...b].filter(k=>!a.has(k)));
  const counts=compareAdmission(r,books.map(b=>b.program));
  return {...counts,coverage:r.coverage,commonTuples:r.commonTuples,removed:r.removed,added:r.added};
}
function review(r,programs) {
  sameKeys(Object.keys(r),['results','relation','alignment','beforeDomain','afterDomain','domain',
    'lost','gained','removed','added','lostWitness','gainedWitness']);
  const [left,right]=programs, [a,b]=programs.map(rows);
  const ids=[...new Set(programs.flatMap(m=>keys(m)))];
  const signatures=programs.map(m=>m.relations.find(x=>x.name===r.relation)?.roles);
  assert(signatures[0]&&signatures[1],'missing comparison output');
  assert.deepEqual(...signatures,'incompatible comparison roles');
  const targets=unique(r.results.map(t=>[t.target,t]));
  sameKeys(targets.keys(),[...a.keys()].filter(k=>b.has(k)));
  sameKeys(r.removed,[...a.keys()].filter(k=>!b.has(k)));
  sameKeys(r.added,[...b.keys()].filter(k=>!a.has(k)));
  assert(programs.every(m=>m.relations.every(rel=>!rel.rows.length||rel.name===r.relation)),
    'unexpected comparison output');
  const domain=compareAdmission(r,programs,ids,[a,b]), changes=new Set();
  // A tuple and its grounds need only the inputs reachable on either
  // side of that tuple, including the two admission tests. Equal supports
  // reuse one replay. Never infer the support from the report being checked.
  const groups=new Map();
  const change=['before','after','disagreement','witness'];
  for(const [t,x] of targets) {
    sameKeys(Object.keys(x),['target','grounds',...change]);
    for(const g of x.grounds)sameKeys(Object.keys(g),['label','witnesses',...change]);
    const ports=row=>[row.port,...row.grounds.map(g=>g.port)];
    const support=[...new Set([...keys(left,{},ports(a.get(t))),...keys(right,{},ports(b.get(t)))])].sort();
    const id=JSON.stringify(support);
    if(!groups.has(id))groups.set(id,{support,tests:[]});
    const {tests}=groups.get(id);
    tests.push([x,a.get(t).port,b.get(t).port]);
    const [l,h]=[a,b].map(m=>groundPorts(m.get(t)));
    const reported=unique(x.grounds.map(g=>[ground(g),g]));
    for(const k of new Set([...l.keys(),...h.keys()])) {
      tests.push([reported.get(k),l.get(k),h.get(k)]);
      reported.delete(k);
    }
    assert.equal(reported.size,0,'unknown ground');
  }
  const read=(bits,port)=>port===undefined ? false : bits[port];
  for(const {support,tests} of groups.values()) {
    for(const [x] of tests)if(x)decisions(support,[x.before,x.after,x.disagreement]);
    each(support,state=>{
      const l=run(left,state), h=run(right,state);
      for(const [x,i,j] of tests) {
        const changed=!!l && !!h && read(l,i)!==read(h,j);
        if(!x){assert(!changed,'missing ground change');continue}
        if(l)assert.equal(tree(x.before,state),read(l,i));
        if(h)assert.equal(tree(x.after,state),read(h,j));
        assert.equal(tree(x.disagreement,state),changed);
        if(changed)changes.add(x);
      }
    });
  }
  for(const {tests} of groups.values())for(const [x,i,j] of tests)if(x) {
    if('label' in x)assert(changes.has(x),'spurious ground');
    if(!changes.has(x)){assert.equal(x.witness,null);continue}
    sameKeys(Object.keys(x.witness),['settings','before','after']);
    const required=new Set([...keys(left,{},[i]),...keys(right,{},[j])]);
    sameKeys(x.witness.settings.map(setting),required);
    const [l,h]=replay(programs,ids,x.witness,x.disagreement);
    assert(l&&h);
    assert.equal(x.witness.before,read(l,i));
    assert.equal(x.witness.after,read(h,j));
    assert.notEqual(x.witness.before,x.witness.after);
  }
  return {...domain,comparison:!domain.common?'disjoint':!targets.size?'no common tuples':
    changes.size?'changed':'agree on overlap',changedAnswers:r.results.filter(x=>changes.has(x)).length,
    changedGrounds:r.results.flatMap(x=>x.grounds).length,added:r.added,removed:r.removed};
}
function check(s,alignment,visit) {
  const comparison=s.operation==='review'||s.operation==='domains';
  success(s);
  assert(comparison||s.format==='law.snapshot/1','unknown question format');
  for(const b of s.books) {
    for(const field of ['source','interface'])assert(typeof b[field]==='string' && b[field].trim(),field);
    assert(Array.isArray(b.libraries) && b.libraries.every(x=>typeof x==='string'),'libraries');
  }
  const programs=s.books.map(b=>b.program);
  if(comparison) {
    assert.equal(programs.length,2);
    assert(alignment,'review the proposed alignment first');
    assert.deepEqual(binding(s),alignment,'alignment or revisions differ');
    const lists=['shared','beforeOnly','afterOnly'];
    sameKeys(Object.keys(s.result.alignment),s.format==='law.snapshot/1'?lists:[...lists,'findings']);
    for(const k of lists)sameKeys(s.result.alignment[k].map(key),alignment[k].map(v=>JSON.stringify(v)));
    return s.operation==='domains'?domains(s.result,s.books):review(s.result,programs);
  }
  assert(['ask','why'].includes(s.operation)&&programs.length===1);
  validateProgram(programs[0]);
  return question(s.operation,s.result,programs[0],visit);
}
module.exports={binding,check};
if(require.main===module) {
  const load=p=>JSON.parse(fs.readFileSync(p,'utf8'));
  const [file,option]=process.argv.slice(2);
  try {
    const s=load(file);
    console.log(JSON.stringify(option==='--propose'?binding(s):check(s,option&&load(option)),null,2));
  } catch(e) {console.error(e.message);process.exitCode=1}
}
