#!/usr/bin/env node
// Do the rules written from the statute say what the published ones say?
//   compare-lost-property.mjs JOURNAL [COUNT] [SEED] [--show]
// The published rules know one find of one thing, and take every period as
// a fact. Random records of that kind are put to both, with dates here.
// What the published rules cannot tell apart is not tried: a second find,
// the owner of the premises who got the thing, and lawful sales.
//
// Two differences are known, and anything else fails:
//   section 8   The published rules note that sections 2 and 6 apply to what
//               an absent person left behind, and then apply neither to it.
//               Here whoever took such a thing has the duties of a finder.
//   section 12  There one fact, “another law has special provisions”, turns
//               off every rule. Here each rule asks about its own subject, and
//               the thing stays the property of an absent person.
import assert from 'node:assert/strict';
import {readdirSync} from 'node:fs';
import {join} from 'node:path';
import {root,structure} from './solve.mjs';
import {tables} from './tables.mjs';
const journal=process.argv[2],count=Number(process.argv[3]??2500);let seed=Number(process.argv[4]??7);
const random=n=>{seed=(seed+0x6D2B79F5)|0;let t=Math.imul(seed^seed>>>15,1|seed);t=t+Math.imul(t^t>>>7,61|t)^t;return ((t^t>>>14)>>>0)%n},pick=xs=>xs[random(xs.length)];
const old=structure(join(journal,readdirSync(journal).find(d=>d==='חוק-השבת-אבידה'),'rules.law')),mine=structure(root+'experiments/planner/model/lost-property.law');
const people=['F','A','P','B','המשטרה','המדינה'],n='thing',tally={},differ={},distinct=new Set(),known={'section 8':0,'section 12':0};
const matters=['השבה','בעלות','מכירה','פדיון','הזנחה'];
for(let i=0;i<count;i++) {
  const k={how:pick(['street','street','premises','left','deposited']),...Object.fromEntries(['movable','lost','seems','owner','small','told','prompt','heard','asked','gave','turned','rules','special','wanted','inn','claimed','vanished','died','heirs','keeper','animal','spoils','notice','changed','demanded'].map(x=>[x,!!random(2)])),holder:pick(['same','gift','sale'])};
  // Most records should get as far as somebody becoming owner.
  if(random(3)){k.movable=k.owner=k.inn=true;k.special=k.rules=k.turned=k.claimed=k.changed=false;k.lost=true}
  const inn=k.how==='left'||k.how==='deposited',finder=inn?'P':'F',start=inn?'20200501':'20200301',told=inn?'20200502':'20200302',end=inn?'20200902':'20200702',later=inn?'20201102':'20200902';
  const become=k.small||!k.told?null:end;
  const new_=[],was=['מועד_הבדיקה('+n+',20200301)'],both=(a,b)=>{new_.push(...[a].flat());was.push(...[b].flat())};
  if(k.movable)both('מיטלטלין('+n+')','הנכס_הוא_מיטלטלין('+n+')');
  both(k.owner?'בעלים_מקורי(A,'+n+')':'זכאי_להחזיק(A,'+n+')',k.owner?'בעלות('+n+',A)':'זכאות_להחזיק('+n+',A)');
  if(!inn){
    if(k.lost)both('אבד('+n+',A)','הנכס_אבד_לבעליו('+n+')');if(k.seems)both('נראה_שיצא_משליטה('+n+',A)','יש_להניח_שהנכס_יצא_משליטת_בעליו('+n+')');
    both(['מצא(F,'+n+',20200301)','נטל(F,'+n+')'],'מצא_ונטל('+n+',F)');
    if(k.how==='premises'){both('מצא_ברשות(F,'+n+',P)','נמצא_ברשות('+n+',P)');if(k.asked)both('דרש(P,'+n+',F,20200310)','דרש_מאדם('+n+',P,F)')}
  } else {
    both('בעל_המוסד(P,inn)','בעל_מקום_ההפקדה_או_ההשארה('+n+',P)');if(k.inn)both('מתאכסנים(inn)','מדובר_במוסד_אירוח_אשפוז_ביקור_או_מקום_דומה('+n+')');
    new_.push((k.how==='left'?'הושאר(':'הופקד_עד(')+n+',inn,20200301)');
    if(k.claimed)new_.push('דרש(A,'+n+',P,20200401)');else was.push((k.how==='left'?'הנכס_הושאר_ולא_נדרש_בחודשיים_מהשארתו(':'הנכס_הופקד_ולא_נדרש_בחודשיים_מתום_ההפקדה(')+n+')');
  }
  if(k.small)both('נראה_שהתייאש(A,'+n+')','ייאוש_מחמת_מיעוט_השווי('+n+')');
  if(k.told){both('הודיע_למשטרה('+finder+','+n+','+told+')','דיווח_למשטרה('+n+','+finder+')');if(k.prompt)both('בהקדם('+finder+','+n+','+told+')','דיווח_בהקדם('+n+','+finder+')')} else if(k.heard)new_.push('נודע_למשטרה('+n+','+told+')');
  if(k.demanded)both('דרש(המשטרה,'+n+','+finder+','+(inn?'20200510':'20200310')+')','דרישת_משטרה('+n+','+finder+')');
  if(k.gave)both('מסר('+finder+','+n+',המשטרה,'+(inn?'20200511':'20200311')+')','מסר_למשטרה('+n+','+finder+')');
  if(k.turned)new_.push('נתגלה(A,'+n+',20200610)');else{was.push('הבעלים_לא_נתגלה_בארבעת_החודשים_מהמציאה('+n+')');if(k.told)was.push('הבעלים_לא_נתגלה_בארבעת_החודשים_מההודעה('+n+')');if(k.told||k.heard)was.push('הבעלים_לא_נתגלה_בארבעת_החודשים_מידיעת_המשטרה('+n+')')}
  // The finder of a trifling thing becomes owner four months after the find.
  const own=k.small?(inn?'20200901':'20200701'):end;
  if(k.wanted)new_.push('דרש('+finder+','+n+',המשטרה,'+(inn?'20200920':'20200720')+')');else was.push('המוצא_לא_דרש_אותה_בחודשיים_מזכייתו('+n+')');
  if(k.rules)both('הוצא_מסעיף_4('+n+')','חל_הסדר_מיוחד_בתקנות('+n+')');
  if(k.special){for(const m of matters)new_.push('דין_מיוחד('+n+','+m+')');was.push('דין_מיוחד('+n+')')}
  // Section 8 is about the owner, and A may be somebody who only had the
  // right to hold the thing.
  if(k.vanished)both('נעלמו_עקבותיו(A)',k.owner?'עקבות_הבעלים_נעלמו('+n+')':[]);if(k.died)both('נפטר(A)',k.owner?'הבעלים_נפטר('+n+')':[]);if(k.heirs)both('יורשיו_אינם_ידועים(A)',k.owner?'היורשים_אינם_ידועים('+n+')':[]);
  if(k.keeper)both(['אפוטרופוס_כללי(B)','קיבל_לידו(B,'+n+')'],'האפוטרופוס_הכללי_או_מוסמך_אחר_קיבל_את_הנכס('+n+')');
  if(k.animal)both('בעל_חיים('+n+')','הנכס_הוא_בעל_חיים('+n+')');if(k.spoils)both('עלול_להתקלקל('+n+')','הנכס_עלול_להתקלקל('+n+')');
  new_.push('מכירה_של(sale,'+n+')','בדרך_סבירה(sale)');if(k.notice)both('הודיע_מראש('+finder+',sale)','הודעת_מכירה_למשטרה_זמן_סביר_מראש('+n+','+finder+')');
  if(k.changed)both('שינוי_של_ממש('+n+',20201215)','חל_שינוי_של_ממש_באבידה('+n+')');
  was.push('טרם_חלפה_שנה_מהזכייה('+n+')');
  const domain={'אדם':people,'נכס':[n],'מוסד':['inn'],'מכירה':['sale'],'עניין':matters,'סכום':['none'],'חודשים':['2','4','12'],'תאריך':['20200301']};
  const first=tables(old,was,{'אדם':people,'נכס':[n],'תאריך':['20200301']}),one=tables(mine,new_,domain),before=inn?'20200512':'20200312',demand=inn?'20200510':'20200310';
  const state=['20200702','20200902','20201102','20200901','20201101','20200701'].some(d=>one.ask('המדינה_זכתה',n,d)),winner=state?'המדינה':finder;
  // Somebody who got the thing from whoever became owner.
  if(k.holder!=='same'){new_.push('רכש_מאת(B,'+n+','+winner+',20201201)');if(k.holder==='sale')new_.push('נתן_תמורה(B,'+n+','+winner+')')}
  was.push(...{same:['המחזיק_הוא_הזוכה('+n+')'],gift:['המחזיק_רכש_מהזוכה_ללא_תמורה('+n+')'],sale:[]}[k.holder]);
  const a=tables(old,was,{'אדם':people,'נכס':[n],'תאריך':['20200301']}),b=tables(mine,new_,domain);
  distinct.add(JSON.stringify(k));
  const absent=!a.ask('אבידה',n)&&b.ask('נכס_של_נעדר',n);
  const same=(name,x,y,why=absent&&'section 8')=>{if(!x&&y&&why){known[why]++;return}tally[name]??=[0,0];tally[name][x?1:0]++;if(x!==y){differ[name]??=[];differ[name].push({k,x,y,new_})}};
  same('must return or notify',a.ask('חייב_להשיב_או_להודיע',n),b.ask('עליו_להשיב',finder,n,'A'));
  same('may hand to the police',a.ask('המוצא_רשאי_למסור_למשטרה',n),b.ask('רשאי_למסור_למשטרה',finder,n,demand));
  same('must hand to the police',a.ask('המוצא_חייב_למסור_למשטרה',n),b.ask('חייב_למסור_למשטרה',finder,n,demand));
  same('must tell the owner of the premises',a.ask('חייב_להודיע_לבעל_הרשות',n),b.ask('חייב_להודיע_לבעל_הרשות','F',n,'P'));
  same('must hand to the owner of the premises',a.ask('חייב_למסור_לבעל_הרשות',n),b.ask('חייב_למסור_לבעל_הרשות','F',n,'P',before));
  same('the finder becomes owner',a.ask('המוצא_זכה_באבידה',n),b.ask('המוצא_זכה',finder,n,own));
  same('the State becomes owner',a.ask('המדינה_זכתה_באבידה',n),state);
  same('the owner may redeem',a.ask('הבעלים_הקודם_זכאי_לפדיון',n),b.ask('זכאי_לפדות','A',n,k.holder==='same'?winner:'B','20210105'));
  same('the finder may sell',a.ask('המוצא_רשאי_למכור',n),b.ask('מכירה_לפי_6','sale',finder,before));
  same('the police may sell',a.ask('המשטרה_רשאית_למכור',n),b.ask('מכירה_לפי_6','sale','המשטרה',before));
  same('the property of an absent person',a.ask('סעיפים_2_ו_6_חלים_בשינויים_המחויבים',n),b.ask('נכס_של_נעדר',n),k.special&&'section 12');
}
for(const [name,[no,yes]] of Object.entries(tally))console.log((differ[name]?'DIFFER ':'  ')+name+' · '+yes+' yes, '+no+' no'+(differ[name]?' · '+differ[name].length+' differ':''));
if(process.argv.includes('--show'))for(const [name,ds] of Object.entries(differ))console.log(name,'published',ds[0].x,'here',ds[0].y,ds[0].new_.join(' '));
for(const [why,times] of Object.entries(known))console.log('  known · '+why+' · '+times+' answers');
if(Object.keys(differ).length)process.exitCode=1;else console.log('ok  the two agree on '+Object.values(tally).flat().reduce((x,y)=>x+y)+' answers, in '+distinct.size+' different records');
