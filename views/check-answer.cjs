// Browser comparison of CLI answers against the editable program. The
// interpreter searches over the hidden choices. The answer reader receives
// only free settings. Neither side uses a saved snapshot or the other's tree.
const assert=require('node:assert/strict');
const {execFileSync}=require('node:child_process');
const {pathToFileURL}=require('node:url');
const fs=require('node:fs'), os=require('node:os'), path=require('node:path');
const {chromium}=require('playwright');

const law=(...args)=>JSON.parse(execFileSync('.lake/build/bin/law',args,{encoding:'utf8'}));
const dispatch='books/dispatch.law';

function compare({result,program}){
  const q=readAnswer(result);
  for(const k of ['target','parameters','all','some','vary','without'])
    if(JSON.stringify(q[k])!==JSON.stringify(result[k]))throw Error('Lost question metadata '+k);
  const row=program.relations.flatMap(r=>r.rows.filter(a=>atomText(r.name,a.args)===result.target))[0];
  const inputs=program.params.map(p=>result.parameters.findIndex(k=>p.kind==='provider'?
    k.provider?.key===p.key&&k.provider.subject===p.name:k[p.kind]===p.name));
  if(!q.parameters.every((_,i)=>inputs.includes(i)))throw Error('Unmatched free parameter');
  const records=[];
  for(let mask=0;mask<2**q.parameters.length;mask++){
    const settings=q.parameters.map((p,i)=>({...p,value:Boolean(mask&(1<<i))}));
    const pins=program.params.map((p,i)=>{
      if(inputs[i]!==-1)return settings[inputs[i]].value;
      if(p.kind==='provision')return !result.without.includes(p.name);
      return p.initial;
    });
    const ask=investigate(program,pins);
    const possible=ask(row.port);
    let expected;
    if(possible.kind==='empty')expected={kind:'excluded'};
    else{
      if(possible.kind==='depends'&&!result.all.length&&!result.some.length)throw Error('Missing free choice');
      expected={kind:possible.kind==='depends'?(result.some.length?'yes':'no'):possible.kind};
      if(result.grounds)expected.grounds=row.grounds.filter(g=>{
        const direct=ask(g.port).kind;
        if(direct==='depends')throw Error('Missing ground input');
        return direct==='yes';
      }).map(({label,witnesses})=>({label,witnesses}));
    }
    records.push({expected,actual:q.at(settings.reverse())});
  }
  return records;
}

// The single-book page jumps into the canonical source printer's output.
// A raw name can look exactly like the printed name of a different rule.
async function ruleLinks(page,dir){
  const file=path.join(dir,'names.law'),html=path.join(dir,'names.html');
  const names=['a','\\a','\\\\a','count'];
  const rules=names.map((name,i)=>{
    const line='define '+(name.startsWith('\\')?'\\':'')+name+'()';
    return [line,'  under "A""'+i+'" if 1 = 1'];
  });
  fs.writeFileSync(file,rules.flat().join('\n'));
  execFileSync('python3',['-B','views/audit.py',file,'--out',html]);
  await page.goto(pathToFileURL(html).href);
  for(const [i,name] of names.entries()){
    await page.selectOption('.exp-query select[aria-label="Result"]',name);
    await page.locator('.exp-query').getByText('Read rule ↗').click();
    assert.equal(await page.evaluate(()=>document.activeElement.textContent),rules[i][0]);
    await page.locator('.exp-results .exp-ground').click();
    assert.equal(await page.evaluate(()=>document.activeElement.textContent),rules[i][1]);
  }
}

async function check(page,dir){
  await page.addScriptTag({path:'runtime/circuit.js'});
  await page.addScriptTag({path:'runtime/answer.js'});
  // If neither North nor East called, either hidden depot could have.
  // The clause switch "west" and the finding "west" are different inputs.
  const four=path.join(dir,'four.law');
  fs.writeFileSync(four,fs.readFileSync(dispatch,'utf8')+`
extend Depot = South
vary called(South) = south
input signed() open
define order()
  under "west" if called(@West) and signed()
`);
  let questions=0,records=0;
  async function test(book,target,options,counts,why=false){
    const flags=Object.entries(options).flatMap(([key,names])=>names.flatMap(name=>['--'+key,name]));
    const result=law(why?'why':'ask',book,target,...flags,why?'--json':'--full-json');
    const program=law('explore',book);
    assert.equal(result.target,target);
    for(const k of ['all','some','without','vary'])assert.deepEqual(result[k],options[k]||[]);
    assert.equal(Object.hasOwn(result,'grounds'),why);
    const actual={};
    for(const pair of await page.evaluate(compare,{result,program})){
      assert.deepEqual(pair.actual,pair.expected,target+' '+flags.join(' '));
      const kind=pair.actual.kind;
      actual[kind]=(actual[kind]||0)+1;
      records++;
    }
    assert.deepEqual(actual,counts);
    questions++;
    return result;
  }
  const needed=await test(dispatch,'needed()',{},{yes:3,excluded:5});
  const reasons=await test(dispatch,'needed()',{},{yes:3,excluded:5},true);
  const free=await test(dispatch,'needed()',{all:['north']},{yes:3,excluded:1});
  await test(dispatch,'deliver(West)',{all:['west']},{yes:1,no:2,excluded:1});
  await test(dispatch,'needed()',{some:['north','east','west']},{yes:1});
  await test(dispatch,'needed()',{vary:['1(a) Send a courier'],without:['Delivery for the requesting depot']},
    {no:6,excluded:10},true);
  await test(four,'deliver(West)',{all:['west','south']},{no:3,excluded:1});
  await test(four,'deliver(West)',{some:['west','south']},{yes:1,no:2,excluded:1});
  const varied=await test(four,'order()',{all:['west'],vary:['west']},{yes:1,no:15,excluded:16});
  const thursday=await test('books/mandate.law','review(Thu)',{},{yes:3,no:1},true);
  const valid=await test('books/mandate.law','effective(Thu)',{},{yes:1,no:1},true);

  const at=(result,settings)=>page.evaluate(({result,settings})=>readAnswer(result).at(settings),{result,settings});
  const east={finding:'east',value:false};
  assert.deepEqual(await at(free,[east]),{kind:'incomplete',missing:[{finding:'west'}]});
  assert.deepEqual(await at(free,[east,{finding:'west',value:false}]),{kind:'yes'});
  const provider=subject=>({provider:{key:'covered(Thu)',subject}});
  assert.deepEqual(await at(thursday,[{...provider('effective(Thu)'),value:true}]),
    {kind:'incomplete',missing:[provider('inactive(Thu)')]});
  await assert.rejects(at(law('ask',dispatch,'needed()','--json')),/complete answer/);
  await assert.rejects(at({...free,domain:undefined}),/incomplete/);
  await assert.rejects(at({...free,domain:needed.domain}),/undeclared/);
  await assert.rejects(at({...free,parameters:needed.parameters}),/hidden/);
  await assert.rejects(at({...free,grounds:reasons.grounds}),/unquantified/);
  await assert.rejects(at({...varied,vary:[]}),/unvaried/);
  await assert.rejects(at({...reasons,grounds:reasons.grounds.concat(reasons.grounds)}),/duplicate ground/);
  const badBinding={...reasons.grounds[0],witnesses:[['d','East'],['d','West']]};
  await assert.rejects(at({...reasons,grounds:[badBinding]}),/ground bindings/);
  await assert.rejects(at({...free,condition:{finding:'east',no:true,yes:{finding:'west',no:true}}}),/incomplete/);
  for(const settings of [[east,east],[{...east,value:0}],[{finding:'north',value:true}]])
    await assert.rejects(at(free,settings),/setting/);

  const all=(answer,value)=>answer.parameters.map(p=>({...p,value}));
  assert.deepEqual(await at(valid,all(valid,true)),{kind:'yes',grounds:[]});
  await assert.rejects(at({...valid,condition:true},all(valid,false)),/neither a ground nor a provider/);
  await assert.rejects(at({...thursday,grounds:[]},all(thursday,true)),/neither a ground nor a provider/);
  await assert.rejects(at({...valid,failure:{}},all(valid,true)),/unexpected answer field/);
  // Route B still supports the verdict when Route A is disabled.
  for(const flag of ['--without','--vary']){
    const data=law('why','books/mandate.law','review(Thu)',flag,'Route A','--json');
    const input=data.parameters.map(p=>({...p,value:!!p.provider}));
    assert.deepEqual((await at(data,input)).grounds.map(g=>g.label),['Route B']);
    data.grounds.find(g=>g.label==='Route A').condition=true;
    await assert.rejects(at(data,input),/disabled provision/);
  }
  const contradicted={...reasons,condition:false};
  const record=on=>reasons.parameters.map(p=>({...p,value:on.includes(p.finding)}));
  await assert.rejects(at(contradicted,record(['east'])),/active ground/);
  await assert.rejects(at({...reasons,grounds:[]},record(['east'])),/neither a ground nor a provider/);
  assert.deepEqual(await at(contradicted,record(['east','north'])),{kind:'excluded'});

  // Reusing the source object for edits must leave the checked reader intact.
  const changed=await page.evaluate(data=>{
    const original=readAnswer(data);
    data.parameters.length=0;
    for(const g of data.grounds)g.witnesses[0][1]='Other';
    const east=original.at(original.parameters.map(p=>({...p,value:p.finding==='east'})));
    return [original.at().kind,east.grounds[0].witnesses];
  },reasons);
  assert.deepEqual(changed,['incomplete',[['d','East']]]);

  // Structurally valid changes need independent replay to detect them.
  const altered=structuredClone(reasons);
  altered.grounds[0].witnesses[0][1]='Other';
  for(const result of [{...free,domain:true},{...free,condition:false},altered]){
    const pairs=await page.evaluate(compare,{result,program:law('explore',dispatch)});
    assert.notDeepEqual(pairs.map(p=>p.actual),pairs.map(p=>p.expected));
  }
  console.log(questions+' full answers · '+records+' free settings, projected domains and direct grounds');
  await ruleLinks(page,dir);
}

(async()=>{
  const dir=fs.mkdtempSync(path.join(os.tmpdir(),'law-answer-'));
  try{
    const browser=await chromium.launch({executablePath:process.env.CHROMIUM||undefined});
    try{await check(await browser.newPage(),dir)}finally{await browser.close()}
  }finally{fs.rmSync(dir,{recursive:true,force:true})}
})().catch(err=>{console.error(err);process.exitCode=1});
