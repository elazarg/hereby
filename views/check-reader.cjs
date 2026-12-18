// Optional browser integration checks. Build the collection first.
const assert=require('node:assert/strict');
const {pathToFileURL}=require('node:url');
const {chromium}=require('playwright');
const url=process.argv[2]||pathToFileURL('.lake/audit/index.html').href;
async function run(browser){
  const page=await browser.newPage();
  page.setDefaultTimeout(5000);
  const errors=[];
  page.on('pageerror',error=>{errors.push(error.message);console.error(error)});
  await page.goto(url);
  const go=async hash=>{
    await page.goto(url+'#'+hash);
    await page.waitForFunction(id=>view?.book.id===id,hash.split(/[/?]/)[0]);
  };
  const visible=selector=>page.locator(selector).first().isVisible();
  const click=selector=>page.locator(selector).first().click();
  const books=await page.evaluate(()=>data.flatMap(b=>b.editions.map((e,i)=>({
    path:linkTo(b,i).slice(1),i,source:!!b.document,lang:b.language
  }))));
  for(const {path,i,source,lang} of books){
    await go(path);
    await page.waitForFunction(i=>view.which===i,i);
    assert.equal(await page.getAttribute('#sheet','lang'),lang,path);
    assert.equal(await visible('#passages'),source,path);
    assert.equal(await visible('#text'),!source,path);
    assert(!await visible('#desk'),path);
    assert(!await visible('#popup'),path);
    const problems=await page.evaluate(()=>{
      const issues=[];
      const e=styledEdition;
      for(const r of e.explore.relations){
        for(const lang of Object.keys(e.styles)){
          if(!phrase(e,lang,r.name))issues.push(r.name);
        }
        for(const row of r.rows){
          const call=r.name+'('+row.args.join(', ')+')';
          const parsed=parseQuestion(e.explore.relations,call);
          if(!parsed||parsed.table!==r||String(parsed.args)!==String(row.args))issues.push(call);
        }
      }
      changeView({showText:false});
      if(reading.querySelector('[role=button]'))issues.push('interactive by default');
      openDesk('quick');
      for(const r of e.explore.relations){
        view.query.choose(r.name);
        if(byId('quick').querySelector('.qNotice'))issues.push('error '+r.name);
      }
      desk.close();
      return issues;
    });
    assert.deepEqual(problems,[],path);
  }
  console.log('Checked reading and questions in '+books.length+' editions.');
  await go('responses?rule=נמסר');
  assert(await visible('#text'));
  assert(await page.locator('.pair[data-origin="r9"]').evaluate(el=>{
    const r=el.getBoundingClientRect();
    return r.top>=0&&r.bottom<=innerHeight;
  }));
  await page.goto(url+'#responses');
  await page.waitForSelector('#passages');
  await go('responses');
  assert.equal(await page.locator('.passage').count(),8);
  await page.selectOption('#language','en');
  assert.equal(await page.innerText('#paperTitle'),'Gift Law, 5728–1968');
  assert.match(await page.innerText('#subtitle'),/Unofficial translation/);
  assert.equal(await page.innerText('#readSource'),'Translation');
  assert(await visible('#passages'));
  assert.equal(await page.locator('.passage').count(),8);
  await page.selectOption('#language','he');
  assert.equal(await page.getAttribute('#passages','dir'),'rtl');
  await click('#insight');
  await click('.passage:nth-child(3) .passageLinks button:last-child');
  assert(await visible('#text .jump[lang=he], #text .pair>[lang=he] .jump'));
  await click('#back');
  assert(await visible('#passages'));
  await click('#readModel');
  assert(await visible('.pair>[lang=he] .assumptionLinks button'));
  await click('.pair>[lang=he] .assumptionLinks button');
  assert(await visible('.pair[data-kind=assume]>[lang=he] .jump'));
  await click('#back');
  await click('#insight');
  assert(!await visible('.pair>[lang=he] .assumptionLinks button'));
  assert(await visible('.pair>[lang=he] .substitution'));
  assert.match(await page.locator('.pair>[lang=he] .substitution').last().innerText(),/הנותן מסר למקבל המיועד את המתנה/);
  const unsafe=await page.evaluate(()=>{
    const e=styledEdition,forms=view.book.nouns;
    const hand=e.en.find(b=>b.parts.some(p=>p.target==='input.delivered'));
    const names=roleNames(e,forms,'en');
    const weaker=structuredClone(e.en);
    for(const block of weaker.filter(b=>b.kind==='assume'))
      for(const p of block.parts)if(p.kind==='eq')p.kind='le';
    const swapped=structuredClone(hand);
    const arg=swapped.parts.find(p=>p.target.endsWith('.head.1'));
    arg.target=hand.origin+'.w.0';
    return [!!nameBindings(hand,names),!!nameBindings(swapped,names),
      roleNames({en:weaker},forms,'en').size,roleNames({en:[]},forms,'en').size];
  });
  assert.deepEqual(unsafe,[true,false,0,0]);
  await page.selectOption('#language','en');
  assert(!await visible('#text .pair>[lang=he]'));
  assert(await visible('#text .pair>[lang=en]'));
  await page.selectOption('#language','parallel');
  assert(await visible('#text .pair>[lang=he]'));
  await click('#readSource');
  assert.equal(await page.getAttribute('#sheet','dir'),'rtl');
  await page.keyboard.press('q');
  await page.fill('.question','הסכמה(unknown)');
  assert(await visible('.qNotice'));
  assert(!await visible('.verdict'));
  await page.fill('.question','הסכמה(*)');
  assert.equal(await page.locator('.verdict').count(),3);
  await page.fill('.question','הסכמה(טבעת)');
  await click('.checkResult');
  assert.equal(await page.locator('.exp-grid tbody tr').count(),1);
  await page.selectOption('select[aria-label="?reasonable"]','no');
  await click('#tabs button[data-tab=quick]');
  assert.equal(await page.textContent('.verdict'),'כן');
  await page.keyboard.press('Escape');
  await go('sentencing?explore=floor_reversal&compare=readings');
  await page.waitForSelector('.exp-summary');
  assert.equal(await page.inputValue('select[aria-label=Check]'),'readings');
  await go('ledger?ask=payable(rent,5)');
  await page.waitForSelector('.verdict');
  assert.equal(await page.textContent('.verdict'),'Yes');
  await click('.qReasons button');
  assert(await visible('.jump'));
  await click('#back');
  assert(await visible('.question'));
  await page.keyboard.press('Escape');
  await go('gift');
  assert(await visible('#passages'));
  await page.emulateMedia({media:'print'});
  assert(!await visible('header'));
  assert(await visible('#passages'));
  await page.emulateMedia({media:'screen'});
  for(const width of [320,390,720,1150]){
    await page.setViewportSize({width,height:744});
    for(const book of ['charges','gift','sentencing','review']){
      await go(book);
      const overflow=await page.evaluate(()=>{
        const result=[];
        function fit(el,name){
          if(el.scrollWidth>el.clientWidth+1)result.push(name+' by '+(el.scrollWidth-el.clientWidth));
        }
        fit(document.documentElement,'reading');
        const languages=byId('language');
        for(const option of languages.options){
          languages.value=option.value;
          languages.dispatchEvent(new Event('change'));
          fit(document.documentElement,option.value);
        }
        changeView({parallel:false,lang:view.native});
        changeView({showText:false,explain:true});
        fit(document.documentElement,'explanation');
        for(const tab of ['quick','settings','case','lab']){
          openDesk(tab);
          fit(desk,tab);
        }
        desk.close();
        return result;
      });
      assert.deepEqual(overflow,[],width+' '+book+' '+overflow.join(', '));
    }
  }
  assert.deepEqual(errors,[]);
  console.log('Checked navigation, binding safeguards, directions, query controls, print and responsive layout.');
}
(async()=>{
  const browser=await chromium.launch({executablePath:process.env.CHROMIUM||undefined});
  try{await run(browser)}finally{await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1});
