// Negative tests for the public reader and the Lean export together.
const assert = require('node:assert/strict');
const fs = require('node:fs'), os = require('node:os'), path = require('node:path');
const {spawnSync} = require('node:child_process');
const {binding,check} = require('./snapshot.cjs');
const {readAnswer}=require('../runtime/answer.js');

// Keep the producer out of compatibility tests. The reviewed alignment
// belongs to these two historical revisions only.
const fixture=name=>JSON.parse(fs.readFileSync(path.join(__dirname,'fixtures/v1',name+'.json'),'utf8'));
check(fixture('why'));
readAnswer(fixture('why').result);
const historical=check(fixture('review'),fixture('alignment'));
assert.deepEqual([historical.common,historical.lost,historical.changedAnswers,historical.changedGrounds],
                 [1,1,0,2]);

const typed=name=>JSON.parse(fs.readFileSync(path.join(__dirname,'fixtures/v2',name+'.json'),'utf8'));
assert.deepEqual(check(typed('review'),typed('alignment')),historical);
assert.throws(()=>check(typed('review'),fixture('alignment')));

const dir = fs.mkdtempSync(path.join(os.tmpdir(),'law-snapshot-'));
let index=0, total=0;
function book(source) {
  const p=path.join(dir,String(index++)+'.law');
  fs.writeFileSync(p,source+'\n');
  return p;
}
function read(status,...args) {
  const r=spawnSync('.lake/build/bin/law',['snapshot',...args],{encoding:'utf8',maxBuffer:16*1024*1024});
  assert.equal(r.status,status==='ok'?0:1,r.stderr||r.stdout.slice(0,300));
  const s=JSON.parse(r.stdout);
  assert.equal(s.status,status,s.diagnostic);
  total++;
  if(status!=='ok'){
    assert(!s.result && s.diagnostic);
    assert.equal(s.failure.reason,status);
    assert(Array.isArray(s.failure.context));
    if(status==='limit') {
      assert.equal(s.failure.resource,'parameters');
      assert(s.failure.requested>s.failure.bound);
      assert.equal(s.failure.bound,16);
    }
    return s.failure;
  }
  check(s,s.operation==='review'?binding(s):undefined);
  if(s.operation==='ask'||s.operation==='why')readAnswer(s.result);
  return s;
}
const valid=(...args)=>read('ok',...args);
function corrupt(s,edit) {
  const bad=structuredClone(s);
  edit(bad);
  assert.throws(()=>check(bad,s.operation==='review'?binding(s):undefined));
}
try {
  // The program keeps raw names, while a printed atom must survive
  // another question. The two members are distinct even after replay.
  const escaped=book('type T = x, \\\\x\ninput p(T) closed\nyes p(\\\\x)\n'+
    'define \\\\ok(t:T)\n  under R if p(t)');
  const yes=valid('why',escaped,'\\\\ok(\\\\x)');
  assert.equal(yes.result.condition,true);
  assert.equal(valid('ask',escaped,'\\\\ok(x)').result.condition,false);
  const same=valid('review',escaped,escaped,'\\ok');
  assert.deepEqual(same.result.results.map(r=>r.target),['\\\\ok(x)','\\\\ok(\\\\x)']);
  corrupt(yes,s=>s.result.target='\\\\ok(x)');

  const p='input p()\nvary p() = x\n', src=p+'define ok()\n  under Base if p()\n';
  const a=book(src), b=book(src+'assume p()'), c=book(src+'assume not p()');
  const compare=(x,y)=>valid('review',x,y,'ok');
  const narrowed=compare(a,b), split=compare(b,c);
  assert.equal(check(split,binding(split)).comparison,'disjoint');
  assert.deepEqual(narrowed.result.lostWitness.before,{'ok()':false});
  assert.throws(()=>check(narrowed));
  assert.throws(()=>check(narrowed,binding(split)));
  corrupt(split,s=>s.result.lostWitness.after={'ok()':false});
  corrupt(split,s=>s.result.gainedWitness=null);
  corrupt(split,s=>s.result.domain=true);
  corrupt(split,s=>s.result.alignment.shared=[]);
  corrupt(split,s=>s.result.alignment.shared[0].value=false);
  corrupt(split,s=>s.result.lostWitness.settings[0].no=false);
  corrupt(split,s=>s.result.coverage='admission');
  corrupt(split,s=>s.books[0].source=src);
  const renamed=compare(a,book(src.replace('Base','New')));
  assert.equal(renamed.result.results[0].witness,null);
  assert.equal(renamed.result.results[0].grounds.length,2);
  corrupt(renamed,s=>s.result.results[0].grounds.pop());
  corrupt(renamed,s=>s.result.results[0].grounds[0].witness.before=false);
  const inside=t=>book(p+'define reason()\n  under '+t+' if p()\ndefine ok()\n  under Same if reason()');
  assert.equal(compare(inside('One'),inside('Two')).result.results[0].grounds.length,0);
  const proof=k=>book('type T = a, b\ninput names(T) closed\nyes names('+k+')\n'+
    'define ok()\n  under Same for t:T if names(t)');
  assert.equal(compare(proof('a'),proof('b')).result.results[0].grounds.length,2);
  const replay=compare(a,book(src.replace('if p()', 'if across some record (not p())')));
  assert.equal(replay.result.results[0].witness.after,true);
  corrupt(replay,s=>s.result.results[0].witness.settings[0].value=true);
  corrupt(replay,s=>Object.assign(s.result,{results:[],removed:['ok()'],added:['ok()']}));
  const switches=valid('ask',a,'ok()','--vary','Base');
  // Each of these used to pass, with unchanged truth tables on every row.
  corrupt(switches,s=>s.books[0].program.allowed=['&',9999]);
  corrupt(switches,s=>s.books[0].program.code.push(['|',9999]));
  corrupt(switches,s=>s.books[0].program.code.push(['!']));
  corrupt(switches,s=>s.books[0].program.code.push(['=','0',['1']]));
  corrupt(switches,s=>s.books[0].program.code.push(['=','0',[1],false]));
  const labels=valid('ask',book('define ok()\nunder A if 1 = 1\nunder B if 0 = 1\nunder AB if 0 = 1'),'ok()','--without','AB');
  assert.equal(labels.result.condition,true);
  corrupt(labels,s=>Object.assign(s.result,{without:'AB',condition:false}));
  for(const name of ['all','some','vary','without'])corrupt(labels,s=>s.result[name]='');
  corrupt(switches,s=>s.result.without=['Base']);
  corrupt(switches,s=>s.result.all=['ghost']);
  corrupt(switches,s=>s.result.without=['ghost']);
  compare(a,book(src.replace('= x','= y')));
  const roster=vals=>book('type T = '+vals+'\ndefine ok(t:T)\n  under Member if t = t');
  // Comparing one tuple and comparing the whole relation must agree about
  // which positions have the same meaning, including text and JSON output.
  const measured=unit=>book('type T = 1,2\nunit T = '+unit+'\ndefine ok(t:T)\n  under Unit if t = @1');
  const amount=measured('EUR'), days=measured('day');
  read('invalid','review',amount,days,'ok');
  for(const flags of [[],['--json']]) {
    const one=(l,r,target)=>spawnSync('.lake/build/bin/law',['distinguish',l,r,target,...flags],{encoding:'utf8'});
    const mismatch=one(amount,days,'ok(1)');
    assert.equal(mismatch.status,1);
    assert.match(mismatch.stderr,/incompatible output signatures/);
    assert.equal(one(roster('a'),roster('a,b'),'ok(a)').status,0);
  }
  const keyed=valid('ask',amount,'ok(1)');
  corrupt(keyed,s=>s.books[0].program.relations[0].roles=[]);
  const branch=valid('ask',a,'ok()');
  // The two answers have identical counts after reversing the two records.
  // A client still has to give each answer to the right record.
  const wrong=readAnswer({...branch.result,condition:{finding:'x',no:true,yes:false}});
  const outcomes=[];
  check(branch,undefined,(settings,expected)=>{
    assert.notDeepEqual(wrong.at(settings),expected);
    outcomes.push([settings,expected]);
  });
  assert.deepEqual(outcomes,[
    [[{finding:'x',value:false}],{kind:'no'}],
    [[{finding:'x',value:true}],{kind:'yes'}]
  ]);
  const reasons=[];
  check(valid('why',b,'ok()'),undefined,(_,expected)=>reasons.push(expected));
  assert.deepEqual(reasons,[{kind:'excluded'},{kind:'yes',grounds:[{label:'Base',witnesses:[]}]}]);
  // An annotation cannot turn a bare identity into a setting or a branch
  // into another kind of parameter, even if the truth table is unchanged.
  for(const edit of [
    s=>s.result.parameters[0].value=true,
    s=>s.result.condition.fixed='p()',
    s=>s.result.failure={reason:'incomplete'}
  ]) {
    corrupt(branch,edit);
    const altered=structuredClone(branch);
    edit(altered);
    assert.throws(()=>readAnswer(altered.result));
  }
  corrupt(branch,s=>s.failure={reason:'limit',stage:'replay',context:[]});
  corrupt(branch,s=>s.diagnostic='no admissible world');
  corrupt(branch,s=>s.result.condition.no={finding:'x',no:false});
  corrupt(branch,s=>s.result.condition.no={finding:'x',no:false,yes:{finding:'other',no:false,yes:true}});
  const separate=compare(roster('a'),roster('b'));
  corrupt(separate,s=>s.books[1].program.relations[0].roles[0][1]='Other');
  assert.equal(check(separate,binding(separate)).comparison,'no common tuples');
  const council=valid('review','examples/decision/council.parts','examples/decision/council-half.parts','vote.passed');
  assert.equal(check(council,binding(council)).changedGrounds,3);
  valid('ask','cases/uk-nullity/dated.parts','period.through(20190301,20220301)');
  valid('review','cases/us-amendment/dated.parts','cases/us-amendment/general-dated.parts','operative');
  for(const [op,flag] of [['ask','--all'],['ask','--some'],['why','--vary'],['why','--without']])
    valid(op,'books/market.law','covered()',flag,op==='ask'?'pass':'8.4 At least one');
  valid('ask',b,'ok()','--all','x');
  valid('why',book('input f() open\ndefine ok()\n  under Test if not f()'),'ok()');
  const q=valid('why','books/mandate.law','review(Thu)');
  corrupt(q,s=>s.format='law.snapshot/99');
  for(const k of ['source','interface','libraries'])corrupt(q,s=>delete s.books[0][k]);
  corrupt(q,s=>s.result.condition=false);
  corrupt(q,s=>s.result.grounds[0].label='Another');
  corrupt(q,s=>s.result.parameters[0].provider.subject='review(Thu)');
  corrupt(q,s=>s.result.parameters[0].provider.value=true);
  const provider=valid('why','books/mandate.law','effective(Thu)').result;
  const on=q=>q.parameters.map(p=>({...p,value:true}));
  assert.deepEqual(readAnswer(provider).at(on(provider)),{kind:'yes',grounds:[]});
  assert.throws(()=>readAnswer({...q.result,grounds:[]}).at(on(q.result)),/neither a ground nor a provider/);
  // A provider for a premise cannot directly support the head, even if
  // the same application was lost in both the program and the report.
  corrupt(q,s=>{
    const row=s.books[0].program.relations.find(r=>r.name==='review').rows[0];
    row.grounds=[];
    s.result.grounds=[];
  });
  const routes=s=>s.books[0].program.relations.find(r=>r.name==='review').rows[0].grounds;
  corrupt(q,s=>routes(s)[0].witnesses=s.result.grounds[0].witnesses=[['x','A'],['x','B']]);
  corrupt(q,s=>{
    routes(s).push(routes(s)[0]);
    s.result.grounds.push(s.result.grounds[0]);
  });
  read('invalid','ask',book('input x()\ndefine ok()\n  under Test if x()'),'ok()');
  read('inconsistent','ask',book(src+'assume p() and not p()'),'ok()');
  for(const name of ['no admissible world','enumeration limit is 16'])
    read('invalid','ask',a,'ok()','--without',name);
  // Independent tuple inputs may collectively exceed the enumeration
  // bound. One shared input still controls admission on every tuple.
  const many=Array.from({length:55},(_,i)=>'p'+i);
  // Equal reduced answers can still have too many joint inputs for
  // the independent checker to replay one tuple.
  const tautology=prefix=>book(many.slice(0,9).map(p=>'input '+p+'()\nvary '+p+'() = '+prefix+p).join('\n')+
    '\ndefine ok()\n  under Test if '+many.slice(0,9).map(p=>'('+p+'() or not '+p+'())').join(' and '));
  const l=tautology('a'),r=tautology('b');
  const replayFailure=read('limit','review',l,r,'ok');
  assert.deepEqual(replayFailure,{stage:'replay',reason:'limit',context:['ok()'],
    resource:'parameters',requested:18,bound:16});
  assert.equal(spawnSync('.lake/build/bin/law',['review',l,r,'ok']).status,0);
  const scoped=(values,guard)=>book('type T = '+values.join(', ')+
    '\ninput f(T) open\ndefine ok(t:T)\nunder Present if f(t)\n'+guard);
  const large=compare(scoped(many,''),scoped(many,'assume f(@p0)'));
  const checked=check(large,binding(large));
  assert.equal(checked.common,String(2n**54n));
  assert.equal(checked.lost,checked.common);
  assert.equal(checked.gained,0);
  corrupt(large,s=>s.result.results[3].before=s.result.results[4].before);
  corrupt(large,s=>s.result.results[54].after=false);
  corrupt(large,s=>s.result.lostWitness.before['ok(p5)']=true);
  const terms=many.slice(0,17);
  read('limit','ask',book(terms.map(t=>'input '+t+'() open').join('\n')+
    '\ndefine ok()\n  under Test if '+terms.map(t=>t+'()').join(' or ')),'ok()');
  const wide='type P = '+terms.join(', ')+'\ninput member(P) open\n';
  const rule='define ok()\nunder "no admissible world" if ';
  const source=wide+rule+'some p:P (member(p))';
  const cases=[
    ['query',source],
    ['admission',source+'\nassume some p:P (member(p))'],
    ['across',wide+rule+'across some record (some p:P (member(p)))']
  ];
  for(const [stage,text] of cases){
    const f=read('limit','ask',book(text),'ok()');
    assert.equal(f.stage,stage);
    assert.equal(f.requested,17);
    assert(f.context.includes('ok()'));
  }
  const union=prefix=>book(terms.slice(0,9).map(p=>'input '+p+'()\nvary '+p+'() = '+prefix+p).join('\n')+
    '\ndefine ok()\nunder Test if '+terms.slice(0,9).map(p=>p+'()').join(' or '));
  assert.equal(read('limit','review',union('left'),union('right'),'ok').stage,'comparison');
  assert.equal(read('inconsistent','ask',book(src+'assume p() and not p()'),'ok()').stage,'admission');
  assert.equal(read('invalid','ask',book('not a book'),'ok()').stage,'load');
  for(const args of [['snapshot','ask',a,'ok()'],['verify',a,'--json']]) {
    const r=spawnSync('.lake/build/bin/law',['--lexicon',path.join(dir,'absent.lex'),...args],
      {encoding:'utf8'});
    assert.equal(r.status,1);
    const data=JSON.parse(r.stdout);
    assert(!data.result && !data.contracts);
    assert.equal(data.failure.reason,'invalid');
    assert.equal(data.failure.stage,'load');
  }
  assert.equal(read('invalid','ask',a,'ok()','--without','no admissible world').stage,'query');
  // A supplied question must have the same bound even when each half
  // of the quantifier partition would fit on its own.
  const oversized=structuredClone(branch);
  const model=oversized.books[0].program;
  model.params=terms.map(name=>({kind:'finding',name}));
  model.code=[['|',...terms.keys()]];
  model.relations.find(r=>r.name==='ok').rows=[{args:[],grounds:[],port:terms.length}];
  Object.assign(oversized.result,{some:terms.slice(1),parameters:[{finding:terms[0]}],condition:true});
  assert.throws(()=>check(oversized),/limited to 16/);
  console.log('Verified '+total+' snapshots and checked rejection of damaged reports.');
} finally {
  fs.rmSync(dir,{recursive:true,force:true});
}
