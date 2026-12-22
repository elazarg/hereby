// Grammar by language. Nothing here names a predicate, book or legal
// system. {S} is the subject. A frame that starts with it can share it.
const months={
  en:['January','February','March','April','May','June','July','August','September','October','November','December'],
  he:['בינואר','בפברואר','במרץ','באפריל','במאי','ביוני','ביולי','באוגוסט','בספטמבר','באוקטובר','בנובמבר','בדצמבר'],
  de:['Januar','Februar','März','April','Mai','Juni','Juli','August','September','Oktober','November','Dezember']};
const date=(language,middle)=>v=>/^\d{8}$/.test(v)&&Number(v.slice(4,6))<=12&&Number(v.slice(4,6))>0?
  Number(v.slice(6))+middle+months[language][Number(v.slice(4,6))-1]+' '+v.slice(0,4):null;
const same=x=>[x,x];
const by=(g,m,f,n=m)=>g==='f'?f:g==='n'?n:m;

const nth=i=>['first','second','third','fourth','fifth','sixth','seventh','eighth'][i]??(i+1)+(['th','st','nd','rd'][Math.floor((i+1)%100/10)===1?0:(i+1)%10]??'th');
export const english={
  // A term is written once. Its definition and its uses are built from it.
  define:{statute:'“{t}” means ',ours:'in these rules, “{t}” means ',name:s=>s.replace(/^(?:an?|the) /u,''),rel:g=>g==='p'?'who ':'that ',and:' and ',or:' or ',which:g=>g==='p'?' for whom ':' for which ',are:'{x} are:'},
  // "From the date if he bought it on the date": the date on which he did.
  dating:{on:' on {k}',which:()=>' on which '},
  isa:(t)=>['is '+t,'is not '+t],allmet:x=>[x+' are met',x+' are not all met'],
  // What one statement of a shared condition says about the rules it governs.
  assume:{open:'Assumption of these rules: ',mute:'Assumption {n} of these rules has no words here.',holds:['the facts are possible','the facts are not possible']},
  govern:{to:' to ',and:' and ',then:['Only then does rule {n} apply.','Only then do rules {n} apply.'],when:['Rule {n} applies only if ','Rules {n} apply only if ']},
  which:', which ',
  range:{'≥':'at least {b}','≤':'at most {b}','>':'more than {b}','<':'less than {b}'},
  when:{'≥':'{b} or later','≤':'{b} or earlier','>':'{a} after {b}','<':'{a} before {b}'},
  letters:'ABCDEFGH',where:', where:',stands:' is ',applies:['on the ground “{n}” alone, the rule supports this: ','on the ground “{n}” alone, the rule does not support this: '],
  total:{count:'the number of different cases of {bare} such that ',size:'the total number of different cases of {bare}',each:'the sum of every different {bare} such that ',sum:'the sum of {v}, counted once for every different combination of ',over:' such that '},
  across:{lead:['in every version of the facts allowed here, the last item holds:','not in every version of the facts allowed here does the last item hold:','in at least one version of the facts allowed here, the last item holds:','in no version of the facts allowed here does the last item hold:'],
    open:'every answer that is still open may change',these:'only the answers to these may change:',match:'these answers must match:',here:'the answer here to this: ',there:' – equals the answer there to this: ',claim:'the claim is that '},
  bare:s=>s.replace(/^an? /u,''),
  date:date('en',' '),group:',',
  // Positive, then negative. "No duty" would claim more than a rule
  // whose conditions fail can establish, so name the source.
  frames:{
    obligation:()=>['{S} must {to}','there is no duty under this rule for {S} to {to}'],
    prohibition:()=>['{S} must not {to}','this rule does not forbid {S} to {to}'],
    permission:()=>['{S} may {to}','this rule does not permit {S} to {to}'],
    power:()=>['{S} has power to {to}','{S} has no power under this rule to {to}'],
    entitlement:()=>['{S} is entitled to {to}','{S} is not entitled under this rule to {to}'],
    classification:()=>['{S} counts as {as}','{S} does not count as {as}']},
  compare:{'≥':'{a} is at least {b}','≤':'{a} is at most {b}','>':'{a} is more than {b}','<':'{a} is less than {b}','=':'{a} equals {b}','≠':'{a} does not equal {b}'},
  dated:{'≥':'{a} is {b} or later','≤':'{a} is {b} or earlier','>':'{a} is after {b}','<':'{a} is before {b}','=':'{a} is {b}','≠':'{a} is not {b}'},
  between:'{a} is between {b} and {c} inclusive',is:'{a} is {b}',isnt:'{a} is not {b}',oneof:'{a} is one of these: {b}',clip:'',regarding:'as regards {x}, ',matter:'As regards {x}: ',again:{m:'possibly the same one'},guard:['This rule decides only cases in which ','. Any other case needs an answer from elsewhere.'],never:' in no case under this rule.',sum:'the sum of ',false:'it is not the case that ',
  and:' and ',or:' or ',comma:', ',unless:', unless ',then:['if ',', then '],
  all:'all of these hold:',any:'at least one of these holds:',none:'none of these holds:',notall:'not all of these hold:',
  some:'there is {a} such that ',no:'there is no {bare} such that ',every:'for every {bare} it holds that ',notevery:'it is not true for every {bare} that ',everychoice:'for every choice of {a} it holds that ',noteverychoice:'it is not true for every choice of {a} that ',single:'there is {test} {bare} such that ',many:'{test} different cases of {bare} are such that ',
  numbers:{'≥':'at least {n}','≤':'at most {n}','>':'more than {n}','<':'fewer than {n}','=':'exactly {n}'},
  quotes:['“','”'],if:' if ',cases:' in any of these cases:',fallback:['the condition “{n}” is met','the condition “{n}” is not met',' for '],
  label:(noun,i)=>'the '+nth(i)+' '+noun.bare,
  introduce:(noun,i)=>'a '+nth(i)+' '+noun.bare,
  noun:sort=>({the:'the “'+sort+'”',a:'a “'+sort+'”',bare:'“'+sort+'”'}),
  join:s=>s,start:s=>s[0].toUpperCase()+s.slice(1),order:s=>s
};
const ordinals=[['הראשון','הראשונה'],['השני','השנייה'],['השלישי','השלישית'],['הרביעי','הרביעית'],['החמישי','החמישית'],['השישי','השישית'],['השביעי','השביעית'],['השמיני','השמינית']];
export const hebrew={
  define:{statute:'״{t}״ – ',ours:'בכללים אלה, ״{t}״ – ',name:s=>s,rel:'ש',and:' ו',or:' או ',which:g=>g==='f'?' שלגביה מתקיים: ':' שלגביו מתקיים: ',are:'{x} הם:'},
  // The object marker stands only before something definite. After a
  // prefix that swallows the article, "in a" and "in the" look alike.
  indefinite:(f,k,gender,sure)=>sure?f.replace(new RegExp('את (?=\\{'+k+'[:}])'),''):f.replace(new RegExp('את (?=\\{'+k+'[:}])'),'').replace(new RegExp('(?<=(?:^|\\s)[ו]?[בכל]־)(\\{'+k+'(?::\\w+)?\\})'),'$1 '+by(gender,'כלשהו','כלשהי')),
  dating:{on:' ב־{k}',which:g=>by(g,' שבו ',' שבה ')},
  isa:(t,g)=>[by(g,'הוא ','היא ')+t,by(g,'אינו ','אינה ')+t],allmet:x=>[x+' התקיימו','לא כל '+x+' התקיימו'],
  assume:{open:'הנחה של הכללים: ',mute:'להנחה {n} של הכללים אין כאן ניסוח.',holds:['העובדות אפשריות','העובדות אינן אפשריות']},
  govern:{to:' עד ',and:' ו־',then:['רק אז חל כלל {n}.','רק אז חלים כללים {n}.'],when:['כלל {n} חל רק אם ','כללים {n} חלים רק אם ']},
  which:', ש',
  range:{'≥':'לפחות {b}','≤':'לכל היותר {b}','>':'יותר מ־{b}','<':'פחות מ־{b}'},
  when:{'≥':'{b} או מאוחר יותר','≤':'{b} או מוקדם יותר','>':'{a} שאחרי {b}','<':'{a} שלפני {b}'},
  letters:'אבגדהוזח',where:', כאשר:',stands:' הוא ',applies:['על יסוד הנימוק ״{n}״ לבדו, הכלל תומך בכך: ','על יסוד הנימוק ״{n}״ לבדו, הכלל אינו תומך בכך: '],
  total:{count:'מספר המקרים השונים של {bare} שלגביהם מתקיים: ',size:'המספר הכולל של המקרים השונים של {bare}',each:'סכום כל הערכים השונים של {bare} שלגביהם מתקיים: ',sum:'הסכום של {v}, שנספר פעם אחת לכל צירוף שונה של ',over:' שלגביו מתקיים: '},
  across:{lead:['בכל גרסה של העובדות המותרת כאן, הפריט האחרון מתקיים:','לא בכל גרסה של העובדות המותרת כאן הפריט האחרון מתקיים:','לפחות בגרסה אחת של העובדות המותרת כאן, הפריט האחרון מתקיים:','באף גרסה של העובדות המותרת כאן הפריט האחרון אינו מתקיים:'],
    open:'כל תשובה שעדיין פתוחה יכולה להשתנות',these:'רק התשובות לאלה יכולות להשתנות:',match:'התשובות האלה חייבות להתאים:',here:'התשובה כאן לכך: ',there:' – זהה לתשובה שם לכך: ',claim:'הטענה: '},
  date:date('he',' '),group:',',
  frames:{
    obligation:g=>['{S} '+by(g,'חייב','חייבת')+' {to}','לפי כלל זה לא מוטלת על {S} חובה {to}','יש {to}','כלל זה אינו מחייב {to}'],
    prohibition:g=>['ל־{S} אסור {to}','כלל זה אינו אוסר על {S} {to}','אין {to}','כלל זה אינו אוסר {to}'],
    permission:g=>['{S} '+by(g,'רשאי','רשאית')+' {to}','כלל זה אינו מתיר ל־{S} {to}','מותר {to}','כלל זה אינו מתיר {to}'],
    power:g=>['{S} '+by(g,'מוסמך','מוסמכת')+' {to}','{S} '+by(g,'אינו מוסמך','אינה מוסמכת')+' לפי כלל זה {to}','יש סמכות {to}','אין לפי כלל זה סמכות {to}'],
    entitlement:g=>['{S} '+by(g,'זכאי','זכאית')+' {to}','{S} '+by(g,'אינו זכאי','אינה זכאית')+' לפי כלל זה {to}','יש זכות {to}','אין לפי כלל זה זכות {to}'],
    classification:g=>['{S} '+by(g,'נחשב','נחשבת')+' {as}','{S} '+by(g,'אינו נחשב','אינה נחשבת')+' {as}']},
  compare:{'≥':'{a} {is} לפחות {b}','≤':'{a} {is} לכל היותר {b}','>':'{a} {is} יותר מ־{b}','<':'{a} {is} פחות מ־{b}','=':'{a} שווה ל־{b}','≠':'{a} {isnt} שווה ל־{b}'},
  dated:{'≥':'{a} {is} {b} או מאוחר יותר','≤':'{a} {is} {b} או מוקדם יותר','>':'{a} {is} אחרי {b}','<':'{a} {is} לפני {b}','=':'{a} {is} {b}','≠':'{a} {isnt} {b}'},
  between:'{a} {is} בין {b} לבין {c}, כולל שני הקצוות',is:'{a} {is} {b}',isnt:'{a} {isnt} {b}',oneof:'{a} {is} אחד מאלה: {b}',clip:'מתקיים: ',regarding:'לגבי {x}, ',matter:'לגבי {x}: ',again:{m:'אולי אותו אחד',f:'אולי אותה אחת'},guard:['כלל זה מכריע רק במקרים שבהם ','. בכל מקרה אחר נדרשת תשובה ממקור אחר.'],never:' – לפי כלל זה, באף מקרה לא.',sum:'סכום של ',false:'לא נכון ש־',
  copula:g=>({is:by(g,'הוא','היא'),isnt:by(g,'אינו','אינה')}),
  and:' וגם ',or:' או ',comma:', ',unless:', אלא אם ',then:['אם ',', אזי '],
  all:'מתקיימים כל אלה:',any:'מתקיים לפחות אחד מאלה:',none:'לא מתקיים אף אחד מאלה:',notall:'לא כל אלה מתקיימים:',
  about:{m:'שלגביו',f:'שלגביה'},some:'יש {a} {about} מתקיים: ',no:'אין {bare} {about} מתקיים: ',every:'לגבי כל {bare} מתקיים: ',notevery:'לא לגבי כל {bare} מתקיים: ',everychoice:'לכל בחירה של {a} מתקיים: ',noteverychoice:'לא לכל בחירה של {a} מתקיים: ',single:'יש {test} {bare} {about} מתקיים: ',many:'יש {test} מקרים שונים של {bare} שלגביהם מתקיים: ',
  numbers:{'≥':'לפחות {n}','≤':'לכל היותר {n}','>':'יותר מ־{n}','<':'פחות מ־{n}','=':'בדיוק {n}'},
  quotes:['״','״'],if:' אם ',cases:' בכל אחד מהמקרים האלה:',fallback:['מתקיים התנאי ״{n}״','לא מתקיים התנאי ״{n}״',' לגבי '],
  label:(noun,i)=>noun.the+' '+(noun.g&&ordinals[i]?ordinals[i][noun.g==='f'?1:0]:'('+(i+1)+')'),
  introduce:(noun,i)=>noun.bare+' '+(noun.g&&ordinals[i]?ordinals[i][noun.g==='f'?1:0].slice(1):'('+(i+1)+')'),
  // Without an entry the gender is unknown. Number such nouns instead.
  noun:sort=>/^[א-ת]+$/u.test(sort)?{the:'ה'+sort,a:sort,bare:sort}:{the:'״'+sort+'״',a:'״'+sort+'״',bare:'״'+sort+'״'},
  // A definite noun gives up its article after ב, ל and כ. The mark ⟨
  // comes only from a noun known to be definite, never from its spelling.
  // In "the loss or the damage" the prefix is said twice: ⟪ marks the place.
  definite:s=>'⟨'+s.replace(/ או ה/gu,' או ⟪ה'),
  join:s=>!s.includes('־')&&!s.includes('⟨')?s:s.replace(/([בלכ])־⟨ה([א-ת]+ או )⟪ה/gu,'$1$2$1').replaceAll('⟪','').replace(/([בלכ])־⟨ה/gu,'$1').replace(/([בלכמשו])־(?=⟨?[א-ת])/gu,'$1').replaceAll('⟨',''),
  start:s=>s,order:s=>s
};
// Subordinate clauses put the finite verb last. Entries mark it with |.
const german=(main,sub)=>({main,sub});
// The noun as it stands after its article in one case.
const inflected=(noun,c)=>noun.the?.[c]?.replace(/^\S+ /u,'');
export const deutsch={
  define:{statute:'„{t}“ bedeutet: ',ours:'in diesen Regeln bedeutet „{t}“: ',name:s=>s.replace(/^(?:eine?|der|die|das) /u,''),gap:', ',form:'sub',rel:g=>by(g,'der ','die ','das '),and:' und ',or:' oder ',which:g=>', für '+by(g,'den','die','das')+' gilt: ',are:'{x} sind:'},
  isa:t=>{const no=/^eine? /u.test(t)?'k'+t:'nicht '+t;return [['ist',t],['ist',no]]},
  allmet:x=>[['sind','erfüllt'],['sind','nicht alle erfüllt'],x],
  assume:{open:'Annahme dieser Regeln: ',mute:'Annahme {n} dieser Regeln hat hier keinen Wortlaut.',holds:['die Tatsachen sind möglich','die Tatsachen sind nicht möglich']},
  govern:{to:' bis ',and:' und ',then:['Nur dann gilt Regel {n}.','Nur dann gelten die Regeln {n}.'],when:['Regel {n} gilt nur unter dieser Bedingung: ','Die Regeln {n} gelten nur unter dieser Bedingung: ']},
  letters:'ABCDEFGH',where:', wobei:',stands:' ist ',applies:['allein nach dem Grund „{n}“ stützt die Regel dies: ','allein nach dem Grund „{n}“ stützt die Regel dies nicht: '],
  total:{count:'die Zahl der verschiedenen Fälle von „{bare}“, für die gilt: ',size:'die Gesamtzahl der verschiedenen Fälle von „{bare}“',each:'die Summe aller verschiedenen Werte von „{bare}“, für die gilt: ',sum:'die Summe für {v}, einmal gezählt für jede verschiedene Kombination von ',over:', für die gilt: '},
  across:{lead:['in jeder hier zulässigen Fassung der Tatsachen gilt der letzte Punkt:','nicht in jeder hier zulässigen Fassung der Tatsachen gilt der letzte Punkt:','in mindestens einer hier zulässigen Fassung der Tatsachen gilt der letzte Punkt:','in keiner hier zulässigen Fassung der Tatsachen gilt der letzte Punkt:'],
    open:'jede noch offene Antwort darf sich ändern',these:'nur die Antworten hierauf dürfen sich ändern:',match:'diese Antworten müssen übereinstimmen:',here:'die Antwort hier auf dies: ',there:' – ist gleich der Antwort dort auf dies: ',claim:'behauptet wird: '},
  bare:s=>s.replace(/^ein\w* /u,''),
  date:date('de','. '),group:'.',
  frames:{
    obligation:()=>[german('{S} muss {to}','{S} {to} muss'),german('nach dieser Regel besteht für {S:acc} keine Pflicht, {zu}','nach dieser Regel für {S:acc} keine Pflicht besteht, {zu}')],
    prohibition:()=>[german('{S} darf nicht {to}','{S} nicht {to} darf'),german('diese Regel verbietet {S:dat} nicht, {zu}','diese Regel {S:dat} nicht verbietet, {zu}')],
    permission:()=>[german('{S} darf {to}','{S} {to} darf'),german('diese Regel erlaubt {S:dat} nicht, {zu}','diese Regel {S:dat} nicht erlaubt, {zu}')],
    power:()=>[german('{S} ist befugt, {zu}','{S} befugt ist, {zu}'),german('{S} ist nach dieser Regel nicht befugt, {zu}','{S} nach dieser Regel nicht befugt ist, {zu}')],
    entitlement:()=>[german('{S} hat Anspruch auf {to}','{S} Anspruch auf {to} hat'),german('{S} hat nach dieser Regel keinen Anspruch auf {to}','{S} nach dieser Regel keinen Anspruch auf {to} hat')],
    classification:()=>[german('{S} gilt als {as}','{S} als {as} gilt'),german('{S} gilt nicht als {as}','{S} nicht als {as} gilt')]},
  compare:{'≥':german('{a} beträgt mindestens {b}','{a} mindestens {b} beträgt'),'≤':german('{a} beträgt höchstens {b}','{a} höchstens {b} beträgt'),
    '>':german('{a} beträgt mehr als {b}','{a} mehr als {b} beträgt'),'<':german('{a} beträgt weniger als {b}','{a} weniger als {b} beträgt'),'=':german('{a} beträgt {b}','{a} {b} beträgt'),'≠':german('{a} beträgt nicht {b}','{a} nicht {b} beträgt')},
  dated:{'≥':german('{a} ist der {b} oder später','{a} der {b} oder später ist'),'≤':german('{a} ist der {b} oder früher','{a} der {b} oder früher ist'),
    '>':german('{a} liegt nach dem {b}','{a} nach dem {b} liegt'),'<':german('{a} liegt vor dem {b}','{a} vor dem {b} liegt'),'=':german('{a} ist der {b}','{a} der {b} ist'),'≠':german('{a} ist nicht der {b}','{a} nicht der {b} ist')},
  between:german('{a} liegt zwischen {b} und {c} einschließlich','{a} zwischen {b} und {c} einschließlich liegt'),
  is:german('{a} ist {b}','{a} {b} ist'),isnt:german('{a} ist nicht {b}','{a} nicht {b} ist'),oneof:german('{a} ist eines von diesen: {b}',null),clip:'gilt: ',regarding:'was {x:acc} betrifft, ',matter:'Für {x:acc} gilt: ',again:{m:'möglicherweise derselbe Fall'},guard:['Diese Regel entscheidet nur Fälle, für die gilt: ','. Jeder andere Fall braucht eine Antwort von anderer Stelle.'],never:' – nach dieser Regel in keinem Fall.',sum:'die Summe von ',false:'es trifft nicht zu: ',
  and:' und ',or:' oder ',comma:', ',unless:', es sei denn, ',then:null,
  all:'alles Folgende gilt:',any:'mindestens eines hiervon gilt:',none:'nichts hiervon gilt:',notall:'nicht alles hiervon gilt:',
  some:german('es gibt {a:acc}, wofür gilt: ','es {a:acc} gibt, wofür gilt: '),no:german('es gibt nichts der Art „{bare}“, wofür gilt: ','es nichts der Art „{bare}“ gibt, wofür gilt: '),every:'für jeden Fall von „{bare}“ gilt: ',notevery:'nicht für jeden Fall von „{bare}“ gilt: ',everychoice:'für jede Wahl von {a:dat} gilt: ',noteverychoice:'nicht für jede Wahl von {a:dat} gilt: ',single:german('es gibt {test} „{bare}“, wofür gilt: ','es {test} „{bare}“ gibt, wofür gilt: '),many:german('es gibt {test} verschiedene Fälle von „{bare}“, wofür gilt: ','es {test} verschiedene Fälle von „{bare}“ gibt, wofür gilt: '),
  numbers:{'≥':'mindestens {n}','≤':'höchstens {n}','>':'mehr als {n}','<':'weniger als {n}','=':'genau {n}'},
  quotes:['„','“'],if:', wenn ',cases:' in jedem dieser Fälle:',fallback:[german('die Bedingung „{n}“ ist erfüllt','die Bedingung „{n}“ erfüllt ist'),german('die Bedingung „{n}“ ist nicht erfüllt','die Bedingung „{n}“ nicht erfüllt ist'),' für '],
  label:(noun,i)=>{
    const o=['erste','zweite','dritte','vierte','fünfte','sechste','siebte','achte','neunte','zehnte','elfte','zwölfte'][i],h=noun.head??noun.bare;
    return {nom:by(noun.g,'der ','die ','das ')+o+' '+h,acc:by(noun.g,'den ','die ','das ')+o+by(noun.g,'n','','')+' '+h,
      dat:by(noun.g,'dem ','der ','dem ')+o+'n '+(noun.dative??inflected(noun,'dat')??h),gen:by(noun.g,'des ','der ','des ')+o+'n '+(noun.genitive??inflected(noun,'gen')??h)};
  },
  introduce:(noun,i)=>{
    const o=['erste','zweite','dritte','vierte','fünfte','sechste','siebte','achte','neunte','zehnte','elfte','zwölfte'][i];
    return {nom:by(noun.g,'ein '+o+'r','eine '+o,'ein '+o+'s')+' '+noun.bare,acc:by(noun.g,'einen '+o+'n','eine '+o,'ein '+o+'s')+' '+noun.bare,
      dat:by(noun.g,'einem ','einer ','einem ')+o+'n '+noun.bare,gen:by(noun.g,'eines ','einer ','eines ')+o+'n '+noun.bare};
  },
  noun:sort=>({the:same('„'+sort+'“')[0],a:'„'+sort+'“',bare:'„'+sort+'“'}),
  join:s=>s,start:s=>s[0].toUpperCase()+s.slice(1),order:s=>s
};
export const languages={en:english,he:hebrew,de:deutsch};
