// Compare admission and roster coverage against the public command. Damage
// reports even under a fresh approval to exercise the independent reader.
const assert=require('node:assert/strict');
const {binding,check}=require('./snapshot.cjs');
const {spawnSync}=require('node:child_process');
const fs=require('node:fs'), os=require('node:os'), path=require('node:path');
const dir=fs.mkdtempSync(path.join(os.tmpdir(),'law-domains-'));
let index=0, runs=0, mutations=0;
function book(text) {
  const file=path.join(dir,++index+'.law');
  fs.writeFileSync(file,text+'\n');
  return file;
}
function command(status,...args) {
  const r=spawnSync('.lake/build/bin/law',args,{encoding:'utf8',maxBuffer:16*1024*1024});
  assert.equal(r.status,status,args.join(' ')+'\n'+(r.stderr||r.stdout.slice(0,500)));
  runs++;
  return JSON.parse(r.stdout);
}
function saved(status,a,b,...flags) {
  const args=['domains',a,b,'ok',...flags];
  const s=command(status==='ok'?0:1,'snapshot',...args);
  assert.equal(s.format,'law.snapshot/2');
  assert.equal(s.operation,'domains');
  assert.equal(s.status,status,s.diagnostic);
  if(status==='ok') {
    assert.deepEqual(command(0,...args,'--json'),s.result);
    assert.equal(binding(s).operation,'domains');
    check(s,binding(s));
  } else assert(s.diagnostic&&!s.result);
  return s;
}
const compare=(...args)=>saved('ok',...args);
function corrupt(s,edit,why) {
  const damaged=structuredClone(s);
  edit(damaged);
  assert.throws(()=>check(damaged,binding(damaged)),why);
  mutations++;
}
try {
  const escaped=book('type T = x, \\\\x\ndefine ok(t:T)\n  under R if t = t');
  const members=compare(escaped,escaped);
  assert.deepEqual(members.result.commonTuples,['ok(x)','ok(\\\\x)']);
  corrupt(members,s=>s.result.commonTuples[1]='ok(\\x)',/tuple text size/);

  const always='define ok()\n  under Base if 1 = 1';
  const a=book(always), b=book(always.replace('1 = 1','1 = 0'));
  // Outcome changes have no bearing on this report.
  const equal=compare(a,b);
  assert.deepEqual(equal.books.map(b=>b.roster),[[],[]]);
  assert.deepEqual(check(equal,binding(equal)),{common:1,lost:0,gained:0,coverage:'admission',
    commonTuples:['ok()'],removed:[],added:[]});
  const full=command(0,'snapshot','review',a,b,'ok');
  assert.equal(check(full,binding(full)).changedAnswers,1);
  assert.throws(()=>check(equal));
  assert.throws(()=>check(equal,binding(full)));
  assert.throws(()=>check(full,binding(equal)));
  corrupt(equal,s=>s.format='law.snapshot/1');
  corrupt(equal,s=>s.operation='review');
  corrupt(equal,s=>s.result.coverage='outcomes');
  corrupt(equal,s=>s.result.results=[]);
  corrupt(equal,s=>s.result.changedGrounds=0);
  corrupt(equal,s=>s.result.commonTuples=[]);
  corrupt(equal,s=>s.result.lostWitness={});
  corrupt(equal,s=>s.books[0].program=full.books[0].program);
  corrupt(equal,s=>s.books[0].program.code=[true,0]);
  corrupt(equal,s=>s.books[0].program.params=[{kind:'provision',name:'Base'}]);
  corrupt(equal,s=>s.books[0].program.relations[0].rows=full.books[0].program.relations[0].rows);
  corrupt(equal,s=>delete s.books[0].roster);
  corrupt(equal,s=>s.books[0].roster=[['x']]);
  corrupt(equal,s=>{
    for(const b of s.books) {
      const roles=Array.from({length:60},(_,i)=>['x'+i,'T']);
      b.program.relations[0].roles=b.declarations.ports.ok.columns.roles=roles;
      b.roster=roles.map(()=>['a','b']);
    }
  },/too many tuples/);

  const pairs=values=>book('type Person = '+values+'\ndefine ok(left:Person, right:Person)\n  under Same if left = right');
  const roster=compare(pairs('Ada, Ben'),pairs('Ben, Cal'));
  assert.deepEqual(roster.books[0].roster,[['Ada','Ben'],['Ada','Ben']]);
  assert.deepEqual(roster.result.commonTuples,['ok(Ben, Ben)']);
  assert.deepEqual([...roster.result.removed].sort(),['ok(Ada, Ada)','ok(Ada, Ben)','ok(Ben, Ada)']);
  assert.deepEqual([...roster.result.added].sort(),['ok(Ben, Cal)','ok(Cal, Ben)','ok(Cal, Cal)']);
  assert.deepEqual(compare(pairs('Ada'),pairs('Ben')).result.commonTuples,[]);
  const reindexed=structuredClone(roster);
  reindexed.books[0].roster.forEach(xs=>xs.reverse());
  check(reindexed,binding(reindexed));
  assert.throws(()=>check(reindexed,binding(roster)),/alignment or revisions/);
  corrupt(roster,s=>s.books[0].roster[1].reverse());
  corrupt(roster,s=>s.books[0].roster[0]=[]);
  corrupt(roster,s=>s.books[1].roster[0]=['','Cal']);
  corrupt(roster,s=>s.books[1].roster[0]=['Cal','Cal']);
  corrupt(roster,s=>s.books[0].declarations.ports.ok.columns.types=['kind Person = Company']);
  corrupt(roster,s=>s.result.removed[0]=s.result.removed[1]);
  corrupt(roster,s=>s.result.commonTuples[0]='ok(Ada, Ben)');
  corrupt(roster,s=>s.result.added[0]='ok(Cal,Ben)',/tuple text size/);
  corrupt(roster,s=>[s.result.removed,s.result.added]=[s.result.added,s.result.removed]);
  const mixed=book('type Person = Ada, Ben\ntype Job = A, B, C\ndefine ok(person:Person, job:Job)\n'+
    '  under Available if person = person and job = job');
  const ordered=compare(mixed,mixed);
  assert.equal(ordered.result.commonTuples.length,6);
  assert(ordered.result.commonTuples.includes('ok(Ben, C)'));
  corrupt(ordered,s=>s.books[0].roster.reverse());

  const guard=x=>book('input p() open\ninput q() open\nassume '+x+'\n'+always);
  const p=guard('p()'), disjoint=compare(p,guard('not p()'));
  assert.deepEqual(check(disjoint,binding(disjoint)),{common:0,lost:1,gained:1,coverage:'admission',
    commonTuples:['ok()'],removed:[],added:[]});
  assert.deepEqual(disjoint.result.lostWitness,{settings:[{pending:'p()',value:true}],
    beforeAdmitted:true,afterAdmitted:false});
  for(const k of ['beforeDomain','afterDomain','domain','lost','gained'])
    corrupt(disjoint,s=>s.result[k]=true);
  corrupt(disjoint,s=>s.result.alignment.shared=[]);
  corrupt(disjoint,s=>s.result.alignment.shared[0].value=true);
  corrupt(disjoint,s=>s.result.beforeDomain.fixed='p()');
  corrupt(disjoint,s=>s.failure={reason:'limit',stage:'replay',context:[]});
  corrupt(disjoint,s=>s.result.lostWitness.settings[0].value=false);
  corrupt(disjoint,s=>s.result.lostWitness.settings[0].before=true);
  corrupt(disjoint,s=>s.result.lostWitness.settings.push({pending:'q()',value:false}));
  corrupt(disjoint,s=>s.result.gainedWitness.settings=[]);
  corrupt(disjoint,s=>s.result.gainedWitness=null);
  corrupt(disjoint,s=>s.result.gainedWitness.beforeAdmitted=true);
  corrupt(disjoint,s=>s.result.lostWitness.afterAdmitted=0);
  corrupt(disjoint,s=>s.result.lostWitness.before={'ok()':true});
  const partial=compare(p,guard('q()'));
  assert.deepEqual(check(partial,binding(partial)),{common:1,lost:1,gained:1,coverage:'admission',
    commonTuples:['ok()'],removed:[],added:[]});
  assert.equal(partial.result.lostWitness.settings.length,2);
  saved('inconsistent',p,guard('p() and not p()'));

  const named=(person,used=true)=>book('type Person = Ada, Ben\ninput signed(who:Person) closed\n'+
    'vary signed('+person+') = report\n'+(used?'assume signed(@'+person+')\n':'')+
    'define ok()\n  under Filed if signed(@'+person+')');
  const ada=named('Ada'), ben=named('Ben');
  saved('invalid',ada,ben);
  const shared=compare(ada,ben,'--share','report');
  assert.equal(check(shared,binding(shared)).lost,0);
  corrupt(shared,s=>s.result.alignment.findings[0].explicit=false);
  const split=compare(ada,ben,'--separate','report');
  assert.equal(check(split,binding(split)).lost,1);
  assert.deepEqual(split.result.lostWitness.settings.map(p=>p.finding).sort(),['after.report','report']);
  corrupt(split,s=>s.result.alignment.findings=[]);
  const noGuard=compare(named('Ada',false),named('Ben',false));
  assert.deepEqual(noGuard.result.alignment.findings,[]);
  saved('invalid',ada,named('Ben',false),'--share','report');
  const measured=unit=>book('type T = 1\nunit T = '+unit+'\ninput paid(t:T) open\nassume paid(@1)\n'+always);
  const day=measured('day');
  saved('invalid',day,measured('EUR'));
  corrupt(compare(day,day),s=>s.books[0].declarations.ports.paid.columns.types=['unit T = EUR']);

  // A single output depends on more than 16 pending cells. Admission
  // reads just one, and the other cells do not multiply the counts.
  const many=Array.from({length:18},(_,i)=>'p'+i);
  const wide='type T = '+many.join(', ')+'\ninput chosen(t:T) open\n'+
    'define ok()\n  under Any if some x:T (chosen(x))';
  const left=book(wide), right=book(wide+'\nassume chosen(@p0)');
  assert.equal(command(1,'snapshot','review',left,right,'ok').status,'limit');
  const narrow=compare(left,right);
  assert.deepEqual(check(narrow,binding(narrow)),{common:1,lost:1,gained:0,coverage:'admission',
    commonTuples:['ok()'],removed:[],added:[]});
  assert.deepEqual(narrow.result.alignment,{shared:[],beforeOnly:[],afterOnly:[{pending:'chosen(p0)'}],findings:[]});
  assert.deepEqual(narrow.result.lostWitness.settings,[{pending:'chosen(p0)',value:false}]);
  // Admission may refer to a late parameter, repeatedly. Thresholds
  // remain exact integer strings during address compaction.
  const sparse=structuredClone(narrow), gate=sparse.books[1].program;
  gate.params.reverse();
  const i=gate.params.findIndex(p=>p.name==='chosen(p0)');
  gate.allowed=['>=','2',['1','1'],i,i];
  gate.code=gate.params.map((_,j)=>j);
  assert.deepEqual(check(sparse,binding(sparse)),check(narrow,binding(narrow)));
  corrupt(narrow,s=>{
    const m=s.books[1].program;
    m.allowed=['&',...m.params.keys()];
    s.result.alignment.afterOnly=m.params.map(p=>({pending:p.name}));
  },/limited to 16/);
  saved('limit',left,book(wide+'\nassume every x:T (chosen(x))'));

  // Disjoint records can still have the same tuple roster. A scope in
  // the body would exceed the budget during linking, before any verdict.
  const opposed=sign=>book('type T = '+many.slice(0,17).join(', ')+'\ninput f(T) open\n'+
    'input admitted()\nvary admitted() = x\nassume '+sign+'admitted()\n'+
    'define ok()\n  under Many if across some record (some x:T (f(x)))');
  const first=opposed(''), second=opposed('not '), scopes=compare(first,second);
  assert.deepEqual(scopes.result.beforeDomain,command(0,'possible',first,'--json'));
  assert.deepEqual(scopes.result.afterDomain,command(0,'possible',second,'--json'));
  assert.deepEqual(check(scopes,binding(scopes)),{common:0,lost:1,gained:1,coverage:'admission',
    commonTuples:['ok()'],removed:[],added:[]});
  const scopedReview=command(1,'snapshot','review',first,second,'ok');
  assert.equal(scopedReview.status,'limit');
  assert.equal(scopedReview.failure.stage,'across');

  const rows=book('type T = '+many.join(', ')+'\ninput f(x:T, y:T) open\ninput entered() open\n'+
    'assume entered()\ndefine ok(x:T, y:T)\n  under Row if f(x, y)\n'+
    'define extra()\n  under Another if 1 = 1');
  const grid=compare(rows,rows);
  assert.equal(grid.result.commonTuples.length,many.length**2);
  assert.equal(grid.books[0].program.params.length,many.length**2+1);
  assert.deepEqual(grid.result.alignment.shared,[{pending:'entered()'}]);
  assert.equal(check(grid,binding(grid)).common,1);
  corrupt(grid,s=>s.books[0].program.relations=s.books[0].program.relations.filter(r=>r.name!=='extra'));
  // The trust can appear to satisfy the same contract by excluding
  // every split panel. No decision was repaired on a retained record.
  const trust='examples/decision/', before=trust+'pair-half.parts', after=trust+'no-split.parts';
  const contract=trust+'exclusive.contract', lock=path.join(dir,'exclusive.json');
  const old=command(2,'verify',before,contract,'--json');
  assert.equal(old.contracts[0].properties[0].failure.tuple,'exclusive()');
  fs.writeFileSync(lock,JSON.stringify(old));
  const verified=command(0,'verify',after,contract,'--expect',lock,'--json');
  assert.deepEqual(verified.obligations,old.obligations);
  for(const op of ['domains','review']){
    const record=command(0,'snapshot',op,before,after,'disposition');
    const counts=check(record,binding(record));
    // Two opposite signatures in two orders, with three possible choices by Cy.
    assert.deepEqual([counts.common,counts.lost,counts.gained],[21,2*3,0]);
    const lost=record.result.lostWitness;
    const f=Object.fromEntries(lost.settings.map(p=>[p.finding,p.value]));
    assert((f.adaEast&&f.boWest)||(f.boEast&&f.adaWest));
    if(op==='review'){
      assert.deepEqual([counts.changedAnswers,counts.changedGrounds],[0,0]);
      assert.deepEqual(lost.before,{'disposition(close)':false,'disposition(fileEast)':false,
        'disposition(fileWest)':false});
      assert.equal(lost.after,null);
    }
  }
  const reports=file=>command(0,'reports',file,'disposition','approval','vote.passed','--json');
  assert.equal(reports(before),false);
  assert.deepEqual(reports(after),{report:'vote.passed',no:false,yes:true});
  console.log('Checked admission and tuple rosters in '+runs+' commands and rejected '+mutations+' damaged reports.');
} finally {
  fs.rmSync(dir,{recursive:true,force:true});
}
