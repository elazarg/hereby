// Offline release pilot. Only the builder reads declared paths or invokes Lean.
// Replay treats the bundle as data and uses a separately reviewed lock.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {createHash} = require('node:crypto');
const {execFileSync} = require('node:child_process');
const {check} = require('./snapshot.cjs');

const root = path.resolve(__dirname,'..');
const base = 'examples/edition/';
const books = ['dairy','drivers'].map(x => base+x+'.parts');
const passage = 'cases/me-overtime/SOURCE.md';
const catalogue = 'examples/parts/overtime.readings.json';
const inputs = [
  passage, 'cases/me-overtime/rules.law', catalogue, 'views/grammar', 'views/overtime',
  ...['broad','drivers'].flatMap(x=>['parts','law'].map(ext=>'examples/parts/'+x+'.'+ext)),
  ...books, base+'sample.contract', base+'alignment.json'
];
const target = 'exempt(driver)';
const read = name => fs.readFileSync(path.join(root,name),'utf8');
const digest = content => createHash('sha256').update(content).digest('hex');
const json = value => JSON.stringify(value,null,2)+'\n';

function build() {
  const law = (...args) => execFileSync('.lake/build/bin/law',args,{cwd:root,encoding:'utf8'});
  const snapshot = (...args) => JSON.parse(law('snapshot',...args));
  return {
    format:'law.edition/1',
    files:Object.fromEntries(inputs.map(f=>[f,read(f)])),
    editions:books.map(book=>({
      book,
      verification:law('verify',book),
      pages:Object.fromEntries(['en','he'].map(lang=>[lang,law('publish',book,lang,'views/overtime')])),
      answer:snapshot('why',book,target)
    })),
    comparison:JSON.parse(law('readings',...books,'--on',target,'--json')),
    review:snapshot('review',...books,'exempt')
  };
}

function fingerprint(bundle) {
  return {
    sources:Object.fromEntries(inputs.map(f=>[f,digest(bundle.files[f])])),
    bundle:digest(json(bundle))
  };
}

function replay(bundle,lock) {
  assert.equal(bundle.format,'law.edition/1');
  assert.deepEqual(fingerprint(bundle),lock,'edition differs from reviewed lock');
  const issue = JSON.parse(bundle.files[catalogue]);
  assert.equal(issue.passage.id,'us.me.664.3.f.oakhurst');
  assert(bundle.files[passage].includes(issue.passage.excerpt));
  const report = check(bundle.review,JSON.parse(bundle.files[base+'alignment.json']));
  assert.deepEqual([report.common,report.lost,report.gained,report.changedAnswers,report.changedGrounds],
                   [1,0,0,2,2]);
  const comparison = bundle.comparison;
  assert.equal(comparison.target,target);
  assert.equal(comparison.disagreement,true);
  assert.deepEqual(bundle.editions.map(e=>e.book),books);
  for(const [i,edition] of bundle.editions.entries()) {
    const choice = ['dairy','drivers'][i];
    const answer = edition.answer;
    check(answer);
    assert.equal(answer.operation,'why');
    assert.equal(answer.books[0].source,bundle.review.books[i].source);
    assert.equal(answer.result.target,target);
    assert.equal(answer.result.condition,i===0);
    assert.deepEqual(comparison.outcomes[i],{
      domain:true,profile:[[issue.id,choice]],yes:answer.result.condition
    });
    const active = answer.result.grounds.filter(g=>g.condition===true);
    assert.deepEqual(active.map(g=>g.label),i===0 ? ['F Distribution on its own'] : []);
    assert.match(edition.verification,/verified complementary on 4 tuples/);
    assert.notEqual(edition.pages.en,edition.pages.he);
  }
  return report;
}

function main(args) {
  if(args.length===2 && args[0]==='--replay') {
    const bundle=JSON.parse(fs.readFileSync(args[1],'utf8'));
    console.log(replay(bundle,JSON.parse(read(base+'lock.json'))));
    return;
  }
  if(args.length && !(args.length===1 && args[0]==='--propose'))
    throw Error('usage: node checks/edition.cjs [--propose | --replay FILE]');
  const bundle=build();
  if(args.length) {
    const proposed=fingerprint(bundle);
    replay(bundle,proposed);
    process.stdout.write(json(proposed));
    return;
  }
  const lock=JSON.parse(read(base+'lock.json'));
  replay(bundle,lock);
  for(const change of [
    b=>b.files[passage]+=' changed',
    b=>b.editions[0].pages.he+=' edited',
    b=>b.editions[1].verification='verified',
    b=>b.editions[0].answer.result.condition=false
  ]) {
    const altered=JSON.parse(JSON.stringify(bundle));
    change(altered);
    assert.throws(()=>replay(altered,lock),/edition differs/);
  }
  // Even a newly computed digest cannot make an incorrect answer replay.
  const wrong=JSON.parse(JSON.stringify(bundle));
  wrong.editions[0].answer.result.condition=false;
  assert.throws(()=>check(wrong.editions[0].answer));
  assert.throws(()=>replay(wrong,fingerprint(wrong)));
  const out=path.join(root,'.lake/overtime.edition.json');
  fs.writeFileSync(out,json(bundle));
  console.log('Verified two interpretations, four projections, contracts and independent replay in',
              path.relative(root,out));
}
main(process.argv.slice(2));
