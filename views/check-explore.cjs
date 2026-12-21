// Run from the repository root after building the self-contained reader.
const assert=require('node:assert/strict');
const fs=require('node:fs'),os=require('node:os'),path=require('node:path');
const {execFileSync}=require('node:child_process');
const {investigate,runCircuit,pairReadings,jointAnswers,atomText,readingSelector}=require('./circuit.js');
const {questionText,parseQuestion}=require('./query.js');
require('./check-bounds.cjs');

const html=fs.readFileSync('.lake/audit/index.html','utf8');
const data=JSON.parse(html.split('const data = ')[1].split(';\nconst byId')[0]);
const work=fs.mkdtempSync(path.join(os.tmpdir(),'law-explore-'));
const cases=[];
function include(name,source,model,edit=()=>{}){
  const file=path.join(work,name+'.law');
  fs.writeFileSync(file,source);
  if(!model)model=JSON.parse(execFileSync('.lake/build/bin/law',['explore',file]));
  const pins=model.params.map(p=>p.initial);
  edit(pins,model);
  cases.push({name,file,model,pins});
}
function paramName(p){
  switch(p.kind){
    case 'pending':return 'awaiting '+p.name;
    case 'finding':return '?'+p.name;
    case 'provider':return p.name+' awaiting '+p.key;
  }
}
let worlds=0,tests=0;
function compare({name,model,pins},reference){
  const cells=model.relations.flatMap(r=>r.rows.map(row=>[r.name,row.args]));
  const rows=model.relations.flatMap(r=>r.rows);
  const grounds=rows.flatMap((row,i)=>row.grounds.map(g=>[cells[i][0],[row.args,[g.label,g.witnesses]]]));
  assert.deepEqual(reference.cells,cells,name);
  assert.deepEqual(reference.grounds,grounds,name);
  const ports=rows.map(row=>row.port).concat(rows.flatMap(row=>row.grounds.map(g=>g.port)));
  const indices=reference.params.map(n=>model.params.findIndex(p=>paramName(p)===n));
  assert(!indices.includes(-1),name);
  const records=[];
  for(const [mask,expected] of reference.rows.entries()){
    const fixed=pins.map(v=>v??false);
    indices.forEach((i,j)=>fixed[i]=!!(mask&(1<<(indices.length-1-j))));
    const {allowed,registers}=runCircuit(model,fixed);
    assert.equal(allowed,expected!==null,name);
    if(!allowed)continue;
    assert.deepEqual(ports.map(i=>registers[i]),expected,name+' world '+mask);
    records.push({fixed,expected});
    worlds++;tests+=ports.length;
  }
  const ask=investigate(model,pins);
  if(ports.length){
    const columns=[0,...(ports.length>1?[1,ports.length-1]:[]),0];
    const joint=jointAnswers(ask,columns.map(i=>ports[i]));
    const key=bits=>bits.map(Number).join('');
    const answers=r=>key(columns.map(i=>r.expected[i]));
    const wanted=new Set(records.map(answers));
    assert.equal(joint.length,wanted.size,name);
    for(const row of joint){
      assert(wanted.delete(key(row.answers)),name);
      const sufficient=path=>{
        const matches=records.filter(r=>path.every(([i,v])=>r.fixed[i]===v));
        return matches.length&&matches.every(r=>answers(r)===key(row.answers));
      };
      const short=row.shorten();
      assert(sufficient(row.path)&&sufficient(short),name+' joint witness');
      for(const drop of short)assert(!sufficient(short.filter(pair=>pair!==drop)),name+' unnecessary choice');
    }
    if(joint.length>1)
      assert.throws(()=>jointAnswers(ask,columns.map(i=>ports[i]),1),RangeError);
  }
  ports.forEach((port,k)=>{
    const a=ask(port);
    for(const flag of [false,true]){
      const path=a[flag?'yes':'no'];
      assert.equal(!!path,records.some(r=>r.expected[k]===flag),name+' possibility at '+k);
      if(path){
        const matches=records.filter(r=>path.every(([i,v])=>r.fixed[i]===v));
        assert(matches.length&&matches.every(r=>r.expected[k]===flag),name+' witness at '+k);
      }
    }
  });
}

// Compare the browser's paired executions with Lean under *each* assignment
// of the shared inputs. Check both the existence and direction of a split.
function checkReadings(book,first,second,name,args,issue){
  const {editions,path}=typeof book==='string'?data.find(b=>b.id===book):book;
  const a=editions[first],b=editions[second];
  const left=a.explore,right=b.explore;
  const topic=left.readings.find(t=>!issue||t.issue.id===issue),x=topic.variants[0];
  const y=first===second?topic.variants[1]:right.readings.find(t=>t.issue.id===topic.issue.id).variants[0];
  const port=m=>m.relations.find(r=>r.name===name).rows.find(row=>
    JSON.stringify(row.args)===JSON.stringify(args)).port;
  const paths=[...new Set([a.path||path,b.path||path])];
  const native=JSON.parse(execFileSync('.lake/build/bin/law',['readings',...paths,'--on',
    atomText(name,args),'--issue',topic.issue.id,'--json']));
  const pins=left.params.map(p=>p.initial);
  const comparison=values=>pairReadings(left,values,topic,x,right,y);
  const witness=comparison(pins).difference(port(left),port(right));
  const index=n=>left.params.findIndex(p=>p.kind==='finding'&&p.name===n);
  const shared=native.fixed.map(key=>index(key.finding));
  assert(shared.every(i=>i>=0));
  let count=0;
  for(let mask=0;mask<2**shared.length;mask++){
    const values=pins.slice();
    shared.forEach((i,j)=>values[i]=!!(mask&(1<<j)));
    const read=tree=>typeof tree==='boolean'?tree:read(tree[values[index(tree.finding)]?'yes':'no']);
    const pair=comparison(values);
    assert.equal(pair.common,native.outcomes.every(row=>read(row.domain)));
    const d=pair.difference(port(left),port(right));
    assert.equal(!!d,read(native.disagreement),name);
    if(pair.common)assert.equal(!!pair.both(port(left),port(right)).yes,read(native.every));
    if(d){
      assert.equal(d.left,read(native.outcomes[0].yes));
      count++;
    }
    if(witness&&pair.common&&witness.path.every(([i,v])=>values[i]===v))
      assert.equal(d?.left,witness.left);
  }
  assert.equal(!!witness,count>0);
  return witness?.path.map(([i,v])=>[left.params[i].name,v]);
}

try{
  // Parse the same identifiers on both sides, then ask the printed
  // questions again. An escape in a value can select a different row.
  const names=path.join(work,'names.law');
  fs.writeFileSync(names,[
    'type T = x, \\\\x, A\u00a0B','input p(T) closed','yes p(\\\\x)','yes p(A\u00a0B)',
    'define q(t:T)','  under R if p(t)','define \\\\q(t:T)','  under S if not p(t)',
    'define nearly\u00a0equal(t:T)','  under U if p(t)'
  ].join('\n'));
  const cli=(...args)=>JSON.parse(execFileSync('.lake/build/bin/law',args));
  const model=cli('explore',names);
  const calls=['q(\\x)','\\q(\\\\x)','\\\\q(x)','nearly\u00a0equal(A\u00a0B)'];
  const report=cli('contrast',names,...calls,'--json');
  assert.deepEqual(report.examples.map(r=>r.answers),[[false,true,true,true]]);
  assert.deepEqual(cli('contrast',names,...report.questions,'--json'),report);
  for(const list of [calls,report.questions]){
    const ports=list.map((s,i)=>{
      const {table,args}=parseQuestion(model.relations,s);
      assert.equal(questionText(table,args),report.questions[i]);
      return table.rows.find(r=>r.args[0]===args[0]).port;
    });
    const result=jointAnswers(investigate(model,model.params.map(p=>p.initial)),ports);
    assert.deepEqual(result.map(r=>r.answers),report.examples.map(r=>r.answers));
  }
  // Settled selectors differ between editions. In both cases the name in
  // the catalogue is escaped, but the program has raw name and arguments.
  const issue={id:'mode',kind:'interpretation',question:'Which mode governs?',
    passage:{id:'switch',jurisdiction:'Example',citation:'Rule 1',excerpt:'Use this mode.',source:'mode'},
    choices:['first','second'].map(id=>({id,title:id,byWhom:'Tester',reason:id,
      status:'Hypothesis',reference:'Rule 1',grounds:['R']}))};
  fs.writeFileSync(path.join(work,'issue.json'),JSON.stringify(issue));
  for(const [declaration,cell,condition] of [
    ['input \\\\mode() closed','\\\\mode()','\\\\mode()'],
    ['type T = x, \\\\x\ninput mode(T) closed','mode(\\\\x)','mode(@\\x)']
  ]){
    const editions=['yes','no'].map(choice=>{
      fs.writeFileSync(path.join(work,choice+'.law'),[declaration,choice+' '+cell,
        'define result()','  under R if '+condition].join('\n'));
      const file=path.join(work,choice+'.parts');
      fs.writeFileSync(file,'book '+choice+'.law\nreadings issue.json by '+cell+' first second\n');
      const explore=cli('explore',file);
      const fixed=explore.params.filter(p=>readingSelector(explore.readings[0],p));
      assert.deepEqual(fixed.map(p=>p.initial),[choice==='yes']);
      return {path:file,explore};
    });
    assert.deepEqual(checkReadings({editions},0,1,'result',[]),[]);
  }
  // A separate client can build an explorer from its own directory.
  // Replay the exported source independently, as for the catalogue.
  const standalone=path.join(work,'fund.html');
  execFileSync('python3',['-B',path.resolve('views/audit.py'),'fund.parts','--out',standalone],
               {cwd:'examples/challenges'});
  const line=fs.readFileSync(standalone,'utf8').split('\n').find(s=>s.startsWith('const book='));
  const fund=JSON.parse(line.slice('const book='.length,-1));
  include('fund',fund.source,fund.model);
  assert.deepEqual(checkReadings('sentencing',0,0,'floor_reversal',['attempt']),[]);
  assert.deepEqual(checkReadings('overtime',0,0,'exempt',['driver']),[]);
  assert.equal(checkReadings('overtime',0,0,'protected',['driver']),undefined);
  assert.deepEqual(checkReadings('overtime',1,2,'protected',['driver']),[]);
  assert.deepEqual(checkReadings('survival',0,1,'survived',['wife','husband']),[['letter_admitted',true]]);
  assert.equal(checkReadings('survival',1,0,'actually_survived',['wife','husband']),undefined);
  // A second issue must stay fixed when comparing outcomes for the first.
  assert.deepEqual(checkReadings('lost',0,0,'finder.met',['לוי','ארנק'],'return').sort(),
    [['joint',true],['onePresumption',false]]);
  assert.deepEqual(checkReadings('lost',0,0,'finder_duty',['לוי','ארנק'],'presumption'),[['joint',true]]);
  console.log('Reading comparisons · selectors, fixed editions, proof standards and replay');
  for(const b of data)b.editions.forEach((e,i)=>{
    assert.equal(e.explore.warning,null,b.id);
    include(b.id+i,e.source,e.explore);
  });
  const {explore:m,source}=data.find(b=>b.id==='sentencing').editions[0];
  const [lo,hi]=m.fields;
  const edit=(min,max)=>(pins,model)=>{
    for(const [ids,value] of [[lo,min],[hi,max]])
      for(const i of ids)pins[i]=Number(model.params[i].args[0])===value;
  };
  for(const [min,max] of [[2,12],[5,11],[6,12],[7,7],[1,1]]){
    const updated=source.replace(/yes minimum\(\d+\)/,'yes minimum('+min+')')
                        .replace(/yes maximum\(\d+\)/,'yes maximum('+max+')');
    include('bounds-'+min,updated,m,edit(min,max));
  }
  const pins=m.params.map(p=>p.initial);
  edit(6,12)(pins,m);
  const reversal=m.relations.find(r=>r.name==='floor_reversal').rows.find(r=>r.args[0]==='attempt');
  const ask=investigate(m,pins);
  assert.equal(ask(reversal.port).kind,'depends');
  assert.deepEqual(reversal.grounds.filter(g=>ask(g.port).yes).map(g=>g.witnesses),[[['t','1']],[['t','2']]]);
  const invalid=pins.slice();
  edit(6,3)(invalid,m);
  assert.equal(investigate(m,invalid)(true).kind,'empty');
  const without=pins.slice();
  without[m.params.findIndex(p=>p.name==='More leniency for the principal')]=false;
  assert.equal(investigate(m,without)(reversal.port).kind,'no');

  // Compare a changed settled input with a freshly compiled book. Keep
  // the finding variable inside both kinds of replay, even when pinned.
  const modal=[
    'input fixed() closed','yes fixed()','input p()','vary p() = x',
    'assume fixed() or p()','define all_fixed()',
    '  under Shared if across every (fixed()) (fixed())',
    'define all_p()','  under Disputed if across every record (p())',
    'define some_p()','  under Possible if across some (p()) (not p())'
  ].join('\n');
  include('modal',modal);
  const original=cases.at(-1).model;
  include('modal-edit',modal.replace('yes fixed()','no fixed()'),original,pins=>{
    pins[original.params.findIndex(p=>p.kind==='fixed')]=false;
  });
  const result=original.relations[1].rows[0].port;
  assert.equal(investigate(original,original.params.map(p=>p.initial??true))(result).kind,'no');
  const constrained=cases.at(-1).pins;
  assert.equal(investigate(original,constrained)(result).kind,'yes');

  // A fixed guard can be essential to stratification. Retain the checked
  // original model and report the restriction in the portable program.
  include('guarded-cycle','input active() closed\ndefine result()\n  under Conditional if active() and not result()\n');
  assert.match(cases.at(-1).model.warning,/cycle/);
  assert(!cases.at(-1).model.params.some(p=>p.kind==='fixed'));

  const output=execFileSync('lake',['env','lean','--run','views/Reference.lean',...cases.map(c=>c.file)],
                            {encoding:'utf8',maxBuffer:64*1024*1024});
  const refs=output.trim().split('\n').map(line=>JSON.parse(line));
  assert.equal(refs.length,cases.length);
  cases.forEach((c,i)=>compare(c,refs[i]));
  console.log(cases.length+' books and edits · '+worlds+' admissible records · '+tests+' cells and applications');

  // A choice shared by two rows cannot be set differently on each side.
  const ledger=data.find(b=>b.id==='ledger').editions[0].explore;
  const pay=ledger.relations.find(r=>r.name==='payable');
  const bill=item=>pay.rows.find(r=>r.args[0]===item&&r.args[1]==='2').port;
  assert.equal(investigate(ledger,ledger.params.map(p=>p.initial))
    (['&',bill('fuel'),['!',bill('meals')]]).kind,'no');
  const exact={version:1,params:[],allowed:true,code:[
    ['>','9007199254740992',['9007199254740993'],true],
    ['<','-9007199254740992',['-9007199254740993'],true]]};
  assert.deepEqual(runCircuit(exact,[]).registers,[true,true]);
  assert.throws(()=>investigate(m,pins,1)(reversal.port),/limit/);
}finally{fs.rmSync(work,{recursive:true,force:true})}
