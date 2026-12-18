// The displayed language belongs to this document. A translation is a
// projection of the same rules, never a translation of the quoted statute.
const locales={
  en:{name:'English',dir:'ltr',library:'Library',source:'Text',model:'Rules',ask:'Ask',inspect:'Explain',
    options:'Reading options',language:'Language',original:'Source language',translation:'Translated rules',
    draft:'Unofficial translation',translated:'Translation',shortTranslation:'Text',parallel:'Rules side by side',label:'Selected text',fiction:'Illustrative rules',generated:'Model of selected provisions',
    link:'Source',links:'Related rules',none:'No linked rule',dismiss:'Close',back:'Back to passage',
    quick:'Ask',lab:'Record & checks',case:'Guided example',print:'Print',shrink:'Decrease text size',enlarge:'Increase text size',
    code:'View formal rules and record',typeset:'Group bindings and conditions in the model',example:'Example',
    explainText:'Follow a link under a section to see how it was modelled. Links are editorial and may cover only part of the text.',
    explainModel:'Select a phrase for its meaning. Ctrl or ⌘ + click follows a definition.',
    prefix:'if',one:'if any of the following holds',match:'There must be a choice of',same:'For that same choice, also require',
    nouns:'Use names for uniquely determined roles',unique:'Unique by assumption',
    assumptions:'Assumptions',all:'Any',answers:'Answers',alternatives:'All readings',
    hint:'Find a question or enter a relation…',try:'Try',empty:'No matching question. Try a word from the rules.',
    invalid:'Check the name, arguments and their order. Use * for any value.',yes:'Yes',no:'No',depends:'Depends',
    impossible:'No admissible record. Check your choices.',modified:'Edited record',record:'Example record',
    yesIf:'Yes if',noIf:'No if',sometimes:'Sometimes',why:'Show grounds',follow:'Read rule',result:'Open in checks',
    help:'Yes applies in every matching record. No applies in none. Depends means both are possible.',
    shortcut:'Press Q to ask',guide:'Choose a question',reading:'Reading',more:'Show more',facts:'Record'},
  he:{name:'עברית',dir:'rtl',shortText:'מקור',shortRules:'כללים',library:'ספרייה',source:'נוסח המקור',model:'כללי המודל',ask:'שאלה',inspect:'הסברים',
    options:'אפשרויות קריאה',language:'שפה',original:'שפת המקור',translation:'תרגום הכללים',
    draft:'תרגום לא רשמי',translated:'תרגום',parallel:'כללים בשתי השפות',label:'קטעים נבחרים',fiction:'כללים לדוגמה',generated:'מודל של סעיפים נבחרים',
    link:'מקור',links:'כללים קשורים',none:'אין כלל מקושר',dismiss:'סגירה',back:'חזרה לקריאה',
    quick:'שאלה',lab:'נתונים ובדיקות',case:'דוגמה מודרכת',print:'הדפסה',shrink:'הקטנת הכתב',enlarge:'הגדלת הכתב',
    code:'הצגת הקוד והנתונים',typeset:'הפרדה בין זיהוי המשתתפים לבדיקת התנאים במודל',example:'דוגמה',
    explainText:'הקישורים מתחת לכל סעיף מובילים לכללים במודל. הקישור נעשה בעריכה ועשוי להתייחס רק לחלק מהסעיף.',
    explainModel:'בחרו ביטוי להסבר. לחיצה עם Ctrl או ⌘ מובילה להגדרה.',
    prefix:'אם',one:'אם מתקיים אחד המקרים הבאים',match:'יש בחירה של',same:'לאותה בחירה נדרש גם',
    nouns:'שימוש בשמות לתפקידים שנקבעים באופן יחיד',unique:'נקבע ביחידות לפי ההנחה',
    assumptions:'הנחות',all:'הכול',answers:'תשובות',alternatives:'כל הפרשנויות',
    hint:'חיפוש שאלה או הקלדת ביטוי…',try:'לדוגמה',empty:'לא נמצאה שאלה מתאימה. נסו מילה מתוך הכללים.',
    invalid:'בדקו את השם, הערכים וסדרם. כוכבית מתאימה לכל ערך.',yes:'כן',no:'לא',depends:'תלוי',
    impossible:'אין רשומה אפשרית. בדקו את הבחירות.',modified:'נתונים ששונו',record:'נתוני הדוגמה',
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
