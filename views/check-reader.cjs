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
  assert.equal(await page.locator('#results h2').count(),5);
  assert.equal(await page.title(),'Law library · Hereby');
  // The explorer supplies raw names. A controlled heading can contain
  // both an escaped keyword and a distinct name starting with a slash.
  const destinations=await page.evaluate(()=>{
    const names=['count','\\count','\\\\count'];
    const references={},en=names.map((name,i)=>{
      const node='r'+i+'.head';
      references[node]={name,reads:[]};
      return {kind:'heading',origin:'r'+i,parts:[{kind:'rule',node,target:node,code:'\\'+name+'()'}]};
    });
    return names.map(name=>headOf({references,en},'en',name)?.origin);
  });
  assert.deepEqual(destinations,['r0','r1','r2']);
  const israel=['agency','contracts','gift','knesset','lost','responses','sentencing','writing'];
  for(const [id,expected] of [['il',israel],['us',['hearsay','overtime','preemption']]]){
    await page.goto(url+'#library?region='+id);
    await page.waitForFunction(id=>region===id,id);
    assert.deepEqual(await page.evaluate(()=>matches.map(b=>b.id).sort()),expected);
    await page.getByRole('button',{name:'Interpretation',exact:true}).click();
    assert.equal(await page.locator('.bookRow').count(),id==='il'?1:2);
    if(id==='il'){
      await click('.bookRow');
      await page.waitForSelector('#text');
      await click('#home');
      await page.waitForSelector('#results');
      assert.equal(await page.locator('.bookRow').count(),1);
    }
  }
  await click('#resetFilters');
  for(const {path,i,source,lang} of books){
    await go(path);
    await page.waitForFunction(i=>view.which===i,i);
    assert.equal(await page.getAttribute('#sheet','lang'),lang,path);
    assert.equal(await page.title(),await page.evaluate(()=>view.book.titles[view.lang]+' · Hereby'),path);
    assert.equal(await visible('#readSource'),source,path);
    assert(!await visible('#passages'),path);
    assert(await visible('#text .pair[data-kind=heading]'),path);
    assert(!await visible('#reference'),path);
    assert(!await visible('#guidance'),path);
    assert.doesNotMatch(await page.innerText('#sheet'),/\.law\b|Ctrl|‹|›/,path);
    assert(!await visible('#desk'),path);
    assert(!await visible('#popup'),path);
    const problems=await page.evaluate(()=>{
      const issues=[];
      const e=styledEdition;
      for(const linked of Object.values(displayed)){
        if(linked.restored.size)issues.push('a layout lost an occurrence');
      }
      for(const r of e.explore.relations){
        for(const lang of Object.keys(e.styles)){
          if(!phrase(e,lang,r.name))issues.push(r.name);
        }
        for(const row of r.rows){
          const call=atomText(r.name,row.args);
          const parsed=parseQuestion(e.explore.relations,call);
          if(!parsed||parsed.table!==r||String(parsed.args)!==String(row.args))issues.push(call);
        }
      }
      if(reading.querySelectorAll('.ruleGroup').length!==e.primary.length)issues.push('missing rule');
      if(document.querySelectorAll('.pair').length!==e.en.length)issues.push('incomplete supplementary rules');
      if(byId('sheet').contains(byId('guidance')))issues.push('instructions in document');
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
  await go('drive');
  const wording=async()=>(await page.innerText('#text')).replace(/\s+/g,' ').trim();
  assert.equal(await wording(),'A person may drive a vehicle they own if it is registered or exempt from registration.');
  await click('#insight');
  await click('#text [lang=en] [data-node="r0.c0.body.r.l.1"]');
  assert.match(await page.innerText('#wording'),/Refers back to ‹a vehicle›/);
  await click('#wording button');
  assert.equal(await page.evaluate(()=>document.activeElement.dataset.node),'r0.head.2');
  await click('#back');
  await page.selectOption('#language','he');
  assert.equal(await wording(),'אדם רשאי לנהוג ברכב שבבעלותו אם הרכב רשום או פטור מרישום.');
  await click('#text [lang=he] [data-node="r0.head.1"]');
  assert.match(await page.innerText('#references'),/owner · owns\(p, v\)/);
  await click('#references button');
  assert.equal(await page.evaluate(()=>document.activeElement.dataset.node),'r0.c0.body.l');
  await click('#text [lang=he] [data-node="r0.c0.body.l"]');
  assert.equal(await page.innerText('#code'),'owns(p, v)');
  assert.equal(await page.locator('#slots .inherited').count(),2);
  assert.match(await page.innerText('#slots'),/owner[\s\S]+אדם[\s\S]+vehicle[\s\S]+רכב/);
  await page.keyboard.press('Escape');
  await page.evaluate(()=>byId('shortRoles').click());
  assert.match(await wording(),/הרכב בבעלות האדם/);
  await page.evaluate(()=>byId('shortRoles').click());
  assert.match(await wording(),/שבבעלותו/);
  await go('drive/wider');
  await page.waitForFunction(()=>view.which===1);
  assert.match(await wording(),/if the person owns the vehicle and the vehicle is registered, or if the vehicle is exempt/);
  await page.selectOption('#language','he');
  assert.match(await wording(),/אם הרכב בבעלות האדם וכן הרכב רשום, או אם הרכב פטור/);
  await page.selectOption('#language','en');
  await go('inspection');
  assert.match(await wording(),/if an examiner who visited the site signed the report/);
  assert.match(await wording(),/if all of the following hold — an examiner visited the site\. an examiner signed/);
  await page.selectOption('#language','he');
  assert.match(await wording(),/אם בוחן שביקר באתר חתם על הדוח הנוגע לאתר/);
  assert.match(await wording(),/אם מתקיימים כל התנאים הבאים — בוחן ביקר באתר\. בוחן חתם/);
  await click('#insight');
  await click('#text [lang=he] [data-node="r0.c0.body.r"]');
  assert.equal(await page.innerText('#code'),'signed(p, x)');
  assert.match(await page.innerText('#wording'),/אותו משתתף/);
  await click('#slots .inherited button');
  assert.equal(await page.evaluate(()=>document.activeElement.dataset.node),'r0.c0.w.0');
  await page.keyboard.press('Escape');
  await click('#text [lang=he] [data-node="r1.c0.body.r.r"]');
  assert.match(await page.innerText('#wording'),/במשתתפים שונים/);
  assert.match(await page.innerText('#wording'),/subject signed/);
  await click('#slots .inherited button');
  assert.equal(await page.evaluate(()=>document.activeElement.dataset.node),'r1.c0.body.r.l');
  await page.keyboard.press('Escape');
  await page.selectOption('#language','en');
  // Check the reachable signatures independently, including repeated calls,
  // recursion, constants and roles inherited from other phrases.
  const linksChecked=await page.evaluate(()=>{
    let total=0;
    for(const b of data)for(const e of b.editions)for(const lang of Object.keys(e.styles)){
      const calls=new Map();
      for(const block of e[lang])for(const p of block.parts)
        if(p.kind==='rule'&&!p.mention)calls.set(p.node,p);
      for(const p of calls.values()){
        const paths=relatedRoles(e,lang,p);
        const seen=new Set([p.target]);
        for(const id of seen)for(const dep of e.references[id]?.reads||[])seen.add(dep);
        const wider=[...seen].filter(id=>e.signatures[id].length>e.signatures[p.target].length);
        if(wider.length!==paths.length||wider.some(id=>!paths.some(r=>r.id===id)))
          throw Error('Missing related roles in '+b.id+' '+p.code);
        for(const {args,fields,path,id} of paths){
          if(path.at(-1).target!==id||args.length!==fields.length||
             args.some(a=>!['value','role'].includes(a.kind)||a.kind==='role'&&a.node!==a.target))
            throw Error('Invalid role path in '+b.id+' '+p.code);
          total++;
        }
      }
    }
    return total;
  });
  assert(linksChecked>0);
  console.log('Checked '+linksChecked+' paths to additional roles.');
  // Compare every list with the independent occurrence paths in the original
  // style, including negation. Only associative regrouping is allowed.
  const audit=await page.evaluate(()=>{
    function combine(kind,children){
      if(children.length===1)return children[0];
      return [kind,...children.flatMap(c=>c[0]===kind?c.slice(1):[c])];
    }
    function source(parts,id){
      const p=parts.find(q=>q.node===id);
      return ['and','or'].includes(p.kind)?
        combine(p.kind,['.l','.r'].map(s=>source(parts,id+s))):[id];
    }
    function display(row){
      const leaves=new Set();
      for(const p of row.parts){
        if(!['input','rule','same','different','neg'].includes(p.kind))continue;
        if(p.kind==='neg'&&p.node.endsWith('.not'))continue;
        if(!leaves.has(p.node.slice(0,-2)))leaves.add(p.node);
      }
      const units=[...leaves].map(id=>[id]);
      if(row.items){
        const op=row.parts.at(-1);
        if(op.kind!==row.kind||!op.expanded)throw Error('List without operator');
        units.push(combine(row.kind,row.items.map(display)));
      }
      return combine('and',units);
    }
    let read=0,skipped=0,groups=0;
    for(const b of data)for(const e of b.editions)for(const [lang,style] of Object.entries(e.styles)){
      for(const [styleKey,patches] of Object.entries(style.versions)){
        const blocks=e[lang].slice();
        for(const [i,j] of patches)blocks[i]=style.blocks[j];
        const links=alignRules(e,{[lang]:blocks})[lang];
        let layout=clauseLayout(e,valueClauses(blocks,lang,e),lang,conditionLayout);
        layout=ruleWords.composeProvisions(links,layout,e,lang,{
          coordinate:styleKey.split(',').includes('coordination'),shorten:true,prefix:t('prefix',lang)});
        const result=ruleWords.checkedLayout(links,layout);
        if(result.restored.size)throw Error('Lost a visible origin in '+b.id+' '+lang);
        for(const items of result.silent.values())for(const x of items)
          if(!result.projection.words(x.id).every(p=>p.kind==='implicit'))
            throw Error('Silent operator in '+b.id+' '+lang+' '+x.id);
        for(const block of blocks){
          if(!['clause','assume'].includes(block.kind))continue;
          const tree=projectionTree(block,e,{opaqueClaims:true}),{parts,origin}=block;
          const skip=parts.some(p=>p.antecedent||['allRecords','someRecords','allCases','someCases','clause'].includes(p.kind));
          if(!!tree===skip)throw Error([b.id,lang,origin,'unexpected tree coverage']);
          if(!tree){skipped++;continue}
          read++;
          if(block.kind!=='clause')continue;
          const layout=conditionLayout(block,lang,tree);
          if(!layout)continue;
          groups++;
          const leaves=ps=>ps.filter(p=>p.node&&!['and','or'].includes(p.kind))
            .map(p=>[p.node,p.kind,p.code,p.target,p.slot]);
          if(JSON.stringify(leaves(parts))!==JSON.stringify(leaves(layout.parts))||
            JSON.stringify(source(parts,origin+'.body'))!==JSON.stringify(display(layout.rows)))
            throw Error([b.id,lang,origin,'changed a condition']);
        }
      }
    }
    return {read,skipped,groups};
  });
  assert(audit.groups>0&&audit.read>audit.groups&&audit.skipped>0);
  console.log('Checked all wording settings',audit);
  await go('preemption');
  const clause='#text [data-origin="r1.c1"] ';
  const alternatives=clause+'.clause[lang=en]';
  assert.equal(await page.locator(alternatives+' > ul.or > li').count(),2);
  assert.match(await page.innerText(alternatives),/generic drug and at least one of the following holds/);
  assert.match(await page.innerText(alternatives+' li:first-child'),/action A is strengthening the warning and/);
  assert.match(await page.innerText(alternatives+' li:last-child'),/carries no stronger warning/);
  await click('#insight');
  await click(alternatives+' > [data-kind=or]');
  assert.match(await page.innerText('#code'),/ or .*not brand_strengthened/);
  assert.doesNotMatch(await page.innerText('#code'),/generic\(/);
  assert.match(await page.innerText('#wording'),/generic drug/);
  await click('#close');
  await click('#insight');
  await page.selectOption('#language','he');
  assert.match(await page.innerText(clause+'.clause[lang=he] li:first-child'),/פעולה א היא החמרת האזהרה/);
  await click('#options');
  await click('#typeset');
  await page.keyboard.press('Escape');
  assert.equal(await page.locator(clause+'ul').count(),0);
  assert.match(await page.innerText(clause+'.clause[lang=he]'),/זהה ל־/);
  await click('#options');
  await click('#typeset');
  await page.keyboard.press('Escape');
  assert(await page.evaluate(()=>{
    const raw=view.e.en.find(b=>b.origin==='r1.c1');
    function rejects(edit){
      const b=structuredClone(raw);
      edit(b.parts);
      return !projectionTree(b,view.e)&&clauseLayout(view.e,[b],'en',conditionLayout)[0]===b;
    }
    const atom=ps=>ps.find(p=>p.kind==='input');
    const arg=ps=>ps.find(p=>p.kind==='role');
    return rejects(ps=>ps.splice(-1,0,{...atom(ps),node:raw.origin+'.body.extra'}))&&
      rejects(ps=>ps.splice(-1,0,ps.find(p=>p.kind==='or')))&&
      rejects(ps=>ps.splice(ps.indexOf(arg(ps)),1))&&
      rejects(ps=>arg(ps).slot=2)&&rejects(ps=>arg(ps).target='r0.head.1')&&
      rejects(ps=>arg(ps).code='a:Other')&&rejects(ps=>atom(ps).target='input.other')&&
      rejects(ps=>atom(ps).layout=true);
  }));
  await go('contracts');
  assert.match(await page.innerText('#text'),/לפני שהניצע נתן הודעת קיבול/);
  assert.match(await page.innerText('#text'),/לא יאוחר מהמועד שבו/);
  // Removing the single-time assumption must put the second time
  // back in the sentence, even with only one event in today's record.
  assert(await page.evaluate(()=>{
    const e=view.e;
    return ['en','he'].every(lang=>{
      const fields=singleFields(e,lang);
      const info=fields.find(f=>f.target==='input.sent');
      if(!info?.total||info.position!==1)return false;
      const raw=e[lang].find(b=>b.origin==='r1.c0');
      const render=book=>clauseLayout(book,e[lang],lang,conditionLayout).find(b=>b.origin===raw.origin);
      const actual=render(e);
      if(!actual.parts.some(p=>p.assumption===info.origin))return false;
      const without={...e,[lang]:e[lang].filter(b=>b.origin!==info.origin)};
      const explicit=render(without);
      if(!explicit.parts.some(p=>p.kind==='witness')||explicit.parts.some(p=>p.assumption))return false;
      // An at-most-one field can locate the reference event but cannot
      // replace a total function in a noun or an amount.
      return !functionsOf(e,lang).has('input.offer_notice')&&
        fields.some(f=>f.target==='input.offer_notice'&&!f.total);
    });
  }));
  assert(await page.evaluate(()=>{
    const b=structuredClone(view.e.en.find(b=>b.origin==='r1.c0'));
    const fields=singleFields(view.e,'en');
    const render=(b,proof=fields)=>phrasesFor(b,'en',projectionTree(b,view.e),new Map(),proof);
    const before=render(b);
    if(before===b||!before.parts.some(p=>p.target==='r0.head'))return false;
    if(render(b,fields.map(f=>({...f,position:0})))!==b)return false;
    const rebound=structuredClone(b);
    rebound.parts.find(p=>p.node.endsWith('.body.l.r.r')).target=b.origin+'.w.0';
    for(const p of b.parts)if(p.kind==='role')p.typing='unit Time = tick';
    return render(b)===b&&render(rebound)===rebound;
  }));
  await click('#browse');
  assert(await visible('#libraryTree'));
  assert.equal(await page.locator('#branches details.current .treeBook').count(),israel.length);
  await click('#moveTree');
  assert.equal(await page.inputValue('#treeSide'),'right');
  await page.selectOption('#language','en');
  assert.equal(await page.getAttribute('body','data-side'),'right');
  await page.reload();
  await page.waitForSelector('#libraryTree');
  assert.equal(await page.getAttribute('body','data-side'),'right');
  await click('#branches button[aria-controls=contents-knesset]');
  await click('#contents-knesset a[data-rule=majority]');
  await page.waitForFunction(()=>view.book.id==='knesset');
  assert.equal(await page.getAttribute('#contents-knesset [aria-current]','data-rule'),'majority');
  assert.match(await page.innerText('#text'),/עולה על 60/);
  assert.match(await page.innerText('#text'),/בכל קריאה/);
  assert(await page.evaluate(()=>{
    const e=structuredClone(view.e);
    const b=e.en.find(x=>x.origin==='r1.c0');
    if(phrasesFor(b,'en',projectionTree(b,e),functionsOf(e,'en'))===b)return false;
    for(const a of e.en.filter(x=>x.kind==='assume'))
      for(const p of a.parts)if(p.kind==='eq')p.kind='le';
    return phrasesFor(b,'en',projectionTree(b,e),functionsOf(e,'en'))===b;
  }));
  await click('#insight');
  await click('#text [data-origin="r1.c0"] [lang=he] .input');
  await click('#wording button');
  assert(await visible('#supplement [data-key=assume]'));
  assert(!await visible('#libraryTree'));
  await click('#back');
  assert(await visible('#libraryTree'));
  await click('#closeTree');
  await click('#options');
  await page.selectOption('#treeSide','left');
  await page.keyboard.press('Escape');
  await page.evaluate(()=>{
    location.hash='#knesset?case=1';
    // Deliver a late close from settings before the new case renders.
    desk.dispatchEvent(new Event('close'));
  });
  await page.waitForSelector('#switches .choice');
  const tallies=()=>page.locator('#queries td>code').allTextContents();
  assert.deepEqual(await tallies(),['Yes','Yes','Yes']);
  await click('#switches .choice button:last-child');
  assert.deepEqual(await tallies(),['Yes','No','No']);
  await page.keyboard.press('Escape');
  await page.waitForFunction(()=>location.hash==='#knesset');
  await go('agency');
  assert.match(await page.innerText('#text'),/לפני שהשולח אישר/);
  assert(await page.evaluate(()=>singleFields(view.e,'he').some(f=>!f.total&&
    f.target==='input.ratified_at'&&[...byId('text').querySelectorAll('.word')].some(w=>
      w.word?.part.assumption===f.origin))));
  assert(!await visible('#text [data-node="r0.head"]'));
  await go('agency?rule=ratified');
  await page.waitForSelector('#supplement [data-node="r0.head"]:visible');
  assert.match(await page.innerText('#supplement'),/השולח אישר את הפעולה במועד כלשהו/);
  await page.selectOption('#language','en');
  assert.match(await page.innerText('#supplement'),/at some time/);
  assert(await page.evaluate(()=>{
    const e=view.e,b=e.en.find(x=>x.origin==='r0.c0');
    const render=b=>phrasesFor(b,'en',projectionTree(b,e));
    const time=render(b).parts.find(p=>p.node===b.origin+'.body.2');
    if(time?.target!==b.origin+'.w.0'||!time.covers.includes(time.target)||
       !time.covers.includes(b.origin+'.w')||!time.expanded.includes('For some'))return false;
    // Change the formal field order while leaving the printed order alone.
    const flip=structuredClone(b),fields=structuredClone(e.signatures);
    const call=b.origin+'.body';
    for(const p of flip.parts){
      if(p.node===call){
        p.code='ratified_at(r, a)';
        p.pattern=p.pattern.replace(/\$([12])/g,(_,slot)=>'$'+(3-slot));
      }else if(p.node.startsWith(call+'.')){
        p.slot=3-p.slot;
        p.node=call+'.'+p.slot;
      }
    }
    fields['input.ratified_at'].reverse();
    const tree=projectionTree(flip,{...e,signatures:fields});
    if(!tree||phrasesFor(flip,'en',tree).parts.find(p=>p.node===call+'.1')?.text!==time.text)return false;
    for(const kind of ['input','role']){
      const copy=structuredClone(b);
      for(const p of copy.parts)if(p.kind===kind)p.typing=kind==='input'?'Assessment':'unit Time = tick';
      if(render(copy)!==copy)return false;
    }
    return true;
  }));
  await go('filing?rule=credit.via&inspect=represents');
  await page.waitForSelector('#references .fieldMap');
  await click('#references .fieldMap summary');
  assert.deepEqual(await page.locator('#references .fieldMap div').evaluateAll(rows=>
    rows.map(r=>r.textContent)),['party→applicant','matter→file','actor→filer','detail→attempt']);
  assert.match(await page.innerText('#supplement'),/on a filing attempt and .* on that attempt/);
  assert.match(await page.innerText('#text'),/the applicant is the filer/);
  assert(await page.evaluate(()=>{
    const e=view.e,b=e.en.find(x=>x.origin==='r0.c0');
    const tree=projectionTree(b,e),eq=tree.body.r;
    if(identityVerb(eq,'en')!=='is')return false;
    const indefinite=structuredClone(eq);
    indefinite.args[0].p.grammar='Noun phrase · singular';
    const other=structuredClone(eq);
    other.args[1].p.typing='role Filer = Company';
    return !identityVerb(indefinite,'en')&&!identityVerb(other,'en');
  }));
  await page.keyboard.press('Escape');
  await page.selectOption('#language','he');
  assert.match(await page.innerText('#text'),/בניסיון ההגשה/);
  assert.match(await page.innerText('#text'),/המבקש הוא המגיש/);
  assert.doesNotMatch(await page.innerText('#text'),/[בלכמ]־/);
  const beforeRequest=page.viewportSize();
  await page.setViewportSize({width:390,height:844});
  await go('lost?rule=must_hand_to_occupier&inspect=occupier_request');
  await page.waitForSelector('#slots [data-linked-slot]');
  assert.equal(await page.innerText('#code'),'occupier_request(occupier, i, finder)');
  assert.deepEqual(await page.locator('#slots [data-linked-slot]').allTextContents(),
    ['$1 · occupier','$2 · i','$3 · finder']);
  assert.deepEqual(await page.locator('#text [lang=he] [data-linked-slot]').evaluateAll(els=>
    els.map(el=>[el.dataset.linkedSlot,el.word.part.code])),[
      ['3','finder:Person'],['2','i:Item'],['1','occupier:Person'],
      ['1','occupier:Person'],['3','finder:Person'],['2','i:Item']
    ]);
  assert(await page.evaluate(()=>Array.from(reading.querySelectorAll('[data-linked-slot]'))
    .every(el=>el.getBoundingClientRect().bottom<=popup.getBoundingClientRect().top)));
  await click('#jump');
  assert.match(await page.innerText('#supplement'),/בעל הרשות דרש מאת המוצא/);
  await click('#supplement [lang=he] [data-kind=input]:visible');
  assert.equal(await page.innerText('#code'),'delivery_request(occupier, i, finder)');
  assert(await page.evaluate(()=>popup.getBoundingClientRect().bottom<=reference.getBoundingClientRect().top));
  await page.setViewportSize(beforeRequest);
  await go('lost?rule=qualifying_act&inspect=@IsraelPolice');
  await page.waitForSelector('#references button:text-is("sale_notice_condition")');
  assert.equal(await page.innerText('#code'),'@IsraelPolice');
  assert.match(await page.innerText('#kind'),/Institution/i);
  assert.match(await page.innerText('#evidence'),/Municipality/);
  assert.deepEqual(await page.locator('#references button').allTextContents(),
    ['qualifying_act','may_hand_to_authority','must_hand_to_authority','sale_notice_condition']);
  await click('#references button:text-is("sale_notice_condition")');
  assert.equal(await page.locator('#text [lang=he] .jump').first().evaluate(el=>el.word.part.code),'@IsraelPolice');
  await go('lost?rule=qualifying_act&inspect=returned_to_owner');
  await page.waitForSelector('#relationships code');
  assert.equal(await page.innerText('#relationships code'),'returned_to(sender, i, recipient)');
  assert.equal(await page.innerText('#code'),'returned_to_owner(finder, i)');
  await go('lost?rule=finder_returned_to');
  await page.waitForSelector('#supplement [lang=he] [data-node="r15.c0.body.r"]');
  assert.match(await page.innerText('#supplement'),/אדם שמצא ונטל את האבידה השיב את האבידה לידי המקבל/);
  await go('lost');
  await page.waitForSelector('#popup',{state:'hidden'});
  assert.match(await page.innerText('#text'),/האבידה, זולת אם/);
  assert.match(await page.innerText('#text'),/לבעליה, או אם המוצא הודיע/);
  const repeated='#text [lang=he] [data-node="r7.c0.body.r.1"]';
  assert.match(await page.innerText('#text'),/בעל הרשות קיבל אותה לידיו/);
  assert.match(await page.innerText('#text'),/המוצא הודיע למשטרה על האבידה/);
  assert.match(await page.innerText('#text'),/המוצא רשאי למסור את האבידה למשטרה אם המוצא הודיע למשטרה/);
  assert.doesNotMatch(await page.innerText('#text'),/הרשות הציבורית היא המשטרה/);
  await click('#insight');
  await click('#text [lang=he] [data-node="r3.head.3"]');
  assert.equal(await page.innerText('#code'),'authority:Institution');
  assert.match(await page.innerText('#scopeView'),/authority = @IsraelPolice/);
  assert.deepEqual(await page.locator('#references button').allTextContents(),
    ['qualifying_act','may_hand_to_authority','must_hand_to_authority','sale_notice_condition']);
  await click('#scopeView button');
  assert.match(await page.innerText('.src-line.jump'),/authority = @IsraelPolice/);
  await click('#back');
  await click('#insight');
  await page.selectOption('#language','parallel');
  assert.match(await page.innerText('#text'),/the occupier took possession of it/);
  assert.match(await page.innerText('#text'),/the police demanded delivery of the lost item from the finder/);
  await page.selectOption('#language','he');
  await click('#options');
  await click('#shortRoles');
  await page.keyboard.press('Escape');
  assert.match(await page.innerText('#text'),/בעל הרשות קיבל את האבידה לידיו/);
  assert.match(await page.innerText('#text'),/הרשות הציבורית היא המשטרה/);
  await page.selectOption('#language','en');
  assert.match(await page.innerText('#text'),/the public authority demanded delivery of the lost item from the finder/);
  await page.selectOption('#language','he');
  await click('#options');
  await click('#shortRoles');
  await page.keyboard.press('Escape');
  assert(await page.evaluate(()=>{
    const e=view.e,forms=locales.en.anaphora;
    const original=e.en.find(b=>b.origin==='r7.c0');
    const heading=e.en.find(b=>b.origin==='r7');
    const render=(b,head=heading)=>shortReference(b,projectionTree(b,e),head,forms);
    const ref=b=>b?.parts.find(p=>p.antecedent);
    const base=ref(render(original));
    if(base?.text!=='‹it›'||base.target!=='r7.head.1'||base.antecedent!=='r7.c0.body.l.1')return false;
    const rival=structuredClone(heading);
    rival.parts.push({kind:'role',node:'r7.head.3',code:'other:Item',text:'‹another item›'});
    if(render(original,rival))return false;
    const different=structuredClone(heading);
    different.parts.find(p=>p.kind==='rule').pattern='the receipt identifies $1';
    if(ref(render(original,different))?.text!=='‹that item›')return false;
    const tree=projectionTree(original,e);
    const second=structuredClone(tree.body.r);
    second.args[0].p.target='r7.head.3';
    const match=body=>shortReference(original,{...tree,body},heading,forms);
    const swapped=structuredClone(tree.body.r);
    swapped.args[1].p.target='unrelated';
    if(ref(match({...tree.body,r:swapped}))?.text==='‹it›')return false;
    if(match({...tree.body,r:second})||match({...tree.body,kind:'or'})||
       match({...tree.body,r:{kind:'neg',l:tree.body.r}}))return false;
    const edited=structuredClone(original);
    edited.parts.find(p=>p.node==='r7.c0.body.l').text=' was found beside another item';
    return !render(edited);
  }));
  assert(await page.evaluate(()=>{
    const b=structuredClone(view.e.he.find(b=>b.origin==='r2.c0'));
    const ops=b.parts.filter(p=>p.node&&['input','rule','role','value','and','or'].includes(p.kind));
    const result=alternativeLayout(b,'he',projectionTree(b,view.e));
    if(!result||result.parts.filter(p=>p.node&&p.kind!=='label').some((p,i)=>p.node!==ops[i].node))return false;
    // Repeating "if" must not pre-empt the layout for inherited subjects.
    const compact=structuredClone(b);
    for(const p of compact.parts)if(p.kind==='role'){p.kind='implicit';p.text=''}
    const tree=projectionTree(compact,view.e);
    if(!tree||alternativeLayout(compact,'he',tree)||
       !conditionLayout(compact,'he',tree,t=>t.kind==='call'&&t.args[0].p.kind==='implicit'))return false;
    // A nested alternative needs the original scope.
    ops.find(p=>p.kind==='and').kind='or';
    return !alternativeLayout(b,'he',projectionTree(b,view.e));
  }));
  const returnCall='#text [lang=he] [data-node="r2.c0.body.l"]';
  const returnItem='#text [lang=he] [data-node="r2.c0.body.l.2"]';
  const related='#relationships';
  await page.locator(returnCall).first().hover();
  await page.keyboard.down('Control');
  assert.equal(await page.innerText(related+' code'),'returned_to(sender, i, recipient)');
  assert.equal(await page.getAttribute(returnItem,'data-linked-slot'),'2');
  await page.keyboard.up('Control');
  assert.equal(await page.getAttribute(returnItem,'data-linked-slot'),null);
  await click('#insight');
  await click(returnCall);
  assert.equal(await page.innerText('#code'),'returned_to_owner(finder, i)');
  assert.deepEqual(await page.locator('.relPhrase .relSlot').allTextContents(),['המוסר','האבידה','המקבל']);
  await click('.relTools [aria-expanded]');
  assert.deepEqual(await page.locator('.relBinding > bdi:last-child').allTextContents(),['finder:Person','i:Item','p:Person']);
  assert.deepEqual(await page.locator('.relRoute li button').allTextContents(),
    ['returned_to_any(finder, i)','returned_to(sender, i, p)']);
  await click('.relBinding');
  assert.equal(await page.locator('#text [lang=he] .jump').first().evaluate(el=>el.word.part.code),'finder:Person');
  await click('#back');
  await click(returnItem);
  assert.equal(await page.innerText(related+' code .relMatch'),'i');
  await page.selectOption(related+' select',{label:'handover'});
  assert.equal(await page.getAttribute(returnItem,'data-linked-slot'),'1');
  await click('.relTools [aria-expanded]');
  assert.deepEqual(await page.locator('.relBinding > bdi:last-child').allTextContents(),['i:Item','finder:Person','p:Person']);
  await click('.relTools button:nth-child(2)');
  assert.equal(await page.locator('#supplement [lang=he] .jump').first().evaluate(el=>el.word.part.code),'handover(i, sender, recipient)');
  await click('#back');
  await page.selectOption('#language','en');
  await click('#text [lang=en] [data-node="r2.c0.body.l"]');
  assert.deepEqual(await page.locator('.relPhrase .relSlot').allTextContents(),
    ['the sender','the lost item','the recipient']);
  await click('.relTools button:text-is("Ask")');
  assert.equal(await page.inputValue('#quick .question'),'returned_to(*, *, *)');
  await page.keyboard.press('Escape');
  await page.selectOption('#language','he');
  const originalViewport=page.viewportSize();
  await page.setViewportSize({width:320,height:680});
  await click(returnCall);
  await click('.relTools [aria-expanded]');
  assert(await page.evaluate(()=>popup.scrollWidth<=popup.clientWidth+1));
  await page.keyboard.press('Escape');
  await page.setViewportSize(originalViewport);
  await click(repeated);
  assert.equal(await page.innerText('#code'),'i:Item');
  assert.match(await page.innerText('#wording'),/קיבל את ‹האבידה› לידיו/);
  assert.match(await page.innerText('#slots'),/האבידה/);
  await click('#wording button');
  assert(await visible('#text [lang=he] [data-node="r7.c0.body.l.1"].jump'));
  await click('#back');
  await click('#text [lang=he] [data-kind=or]');
  assert.equal(await page.innerText('#code'),'(returned_to_owner(finder, i) or (finder_reported(finder, i, @IsraelPolice) and timely_notice(finder, i, @IsraelPolice)))');
  assert(!await visible('#references'));
  await click('#close');
  await click('#text [lang=he] [data-node="r2.c0.body.r.l"]');
  const links=()=>page.locator('#references button').allTextContents();
  assert.deepEqual(await links(),['original_finder','reported','qualifying_act','may_hand_to_authority','must_hand_to_authority']);
  await click('#references button:text-is("qualifying_act")');
  await click('#text [lang=he] [data-node="r2.head"]');
  assert.deepEqual(await links(),['returned_to_owner','finder_reported','timely_notice','finder.met','finder.unmet']);
  await click('#references button:text-is("finder.met")');
  assert(await visible('#supplement [lang=he] .jump'));
  await click('#back');
  await click('#text [lang=he] [data-node="r2.head"]');
  await click('#references button:text-is("timely_notice")');
  assert.equal(await page.locator('#text .jump').first().evaluate(el=>el.word.part.code),'timely_notice(finder, i, @IsraelPolice)');
  await click('#back');
  await page.goto(url+'#lost?case=1');
  await page.waitForSelector('#switches input[title=timely]');
  assert.deepEqual((await tallies()).slice(0,4),['Yes','Yes','Yes','Yes']);
  assert.deepEqual((await tallies()).slice(4,7),['Yes','No','No']);
  await click('#switches input[title=toPolice]');
  assert.deepEqual((await tallies()).slice(0,4),['Yes','No','No','No']);
  assert.deepEqual((await tallies()).slice(4,7),['No','Yes','No']);
  await click('#switches input[title=demanded]');
  assert.deepEqual((await tallies()).slice(4,7),['No','Yes','Yes']);
  await click('#switches input[title=toPolice]');
  assert.deepEqual((await tallies()).slice(0,4),['Yes','Yes','Yes','No']);
  await click('#switches input[title=demanded]');
  await click('#switches input[title=timely]');
  assert.deepEqual((await tallies()).slice(0,4),['Yes','No','Yes','Yes']);
  assert.deepEqual((await tallies()).slice(7,10),['No','No','No']);
  await click('#switches input[title=abandoned]');
  assert.deepEqual((await tallies()).slice(7,10),['Yes','Yes','No']);
  // Change the sender alone. The same person gets the very same key.
  assert.deepEqual((await tallies()).slice(10,13),['Yes','Yes','No']);
  await click('#switches input[title=returned]');
  assert.deepEqual((await tallies()).slice(7,13),['Yes','No','Yes','Yes','No','Yes']);
  // The occupier, the owner and the finder are three different people.
  const premises=async()=> (await tallies()).slice(13,17);
  assert.deepEqual(await premises(),['Yes','Yes','Yes','No']);
  await click('#switches input[title=byOccupier]');
  assert.deepEqual(await premises(),['Yes','Yes','No','No']);
  await click('#switches input[title=received]');
  assert.deepEqual(await premises(),['Yes','No','No','No']);
  await click('#switches input[title=byOccupier]');
  assert.deepEqual(await premises(),['Yes','No','Yes','No']);
  await click('#audit summary');
  assert.match(await page.innerText('#comparison'),/finder.met\(לוי, ארנק\)/);
  assert.match(await page.textContent('#comparison details'),/oneReturn=false/);
  await page.selectOption('#omit',{index:1});
  assert.match(await page.innerText('#comparison'),/finder.met\(ראובן, מפתח\)/);
  await page.selectOption('#askRole',{index:1});
  assert.match(await page.innerText('#comparison'),/same within each group/);
  await page.selectOption('#askRole',{index:3});
  await page.selectOption('#omit',{index:2});
  assert.match(await page.innerText('#comparison'),/must_hand_to_occupier\(ראובן, מפתח, לוי\)/);
  assert.deepEqual((await page.locator('#comparison td code').allTextContents()).sort(),
    ['delivery_request(לוי, מפתח, ראובן)','delivery_request(שמעון, מפתח, ראובן)']);
  await page.selectOption('#askRole',{index:4});
  await page.selectOption('#omit',{index:3});
  assert.match(await page.innerText('#comparison'),/must_hand_to_authority\(לוי, שעון, IsraelPolice\)/);
  assert.deepEqual((await page.locator('#comparison td code').allTextContents()).sort(),
    ['reported(לוי, שעון, IsraelPolice)','reported(לוי, שעון, Municipality)']);
  await click('#audit summary');
  // One wallet, two holders. Vary the two readings independently.
  assert.deepEqual((await tallies()).slice(17,23),['Yes','Yes','No','Yes','Yes','Yes']);
  assert.deepEqual((await tallies()).slice(-6),['Yes','Yes','No','No','No','No']);
  await click('#switches input[title=onePresumption]');
  assert.deepEqual((await tallies()).slice(-3),['Yes','Yes','No']);
  await click('#switches input[title=oneReturn]');
  assert.deepEqual((await tallies()).slice(-3),['Yes','No','Yes']);
  await click('#switches input[title=joint]');
  assert.equal((await tallies())[22],'No');
  assert.deepEqual((await tallies()).slice(-6),['No','Yes','Yes','Yes','Yes','No']);
  await page.keyboard.press('Escape');
  await go('lost?ask=owner(שעון,ראובן)');
  await page.waitForSelector('.verdict');
  assert.deepEqual(await page.locator('.qContext bdi').allTextContents(),['כל הפרשנויות']);
  await page.waitForSelector('.qReasons button');
  assert.deepEqual(await page.locator('.qReasons button[dir=auto]').allTextContents(),['1 Title','1 Entitled to possess']);
  await page.keyboard.press('Escape');
  // A single key, two possible senders. Receipt is certain in either case.
  const receipt='owner_received(מפתח,שמעון)',returned='finder_returned_to(מפתח,שמעון)';
  await go('lost?ask='+receipt+'&ask='+returned);
  const answersTogether=()=>page.locator('.qJoint tbody tr:has(button)').allTextContents();
  await page.waitForSelector('.qJoint tbody button');
  assert.deepEqual(await answersTogether(),['כןלא+','כןכן+']);
  assert.deepEqual(await page.locator('.qJoint .qLink .qValue bdi').allTextContents(),
    ['שמעון','מפתח','מפתח','שמעון']);
  await click('.qJoint tbody button');
  assert.match(await page.innerText('.qEvidence:visible'),/returned/);
  await click('.qJoint li button[aria-label]');
  assert.equal(await page.locator('.qJoint li').count(),1);
  await page.fill('#quick .question',receipt);
  await click('.qReasons [data-contrast]');
  assert.deepEqual(await answersTogether(),['לאכן+','כןכן+']);
  assert.equal(await page.evaluate(()=>routeParts().params.getAll('ask').length),2);
  await page.keyboard.press('Escape');
  await go('lost?ask='+receipt+'&ask=owner(*,*)');
  await page.waitForSelector('#quick .qNotice');
  assert.equal(await page.locator('.qJoint li').count(),0);
  await page.keyboard.press('Escape');
  // Edit a specific right, leaving other people's and other items' cells alone.
  await go('lost?explore=owner');
  const ownerCells=()=>page.locator('.exp-grid[aria-label=owner] .exp-cell').allTextContents();
  await page.waitForSelector('.exp-grid[aria-label=owner]');
  const beforeEdit=await ownerCells();
  assert.deepEqual(beforeEdit,['✓','✓','–','–','✓','–','✓','?','–']);
  await click('.exp-drawers summary:has-text("Settled facts")');
  await click('.exp-drawer label:has-text("possession_right(שעון, שמעון)") input');
  assert.deepEqual(await ownerCells(),['✓','–',...beforeEdit.slice(2)]);
  await page.selectOption('select[aria-label^="Whose receipt"]','one');
  await click('#tabs button[data-tab=quick]');
  const issues=await page.locator('.qContext bdi').allTextContents();
  assert.match(issues[0],/השבה לבעלים.*One owner suffices/);
  assert.match(issues[1],/ייאוש בעל האבידה.*כל הפרשנויות/);
  await page.keyboard.press('Escape');
  await page.goto(url+'#hearsay?case=1');
  await page.waitForSelector('#switches input[title=directed]');
  assert.deepEqual(await tallies(),['Yes','No','Yes','Yes','No']);
  await click('#switches input[title=directed]');
  assert.deepEqual(await tallies(),['Yes','No','No','No','Yes']);
  await page.keyboard.press('Escape');
  await page.evaluate(()=>openDesk('quick'));
  for(const purpose of ['defect','notice']){
    await page.evaluate(p=>view.query.choose('excluded',['first','testimony',p]),purpose);
    const choice=page.locator('#quick .qChoice').first();
    await choice.waitFor({state:'visible'});
    assert.equal(await choice.locator(':scope > bdi').textContent(),`excluded(first, testimony, ${purpose})`);
    assert.equal(await choice.locator('.qUses > bdi').textContent(),'no_other_provision(first, testimony)');
  }
  await page.keyboard.press('Escape');
  await go('lost');
  await page.setViewportSize({width:390,height:760});
  await click('#browse');
  assert(await visible('#treeShade'));
  await page.keyboard.press('Escape');
  assert(!await visible('#libraryTree'));
  await click('#browse');
  await click('#branches a[href="#agency"]');
  await page.waitForFunction(()=>view.book.id==='agency');
  assert(!await visible('#libraryTree'));
  assert(!await page.evaluate(()=>document.querySelector('main').inert));
  await page.setViewportSize({width:1280,height:760});
  await go('sentencing');
  const paper=await page.innerText('#text');
  assert.match(paper,/נמוך ממחציתו/);
  assert.match(paper,/ייקבע כך/);
  assert.equal(await page.locator('#text .ruleGroup').count(),5);
  const citationMap=()=>page.locator('#text .locator').evaluateAll(list=>
    list.map(el=>[el.parentElement.dataset.origin,el.textContent]));
  assert.deepEqual(await citationMap(),[['r0','27'],['r1','32(3)'],['r2.c0','27'],['r2.c1','32(3)']]);
  assert.equal(await page.locator('#text [data-number]').count(),0);
  assert(await page.evaluate(()=>{
    // Reusing the value in a guard or taking it from a different binding
    // must keep the output slot explicit in every branch of the rule.
    const blocks=structuredClone(view.e.en);
    const clause=blocks.find(b=>b.origin==='r1.c1');
    clause.parts.find(p=>p.target==='r1.head.2').target='other';
    return !valueClauses(blocks,'en',view.e).find(b=>b.origin==='r1').valueHead;
  }));
  assert(await page.evaluate(()=>{
    const e=view.e,blocks=e.en.slice(),style=e.styles.en;
    for(const [i,j] of style.versions[''])blocks[i]=style.blocks[j];
    const b=valueClauses(blocks,'en',e).find(b=>b.origin==='r1.c1');
    return b.parts.map(p=>p.text).join('').includes('if it is not the case that (the reference is the completed offence)');
  }));
  const rate='#text [lang=he] [data-node="r2.c1.body.r"]';
  await page.hover(rate);
  assert(!await visible('#popup'));
  await page.keyboard.down('Control');
  assert(await visible('#guidance'));
  assert(await visible('#reader.inspecting'));
  assert.equal(await page.innerText('#text'),paper);
  await page.keyboard.up('Control');
  assert(!await visible('#reader.inspecting'));
  assert(!await visible('#popup'));
  await click('#insight');
  await click(rate);
  assert.match(await page.innerText('#wording'),/2 ×/);
  assert(await visible('#owner'));
  await click('#close');
  await click('#options');
  await click('#typeset');
  await page.keyboard.press('Escape');
  assert.match(await page.innerText('#text'),/2 ×/);
  await click('#options');
  await click('#typeset');
  await page.keyboard.press('Escape');
  for(const [hash,questions] of [['grants',['passed(p)','passed(q)']],
                                 ['inquiry',['district()','district()','extract(d)','extract(d)']]]){
    await go(hash);
    for(const lang of ['en','he']){
      await page.selectOption('#language',lang);
      const traced=await page.evaluate(()=>{
        const marker=words.find(w=>w.lang===view.lang&&w.part.kind==='matching'&&w.el.offsetHeight);
        inspect(marker,true);
        return [...byId('scopeView').querySelectorAll('dd')].map(el=>[el.textContent,el.dataset.occurrence]);
      });
      assert.deepEqual(traced.map(x=>x[0]),questions);
      assert.equal(new Set(traced.map(x=>x[1])).size,questions.length);
      assert.equal(await page.getAttribute('#scopeView','lang'),lang);
      await page.keyboard.press('Escape');
    }
  }
  await go('council');
  assert.match(await page.innerText('#text'),/passes if more than half of the electorate for proposal P voted for it/);
  assert.deepEqual(await page.evaluate(()=>{
    const threshold=words.find(w=>w.lang==='en'&&w.part.text==='more than half of');
    inspect(threshold,true);
    const ids=Array.from(byId('scopeView').querySelectorAll('dd'),el=>el.dataset.occurrence);
    const mapped=threshold.items.filter(x=>x.op==='count');
    return [ids.length,new Set(ids).size,mapped.length,mapped.every(x=>
      ids.includes(x.id)&&displayed.en.words(x.id).includes(threshold.part))];
  }),[2,2,2,true]);
  await page.keyboard.press('Escape');
  assert(await page.evaluate(()=>{
    const raw=view.e.en.at(-1);
    const accepts=block=>phrasesFor(block,'en',projectionTree(block,view.e))!==block;
    const change=(kind,patch)=>{
      const block=structuredClone(raw);
      Object.assign(block.parts.find(p=>p.kind===kind),patch);
      return accepts(block);
    };
    return accepts(raw)&&!change('gt',{kind:'ge'})&&   // possibly empty
      !change('rule',{target:'other.head'})&&          // different voters
      !change('input',{pattern:'$1 objected to $2'})&& // no matching form
      !change('number',{code:'4'});
  }));
  await go('council/ties');
  await page.waitForFunction(()=>view.which===2);
  assert.match(await page.innerText('#text'),/includes at least one voter and at least half of/);
  assert(await page.evaluate(()=>{
    const block=structuredClone(view.e.en.at(-1));
    block.parts.find(p=>p.node.endsWith('.body.l.r.2')).target='other.motion';
    return phrasesFor(block,'en',projectionTree(block,view.e))===block;
  }));
  await go('quorum');
  assert.match(await page.innerText('#text'),/at least two thirds/);
  await go('quorum/amendment');
  await page.waitForFunction(()=>view.which===1);
  assert.match(await page.innerText('#text'),/more than two thirds/);
  await go('responses?rule=נמסר');
  assert(await visible('#text'));
  // This edition fixes the parties in the vocabulary. The conduct
  // relation has no actor field for an event sentence to recover.
  assert.doesNotMatch(await page.innerText('#text'),/המקבל התנהג בצורה מחפירה/);
  assert.match(await page.innerText('#text'),/ההתנהגות של המקבל/);
  const [handoverId,dueId,beforeId]=await page.evaluate(()=>
    ['נמסר','due','clock.before'].map(name=>headOf(view.e,'he',name).origin));
  assert.match(await page.innerText('#text'),/בהתחייבות זו הבטיח הנותן/);
  assert(await page.locator('.pair[data-origin="'+handoverId+'"]').evaluate(el=>{
    const r=el.getBoundingClientRect();
    return r.top>=0&&r.bottom<=innerHeight;
  }));
  await page.goto(url+'#responses');
  await page.waitForFunction(()=>view.ref===null&&!view.showText);
  await click('#readSource');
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
  assert(await visible('#supplement .pair>[lang=he] .jump'));
  assert.equal(await page.evaluate(()=>view.ref),dueId);
  await click('#back');
  assert(await visible('#passages'));
  await click('#readModel');
  await click('#definitions');
  const handoverBody='#supplement [data-key='+handoverId+'] .pair>[lang=he] ';
  await click('#definitionList button[data-key='+handoverId+']');
  assert(await visible(handoverBody+'.assumptionLinks button'));
  await click(handoverBody+'.assumptionLinks button');
  assert(await visible('.pair[data-kind=assume]>[lang=he] .jump'));
  await click('#back');
  await click('#insight');
  assert(!await visible(handoverBody+'.assumptionLinks button'));
  assert(await visible(handoverBody+'.substitution'));
  assert.match(await page.locator(handoverBody+'.substitution').last().innerText(),/הנותן מסר למקבל המיועד את המתנה/);
  await click('#refIndex');
  await click('#definitionList button[data-key='+dueId+']');
  await page.locator('#supplement [data-key='+dueId+'] .clause[lang=he] .rule').first().click({modifiers:['Control']});
  assert(await visible('#supplement [data-key='+beforeId+']'));
  assert(!await visible('#reader.inspecting'));
  await click('#back');
  assert(await visible('#supplement [data-key='+dueId+']'));
  await click('#closeReference');
  assert(!await visible('#reference'));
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
      roleNames({...e,en:weaker},forms,'en').size,roleNames({en:[]},forms,'en').size];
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
  // A preset reading belongs to the example. Named readings, including
  // opening both, can travel with questions. Private edits cannot.
  const floors=['floor_reversal(attempt)','comparable(attempt)'];
  await go('sentencing?ask='+floors.join('&ask='));
  await page.waitForSelector('.qJoint tbody button');
  assert.equal(await page.innerText('.qContext span'),'נתוני הדוגמה');
  assert.deepEqual(await answersTogether(),['כןכן+']);
  await click('.qJoint li button[aria-label]');
  assert.deepEqual(await page.evaluate(()=>routeParts().params.getAll('ask')),floors.slice(1));
  await go('sentencing?ask='+floors.join('&ask='));
  const switchReading=async(id,rows)=>{
    await click('#tabs button[data-tab=lab]');
    await page.selectOption('#explorer select[aria-label^="Which minimum"]',id);
    await click('#tabs button[data-tab=quick]');
    assert.equal(await page.evaluate(()=>routeParts().params.get('reading.reference-minimum')),id);
    assert.deepEqual(await page.evaluate(()=>routeParts().params.getAll('ask')),floors);
    assert.deepEqual(await answersTogether(),rows);
    await page.reload();
    await page.waitForSelector('.qJoint tbody button');
    assert.deepEqual(await answersTogether(),rows);
  };
  await switchReading('attempt',['לאכן+']);
  await switchReading('',['לאכן+','כןכן+']);
  await click('#tabs button[data-tab=lab]');
  await click('.exp-drawers summary');
  await click('.exp-drawer input[type=checkbox]');
  await click('#tabs button[data-tab=quick]');
  assert.equal(await page.innerText('.qContext span'),'נתונים ששונו');
  assert.equal(await page.evaluate(()=>location.hash),'#sentencing');
  await page.keyboard.press('Escape');
  await go('ledger?ask=payable(rent,5)');
  await page.waitForSelector('.verdict');
  assert.equal(await page.textContent('.verdict'),'Yes');
  await click('.qReasons button');
  assert(await visible('.jump'));
  await click('#back');
  assert(await visible('.question'));
  await page.keyboard.press('Escape');
  await go('gift');
  assert(await visible('#text'));
  assert.deepEqual(await citationMap(),[['r2','2'],['r0','3'],['r3','5(א)'],['r7.c0','5(ב)'],
    ['r7.c1','5(ג)'],['r7.c2','5(ג)'],['r1','6']]);
  assert.equal(await page.locator('#text .locator button:enabled').count(),0);
  assert.match(await page.innerText('#text'),/הבעלות בדבר המתנה עוברת מהנותן למקבל/);
  assert.match(await page.innerText('#text'),/המקבל התנהג בצורה מחפירה כלפי הנותן או כלפי בן משפחתו של הנותן, והתנהגות זו הצדיקה חזרה מההתחייבות/);
  assert.match(await page.innerText('#text'),/בהסתמך על התחייבות זו וכן הנותן לא ויתר בכתב על רשותו לחזור בו מההתחייבות/);
  assert.match(await page.innerText('#text'),/הצדיקה חזרה מהתחייבות זו/);
  const ordinary=page.locator('#text .clause[lang=he]').filter({hasText:'בהסתמך'});
  await click('#insight');
  const conduct=page.locator('#text [data-origin="r7.c1"]');
  await conduct.locator('.locator button').click();
  assert(await page.evaluate(()=>view.showText&&document.activeElement===
    byId('passages').children[4].querySelectorAll('.body>p')[2]));
  assert.match(await page.evaluate(()=>document.activeElement.innerText),/^\(ג\)/);
  await click('#readModel');
  await conduct.locator('[lang=he] .word').filter({hasText:'התנהג בצורה'}).click();
  assert.equal(await page.innerText('#code'),'התנהגות_מחפירה(donor, donee, ה, מ)');
  // Inspect the visual order, since DOM text also passed with the last
  // two Hebrew argument names displayed in reverse order.
  const argumentOrder=async(selector,expected)=>{
    const order=await page.locator(selector).evaluateAll(list=>
      list.map(w=>[w.textContent,w.getBoundingClientRect().left,w.getBoundingClientRect().top]));
    assert.deepEqual(order.map(([s])=>s),expected);
    const [,x,y]=order.at(-2),[,u,v]=order.at(-1);
    assert(y<v || y===v && x<u);
  };
  await argumentOrder('#code > bdi',['התנהגות_מחפירה','donor','donee','ה','מ']);
  assert.equal(await page.locator('#slots >div').count(),4);
  assert.match(await page.innerText('#slots'),/מ:מעשה/);
  assert.match(await page.innerText('#wording'),/views\/gift.forms.json/);
  await page.keyboard.press('Escape');
  await conduct.locator('[lang=he] .word').filter({hasText:'התנהגות זו'}).click();
  assert.equal(await page.innerText('#code'),'מ:מעשה');
  assert.match(await page.innerText('#wording button'),/התנהג בצורה מחפירה/);
  await page.keyboard.press('Escape');
  await ordinary.locator('[data-kind=rule]').filter({hasText:'ויתר'}).click();
  await argumentOrder('#relationships code .relSlot',['donor','donee','ס','ה']);
  await click('.relTools [aria-expanded]');
  await argumentOrder('.relRoute li button > bdi',['כולל_ויתור','donor','donee','ס','ה']);
  await page.keyboard.press('Escape');
  for(const [word,code] of [['המקבל','donee:Person'],['הנותן','donor:Person'],['התחייבות זו','ה:הבטחה']]){
    await ordinary.locator('[data-kind=role]').filter({hasText:word}).click();
    assert.equal(await page.innerText('#code'),code);
    if(word==='התחייבות זו'){
      assert.match(await page.innerText('#wording'),/views\/gift.forms.json/);
      assert.match(await page.innerText('#wording'),/ההתחייבות/);
      assert.match(await page.innerText('#wording button'),/אזכור קודם/);
      assert.equal(await ordinary.locator('[data-kind=role]').evaluateAll(elements=>
        new Set(elements.map(el=>el.word.part).filter(p=>p.code==='ה:הבטחה').map(p=>p.target)).size),1);
    }
    await page.keyboard.press('Escape');
  }
  await click('#options');
  await click('#shortRoles');
  await page.keyboard.press('Escape');
  assert.match(await ordinary.innerText(),/בהסתמך על ההתחייבות/);
  assert.doesNotMatch(await conduct.innerText(),/התנהג בצורה מחפירה/);
  await click('#options');
  await click('#shortRoles');
  await page.keyboard.press('Escape');
  await page.selectOption('#language','en');
  assert.match(await page.innerText('#text'),/in reliance on that undertaking/);
  assert.match(await conduct.innerText(),/the recipient behaved disgracefully toward the donor or toward a member of the donor’s family, and that conduct justified/);
  assert.equal(await conduct.locator('.locator').innerText(),'5(c)');
  await page.selectOption('#language','he');
  const disjunction='#text [lang=he] [data-kind=or]';
  await click(disjunction);
  assert.equal(await page.innerText('#code'),'(כלפי_הנותן(donor, donee, מ) or כלפי_בן_משפחה(donor, donee, מ))');
  const id=await page.getAttribute(disjunction,'data-node');
  await click('#text [lang=he] [data-node="'+id+'.r"]');
  assert.equal(await page.innerText('#code'),'כלפי_בן_משפחה(donor, donee, מ)');
  assert.equal(await page.locator('#slots .inherited').count(),2);
  assert.match(await page.innerText('#slots'),/מאותו אירוע/);
  assert.match(await page.innerText('#slots'),/donor:Person/);
  await click('#jump');
  assert.match(await page.innerText('#supplement'),/כוונה כלפי אדם וכן אדם זה הוא בן משפחתו/);
  const individual=page.locator('#supplement [lang=he] [data-kind=role]:visible').filter({hasText:'אדם זה'});
  await individual.click();
  assert.equal(await page.innerText('#code'),'relative:Person');
  await click('#wording button');
  assert.equal(await page.locator('#supplement [lang=he] .jump:visible').first().innerText(),'אדם');
  await page.keyboard.press('Escape');
  await page.keyboard.press('Escape');
  await page.keyboard.press('Escape');
  await go('gift?rule=תועדה');
  await page.waitForFunction(()=>view.ref===headOf(view.e,'he','תועדה').origin);
  assert.match(await page.innerText('#supplement'),/מסמך שנערך בכתב מעגן את ההתחייבות\./);
  if(await page.getAttribute('#insight','aria-pressed')==='false')await click('#insight');
  await page.locator('#supplement [data-kind=input]:visible').filter({hasText:'מעגן'}).click();
  assert.equal(await page.innerText('#code'),'מעגן(donor, donee, ס, ה)');
  assert.equal(await page.locator('#slots .inherited').count(),3);
  const recordSlots=await page.innerText('#slots');
  assert.equal(recordSlots.match(/מהמסקנה/g)?.length,2);
  assert.match(recordSlots,/מהנושא המשותף/);
  assert.match(recordSlots,/ה:הבטחה/);
  await page.keyboard.press('Escape');
  await go('gift?ask=טעונה_מסמך(Ari,Noa,שנייה,מלגה)&ask=מקיימת_דרישת_כתב(Ari,Noa,ראשונה,מלגה)&ask=מקיימת_דרישת_כתב(Ari,Noa,שנייה,מלגה)');
  await page.waitForSelector('.qJoint tbody button');
  assert.deepEqual(await answersTogether(),['כןכןלא+']);
  await page.keyboard.press('Escape');
  await go('writing');
  const forms=await page.innerText('#text');
  assert.doesNotMatch(forms,/אם הסעיף|ייקבע כך/);
  assert.equal(forms.match(/5\(א\)/g)?.length,1);
  assert.match(forms,/סעיף 5\(א\) לחוק המתנה\s+התחייבות לתת מתנה בעתיד טעונה מסמך בכתב\./);
  assert.match(forms,/ויתור הנותן על רשותו לחזור בו מהתחייבות לתת מתנה בעתיד טעון כתב\./);
  assert.match(forms,/סעיף 8 לחוק המקרקעין\s+התחייבות לעשות עסקה במקרקעין טעונה מסמך בכתב\./);
  assert.match(forms,/סעיף 6 לחוק המתנה/);
  assert.deepEqual(await page.evaluate(()=>view.book.document.sections.map(s=>s.number)),['5','6','8']);
  if(await page.getAttribute('#insight','aria-pressed')==='false')await click('#insight');
  const terms=page.locator('#text [lang=he] .word');
  await terms.filter({hasText:'טעונה'}).first().click();
  assert.equal(await page.innerText('#code'),'requires(basis, matter, form)');
  assert.match(await page.innerText('#slots'),/@gift[\s\S]*matter:עסקה[\s\S]*@written_document/);
  assert.equal(await page.locator('#text [lang=he] .word[data-linked-slot]').count(),3);
  assert.match(await page.innerText('#wording'),/הסעיף/);
  await page.keyboard.press('Escape');
  await terms.filter({hasText:'התחייבות לתת'}).first().click();
  assert.equal(await page.innerText('#code'),'future_gift(matter)');
  assert.match(await page.innerText('#slots'),/matter:עסקה/);
  await page.keyboard.press('Escape');
  await click('#insight');
  await page.selectOption('#language','en');
  assert.match(await page.innerText('#text'),/A waiver of the donor’s right to withdraw from an undertaking to make a gift in the future must be in writing\./);
  assert(await page.evaluate(()=>{
    const e=view.e,id=headOf(e,'en','requires').origin;
    const projected=blocks=>valueClauses(blocks,'en',e).filter(b=>b.origin===id||b.origin.startsWith(id+'.'));
    const [heading,,waiver]=projected(e.en);
    const right=waiver.origin+'.body.r';
    if(!heading.valueHead||!waiver.parts.at(-2).covers?.includes(right)||
      !waiver.parts.at(-2).covers.includes(right+'.1'))return false;
    for(const change of [f=>delete f.predications.requires.frames.waiver,
        f=>f.predications.requires.subject='form',f=>f.classifiers.pop()]){
      const el=structuredClone(e);
      change(el.forms.en);
      if(ruleWords.composeProvisions(aligned.en,el.en,el,'en',{shorten:true}).some(b=>b.attached))return false;
    }
    const wrong=structuredClone(displayed.en.blocks);
    const assertion=wrong.find(b=>b.origin===waiver.origin).parts.find(p=>p.resultSlots);
    assertion.resultSlots.reverse();
    try{ruleWords.checkedLayout(aligned.en,wrong);return false}
    catch(error){if(!error.message.startsWith('Invalid conclusion'))return false}
    // The named result must be assigned, have the right sort and be
    // unambiguous. Fall back on the whole definition if one case fails.
    for(const [suffix,patch] of [['l.l.2',{code:'@gift'}],['r',{kind:'different'}],
                               ['r.2',{target:'type.Basis'}],['r.1',{target:id+'.head.1'}]]){
      const blocks=structuredClone(e.en);
      const parts=blocks.find(b=>b.origin===waiver.origin).parts;
      Object.assign(parts.find(p=>p.node===waiver.origin+'.body.'+suffix),patch);
      if(projected(blocks).some(b=>b.valueHead||b.parts.some(p=>p.expanded)))return false;
    }
    return true;
  }));
  await page.selectOption('#language','he');
  await go('writing?rule=expresses');
  await page.waitForFunction(()=>view.ref===headOf(view.e,'he','expresses').origin);
  assert.doesNotMatch(await page.innerText('#supplement'),/הסעיף הוא סעיף|עבור בחירה/);
  assert.match(await page.innerText('#supplement'),/סעיף 5\(א\) לחוק המתנה\s+האמירה מפרטת/);
  await page.keyboard.press('Escape');
  await go('writing?rule=form.present');
  await page.waitForFunction(()=>view.ref===headOf(view.e,'he','form.present').origin);
  assert.match(await page.innerText('#supplement'),/מסמך בכתב\s+רשומה מתעדת/);
  await page.keyboard.press('Escape');
  await go('writing?rule=form.records');
  await page.waitForFunction(()=>view.ref===headOf(view.e,'he','form.records').origin);
  assert.match(await page.innerText('#supplement'),/הרשומה כוללת אמירה וכן אמירה זו מבטאת בכתב/);
  await page.keyboard.press('Escape');
  await go('writing?ask=form.met(gift,first,written_document)&ask=form.met(land,first,written_document)&ask=common_record(first)');
  await page.waitForSelector('.qJoint tbody button');
  assert.deepEqual(await answersTogether(),['כןכןלא+','כןכןכן+']);
  await page.keyboard.press('Escape');
  await go('writing?ask=requires(gift,second,written_document)&ask=form.present(gift,second,writing)&ask=form.met(gift,second,written_document)');
  await page.waitForSelector('.qJoint tbody button');
  assert.deepEqual(await answersTogether(),['כןכןלא+']);
  await page.keyboard.press('Escape');
  await go('writing?ask=form.met(waiver,first,writing)&ask=form.records(waiver,packet,first)');
  await page.waitForSelector('.qJoint tbody button');
  assert.deepEqual(await answersTogether(),['לאלא+','כןלא+','כןכן+']);
  await page.keyboard.press('Escape');
  await go('gift');
  await click('#definitions');
  await page.emulateMedia({media:'print'});
  assert(!await visible('header'));
  assert(!await visible('#reference'));
  assert(await visible('#text'));
  await page.emulateMedia({media:'screen'});
  for(const width of [320,390,415,661,720,885,1040,1150]){
    await page.setViewportSize({width,height:744});
    for(const book of ['charges','gift','writing','sentencing','survival','review']){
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
  console.log('Checked region filters, projection safeguards, navigation, query controls, print and responsive layout.');
}
(async()=>{
  const browser=await chromium.launch({executablePath:process.env.CHROMIUM||undefined});
  try{await run(browser)}finally{await browser.close()}
})().catch(err=>{console.error(err);process.exitCode=1});
