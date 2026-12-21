// Exercise the same alignment through the user commands and a saved program.
const assert=require('node:assert/strict');
const {binding,check}=require('./snapshot.cjs');
const {spawnSync}=require('node:child_process');
const fs=require('node:fs'), os=require('node:os'), path=require('node:path');

const dir=fs.mkdtempSync(path.join(os.tmpdir(),'law-comparison-'));
let index=0, runs=0;
function book(text,suffix='law') {
  const file=path.join(dir,++index+'.'+suffix);
  fs.writeFileSync(file,text+'\n');
  return file;
}
function command(status,...args) {
  const r=spawnSync('.lake/build/bin/law',args,{encoding:'utf8'});
  assert.equal(r.status,status,args.join(' ')+'\n'+(r.stderr||r.stdout.slice(0,500)));
  runs++;
  if(args[0]==='snapshot') {
    const s=JSON.parse(r.stdout);
    assert.equal(s.status,status?'invalid':'ok',s.diagnostic);
    if(status)return s.diagnostic;
    assert.equal(s.format,'law.snapshot/2');
    check(s,binding(s));
    return s;
  }
  return status?r.stderr:r.stdout;
}
function invalid(a,b,why,...flags) {
  for(const op of ['review','distinguish'])for(const json of [[],['--json']])
    assert.match(command(1,op,a,b,op==='review'?'ok':'ok()',...flags,...json),why);
  assert.match(command(1,'snapshot','review',a,b,'ok',...flags),why);
}
const compare=(a,b,...flags)=>command(0,'snapshot','review',a,b,'ok',...flags);
function corrupt(s,edit) {
  const damaged=structuredClone(s);
  edit(damaged);
  // Try even with a newly proposed binding, independent of the old digest.
  assert.throws(()=>check(damaged,binding(damaged)));
}
try {
  const units=(u,statement,role='t')=>book('type T = 1\nunit T = '+u+'\ninput provided('+role+':T) open\n'+statement);
  const name='signed\u00a0copy';
  const unicode=book('input '+name+'() open\ndefine ok()\n  under Sign if '+name+'()');
  assert.equal(compare(unicode,unicode).result.alignment.shared[0].pending,name+'()');
  // A second port's raw name equals the first port's printed name.
  // A replay which skips the unescape would check the wrong declaration.
  const first='\\p', printed='\\'+first, second='\\'+printed;
  for(const evidence of ['', 'vary '+printed+'() = x\n']){
    const file=book('input '+printed+'() open\ninput '+second+'() open\n'+evidence+
      'define ok()\n  under Sign if '+printed+'()');
    const s=compare(file,file);
    assert(Object.hasOwn(s.books[0].declarations.ports,printed));
    corrupt(s,d=>d.books[1].declarations.ports[first].category='Other');
  }
  const providerNames=book('input '+printed+'() closed\ndefine '+second+'() when '+printed+
    '()\n  under Covered if 1 = 1\ndefine ok()\n  under Sign if '+second+'()');
  const outside=compare(providerNames,providerNames);
  for(const key of [first,printed])corrupt(outside,d=>d.books[1].declarations.ports[key].category='Other');
  const direct='define ok()\n  under Available if provided(@1)';
  const day=units('day',direct), money=units('EUR',direct);
  const different=/incompatible evidence.*provided.*day.*EUR/;
  invalid(day,money,different);
  const manifest=file=>book('book '+path.basename(file),'parts');
  invalid(manifest(day),manifest(money),different);
  invalid(day,units('day',direct,'amount'),/provided.*t:T.*amount:T/);
  const always='define ok()\n  under Base if 1 = 1';
  for(const body of ['assume provided(@1)\n'+always,always+'\n  under Also if provided(@1)',
    'vary provided(1) = reading\n'+direct])
    invalid(units('day',body),units('EUR',body),different);
  const unused=units('EUR',always);
  assert.equal(compare(day,unused).result.alignment.beforeOnly[0].pending,'provided(1)');
  compare(units('day',always),unused);
  invalid(units('day',direct),units('day','category provided = Duty\n'+direct),/incompatible evidence/);
  const role=kind=>book('type Person = Ana\nkind Person = '+kind+'\nrole Buyer = Person\n'+
    'input signed(who:Buyer) open\ndefine ok()\nunder Success if signed(@Ana)');
  invalid(role('Human'),role('Company'),/incompatible evidence.*Human.*Company/);
  const witness=unit=>units(unit,'define ok()\nunder Same for n:T if n = @1');
  invalid(witness('day'),witness('EUR'),/incompatible witnesses.*Same.*day.*EUR/);
  const provider=(k,v)=>book('type K = 1\nunit K = '+k+'\ntype V = 2\nunit V = '+v+
    '\ninput covered(key:K) closed\ndefine answer(subject:V) when covered(@1)\n'+
    'under Test if subject = @2\ndefine ok()\nunder Final if answer(@2)');
  invalid(provider('day','m'),provider('EUR','m'),/evidence signatures for covered/);
  invalid(provider('day','m'),provider('day','km'),/evidence signatures for answer/);
  compare(provider('day','m'),provider('day','m'));

  const result=compare(day,units('day * EUR / EUR',direct));
  corrupt(result,s=>s.books[0].declarations.ports.provided.columns.types=['unit T = EUR']);
  corrupt(result,s=>delete s.books[0].declarations.ports.provided);
  corrupt(result,s=>s.books[1].declarations.witnesses.Available.roles=[['z','T']]);
  corrupt(result,s=>s.books[1].declarations.ports.ok.category='Other');
  corrupt(result,s=>s.format='law.snapshot/1');

  const subject=(x,y,sign='',extra='')=>book('type Person = Alice, Bob\ninput checked(p:Person)\nyes checked('+y+
    ')\nvary checked('+x+') = '+sign+'report\n'+extra+'define ok()\n  under Signature if every p:Person (checked(p))');
  const alice=subject('Alice','Bob'), bob=subject('Bob','Alice');
  invalid(alice,bob,/evidence changed.*Alice.*Bob/);
  invalid(alice,subject('Alice','Bob','not '),/evidence changed.*not checked/);
  invalid(alice,bob,/conflicting/,'--share','report','--separate','report');
  invalid(alice,bob,/both queries/,'--share','obsolete');
  invalid(alice,bob,/both queries/,'--separate','obsolete');
  invalid(alice,subject('Bob','Alice','','input extra()\nvary extra() = after.report\n'),/collide/,'--separate','report');
  const shared=compare(alice,bob,'--share','report');
  assert.equal(shared.result.results[0].witness,null);
  assert.match(command(0,'distinguish',alice,bob,'ok()','--share','report'),/share.*Alice.*Bob/);
  corrupt(shared,s=>s.result.alignment.findings[0].explicit=false);
  corrupt(shared,s=>s.result.alignment.findings[0].before=['checked(Bob)']);
  corrupt(shared,s=>s.books[1].program.params.find(p=>p.name==='report').uses=[]);
  corrupt(shared,s=>s.result.alignment.findings=[]);
  const split=compare(alice,bob,'--separate','report');
  const w=split.result.results[0].witness;
  assert.notEqual(w.before,w.after);
  assert.deepEqual(w.settings.map(p=>p.finding).sort(),['after.report','report']);
  assert.match(split.books[1].source,/= report/);
  assert.deepEqual(JSON.parse(command(0,'distinguish',alice,bob,'ok()','--separate','report','--json')).witness,w);
  corrupt(split,s=>s.result.alignment.findings[0].afterName='report');
  corrupt(split,s=>s.result.alignment.findings=[]);
  const alias=prefix=>book('input flag()\ninput inverted()\nvary flag() = '+prefix+
    '\nvary inverted() = not '+prefix+'\nassume not inverted()\ndefine ok()\n'+
    'under Found if across some record (flag() and not inverted())');
  const old=alias('x'), same=alias('x');
  assert.deepEqual(compare(old,same).result.alignment.findings[0].before,['flag()','not inverted()']);
  const independent=compare(old,same,'--separate','x');
  assert.deepEqual(independent.result.alignment.shared,[]);
  assert.equal(check(independent,binding(independent)).lost,1);

  // A literal --json can name a finding. Only the next token sets the format.
  const named=alias('--json');
  for(const op of ['review','distinguish','domains']) {
    const target=op==='distinguish'?'ok()':'ok';
    for(const option of ['--share','--separate']) {
      const request=[op,named,named,target,option,'--json'];
      const text=command(0,...request);
      assert.match(text,option==='--share'?/share .*--json/:/separate .*--json/);
      const report=JSON.parse(command(0,...request,'--json'));
      const [finding]=report.alignment.findings;
      assert.equal(finding.name,'--json');
      assert.equal(finding.explicit,true);
      assert.equal(finding.afterName,option==='--share'?'--json':'after.--json');
      if(op!=='distinguish')assert.deepEqual(command(0,'snapshot',...request).result,report);
    }
    command(1,op,named,named,target,'--share');
  }
  console.log('Checked evidence identity in '+runs+' commands, including signed aliases and damaged declarations.');
} finally {
  fs.rmSync(dir,{recursive:true,force:true});
}
