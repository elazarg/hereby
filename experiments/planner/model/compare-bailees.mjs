#!/usr/bin/env node
// The same question for the Bailees Law: does the copy decide the cases
// that the published rules can describe, and which can they not?
//   compare-bailees.mjs [JOURNAL]
import assert from 'node:assert/strict';
import {root,structure,solver} from './solve.mjs';
const [journal]=process.argv.slice(2),copy=structure(root+'experiments/planner/model/bailees.law');
const small={אדם:['keeper','owner','other'],נכס:['thing'],נזק:['loss'],פעולה:['act'],הוצאה:['cost'],פיצוי:['award'],חוב:['debt']};

// One person keeps two things for two owners, one of them for pay.
{
  const ask=solver(copy,new Set(['book','car'].flatMap((x,i)=>['מחזיק_כדין(keeper,'+x+')','מחזיק_בשביל(keeper,'+x+',owner'+i+')','אבדן_או_נזק('+x+'-loss,'+x+')']).concat('תמורה(keeper,car)','יכול_היה_למנוע(keeper,car-loss)','יכול_היה_למנוע(keeper,book-loss)')),
    {...small,אדם:['keeper','owner0','owner1'],נכס:['book','car'],נזק:['book-loss','car-loss']});
  const owed=(o,l)=>ask('זכאי_לפיצויים',o,'keeper',l);
  assert.deepEqual([owed('owner0','book-loss'),owed('owner1','car-loss'),owed('owner0','car-loss'),owed('owner1','book-loss')],[false,true,false,false]);
  console.log('ok  a keeper answers for each thing by the terms on which it is kept, and to its own owner');
}
// Giving the thing back is not handing it over to somebody else, and an
// owner pays only for an action that the keeper took.
{
  const base=['מחזיק_כדין(keeper,thing)','מחזיק_בשביל(keeper,thing,owner)','לשמירה_אישית(keeper,thing)','תמורה(keeper,thing)','הוצאה_עקב_שמירה(cost,keeper,thing)','דחופה(act)','בלתי_צפויה(act)','דרושה_למניעת_נזק(act,thing)','עקב_פעולה(cost,act)'];
  const ask=(more,...q)=>solver(copy,new Set([...base,...more]),small)(...q);
  assert.deepEqual(['owner','other'].map(a=>ask(['מסר(keeper,thing,'+a+')'],'אחראי_כשואל','keeper','thing')),[false,true]);
  assert.deepEqual([[],['ביצע(other,act)'],['ביצע(keeper,act)']].map(m=>ask(m,'חייב_לשפות','owner','keeper','cost')),[false,false,true]);
  console.log('ok  the owner is not another person, and a keeper is repaid only for its own action');
}
if(journal) {
  const old=structure(journal+'/חוק-השומרים/rules.law');
  // Each flag is a fact of the published rules and its counterpart. "!"
  // marks a fact that the copy states the other way round.
  const always=[['אבדן_או_נזק','אבדן_או_נזק(loss,thing)'],['מוחזק_בשבילו','מחזיק_בשביל(keeper,thing,owner)']];
  const kinds=[['החזקה_כדין','מחזיק_כדין(keeper,thing)'],['מכוח_בעלות','מכוח_בעלות(keeper,thing)'],['דין_מיוחד','דין_מיוחד(keeper,thing)'],['כוונה_אחרת_בהסכם','כוונה_אחרת(keeper,thing)'],['שימוש_או_הנאה_בלי_תמורה','שימוש_בלי_תמורה(keeper,thing)'],['תמורה_לשמירה','תמורה(keeper,thing)'],['טובת_הנאה','טובת_הנאה(keeper,thing)']];
  const costs=[['הוצאה_סבירה_עקב_שמירה','הוצאה_עקב_שמירה(cost,keeper,thing)'],['מחזיק_בטוחה','מחזיק_כבטוחה(keeper,thing)'],['פעולה_דחופה','דחופה(act)'],['בלתי_צפויה','בלתי_צפויה(act)'],['דרושה_באופן_סביר_למניעה','דרושה_למניעת_נזק(act,thing)'],['הוצאה_עקב_הפעולה','עקב_פעולה(cost,act)','ביצע(keeper,act)'],['חוב_שמירה','חייב_עקב_שמירה(owner,keeper,debt,thing)']];
  const harm=[['התחייב_לשמור_אישית','לשמירה_אישית(keeper,thing)'],['מסר_לאחר','מסר(keeper,thing,other)'],['הורשה_למסור','הורשה_למסור(keeper,thing,other)'],['בגבול_אחריות_מחזיק_שלא_כדין','גם_מחזיק_שלא_כדין(loss,thing)'],['נגרם_ברשלנותו','ברשלנות(loss,keeper)'],['מטרה_טפלה','שמירה_טפלה(keeper,thing)'],['לא_היה_עליו_לחזות','!היה_עליו_לחזות(keeper,loss)'],['לא_יכול_למנוע','!יכול_היה_למנוע(keeper,loss)'],
    ['ידע_על_סכנה','נודע(keeper,loss)'],['איחר_להודיע','!הודיע_בזמן(keeper,owner,loss)'],['לא_נקט_אמצעים_סבירים_להודיע','!נקט_אמצעים(keeper,owner,loss)'],['הודעה_היתה_מונעת_נזק','יכול_למנוע_אילו_ידע(owner,loss)'],['שימוש_רגיל_לפי_התנאים','משימוש_רגיל(loss,thing,keeper)'],['זכות_שיפוי_או_פיצוי_מצד_שלישי','זכות_כלפי(keeper,award,other,loss)']];
  // Wear and an old defect stand beside ordinary use, so they are tried
  // with fewer combinations.
  const also=[['בלאי_טבעי','מבלאי(loss,thing)'],['מום_בתחילה','ממום_קודם(loss,thing,keeper)']];
  // The copy assumes that whoever gave notice took steps to do so. The
  // published rules do not, so these records are compared and counted apart.
  let n=0,yes=0,refused=0;
  const compare=(flags,on,pairs)=>{
    const a=solver(old,new Set([...always,...flags.filter((_,i)=>on(i))].map(([f])=>f+'(m)').concat('תחילת_השמירה(m,19680101)')),{מקרה:['m'],תאריך:['19680101']});
    const b=solver(copy,new Set([...always.map(f=>f[1]),...harm.filter(f=>f[1][0]==='!'&&!flags.includes(f)).map(f=>f[1].slice(1)),...flags.flatMap(([,...fs],i)=>fs.flatMap(f=>f[0]==='!'?on(i)?[]:[f.slice(1)]:on(i)?[f]:[]))]),small);
    const state=f=>{const i=flags.findIndex(g=>g[0]===f);return i>=0&&on(i)},out=!state('איחר_להודיע')&&state('לא_נקט_אמצעים_סבירים_להודיע');
    for(const [x,y,...args] of pairs){n++;refused+=out;const v=a(x,'m');yes+=v;assert.equal(b(y,...args),v,y+' · '+flags.filter((_,i)=>on(i)).map(f=>f[0]))}
  };
  const every=(flags,pairs,fixed=[])=>{for(let bits=0;bits<1<<flags.length;bits++)compare([...flags,...fixed],i=>i>=flags.length||!!(bits>>i&1),pairs)};
  every([...kinds,...costs],[...['שומר','שואל','שומר_שכר','שומר_חנם'].map(f=>[f,f,'keeper','thing']),['רשאי_לפעול','רשאי_לפעול','keeper','act','thing'],['חייב_בעלים_לשפות','חייב_לשפות','owner','keeper','cost'],['עכבון','עכבון','keeper','thing','debt']]);
  const liability=[['אחראי','אחראי','keeper','owner','loss'],['זכאות_לפיצויי_הפרה','זכאי_לפיצויים','owner','keeper','loss'],['תביעה_מתוך_שיפוי','רשאי_לתבוע','owner','keeper','loss','award']];
  // One keeper of each kind, and somebody who is no keeper.
  for(const kind of [[],[kinds[0]],[kinds[0],kinds[5]],[kinds[0],kinds[4]]]) {
    every(harm,liability,kind);
    every([...also,harm[4],harm[7],harm[3],harm[13]],liability,kind);
  }
  console.log('ok  the copy and the published rules agree on '+n+' answers, '+yes+' of them yes. '+refused+' are about records that the copy now refuses');
}
