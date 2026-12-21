// Build paper or offline reading exercises from the published pages.
// Test-only dependencies. The output sheets have no runtime dependencies.
const assert=require('node:assert/strict');
const fs=require('node:fs'),path=require('node:path'),os=require('node:os');
const {pathToFileURL}=require('node:url');
const {execFileSync}=require('node:child_process');
const {chromium}=require('playwright');
const {runCircuit,atomText}=require('../../runtime/circuit.js');
const {probes}=require('./probes.cjs');
const reader=pathToFileURL(path.resolve('.lake/audit/index.html')).href;
const both=(en,he)=>({en,he});
const fourFacts=Array.from({length:16},(_,i)=>i.toString(2).padStart(4,'0'));

// Authors choose what to ask and how to name the participants. Every
// column is tied to its input cells. Omission from a record means false
// only in these *complete* exercises. Never settle a provider's answer.
const inspection={
  routes:['inspection','inspection'],
  questions:['grant(port)','rebate(port)'],
  setup:both('The port is the site. It has one report. Ada and Bo are the only examiners.',
             'האתר הוא הנמל. יש לו דוח אחד. עדה ובועז הם הבוחנים היחידים.'),
  ask:[both('Is a grant due?','האם ישולם מענק?'),both('Is a rebate due?','האם ישולם החזר?')],
  facts:[
    ['visit_Ada','visited(port, Ada)',both('Ada visited','עדה ביקרה')],
    ['visit_Bo','visited(port, Bo)',both('Bo visited','בועז ביקר')],
    ['sign_Ada','signed(Ada, port)',both('Ada signed','עדה חתמה')],
    ['sign_Bo','signed(Bo, port)',both('Bo signed','בועז חתם')]
  ],
  records:fourFacts
};
const drive={
  routes:['drive','drive/wider'],
  questions:['may_drive(Ari,Bus)','may_drive(Ari,Bus)'],
  setup:both('There is one vehicle, a bus. Ari and Bo are the only possible owners.',
             'יש רכב אחד, אוטובוס. רק ארי ובועז יכולים להיות בעליו.'),
  ask:[both('May Ari drive the bus?','האם ארי רשאי לנהוג באוטובוס?')],
  facts:[
    ['ari_owns_bus','owns(Ari, Bus)',both('Ari owns it','ארי בעל הרכב')],
    ['bo_owns_bus','owns(Bo, Bus)',both('Bo owns it','בועז בעל הרכב')],
    ['registered_bus','registered(Bus)',both('Registered','הרכב רשום')],
    ['exempt_bus','exempt(Bus)',both('Exempt','הרכב פטור מרישום')]
  ],
  // Test a change of sole owner, not a change to collective ownership.
  records:fourFacts.filter(bits=>bits[0]!==bits[1]),
  features:bits=>[bits[0],bits[2],bits[3]]
};
const proof={
  routes:['survivorship','survivorship'],
  questions:['survived(wife,husband)','survived(wife,husband)'],
  setup:both('A and B are different people of different ages. Both died.',
             'א׳ ו־ב׳ הם שני אנשים שונים שגילם שונה. שניהם נפטרו.'),
  ask:[both('Is A deemed to have survived B?','האם רואים כאילו א׳ נותר בחיים אחרי ב׳?')],
  facts:[
    ['hers','established(wife, husband)',both('Proved A survived B','הוכח שא׳ שרד אחרי ב׳')],
    ['his','established(husband, wife)',both('Proved B survived A','הוכח שב׳ שרד אחרי א׳')]
  ],
  records:['00','01','10'],
  extra:both('A younger than B','א׳ צעיר מב׳')
};

function follow(tree,record){
  if(typeof tree==='boolean')return tree;
  assert(Object.hasOwn(record,tree.finding));
  return follow(record[tree.finding]?tree.yes:tree.no,record);
}

// Require the screen, controlled publication and original evaluator to
// agree on the fields, admissibility and decision at each exercise.
function answers(topic,edition,target,work){
  const {facts,records}=topic;
  const model=edition.explore;
  assert.deepEqual(model.params.filter(p=>p.kind==='finding').map(p=>[p.name,...p.uses]).sort(),
    facts.map(([name,cell])=>[name,cell]).sort());
  const file=path.join(work,'example.law');
  fs.writeFileSync(file,edition.source);
  const subjects=[target];
  if(topic===proof){
    assert.match(edition.source,/^yes elder\(husband, wife\)$/m);
    assert.doesNotMatch(edition.source,/^yes elder\(wife, husband\)$/m);
    subjects.push('survived(husband,wife)');
  }
  const tests=subjects.map(question=>{
    const formal=JSON.parse(execFileSync('.lake/build/bin/law',['ask',file,question,'--full-json']));
    const cells=model.relations.flatMap(r=>r.rows.filter(row=>atomText(r.name,row.args)===formal.target));
    assert.equal(cells.length,1);
    return {question,formal,port:cells[0].port};
  });
  return records.flatMap(bits=>{
    assert.equal(bits.length,facts.length);
    assert.match(bits,/^[01]+$/);
    const record=Object.fromEntries(facts.map(([key],i)=>[key,bits[i]==='1']));
    const pins=model.params.map(p=>p.kind==='finding'?record[p.name]:p.initial);
    assert(pins.every(p=>typeof p==='boolean'));
    const {registers,allowed}=runCircuit(model,pins);
    return tests.map(({formal,question,port},i)=>{
      assert(allowed===true&&follow(formal.domain,record));
      const yes=registers[port];
      assert.equal(yes,follow(formal.condition,record));
      // In the reverse question A is the husband. Swap the evidence
      // columns with the people. The ages in the record remain fixed.
      const shown=topic!==proof?bits:i?bits[1]+bits[0]+'0':bits+'1';
      return {shown,question,yes};
    });
  });
}

async function capture(page,topic,variant,style,lang,work){
  const route=topic.routes[variant];
  await page.goto(reader+'?en='+style+'&he='+style+'#'+route);
  await page.waitForFunction(route=>view?.book.id===route.split('/')[0]&&
    view.which===(route.includes('/')?1:0),route);
  await page.selectOption('#language',lang);
  const target=topic.questions[variant];
  const {blocks,edition}=await page.evaluate(({target,lang})=>{
    const {e}=view;
    const id=headOf(e,lang,target.split('(')[0]).origin;
    // Preserve visible list boundaries. A new line alone cannot tell a
    // second ground from the conditions that all belong to that ground.
    function read(element){
      const list=element.querySelector(':scope > ul.conditions');
      const text=element.innerText.trim();
      if(!text)throw Error('A reading exercise cannot have a blank condition');
      if(!list)return {text};
      const tail=list.innerText.trim();
      if(!text.endsWith(tail))throw Error('Unexpected text following a list');
      return {text:text.slice(0,-tail.length).trim(),items:[...list.children].map(read)};
    }
    const blocks=[...document.querySelectorAll('#text .pair')].filter(row=>
      row.querySelector('[data-node]')?.dataset.node.split('.')[0]===id)
      .map(row=>read(row.querySelector('[lang="'+lang+'"]')));
    return {blocks,edition:{source:e.source,explore:e.explore}};
  },{target,lang});
  assert(blocks.length>=2&&!blocks[0].items);
  const [head,...body]=blocks;
  const wording=body.length===1?{...body[0],text:head.text+' '+body[0].text}:{text:head.text,items:body};
  if(topic===proof)assert.equal(wording.items[1].items.length,4);
  if(topic===inspection&&(variant===1||style==='explicit'))assert.equal(wording.items.length,2);
  return {wording,decisions:answers(topic,edition,target,work)};
}

const html=s=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;');
const labels=both(['Yes','No','Unclear'],['כן','לא','לא ברור']);
function exercise(topic,variant,wording,records,lang,n){
  const words=labels[lang];
  const wrap=(tag,values)=>values.map(v=>'<'+tag+'>'+html(v)+'</'+tag+'>').join('');
  const number=i=>String(i+1);
  const columns=topic.facts.map(f=>f[2][lang]);
  if(topic.extra)columns.push(topic.extra[lang]);
  const header=wrap('th',[lang==='he'?'מקרה':'Case',...columns]);
  const answers=i=>'<fieldset><legend>'+
    (lang==='he'?'מקרה ':'Case ')+number(i)+'</legend>'+words.map((word,j)=>
    '<label><input type="radio" name="q'+n+'-'+i+'" value="'+'YN?'[j]+'">'+word+'</label>'
  ).join('')+'</fieldset>';
  const width=columns.length+1;
  const rows=records.map((bits,i)=>'<tbody><tr><th scope="row">'+number(i)+'</th>'+
    wrap('td',[...bits].map(bit=>words[bit==='1'?0:1]))+'</tr><tr><td colspan="'+width+'">'+
    answers(i)+'</td></tr></tbody>').join('');
  const rule=({text,items})=>html(text)+(items?'<ul>'+items.map(item=>'<li>'+rule(item)+'</li>').join('')+'</ul>':'');
  return '<section><h2>'+(lang==='he'?'כלל ':'Rule ')+n+'</h2><blockquote>'+
    rule(wording)+'</blockquote><p>'+html(topic.setup[lang])+
    '</p><table><thead><tr><th colspan="'+width+'">'+html((topic.ask[variant]??topic.ask[0])[lang])+
    '</th></tr><tr>'+header+'</tr></thead>'+rows+'</table></section>';
}

const frame=fs.readFileSync(path.join(__dirname,'sheet.html'),'utf8');
async function build(browser,work,dest){
  const page=await browser.newPage();
  const issues=[];
  page.on('pageerror',e=>issues.push(e.message));
  const cards=[inspection,drive,proof],key=[],tested=new Map(),texts=new Map(),samples=[];
  const paired=cards.map(t=>t.routes[0]!==t.routes[1]||t.questions[0]!==t.questions[1]);
  for(const [j,topic] of cards.entries()){
    for(const variant of [0,1]){
      const {decisions}=await capture(page,topic,variant,'compact','en',work);
      tested.set(j+'-'+variant,decisions);
    }
    const a=tested.get(j+'-0'),b=tested.get(j+'-1');
    assert.deepEqual(a.map(r=>r.shown),b.map(r=>r.shown));
    const table=a.map(({shown,yes},k)=>({shown,features:topic.features?.(shown)??[...shown],answers:[yes,b[k].yes]}));
    const sample=probes(table);
    assert.deepEqual(new Set(sample.map(r=>r.answers.join())),new Set(table.map(r=>r.answers.join())));
    const separates=sample.filter(r=>r.answers[0]!==r.answers[1]).length;
    assert.equal(separates>0,paired[j],'paired rules need a case with different answers');
    samples.push(sample);
    for(let k=0;k<table[0].features.length;k++){
      for(const variant of [0,1])assert(sample.some(r=>sample.some(s=>
        r.answers[variant]!==s.answers[variant]&&r.features.every((v,l)=>l===k||s.features[l]===v))),
        'missing feature '+k+' for '+topic.questions[variant]);
    }
  }
  for(const lang of ['en','he'])for(const [i,form] of [...'ABCD'].entries()){
    // Each sheet includes one wording of each rule. Balance the style
    // across forms without showing anybody the competing interpretation.
    const tag=form+'-'+lang;
    let content='';
    for(const [j,topic] of cards.entries()){
      const variant=(i+j)%2, style=(i>=2)!==(j===1)?'explicit':'compact';
      const {wording,decisions}=await capture(page,topic,variant,style,lang,work);
      const id=j+'-'+variant;
      assert.deepEqual(decisions,tested.get(id));
      const records=samples[j].map(row=>row.shown);
      texts.set([lang,id,style].join('/'),wording);
      content+=exercise(topic,variant,wording,records,lang,j+1);
      for(const [n,bits] of records.entries()){
        const r=decisions.find(row=>row.shown===bits);
        const mode=topic===drive&&variant===1?'shared':style;
        const answers=samples[j][n].answers;
        assert.equal(answers[variant],r.yes);
        const contrast=!paired[j]?'unpaired':answers[0]===answers[1]?'same':'different';
        key.push([tag,j+1,n+1,mode,topic.routes[variant],r.question,bits,r.yes?'Y':'N',contrast].join('\t'));
      }
    }
    const out=path.join(dest,tag+'.html');
    const booklet=frame.replaceAll('LANG',lang).replaceAll('DIR',lang==='he'?'rtl':'ltr')
      .replaceAll('TAG',tag).replace('<!--CARDS-->',()=>content);
    fs.writeFileSync(out,booklet);
    await page.setViewportSize({width:360,height:740});
    await page.goto(pathToFileURL(out).href);
    assert.equal(await page.locator('fieldset').count(),samples.flat().length);
    assert(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth));
    assert.equal(await page.locator(':checked').count(),0);
    await page.locator('label').first().click();
    assert.match(await page.innerText('output'),/^.+ Y/);
    await page.setViewportSize({width:1100,height:900});
  }
  for(const lang of ['en','he'])for(const id of tested.keys()){
    const spoken=mode=>texts.get([lang,id,mode].join('/'));
    const compact=spoken('compact'),explicit=spoken('explicit');
    assert(compact&&explicit);
    if(id==='1-1')assert.deepEqual(compact,explicit);
    else assert.notDeepEqual(compact,explicit);
  }
  assert.deepEqual(issues,[]);
  fs.writeFileSync(path.join(path.dirname(dest),'answers.tsv'),
    'form\trule\tcase\tstyle\tbook\tquestion\tvisible-facts\tanswer\tother-rule\n'+key.join('\n')+'\n');
  console.log('Cases per rule',samples.map(s=>s.length));
}

(async()=>{
  const args=process.argv.slice(2);
  assert(!args.length||args.length===2&&args[0]==='--out','usage: trial.cjs [--out NEW_DIRECTORY]');
  const work=fs.mkdtempSync(path.join(os.tmpdir(),'hereby-reading-'));
  let browser;
  try{
    const folder=args[1]??work;
    if(args.length)fs.mkdirSync(folder);
    const dest=path.join(folder,'sheets');
    fs.mkdirSync(dest);
    browser=await chromium.launch({executablePath:process.env.CHROMIUM||undefined});
    await build(browser,work,dest);
    console.log('Eight reading sheets. Every decision replayed against the original book.');
  }finally{
    await browser?.close();
    fs.rmSync(work,{recursive:true,force:true});
  }
})().catch(e=>{console.error(e);process.exitCode=1});
