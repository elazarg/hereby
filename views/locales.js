// The displayed language belongs to this document. A translation is a
// projection of the same rules, never a translation of the quoted statute.
const locales={
  en:{name:'English',dir:'ltr',library:'Library',source:'Source',model:'Rules',ask:'Ask',inspect:'Explain',
    provision:(number,work)=>'Section '+number+' of the '+work,
    originDetails:'Source and explanation',moreRoles:'More roles in linked definitions',rolePath:'Trace roles',inputUse:'Find input test',
    boundHere:'Bindings along this path',callPath:'One path through the rules',
    matchAnswers:'Both answers must agree. Two negative answers also match.',
    restriction:'The object must fit the description and the following condition must hold.',
    oneSubject:'At least one participant must satisfy this condition.',
    commonSubject:'The same participant must satisfy the description and the following condition.',
    independentSubjects:'Each condition needs a participant. The two roles may be filled by the same participant or by different ones.',
    implicitRoles:'Roles carried by a phrase',fromSubject:'From subject',fromHeading:'From heading',
    fieldMap:'Library and local fields',
    supporting:'Supporting definitions',
    witnessScope:'One choice of these values must satisfy the whole clause. Each matching choice can support it.',
    classification:'The statement applies to each participant satisfying this description.',
    caseCondition:'The caption fixes the value of a field in this alternative.',
    eventWitness:'The verb introduces an occurrence. All conditions on that occurrence must hold together.',
    fromEvent:'From the same event',
    someValues:'for at least one choice of',
    fixedByRule:'This rule fixes the participant by name.',conditionSource:'Show the condition ↗',
    currentRecord:'Current record',otherRecord:'Alternative record',
    countOnce:'Each count includes a matching value only once.',
    mentioned:'Claim mentioned here',tested:'Question tested here',conclusion:'Conclusion',
    claimMeaning:'Meaning of the claim',openClaim:'Inspect claim',openOuter:'Inspect outer phrase',
    structural:'Each step opens the call in its own rule. Which grounds hold depends on the record.',
    fixedUses:'Rules naming this value',reads:'Tests directly',readBy:'Used by these rules',
    fullForm:'Full condition',definitions:'Definitions',index:'All definitions',implementation:'Interpretations',libraryGroup:'Shared definitions',
    options:'Reading options',language:'Language',original:'Source language',translation:'Translated rules',
    draft:'Unofficial translation',translated:'Translation',shortTranslation:'Text',parallel:'Rules side by side',label:'Selected text',fiction:'Illustrative rules',generated:'Generated from rules',
    link:'Citation',links:'Related rules',none:'No linked rule',dismiss:'Close',back:'Back to passage',
    quick:'Ask',interview:'Test a reading',lab:'Record & checks',case:'Guided example',print:'Print',shrink:'Decrease text size',enlarge:'Increase text size',
    code:'View formal rules and record',typeset:'Use natural phrasing for conditions and quantities',example:'Example',
    explainText:'Follow a link under a section to see how it was modelled. Links are editorial and may cover only part of the text.',
    explainModel:'Select a phrase for its meaning. Ctrl or ⌘ + click follows a definition.',
    identity:new Map([['Noun phrase · singular','is'],['Noun phrase · singular definite','is'],
      ['Noun phrase · plural','are']]),
    conditions:{and:'all of the following hold\u00a0—',or:'at least one of the following holds\u00a0—',join:' and '},
    valueIntro:'is as follows —',prefix:'if',orIf:', or if',unless:'unless',one:'if any of the following holds —',match:'There must be a choice of',same:'For that same choice, also require',
    nouns:'Use names for uniquely determined roles',unique:'Unique by assumption',
    assumptions:'Assumptions',all:'Any',answers:'Answers',alternatives:'All readings',
    together:'Which answers can hold together?',addQuestion:'Compare answers',dropQuestion:'Remove from comparison',
    addAnother:'Choose another question to see which answers are possible in the same record.',
    jointExample:'Example',jointEmpty:'No further choices needed.',jointLimit:'Too many combinations. Select fewer questions.',
    jointInvalid:'A comparison needs complete questions. Check the names and supply every argument.',
    jointHelp:'Each row gives a possible combination. Expand it to see an example.',
    awaiting:'Awaiting',switch:'Provision',finding:'Finding',fact:'Fact',
    hint:'Find a question or enter a relation…',try:'Try',empty:'No matching question. Try a word from the rules.',
    invalid:'Check the name, arguments and their order. Use * for any value.',yes:'Yes',no:'No',depends:'Depends',
    impossible:'No admissible record. Check your choices.',modified:'Edited record',record:'Example record',
    outsideAnswer:'Outside answer for',missingCoverage:'Outside the scope of',
    yesIf:'Yes if',noIf:'No if',sometimes:'Sometimes',why:'Show grounds',follow:'Read rule',result:'Open in checks',
    help:'Yes applies in every matching record. No applies in none. Depends means both are possible.',
    shortcut:'Press Q to ask',guide:'Choose a question',reading:'Reading',more:'Show more',facts:'Record'},
  he:{name:'עברית',dir:'rtl',shortText:'מקור',shortRules:'כללים',library:'ספרייה',source:'נוסח המקור',model:'כללי המודל',ask:'שאלה',inspect:'הסברים',
    originDetails:'מקור והסבר',moreRoles:'תפקידים נוספים בהגדרות',rolePath:'מעקב אחר התפקידים',inputUse:'לבדיקת הנתון',
    boundHere:'מקור התפקידים במסלול זה',callPath:'מסלול אחד בין הכללים',
    matchAnswers:'התשובות צריכות להיות זהות. גם שתי תשובות שליליות מתאימות.',
    restriction:'נדרשים גם התיאור שלפני המילה ״אם״ וגם התנאי שאחריה.',
    oneSubject:'נדרש משתתף אחד לפחות שמקיים את התנאי.',
    commonSubject:'אותו משתתף נדרש לקיים גם את התיאור וגם את התנאי שאחריו.',
    independentSubjects:'לכל תנאי נדרש משתתף. אפשר שיתקיימו שניהם באותו משתתף ואפשר שיתקיימו במשתתפים שונים.',
    implicitRoles:'תפקידים הכלולים בביטוי',fromSubject:'מהנושא המשותף',fromHeading:'מהמסקנה',
    fieldMap:'שדות הספרייה ושדות הספר',
    supporting:'הגדרות עזר',
    witnessScope:'די בבחירה אחת של ערכים שמקיימים יחד את התנאי כולו. כל בחירה מתאימה יכולה לשמש נימוק נפרד.',
    classification:'הכלל חל על כל מי או מה שמתאים לתיאור.',
    caseCondition:'הכותרת מציינת את הערך הנדרש בשדה זה בחלופה זו.',
    provision:(number,work)=>'סעיף '+number+' ל'+work,
    eventWitness:'הפועל מציין אירוע. כל התנאים המתייחסים אליו צריכים להתקיים באותו אירוע.',
    fromEvent:'מאותו אירוע',
    someValues:'עבור בחירה אחת לפחות של',
    fixedByRule:'הכלל קובע במפורש במי מדובר.',conditionSource:'לתנאי המלא ↗',
    currentRecord:'בתיעוד הנוכחי',otherRecord:'בתיעוד החלופי',
    countOnce:'בכל ספירה, כל ערך המקיים את התנאי נספר פעם אחת בלבד.',
    mentioned:'הטענה הנזכרת כאן',tested:'השאלה שנבדקת כאן',conclusion:'המסקנה',
    claimMeaning:'משמעות הטענה',openClaim:'הצגת הטענה',openOuter:'הצגת הביטוי השלם',
    structural:'כל שלב מוביל לביטוי בכלל שבו הוא מופיע. אילו חלופות מתקיימות תלוי בנתוני המקרה.',
    fixedUses:'כללים המזכירים ערך זה',reads:'תנאים שנבדקים ישירות',readBy:'כללים המשתמשים בביטוי',
    fullForm:'התנאי המלא',definitions:'הגדרות',index:'כל ההגדרות',implementation:'פרשנויות',libraryGroup:'הגדרות משותפות',
    options:'אפשרויות קריאה',language:'שפה',original:'שפת המקור',translation:'תרגום הכללים',
    draft:'תרגום לא רשמי',translated:'תרגום',parallel:'כללים בשתי השפות',label:'קטעים נבחרים',fiction:'כללים לדוגמה',generated:'נוסח שנוצר מן הכללים',
    link:'מראה מקום',links:'כללים קשורים',none:'אין כלל מקושר',dismiss:'סגירה',back:'חזרה לקריאה',
    quick:'שאלה',interview:'בירור פרשנות',lab:'נתונים ובדיקות',case:'דוגמה מודרכת',print:'הדפסה',shrink:'הקטנת הכתב',enlarge:'הגדלת הכתב',
    code:'הצגת הקוד והנתונים',typeset:'ניסוח טבעי של תנאים וכמויות',example:'דוגמה',
    explainText:'הקישורים מתחת לכל סעיף מובילים לכללים במודל. הקישור נעשה בעריכה ועשוי להתייחס רק לחלק מהסעיף.',
    explainModel:'בחרו ביטוי להסבר. לחיצה עם Ctrl או ⌘ מובילה להגדרה.',
    identity:new Map([['Noun phrase · masculine singular','הוא'],['Noun phrase · feminine singular','היא'],
      ['Noun phrase · feminine singular definite','היא'],['Noun phrase · masculine singular definite','הוא'],
      ['Noun phrase · masculine plural','הם'],['Noun phrase · feminine plural','הן']]),
    conditions:{and:'מתקיימים כל התנאים הבאים\u00a0—',or:'מתקיים לפחות אחד מאלה\u00a0—',join:' וכן '},
    letters:'אבגדהוזחטיכלמנסעפצקרשת',valueIntro:'ייקבע כך —',prefix:'אם',orIf:', או אם',unless:'זולת אם',one:'אם מתקיים לפחות אחד מאלה —',match:'יש בחירה של',same:'לאותה בחירה נדרש גם',
    nouns:'שימוש בשמות לתפקידים שנקבעים באופן יחיד',unique:'נקבע ביחידות לפי ההנחה',
    assumptions:'הנחות',all:'הכול',answers:'תשובות',alternatives:'כל הפרשנויות',
    together:'אילו תשובות אפשריות יחד?',addQuestion:'השוואת תשובות',dropQuestion:'הסרה מההשוואה',
    addAnother:'בחרו שאלה נוספת כדי לראות אילו תשובות אפשר לקבל באותו מקרה.',
    jointExample:'דוגמה',jointEmpty:'אין צורך בנתונים נוספים.',jointLimit:'צירופים רבים מדי. בחרו פחות שאלות.',
    jointInvalid:'כדי להשוות יש לציין שאלות מלאות. בדקו את השמות ומלאו את כל התפקידים.',
    jointHelp:'כל שורה מציגה צירוף אפשרי של תשובות. פתחו אותה כדי לראות דוגמה.',
    awaiting:'ממתינים לנתון',switch:'הוראה',finding:'ממצא',fact:'עובדה',
    hint:'חיפוש שאלה או הקלדת ביטוי…',try:'לדוגמה',empty:'לא נמצאה שאלה מתאימה. נסו מילה מתוך הכללים.',
    invalid:'בדקו את השם, הערכים וסדרם. כוכבית מתאימה לכל ערך.',yes:'כן',no:'לא',depends:'תלוי',
    impossible:'אין רשומה אפשרית. בדקו את הבחירות.',modified:'נתונים ששונו',record:'נתוני הדוגמה',
    outsideAnswer:'תשובה חיצונית לשאלה',missingCoverage:'מחוץ לתחום של',
    yesIf:'כן אם',noIf:'לא אם',sometimes:'בחלק מהמקרים',why:'על מה מבוססת התשובה?',follow:'לכלל במודל',result:'פתיחה בבדיקות',
    help:'כן בכל הרשומות המתאימות, לא באף אחת מהן, ותלוי כאשר שתי התשובות אפשריות.',
    shortcut:'מקש Q לפתיחת שאלה',guide:'בחירת שאלה',reading:'פרשנות',more:'הצגת תוצאות נוספות',facts:'נתונים'}
};
const t=(key,lang=view.lang)=>locales[lang][key];
function setLanguage(el,lang){
  el.lang=lang;
  el.dir=locales[lang].dir;
}

// Only applied at an authored definite noun, never to the cited text,
// arbitrary person names, or a formal identifier.
locales.he.joinNoun=(before,noun)=>{
  if(/[בלכ]־$/.test(before)&&noun.startsWith('ה'))return before.slice(0,-1)+noun.slice(1);
  return before+noun;
};
// Keep the two spans separate so the preposition still belongs to the verb.
locales.he.joinRoles=parts=>{
  const joined=parts.slice();
  for(const [i,p] of parts.entries()){
    const prev=parts[i-1];
    if(!['role','every','value'].includes(p.kind)||!prev||!/[בלכמ]־$/.test(prev.text)||
       !/^Noun phrase · (?:(?:masculine|feminine) (?:singular|plural) )?(?:definite|construct|demonstrative)$/.test(p.grammar))continue;
    joined[i-1]={...prev,text:prev.text.slice(0,-1)};
    if(p.grammar.endsWith('definite')&&!prev.text.endsWith('מ־')){
      joined[i]={...p,text:p.text.replace(/^‹ה/,'‹')};
    }
  }
  return joined;
};
Object.assign(locales.he,{jump:'להגדרה',line:'שורת קוד',next:'המופע הבא'});
const heGloss={
  heading:'מסקנת הכלל. די באחת החלופות החלות כדי לבסס אותה.',
  rule:'זהו שימוש בכלל אחר. אפשר לעבור להגדרתו.',
  input:'הנתון נלקח מרשומת המקרה. אופן הטיפול בנתון חסר נקבע בהגדרת הקלט.',
  claim:'הביטוי מזכיר טענה. השאלה אם הטענה נכונה נפרדת מהשאלה אם הוכחה.',
  assume:'רק רשומות שמקיימות את ההנחה משתתפות בבדיקה.',
  scope:'מחוץ לתחום הזה המודל ממתין לתשובה ממקור חיצוני.',
  label:'שם הסעיף במודל. אפשר לבדוק מה קורה בלעדיו.',
  witness:'נדרשת לפחות בחירה אחת שמקיימת את כל התנאים יחד. אם אין בחירה כזו, החלופה אינה מתקיימת.',
  role:'זהו תפקיד במודל. כל המופעים המסומנים מתייחסים לאותו ערך.',
  value:'ערך מסוים מתוך התחום שהוגדר במודל.',
  type:'קבוצת הערכים האפשריים לתפקיד.',
  and:'שני התנאים נדרשים באותה רשומה ובאותה בחירה של המשתתפים.',
  or:'די באחד משני התנאים. ייתכן ששניהם מתקיימים.',
  neg:'שלילת התנאי כולו.',
  some:'נדרש ערך אחד לפחות שמקיים את התנאי.',
  none:'אין אף ערך שמקיים את התנאי.',
  every:'התנאי נדרש לכל ערך בתחום.',
  same:'שני הביטויים מציינים את אותו ערך.',
  different:'שני הביטויים מציינים ערכים שונים.',
  count:'כל ערך שעומד בתנאי נספר פעם אחת.',
  sum:'הסכום כולל כל צירוף שעומד בתנאי פעם אחת.',
  allRecords:'התנאי נדרש בכל הרשומות המתאימות שמקיימות את ההנחות.',
  someRecords:'התנאי נדרש לפחות ברשומה מתאימה אחת שמקיימת את ההנחות.',
  lt:'הערך הראשון קטן מהשני. שוויון אינו מספיק.',
  gt:'הערך הראשון גדול מהשני. שוויון אינו מספיק.',
  le:'הערך הראשון קטן מהשני או שווה לו.',
  ge:'הערך הראשון גדול מהשני או שווה לו.',
  eq:'שני הערכים המספריים שווים.'
};
locales.he.gloss=p=>{
  if(p.kind==='rule'&&p.node===p.target)return heGloss.heading;
  const text=heGloss[p.kind];
  if(!text)return '';
  const neg=p.code.startsWith('not ')?'הבדיקה נשללת כאן. ':'';
  const inherited=p.change?.rules.includes('headings')?' התפקידים החסרים נלקחים מכותרת הכלל.':'';
  return neg+text+inherited;
};

// A frame licenses one slot, independently of the frame on the other side.
// Leave "bare" out when another noun could attract the pronoun.
locales.en.anaphora={
  option:'Shorten sentences and repeated names',link:'Refers back to',
  bareHeadings:new Set(['$2 is deemed to be the finder of $1']),
  nouns:new Map([
    ['the lost item',{pronoun:'it',named:'that item'}],
    ['conduct',{named:'that conduct'}],
    ['proposition I',{named:'that proposition'}],
    ['flight F',{named:'that flight'}],
    ['action A',{named:'that action'}]
  ]),
  introduces:new Map([
    ['$1 was found on $2’s premises',{slot:1,bare:true}],
    ['$1 engaged in $2',{slot:2}],
    ['an admitted source supports $1',{slot:1}],
    ['$1 was cancelled',{slot:1}],
    ['$1 satisfies the state duty',{slot:1}]
  ]),
  resumes:new Map([
    ['$2 took possession of $1',{slot:1,bare:true}],
    ['$1 was directed at $2',{slot:1}],
    ['an admitted source disputes $1',{slot:1}],
    ['no admitted source disputes $1',{slot:1}],
    ['the carrier has no exemption for $1',{slot:1}],
    ['federal law permits $1',{slot:1}]
  ])
};
locales.he.anaphora={
  option:'קיצור משפטים ושמות חוזרים',link:'אזכור קודם של',
  bareHeadings:new Set(['רואים את $2 כמי שמצא את $1']),
  nouns:new Map([
    ['האבידה',{pronoun:'אותה',named:'אותה אבידה'}],
    ['ההתנהגות',{named:'התנהגות זו'}],
    ['טענה א',{named:'טענה זו'}],
    ['טיסה א',{named:'טיסה זו'}],
    ['פעולה א',{named:'פעולה זו'}]
  ]),
  introduces:new Map([
    ['$1 נמצאה ברשותו של $2',{slot:1,bare:true}],
    ['$2 היא התנהגותו של $1',{slot:2}],
    ['יש ראיה שהתקבלה התומכת ב־$1',{slot:1}],
    ['$1 בוטלה',{slot:1}],
    ['$1 מקיימת את החובה לפי דין המדינה',{slot:1}]
  ]),
  resumes:new Map([
    ['$2 קיבל את $1 לידיו',{slot:1,bare:true,absorb:'את '}],
    ['$1 כוונה כלפי $2',{slot:1}],
    ['יש ראיה שהתקבלה השוללת את $1',{slot:1}],
    ['אין ראיה שהתקבלה השוללת את $1',{slot:1}],
    ['אין למוביל פטור לגבי $1',{slot:1}],
    ['הדין הפדרלי מתיר את $1',{slot:1}]
  ])
};

// Extra inflections for quantified predicates. Keys are the exact positive
// dictionary patterns. A vocabulary change disables the matching form.
// No provision text, relation names, or outcomes enter this table.
locales.en.quantity={
  copula:' is ',
  timeSuffix:' at ',someTime:[' at ','some time'],timeOrder:{lt:' before ',le:' no later than when '},
  larger:' exceeds ',each:new Map([['this reading','each reading']]),
  frames:new Map([
    ['the member for $1 is present',{before:'members are present for',count:'the number of seats whose members are present'}],
    ['the member for $1 is absent',{count:'the number of seats whose members are absent'}],
    ['$1 is counted in the electorate for $2',{group:'the electorate for $2',exists:'the electorate for $2 includes at least one voter'}],
    ['$1 counts toward the voting threshold for $2',{group:'the voters counted toward the threshold for $2',exists:'at least one voter counts toward the threshold for $2'}],
    ['$1 serves on the panel deciding $2',{group:'the panel members deciding $2',exists:'at least one member serves on the panel deciding $2'}],
    ['$1 cast a vote for $2',{plural:'voted for $2',shared:'voted for it'}],
    ['$1 signed $2',{plural:'signed $2',shared:'signed it'}],
    ['the minimum for the principal at $1 is $2',{exists:'a minimum applies to the principal at $1'}],
    ['the reference minimum for the helper at $1 is $2',{exists:'there is a reference minimum for the helper at $1'}],
    ['the maximum for the completed offence is $1',{exists:'a maximum applies to the completed offence'}]
  ]),
  unit:new Map([
    ['Plan',{ge:'at least one plan',gt:'more than one plan',eq:'exactly one plan'}],
    ['Person',{ge:'at least one person',gt:'more than one person',eq:'exactly one person'}]
  ]),
  fractions:{'2/1':{gt:'more than half of',ge:'at least half of'},
    '3/2':{gt:'more than two thirds of',ge:'at least two thirds of'}},
  domain:n=>'all '+n,
  bound:{1:{lt:'is below that amount',le:'does not exceed that amount'},
    2:{lt:'is less than half that amount',le:'does not exceed half that amount'}},
  half:{lt:'is less than half of',le:'is at most half of',eq:'is half of',gt:'exceeds half of',ge:'is at least half of'},
  and:'and',plus:'plus',equalTotal:'equals the total number of'
};
locales.he.quantity={
  copula:' הוא ',
  timeSuffix:' בזמן ',someTime:[' ב','מועד כלשהו'],timeOrder:{lt:' לפני ש',le:' לא יאוחר מהמועד שבו '},
  larger:' עולה על ',each:new Map([['קריאה זו','כל קריאה']]),
  frames:new Map([
    ['נציג $1 נוכח',{before:'נוכחים נציגיהם של',count:'מספר המושבים שנציגיהם נוכחים'}],
    ['נציג $1 נעדר',{count:'מספר המושבים שנציגיהם נעדרים'}],
    ['$1 נכלל במניין הקובע את הרוב הדרוש עבור $2',{group:'המצביעים הנכללים במניין הקובע לגבי $2',exists:'לפחות מצביע אחד נכלל במניין הקובע לגבי $2'}],
    ['$1 נספר לצורך חישוב סף ההצבעה על $2',{group:'המצביעים שנספרים לצורך חישוב סף ההצבעה על $2',exists:'לפחות מצביע אחד נספר לצורך חישוב סף ההצבעה על $2'}],
    ['$1 חבר בוועדה המכריעה בעניין $2',{group:'חברי הוועדה המכריעה בעניין $2',exists:'יש לפחות חבר אחד בוועדה המכריעה בעניין $2'}],
    ['$1 הצביע בעד $2',{plural:'הצביעו בעד $2',shared:'הצביעו בעדה'}],
    ['$1 חתם על $2',{plural:'חתמו על $2',shared:'חתמו עליה'}],
    ['העונש המזערי למבצע העיקרי ב$1 הוא $2',{exists:'נקבע עונש מזערי למבצע העיקרי ב$1'}],
    ['העונש המזערי לחישוב עונשו של המסייע ב$1 הוא $2',{exists:'נקבע עונש מזערי לחישוב עונשו של המסייע ב$1'}],
    ['העונש המרבי לעבירה המושלמת הוא $1',{exists:'נקבע עונש מרבי לעבירה המושלמת'}]
  ]),
  unit:new Map([
    ['Plan',{ge:'לפחות תוכנית אחת',gt:'יותר מתוכנית אחת',eq:'תוכנית אחת בלבד'}],
    ['Person',{ge:'לפחות אדם אחד',gt:'יותר מאדם אחד',eq:'אדם אחד בלבד'}]
  ]),
  fractions:{'2/1':{gt:'יותר ממחצית',ge:'לפחות מחצית'},
    '3/2':{gt:'יותר משני שלישים',ge:'לפחות שני שלישים'}},
  domain:n=>'מכלל '+n,
  bound:{1:{lt:'נמוך ממנו',le:'אינו עולה עליו'},2:{lt:'נמוך ממחציתו',le:'אינו עולה על מחציתו'}},
  half:{lt:'קטן ממחצית',le:'אינו עולה על מחצית',eq:'שווה למחצית',ge:'הוא לפחות מחצית',gt:'גדול ממחצית'},
  and:'וכן',plus:'בתוספת',equalTotal:'שווה למספר כלל'
};
