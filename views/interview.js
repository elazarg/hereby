// Rows are cases, columns are candidates. The builder supplies predictions.
// This component only chooses a row and filters the columns.
function interviewStep(menu, replies) {
  const all = menu.candidates.map((_,i) => i);
  const readings = history => all.filter(i => history.every(r =>
    r.answer === null || r.answer === menu.cases[r.index].answers[i]));
  const remaining = readings(replies);
  if (!remaining.length) {
    let conflict = replies.filter(r => r.answer !== null);
    for (const r of [...conflict]) {
      const rest = conflict.filter(t => t !== r);
      if (!readings(rest).length) conflict = rest;
    }
    return {remaining, conflict:conflict.map(r => r.index)};
  }

  // Every answer makes its own question constant within the new block.
  // Recompute the optimum after skips. Count only decisive yes/no replies.
  const available = menu.cases.map((_,i) => i).filter(i => !replies.some(r => r.index === i));
  const memo = new Map();
  function choose(block) {
    const key = block.join(',');
    if (memo.has(key)) return memo.get(key);
    let best = {depth:0};
    for (const i of available) {
      const row = menu.cases[i].answers;
      const left = block.filter(k => !row[k]), right = block.filter(k => row[k]);
      if (!left.length || !right.length) continue;
      const depth = 1 + Math.max(choose(left).depth, choose(right).depth);
      const spread = Math.max(left.length,right.length);
      if (!best.depth || depth < best.depth || (depth === best.depth && spread < best.spread))
        best = {index:i, depth, spread};
    }
    memo.set(key,best);
    return best;
  }
  const next = choose(remaining);
  if (remaining.length !== 1) return {remaining,...next};

  // An additional case checks a prediction, without revealing it in advance.
  // Prefer a still untried split, then one on which many alternatives disagree.
  function split(row) {
    return row.map(bit => Number(bit !== row[0])).join('');
  }
  const used = new Set(replies.map(r => split(menu.cases[r.index].answers)));
  let score = -1, challenge;
  for (const i of available) {
    const row = menu.cases[i].answers;
    const different = row.filter(bit => bit !== row[remaining[0]]).length;
    const rank = (different && !used.has(split(row)) ? all.length : 0) + different;
    if (rank > score) { score = rank; challenge = i; }
  }
  return {remaining, challenge};
}

const interviewText = {
  en:{
    yes:'Yes', no:'No', skip:'Unsure', undo:'Undo', restart:'Start over',
    choose:'Choose how you would decide each case. The facts change between questions.',
    left:'Still possible', case:'Case', ask:'Questions left at most with yes or no answers',
    matches:'Consistent with your answers', conflict:'No listed option fits all your answers',
    partial:'The remaining cases cannot tell these options apart',
    caution:'Another interpretation could give the same answers. This exercise does not decide the law.',
    check:'Test another case', test:'Check a prediction', cancel:'Return to result',
    why:'Your reasoning or a missing interpretation', note:'Optional · stays on this page until you leave the book or reset.',
    review:'Your answers', details:'Model inputs', save:'Save review', remove:'Withdraw answer',
    incompatible:'The marked answers already conflict. Changing other answers alone cannot resolve this.',
    incomplete:'You can withdraw an unsure reply to try that case again.',
    mode:'Comparison', joint:'Cases are drawn from a separate hypothetical record.',
    alternatives:'Compare remaining options', collision:'Conflicting answer',
  },
  he:{
    yes:'כן', no:'לא', skip:'לא בטוח', undo:'חזרה', restart:'התחלה מחדש',
    choose:'בחרו כיצד להכריע בכל מקרה. העובדות משתנות משאלה לשאלה.',
    left:'נותרו להשוואה', case:'מקרה', ask:'מספר השאלות שנותרו לכל היותר בתשובות כן או לא',
    matches:'מתאים לתשובות שלך', conflict:'אין חלופה שמתאימה לכל התשובות',
    partial:'המקרים שנותרו אינם מבחינים בין החלופות האלה',
    caution:'ייתכן שגם פרשנות אחרת תוביל לאותן תשובות. התרגיל אינו מכריע מהו הדין.',
    check:'בדיקה במקרה נוסף', test:'בדיקת התחזית', cancel:'חזרה לתוצאה',
    why:'נימוקים או פרשנות חסרה', note:'לא חובה. הטקסט יישאר בדף עד למעבר לספר אחר או להתחלה מחדש.',
    review:'התשובות שלך', details:'נתוני המודל', save:'שמירת הבירור', remove:'ביטול התשובה',
    incompatible:'התשובות המסומנות אינן מתיישבות זו עם זו. שינוי התשובות האחרות בלבד לא יפתור את הסתירה.',
    incomplete:'אפשר לבטל תשובה מסופקת ולנסות שוב.',
    mode:'בחירת ההשוואה', joint:'המקרים מבוססים על נתונים היפותטיים נפרדים.',
    alternatives:'השוואת החלופות שנותרו', collision:'תשובה בסתירה',
  },
};

function makeInterview(box, reader) {
  const modes = reader.e.interviews;
  const sessions = modes.map(() => ({replies:[],note:''}));
  let which = Math.max(0,modes.findIndex(m => m.id === reader.interviewMode));
  function button(parent, title, action, cls='') {
    const b = add(parent,'button',title,cls);
    b.onclick = action;
    return b;
  }
  function render(focus=true) {
    const menu = modes[which], state = sessions[which];
    const {replies} = state;
    const lang = reader.lang, ui = interviewText[lang];
    const step = interviewStep(menu,replies);
    const {remaining,conflict} = step;
    const current = state.check ? step.challenge : step.index;
    const done = current === undefined;
    const answer = bit => bit === null ? ui.skip : bit ? ui.yes : ui.no;
    const say = value => value[lang];
    const rerun = () => { state.check=false; render(); };
    const list = parent => {
      for (const i of remaining) {
        const candidate=menu.candidates[i];
        const section=add(parent,'div','','ivResult');
        add(section,'strong',say(candidate.name));
        add(section,'p',say(candidate.reason));
      }
    };
    const facts = (parent, item) => {
      const details = add(parent,'details','','ivData');
      add(details,'summary',ui.details);
      const controls=menu.candidates.filter(c=>c.control).map(c=>c.voters
        ? 'majority('+c.voters.map(v=>JSON.stringify(v)).join(', ')+')' : c.control);
      add(details,'code',[item.book,item.target,...controls,...Object.entries(item.facts).map(
        ([k,v]) => '?'+k+' = '+String(v))].join('\n')).dir='ltr';
      add(details,'p',ui.joint);
    };
    history.replaceState(null,'',reader.base+'?interview='+menu.id);
    reader.deskHash=location.hash;
    box.replaceChildren();
    const tools = add(box,'div','','ivTools');
    if (modes.length > 1) {
      const selector = add(tools,'select','');
      selector.setAttribute('aria-label',ui.mode);
      for (const m of modes) add(selector,'option',say(m.title)).value=m.id;
      selector.selectedIndex = which;
      selector.onchange = () => { which=selector.selectedIndex; render(); };
    } else add(tools,'strong',say(menu.title));
    if (replies.length) button(tools,ui.restart,() => {
      sessions[which]={replies:[],note:''}; render();
    },'ivLink');
    const heading = add(box,'h2','','ivHeading');
    heading.tabIndex=-1;
    if (!done) {
      const item = menu.cases[current];
      heading.textContent=state.check ? ui.test : ui.case+' '+(replies.length+1);
      if (!state.check) {
        const stat = add(heading,'span',ui.left+' · '+remaining.length,'ivCount');
        stat.title=ui.ask+' · '+step.depth;
      }
      if (!replies.length) add(box,'p',ui.choose,'ivIntro');
      const card = add(box,'div','','ivCard');
      for (const line of item.prompt) add(card,'p',say(line));
      add(card,'strong',say(menu.question));
      add(box,'p',say(menu.note),'ivHint');
      const buttons = add(box,'div','','ivButtons');
      for (const value of [true,false,null]) {
        const b=button(buttons,answer(value),() => {
          replies.push({index:current,answer:value,check:!!state.check});
          rerun();
        },value===null?'ivSkip':'ivAnswer');
        b.dataset.response=String(value);
      }
      if (state.check) button(buttons,ui.cancel,rerun,'ivLink');
      else if (replies.length) button(buttons,ui.undo,()=>{replies.pop();rerun();},'ivLink');
      facts(box,item);
      if (remaining.length>1) {
        const peek=add(box,'details','','ivList');
        add(peek,'summary',ui.alternatives);
        list(peek);
      }
    } else {
      heading.textContent=conflict ? ui.conflict : remaining.length===1 ? ui.matches : ui.partial;
      if (conflict) add(box,'p',ui.incompatible,'ivHint');
      list(box);
      if (remaining.length>1 && replies.some(r => r.answer===null)) add(box,'p',ui.incomplete);
      add(box,'p',ui.caution,'ivHint');
      const buttons = add(box,'div','','ivButtons');
      if (step.challenge!==undefined)
        button(buttons,ui.check,()=>{state.check=true;render();},'ivAnswer');
      if (replies.length) button(buttons,ui.undo,()=>{replies.pop();rerun();},'ivLink');
    }

    if (replies.length) {
      const ledger=add(box,'details','','ivLedger');
      ledger.open=!!conflict || (done && remaining.length>1);
      add(ledger,'summary',ui.review+' ('+replies.length+')');
      for (const [j,r] of replies.entries()) {
        const item=menu.cases[r.index];
        const row=add(ledger,'div','','ivRow');
        if (conflict?.includes(r.index)) add(row,'b',ui.collision,'ivWarn');
        add(row,'strong',ui.case+' '+(j+1)+' · '+answer(r.answer));
        add(row,'p',item.prompt.map(say).join(' '));
        button(row,ui.remove,()=>{replies.splice(j,1);rerun();},'ivLink');
      }
    }
    const notes=add(box,'details','','ivNotes');
    notes.open=!!state.note;
    add(notes,'summary',ui.why);
    const note=add(notes,'textarea','');
    note.dir='auto';
    note.setAttribute('aria-label',ui.why);
    note.value=state.note;
    add(notes,'p',ui.note);
    const save=button(box,ui.save,()=>{
      const log = {
        format:'law.interview/1',book:reader.book.id,menu:menu.id,language:lang,
        question:say(menu.question),candidates:menu.candidates,
        replies:replies.map(r=>({...r,...menu.cases[r.index]})),
        remaining,conflict,notes:state.note,
      };
      const a=document.createElement('a');
      a.href=URL.createObjectURL(new Blob([JSON.stringify(log,null,2)],{type:'application/json'}));
      a.download=reader.book.id+'-interview.json';
      a.click();
      setTimeout(()=>URL.revokeObjectURL(a.href),1000);
    },'ivSave');
    const updateSave=()=>{save.hidden=!replies.length&&!state.note;};
    note.oninput=()=>{state.note=note.value;updateSave();};
    updateSave();
    if (focus) {
      heading.focus({preventScroll:true});
      box.closest('dialog').scrollTop=0;
    }
  }
  return {open:()=>render(false)};
}
