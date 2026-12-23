#!/usr/bin/env node
// Does the experimental copy decide the cases that the published rules
// can describe, and does it tell apart the ones they cannot?
//   compare.mjs [JOURNAL]
import assert from 'node:assert/strict';
import {root,structure,solver} from './solve.mjs';
const [journal]=process.argv.slice(2);
const copy=structure(root+'experiments/planner/model/used-car.law'),before='20081205',after='20081206',[repair,creation,receipt]=['20070101','20070201','20070301'];
const domain={אדם:['buyer','garage','insurer'],רכב:['car'],מידע:['work','payment'],תאריך:[repair,creation,receipt,before,after],שנים:['7'],תשלום:['fee']};

// A garage and an insurer are both involved, and each holds its own item.
{
  const ask=solver(copy,new Set(['נרשם_לפי_פקודת_התעבורה(car)','ניתן_רישיון_רכב(car)','רכש(buyer,car)','מוסך(garage)','תוקן_או_טופל(car,garage,'+repair+')','מבטח_לפי_חוק_הפיקוח(insurer)','ביטח(insurer,car)',
    'על_תיקון_או_טיפול(work,car)','סכום_תגמולים(payment,car)','מחזיק(garage,work)','מחזיק(insurer,payment)','מחזיק(insurer,work)']),domain);
  const owed=(i,h,d=after)=>ask('זכאי_לקבל','buyer',i,h,d);
  assert.deepEqual([owed('work','garage'),owed('payment','insurer'),owed('payment','garage'),owed('work','insurer'),owed('work','garage',before)],[true,true,false,false,false]);
  assert.equal(ask('חייב_לשמור','garage','work','7',repair,after),true);assert.equal(ask('חייב_לשמור','insurer','work','7',repair,after),false);
  console.log('ok  each holder owes what it holds of its own kind of information');
}
if(journal) {
  const old=structure(journal+'/חוק-מכירת-רכב-משומש-זכאות-למידע-וגילוי-נאות/rules.law');
  // One case of the published rules is one buyer, car, body and item.
  const flags=['רישום_לפי_פקודת_התעבורה','ניתן_רישיון_רכב','מוסך_שתיקן_או_טיפל','מבטח_לפי_חוק_הפיקוח','ביטח_את_הרכב','מידע_על_תיקון_או_טיפול','מידע_על_מצב_ותקינות','סכום_תגמולי_הביטוח','פירוט_סוג_הנזק_או_ירידת_הערך','רכש','מידע_בידי_הגורם','הוצאות_מסירה','בתוך_שבע_שנים_מהטיפול_או_התיקון','בתוך_שבע_שנים_מיצירת_המבטח','בתוך_שבע_שנים_מקבלת_מידע'];
  const facts=[['נרשם_לפי_פקודת_התעבורה(car)'],['ניתן_רישיון_רכב(car)'],['מוסך(body)','תוקן_או_טופל(car,body,'+repair+')'],['מבטח_לפי_חוק_הפיקוח(body)'],['ביטח(body,car)'],['על_תיקון_או_טיפול(item,car)'],['מעיד_על_מצב(item,car)'],['סכום_תגמולים(item,car)'],['פירוט_נזק_או_ירידת_ערך(item,car)'],['רכש(buyer,car)'],['מחזיק(body,item)'],['בעד_הוצאות_מסירה(fee,item)'],[],['נוצר(item,body,'+creation+')'],['הגיע(item,body,'+receipt+')']];
  const small={...domain,אדם:['buyer','body'],מידע:['item'],מקרה:['m']};let n=0,yes=0;
  for(let bits=0;bits<1<<flags.length;bits++)for(const day of [before,after]) {
    const on=i=>!!(bits>>i&1),a=solver(old,new Set([...flags.flatMap((f,i)=>on(i)?[f+'(m)']:[]),'מועד_הבדיקה(m,'+day+')']),{...small,תאריך:[before,after]}),b=solver(copy,new Set(facts.flatMap((f,i)=>on(i)?f:[])),small);
    const running={[repair]:on(12),[creation]:on(13),[receipt]:on(14)},keep=Object.keys(running).some(e=>running[e]&&b('חייב_לשמור','body','item','7',e,day));
    const pairs=[[a('זכאי_למידע','m'),b('זכאי_לקבל','buyer','item','body',day)],[a('גביית_הוצאות_מותרת','m'),b('רשאי_לגבות','body','buyer','fee',day)],[a('שמירה_במוסך','m')||a('שמירה_אצל_מבטח','m'),keep]];
    for(const [i,[x,y]] of pairs.entries()){n++;yes+=x;assert.equal(x,y,['entitled','charge','keep'][i]+' '+flags.filter((_,i)=>on(i)).join()+' '+day)}
  }
  console.log('ok  the copy and the published rules agree on '+n+' answers, '+yes+' of them yes');
}
