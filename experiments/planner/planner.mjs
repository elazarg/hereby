// Compose a provision, then read it back. `read` gets the printed words
// and the vocabulary of the book, and nothing else. If it finds no rule, a
// second rule or a different one, the wording is refused. Checks made while
// composing only choose the words. They may use what the rule says.
import {resolve,modal} from './contract.mjs';
import {languages} from './languages.mjs';

const isTerm=x=>['role','value','measured'].includes(x[0]);
const signs={add:' + ',sub:' − ',mul:' × '};
const isFormula=x=>x[0] in signs&&x.slice(1).every(y=>isTerm(y)||isFormula(y));
const isQuantity=x=>isTerm(x)||isFormula(x);
const every=(x,test)=>x[0] in signs?x.slice(1).every(y=>every(y,test)):test(x);
const flatten=(op,x)=>x[0]===op?[...flatten(op,x[1]),...flatten(op,x[2])]:[x];
// Reassociation is allowed. Order, repetition and polarity are not lost.
export const normal=x=>{
  if(x[0]==='and'||x[0]==='or')return [x[0],...x.slice(1).flatMap(y=>{const z=normal(y);return z[0]===x[0]?z.slice(1):[z]})];
  if(x[0]==='not')return ['not',normal(x[1])];
  if(['some','every','count'].includes(x[0]))return [x[0],x[1],x[2],normal(x[3])];
  if(x[0]==='compare')return ['compare',x[1],normal(x[2]),normal(x[3])];
  if(x[0]==='add')return ['add',...x.slice(1).flatMap(y=>{const z=normal(y);return z[0]==='add'?z.slice(1):[z]})];
  if(x[0]==='sum')return ['sum',[...x[1]].sort((a,b)=>a[0]<b[0]?-1:1),x[2],normal(x[3])];
  if(x[0]==='across')return [...x.slice(0,3),normal(x[3]),x[4]];
  return x;
};
const isTotal=x=>['count','sum','size'].includes(x[0]);
// A comparison whose sides use totals, each at most once in the formula.
const usesTotals=x=>x[0]==='compare'&&[x[2],x[3]].every(function ok(y){return isTerm(y)||isTotal(y)||y[0] in signs&&y.slice(1).every(ok)})&&!(isQuantity(x[2])&&isQuantity(x[3]));
const key=x=>JSON.stringify(normal(x));
const squeeze=s=>s.replace(/\s+/gu,' ').trim();
function once(xs){const seen=new Map();for(const x of xs)seen.set(key(x),x);return [...seen.values()]}

const opposite={'≥':'<','≤':'>','>':'≤','<':'≥'};

export function planner(doc,contract,language,{check=true}={}) {
  const book=resolve(doc,contract),g=languages[language];
  // "The date of sale" can stand for a field only if the book assumes
  // that each case has exactly one.
  const byName=new Map();
  let ranges=true,literal=false,free=false,current=null,flow=true;
  for(const [k,entry] of Object.entries(book.names)) {
    const at=k.lastIndexOf(' '),name=k.slice(0,at),field=Number(k.slice(at+1)),d=book.rows.get(name)?.declaration,context=book.rows.get(name)?.entry?.context;
    if(!d||!entry[language])continue;
    const said=[...entry[language].the.matchAll(/\{(\d+)\}/gu)].map(m=>Number(m[1])).concat(field,context??[]).toSorted();
    const once=(doc.assumptions??[]).some(a=>{
      const outer=[];while(a[0]==='every'){outer.push(a[1]);a=a[3]}
      const [op,test,c,n]=a;
      if(op!=='compare'||test!=='='||c[0]!=='count'||n[1]!=='1'||c[3][0]!=='call'||c[3][1]!==name)return false;
      const args=c[3][2].map(x=>x[0]==='role'?x[1]:null);
      return args[field-1]===c[1]&&new Set(args).size===args.length&&args.every(x=>x===c[1]||outer.includes(x));
    });
    if(once&&said.length===d.roles.length&&said.every((n,i)=>n===i+1))byName.set(name,{id:'@'+k,name,field,context,sort:d.roles[field-1][1],...entry[language]});
  }
  // Some v: the date is v, and v is so much or later.
  function valued(x) {
    return ranges?single(x):null;
  }
  function single(x) {
    if(x[0]!=='some'||x[3][0]!=='and')return null;
    const [,v,,[,c,t]]=x,e=c[0]==='call'&&byName.get(c[1]),is=y=>y[0]==='role'&&y[1]===v;
    return e&&c[2].every((y,i)=>is(y)===(i===e.field-1))&&t[0]==='compare'&&is(t[2])&&isTerm(t[3])&&!is(t[3])?e:null;
  }
  // A date or an amount that is brought in only to be compared needs no
  // introduction: "occurred on a day after 5 February 1988".
  const within=(x,v)=>Array.isArray(x)&&(x[0]==='role'?x[1]===v:x.some(y=>within(y,v)));
  function ranged(x) {
    if(!ranges||!g.when||x?.[0]!=='some'||x[3][0]!=='and'||valued(x))return false;
    const [,v,,[,c,t]]=x;
    return ends(c,v)&&t[0]==='compare'&&!!g.when[t[1]]&&t[2][0]==='role'&&t[2][1]===v&&isTerm(t[3])&&!within(t[3],v);
  }
  // The value must be the last thing the words say, and be said once.
  function ends(c,v) {
    if(c?.[0]!=='call')return false;
    const at=c[2].map((y,i)=>y[0]==='role'&&y[1]===v?i+1:0).filter(Boolean),w=book.rows.get(c[1])?.languages[language];
    if(at.length!==1||!w||w.subject===at[0]||w.context===at[0])return false;
    return Number(frames(c[1],false,'main')?.text.match(/\{(\d+)(?::\w+)?\}$/u)?.[1])===at[0];
  }
  // Move "there is a date" next to the two tests that mention it. A moved
  // test keeps its place in the rule, for links.
  const home=(x,at)=>{const y=[...x];y.home=x.home??at;if(x.intro)y.intro=x.intro;return y};
  function narrowed(x,at) {
    if(x[0]!=='some')return null;
    const [,v,s,b]=x,ps=[];
    (function walk(y,a){if(y[0]==='and'){walk(y[1],a+'.l');walk(y[2],a+'.r')}else ps.push(home(y,a))})(b,at);
    const i=ps.findIndex((p,i)=>i&&ranged(['some',v,s,['and',ps[i-1],p]]));
    if(i<0||ps.some((p,j)=>j!==i&&j!==i-1&&within(p,v)))return null;
    ps.splice(i-1,2,home(['some',v,s,['and',ps[i-1],ps[i]]],ps[i-1].home));
    return ps.reduce((l,r)=>['and',l,r]);
  }
  // The call and the limit are printed together and linked apart.
  const tagged=(x,at)=>{const y=[...x.slice(0,3),['and',home(x[3][1],at+'.r.l'),home(x[3][2],at+'.r.r')]];y.home=x.home??at;return y};
  function settle(x,at) {
    if(!Array.isArray(x)||typeof x[0]!=='string'||['call','role','value','measured','equal','size'].includes(x[0]))return x;
    at=x.home??at;
    if(x[0]==='some'){if(valued(x)||ranged(x))return tagged(x,at);const y=narrowed(x,at+'.r');if(y)return settle(home(y,at),at)}
    const kids=['some','every','count','sum'].includes(x[0])?{3:'.r'}:x[0]==='across'?{3:'.r'}:x[0]==='not'?{1:'.l'}:x[0]==='applies'?{}:x[0]==='compare'?{2:'.l',3:'.r'}:{1:'.l',2:'.r'};
    const y=x.map((z,i)=>kids[i]?settle(z,at+kids[i]):z);
    if(x.home!==undefined)y.home=x.home;
    return y;
  }
  function spelledOut(source) {
    return {...source,clauses:source.clauses.map(c=>{
      let {witnesses,body}=plain(c);
      for(let i=witnesses.length-1;i>=0;i--) {
        const rest=witnesses.filter((_,j)=>j!==i),y=narrowed(['some',...witnesses[i],body],'.r'.repeat(witnesses.length));
        if(!y)continue;
        // Paths were taken below every witness. One of them is gone.
        (function lift(z){if(!Array.isArray(z))return;if(z.home!==undefined)z.home=z.home.slice(2);z.forEach(lift)})(y);
        witnesses=rest;body=y;
      }
      return {...c,witnesses,body:settle(body,'.r'.repeat(witnesses.length))};
    })};
  }
  // A witness that only holds the named value goes with its test.
  function plain(c) {
    const w=c.witnesses.at(-1),x=w&&['some',...w,c.body];
    if(!x||!valued(x))return c;
    // A test that was moved before has an address below this witness too.
    const at='.r'.repeat(c.witnesses.length-1),own=(y,a)=>{const z=[...y];z.home=y.home===undefined?at+a:y.home.slice(2);return z};
    return {...c,witnesses:c.witnesses.slice(0,-1),body:['some',...w,['and',own(c.body[1],'.l'),own(c.body[2],'.r')]]};
  }
  // "The Law applies" cannot be judged without its definition. If that is
  // one test of a named value, the test follows in brackets. The provision
  // stays in the sentence, because it can be amended or withdrawn.
  function gloss(x,negative,scope) {
    const row=book.rows.get(x[1]);
    if(row?.languages[language]?.kind!=='applicability'||x[1]===current||announcing)return '';
    const d=doc.relations.find(r=>r.name===x[1]);
    if(!d||d.coverage||d.clauses.length!==1||d.clauses[0].witnesses.length!==1)return '';
    const [c]=d.clauses,y=['some',...c.witnesses[0],c.body],e=single(y);
    if(!e)return '';
    const put=z=>z[0]!=='role'?z:x[2][d.roles.findIndex(([n])=>n===z[1])],[,call,test]=c.body;
    const the=naming(e,call[2].map((z,i)=>i===e.field-1?z:put(z)),scope),op=negative?opposite[test[1]]:test[1];
    if(the===null)return '';
    const own=plainUnits(['compare',op??test[1],['role',e.id],put(test[3])],[{id:e.id,sort:e.sort}]);
    const said=atomText(op?own:['not',own],[...scope,{id:e.id,sort:e.sort,the,noun:e}],'main');
    return said?' ('+said+')':'';
  }
  // A fragment can call a test that another book declares. Its fields are
  // unknown here, but every argument is still said.
  for(const r of doc.relations)(function walk(x) {
    if(!Array.isArray(x))return;
    if(x[0]==='call'&&typeof x[1]==='string'&&Array.isArray(x[2])&&!book.rows.has(x[1]))
      book.rows.set(x[1],{declaration:{name:x[1],roles:x[2].map(()=>['',undefined])},languages:{},external:true});
    x.forEach(walk);
  })([r.coverage,r.clauses.map(c=>c.body)]);
  // Marks that delimit a name cannot occur inside it.
  const spell=s=>s.replaceAll('_',' ').replace(/[“”„״"]/gu,"'").replaceAll('־','-').replace(/\s+/gu,' ');
  const nounEntry=sort=>!literal&&book.nouns[sort]?.[language]||g.noun(spell(sort));
  const kase=(x,c)=>typeof x==='string'?x:x[c]??x.nom;
  const oriented=(f,order)=>typeof f==='string'?f:f?.[order]??null;

  // Every binder of one ground gets a name of its own. A role noun such as
  // "the employer" is used only for a participant who cannot be there
  // without the role: a positive test assigns it in every ground, or in
  // the whole scope of a local participant.
  function people(rule,clause) {
    // One ground can bring in a second person. Then "the person" of the
    // heading is "the first person" in every ground.
    const passages=rule.coverage?[{witnesses:[],body:rule.coverage},...rule.clauses]:rule.clauses;
    const crowded=new Set(passages.length>1?passages.flatMap(c=>{
      const groups=roster(rule,c).map(v=>v.group);
      return groups.filter((g,i)=>groups.indexOf(g)<i);
    }):[]);
    return named(roster(rule,clause),crowded);
  }
  function roster(rule,clause) {
    const list=[];
    const add=(name,sort,path,scopes)=>list.push({name,sort,path,scopes,id:'v'+list.length});
    const all=[...rule.clauses.map(c=>c.body),...(rule.coverage?[rule.coverage]:[])];
    rule.roles.forEach(([n,s],i)=>add(n,s,'h'+i,all));
    clause?.witnesses.forEach(([n,s],i)=>add(n,s,'w'+i,[clause.body]));
    (function walk(x,path){
      if(!Array.isArray(x)||valued(x)||ranged(x))return;
      if(['some','count','every'].includes(x[0])){add(x[1],x[2],path,x[0]==='every'?[]:[x[3]]);walk(x[3],path+'.r');return}
      if(x[0]==='sum'){[...x[1],x[2]].forEach(([n,s],i)=>add(n,s,path+'.s'+i,[x[3]]));walk(x[3],path+'.r');return}
      x.slice(1).forEach((y,i)=>walk(y,path+'.'+i));
    })(clause?.body,'b');
    for(const v of list) {
      v.noun=nounEntry(v.sort);
      if(literal){continue}
      v.noun=book.binders[v.name+':'+v.sort]?.[language]??book.local[rule.name]?.[v.sort]?.[language]??v.noun;
      for(const [key,role] of Object.entries(book.roles)) {
        const at=key.lastIndexOf(' '),name=key.slice(0,at),field=Number(key.slice(at+1))-1;
        const assigned=body=>body&&flatten('and',body).some(t=>t[0]==='call'&&t[1]===name&&t[2][field]?.[0]==='role'&&t[2][field][1]===v.name);
        if(role[language]&&v.scopes.length&&v.scopes.every(assigned)){v.noun=role[language];break}
      }
    }
    // Two sorts can share a noun. Count by what the reader will see.
    for(const v of list)v.group=JSON.stringify(v.noun.the);
    return list;
  }
  function named(list,crowded) {
    for(const v of list) {
      const peers=list.filter(w=>w.group===v.group),i=peers.indexOf(v);
      const many=peers.length>1||crowded.has(v.group);
      v.the=many?g.label(v.noun,i):v.noun.the;
      v.a=many?g.introduce(v.noun,i):v.noun.a;
      v.unique=!many;
      // "A second examiner" sounds like another person. Unless the rule
      // says they differ, say that it can be the same one.
      const apart=v.scopes.length&&peers.slice(0,i).every(w=>v.scopes.every(b=>b&&flatten('and',b).some(t=>t[0]==='not'&&t[1][0]==='equal'&&t[1].slice(1).every(a=>a[0]==='role')&&[w.name,v.name].every(n=>t[1].slice(1).some(a=>a[1]===n)))));
      v.again=i>0&&peers.length>1&&!apart;
    }
    return list;
  }

  const definite=s=>g.definite&&/^ה/u.test(s)?g.definite(s):s;
  const bare=/^-?\d+$/;
  function number(v,sort,c='nom') {
    const named=(book.values[sort]?.[v]??book.values['*']?.[v])?.[language];
    if(named)return kase(named,c);
    if(book.dates.has(sort))return g.date(v)??v;
    const digits=/^-?\d{4,}$/.test(v)&&book.units[sort]?v.replace(/\B(?=(\d{3})+(?!\d))/g,g.group):v;
    const unit=book.units[sort]?.[language];
    return unit?digits+' '+unit:/^-?\d+$/.test(v)?digits+(book.lapsed.has(sort)?' ('+spell(sort)+')':''):'“'+spell(v)+'”';
  }

  // A sentence is a frame with a subject hole. `vp` exists only if the
  // frame begins with the subject and so can borrow it from a neighbour.
  function frames(name,negative,order,subjectNoun,plain) {
    const row=book.rows.get(name),w=plain?undefined:row?.languages[language],arity=row?.declaration.roles.length;
    if(!w) {
      const f=oriented(g.fallback[negative?1:0],order);
      return {subject:0,text:f.replace('{n}',spell(name))+(arity?g.fallback[2]+Array.from({length:arity},(_,i)=>'{'+(i+1)+':acc}').join(g.comma):''),plain:true};
    }
    const s=w.subject?'{S}':'';
    if(modal.has(w.kind)) {
      // The source may fix who acts. Then the words name them.
      const all=g.frames[w.kind](w.by?w.by.g:subjectNoun?.g);
      let f=oriented(all[(w.subject||w.by?0:2)+(negative?1:0)]??all[negative?1:0],order);
      if(w.by)f=f.replace(/\{S(?::(\w+))?\}/gu,(_,c)=>definite(kase(w.by.text,c??'nom')));
      if(!w.subject&&f.includes('{S'))return null;
      return {subject:w.subject,text:f.replace('{to}',w.to??'').replace('{as}',w.as??'').replace('{zu}',w.zu??w.to??'')};
    }
    let vp=w[negative?'no':'yes'];
    const own=w.about?w.about+' ':'';
    if(vp===undefined)return {subject:w.subject,text:oriented(g.false,order)+(w.subject?'{S} ':own)+w.yes};
    if(Array.isArray(vp))vp=order==='sub'?vp[1]+' '+vp[0]:vp[0]+' '+vp[1];
    return {subject:w.subject,own:own||undefined,text:own+(s+' '+vp).trim()};
  }
  // "[A]" stands for a total that the list after the comparison defines.
  const letters=new Map();
  const letter=(k,sort)=>{const id='#'+k+'|'+(sort??'');if(!letters.has(id))letters.set(id,{id,sort,path:'#',the:'['+k+']',a:'['+k+']',noun:{the:'['+k+']'}});return letters.get(id)};
  const nounOf=(x,scope)=>x[0]==='role'?scope.find(v=>v.id===x[1])?.noun:undefined;
  function term(x,scope,c='nom',sort) {
    if(x[0]==='role'&&typed?.has(x[1]))return typed.get(x[1])(c);
    if(x[0]==='role'){const v=scope.find(v=>v.id===x[1]);return v?v.loose?kase(v.the,c):definite(kase(v.the,c)):null}
    if(x[0]==='value')return number(x[1],sort,c);
    // A unit without words is still named.
    if(x[0]==='measured')return number(x[1],x[2])+(book.units[x[2]]?.[language]||book.values[x[2]]?.[x[1]]||book.dates.has(x[2])?'':' ('+spell(x[2])+')');
    // A plain total reads as words. Anything else is a formula with every
    // inner operation in parentheses, so its grouping is visible.
    if(x[0]==='add'&&flatten('add',x).every(isTerm)){const parts=flatten('add',x).map(y=>term(y,scope,'dat',sort));return parts.includes(null)?null:g.sum+series(parts,g.and)}
    if(isFormula(x)){const parts=x.slice(1).map(y=>{const t=term(y,scope,'nom',x[0]==='mul'?undefined:sort);return t!==null&&isFormula(y)?'('+t+')':t});return parts.includes(null)?null:parts.join(signs[x[0]])}
    return null;
  }
  const series=(parts,last)=>parts.length<2?parts.join(''):parts.slice(0,-1).join(g.comma)+last+parts.at(-1);
  function call(x,negative,scope,order,gap=false,plain=false) {
    const [,name,args]=x,row=book.rows.get(name);
    if(row&&row.declaration.roles.length!==args.length)return null;
    const s=book.rows.get(name)?.languages[language]?.subject;
    const f=row?frames(name,negative,order,s?nounOf(args[s-1],scope):undefined,plain):
      {text:oriented(g.fallback[negative?1:0],order).replace('{n}',spell(name))+(args.length?g.fallback[2]+args.map((_,i)=>'{'+(i+1)+':acc}').join(g.comma):'')};
    if(!f)return null;
    let text=f.text;
    const context=!plain&&row?.languages[language]?.context;
    // The passage names its case once. Any other case is named here.
    const elsewhere=context&&!(topic&&args[context-1][0]==='role'&&args[context-1][1]===topic);
    if(elsewhere){if(gap)return null;text=g.regarding.replace('{x','{'+context)+text}
    if(gap){const own=f.own??'{S} ';if(!text.startsWith(own))return null;text=text.slice(own.length)}
    const fresh=x.intro;
    if(fresh){if(plain||!row)return null;text=unmarked(text,f,fresh.i,scope.find(v=>v.id===fresh.id))}
    if(dated) {
      const i=dateField(name);
      if(negative||plain||i<0||args[i][1]!==dated||args[i][0]!=='role'||!text.endsWith(onDate(i+1)))return null;
      text=text.slice(0,-onDate(i+1).length);
    }
    if(typed)args.forEach((a,i)=>{if(a[0]==='role'&&typed.has(a[1]))text=unmarked(text,f,i,scope.find(v=>v.id===a[1]),true)});
    let bad=false;
    text=text.replace(/\{(S|\d+)(?::(\w+))?\}/gu,(_,k,c)=>{
      const i=(k==='S'?f.subject:Number(k))-1,t=fresh?.i===i?newcomer(scope.find(v=>v.id===fresh.id),fresh.by,c??'nom'):term(args[i],scope,c??'nom',row?.declaration.roles[i][1]);
      if(t===null)bad=true;
      return t;
    });
    return bad?null:g.join(text)+(plain?'':gloss(x,negative,scope));
  }
  // --- Who the conclusion is about. "The person must keep it if the person
  // is a garage" is a duty of a garage. A test that says what kind of
  // thing a field is can stand in the conclusion instead of the field.
  // Later words say "the garage", so the noun must be a word of the term.
  let typed=null;
  const kind1=n=>{const w=book.rows.get(n)?.languages[language];return w?.term&&w.genus&&w.subject===1&&!w.context?w:null};
  const kinds1=[...book.rows.keys()].filter(kind1);
  const concludes=w=>!!w?.subject&&!['definition','term','requirements','applicability'].includes(w.kind);
  // The term with everybody else in it: "a keeper of the property".
  function termed(w,args,scope) {
    let bad=false;
    const t=w.term.replace(/\{(\d+)(?::(\w+))?\}/gu,(_,k,c)=>{const s=term(args[k-1],scope,c??'nom');if(s===null)bad=true;return s});
    return bad?null:g.join(t);
  }
  const carries=(w,v)=>v.unique&&!v.again&&!!v.noun.bare&&alone(w.term.replace(/\{[^}]*\}/gu,' '),v.noun.bare);
  const onlyFirst=(w,c)=>form==='sub'&&c!=='nom'&&!(c==='acc'&&(w.g==='f'||w.g==='n'));
  // The conclusion with these terms in it, and where each term stands.
  // Whoever a term mentions and the conclusion does not comes in with "a".
  function announce(name,args,tests,scope) {
    const by=new Map(tests.map(t=>[t[2][0][1],t])),known=new Set(args.filter(a=>a[0]==='role').map(a=>a[1]));
    if(by.size<tests.length||args.filter(a=>by.has(a[1])).length<by.size)return null;
    const place=i=>'\u0004'+i+'\u0005',fields=args.map((a,i)=>[a[1],i]).filter(([id],i)=>args[i][0]==='role'&&id!==topic);
    const render=words=>{typed=words;try{return call(['call',name,args],false,scope,'main')}finally{typed=null}};
    const marks=[...by.keys()],draft=render(new Map(fields.map(([id,i])=>[id,()=>place(i)])));
    if(!draft)return null;
    const at=id=>draft.indexOf(place(fields.find(f=>f[0]===id)[1])),words=new Map(),spans=[],first=new Set();
    for(const id of marks.toSorted((a,b)=>at(a)-at(b))) {
      const [,n,own]=by.get(id),w=kind1(n);
      let bad=false;
      const t=w.term.replace(/\{(\d+)(?::(\w+))?\}/gu,(_,k,c)=>{
        const a=own[k-1],v=a[0]==='role'?scope.find(v=>v.id===a[1]):null;
        if(a[0]==='role'&&(!v||by.has(v.id))){bad=true;return ''}
        // A field that comes later is first mentioned here.
        if(v&&known.has(v.id)&&!first.has(v.id)&&v.id!==topic&&v.unique&&!v.again&&args.some(a=>a[1]===v.id)&&at(v.id)>at(id)){first.add(v.id);return kase(v.a,c??'nom')}
        if(v&&!known.has(v.id)){if(!v.unique||v.again)bad=true;known.add(v.id);return kase(v.a,c??'nom')}
        const s=term(a,scope,c??'nom');if(s===null)bad=true;return s;
      });
      if(bad)return null;
      words.set(id,c=>onlyFirst(w,c)?null:t);spans.push([id,g.join(t)]);
    }
    const text=render(words);
    return text&&{text,spans};
  }
  // Which conclusions do these words announce, with terms in them?
  function announced(t,pool,local) {
    const out=[],low=t.toLowerCase(),shown=(v,x)=>Object.values(typeof x==='string'?[x]:x).some(f=>seen1(f,low));
    const guesses=[];
    for(const n of kinds1) {
      const w=kind1(n),sorts=book.rows.get(n).declaration.roles.map(r=>r[1]);
      if(!w.term.split(/\{[^}]*\}/u).every(x=>low.includes(x.replace(/־$/u,'').trim().toLowerCase())))continue;
      const others=sorts.slice(1).reduce((acc,s)=>acc.flatMap(l=>[...pool.filter(v=>v.sort===s&&(shown(v,v.a)||shown(v,v.the))).map(v=>['role',v.id]),...literals(t,s).map(v=>['value',v])].map(a=>[...l,a])),[[]]);
      for(const v of pool)if(v.sort===sorts[0]&&carries(w,v))for(const more of others)if(!more.some(a=>a[1]===v.id))guesses.push(['call',n,[['role',v.id],...more]]);
    }
    if(guesses.length)for(const d of doc.relations) {
      const w=book.rows.get(d.name)?.languages[language];
      if(!concludes(w)||(book.local[d.name]?d.name:null)!==local)continue;
      const fields=d.roles.map(([,s],i)=>i===w.context-1?[{a:['role',unnamed.id]}]:[...guesses.filter(q=>pool.find(v=>v.id===q[2][0][1]).sort===s).map(q=>({a:q[2][0],q})),
        ...pool.filter(v=>v.sort===s&&shown(v,v.the)).map(v=>({a:['role',v.id]})),...literals(t,s).map(v=>({a:['value',v]}))]);
      for(const xs of fields.reduce((acc,ys)=>acc.flatMap(l=>ys.filter(y=>!l.some(z=>z.a[0]==='role'&&z.a[1]===y.a[1])).map(y=>[...l,y])),[[]])) {
        const tests=xs.map(x=>x.q).filter(Boolean),args=xs.map(x=>x.a);
        topic=w.context?unnamed.id:null;
        if(!tests.length||announce(d.name,args,tests,[...pool,unnamed])?.text!==t)continue;
        const own=args.map((a,i)=>i===w.context-1?[{...unnamed,sort:d.roles[i][1]},...pool.filter(v=>v.sort===d.roles[i][1])]:[a[0]==='value'?{...unnamed,id:'~is'+i,sort:d.roles[i][1],the:'\u0003'+i,a:'\u0003'+i}:pool.find(v=>v.id===a[1])]);
        const news=[...new Set(tests.flatMap(q=>q[2].slice(1)).filter(a=>a[0]==='role'&&!args.some(b=>b[1]===a[1])).map(a=>a[1]))].map(id=>pool.find(v=>v.id===id));
        for(const scope of own.reduce((acc,vs)=>acc.flatMap(l=>vs.map(v=>[...l,v])),[[]])) {
          if(new Set([...scope,...news].map(v=>v.id)).size<scope.length+news.length)continue;
          const contexts=phrased.some(n=>book.rows.get(n).languages[language].context);
          out.push({name:d.name,scope,given:args.flatMap((a,i)=>a[0]==='value'?[['~is'+i,a]]:[]),cases:w.context?[scope[w.context-1]]:contexts?[null,...scope]:[null],tests,news});
        }
      }
    }
    return out;
  }

  // --- When. A conclusion that ends with a date can go on to say what
  // happened on it: "from the date on which the buyer received it". Inside
  // those words no test repeats the date.
  let dated=null;
  const onDate=k=>g.dating.on.replace('{k}','{'+k+'}');
  // The field that the words of this test end with, if it is a date.
  const dateField=n=>{const r=book.rows.get(n),w=r?.languages[language];if(!g.dating||!w||modal.has(w.kind)||typeof w.yes!=='string')return -1;return r.declaration.roles.findIndex(([,s],i)=>book.dates.has(s)&&w.yes.endsWith(onDate(i+1)))};
  const happens=(x,id)=>x[0]==='and'||x[0]==='or'?x.slice(1).every(y=>happens(y,id)):x[0]==='some'?happens(x[3],id):
    x[0]==='call'&&(i=>i>=0&&x[2][i][1]===id&&x[2][i][0]==='role'&&x[2].filter(a=>a[0]==='role'&&a[1]===id).length===1)(dateField(x[1]));
  const atEnd=(t,v)=>v.unique&&!v.again&&book.dates.has(v.sort)&&!!v.noun.bare&&t.endsWith(v.noun.bare);
  function during(v,f){const before=[dated,cache];dated=v.id;cache=new Map();try{return f()}finally{[dated,cache]=before}}

  // --- First mention. "There is a vehicle such that the buyer bought the
  // vehicle and the vehicle is a used vehicle" says no more than "the buyer
  // bought a used vehicle". The test that mentions somebody first brings
  // them in, and may take a defined term as their noun.
  const naming1=n=>{const r=book.rows.get(n),w=r?.languages[language];return w?.term&&w.genus&&w.subject===1&&r.declaration.roles.length===1?w:null};
  const unmarked=(text,f,i,v,sure)=>{const k=i+1===f.subject&&/\{S\b/u.test(text)?'S':String(i+1);return g.indefinite?.(text,k,v?.noun.g,sure)??text};
  function newcomer(v,by,c) {
    if(!by)return kase(v.a,c);
    const w=naming1(by);
    // Only the first form of a term is known where nouns have cases.
    return !w||form==='sub'&&c!=='nom'&&!(c==='acc'&&(w.g==='f'||w.g==='n'))?null:w.term;
  }
  const isNew=x=>!!x.intro&&x[0]==='and';
  const conjuncts=(x,at)=>{const out=[];(function walk(y,a){a=y.home??a;if(y[0]==='and'&&!y.intro){walk(y[1],a+'.l');walk(y[2],a+'.r')}else out.push([y,a])})(x,at);return out};
  const unread=x=>{if(!Array.isArray(x))return x;const y=x.map(unread);if(x.home!==undefined)y.home=x.home;return y};
  // The same tests without "there is", or nothing if a test inside a
  // denial or an alternative mentions them first.
  function introduced(x,at='') {
    const binders=[];
    let body=x,a=at;
    while(body[0]==='some'&&!ranged(body)&&!valued(body)){const v=all.find(v=>v.id===body[1]);if(!v?.unique||v.again)return null;binders.push(v);a=(body.home??a)+'.r';body=body[3]}
    if(!binders.length)return null;
    body=unread(body);
    let parts=conjuncts(body,a);
    for(const v of binders) {
      const i=parts.findIndex(([p])=>within(p,v.id)),[p,pa]=parts[i]??[];
      if(p?.[0]!=='call'||p.intro||!book.rows.get(p[1])?.languages[language])return null;
      const at=p[2].flatMap((y,j)=>y[0]==='role'&&y[1]===v.id?[j]:[]),w=book.rows.get(p[1]).languages[language];
      if(at.length!==1||w.context===at[0]+1)return null;
      const [q,qa]=parts[i+1]??[],by=q?.[0]==='call'&&naming1(q[1])&&q[2][0][1]===v.id?q[1]:null,intro={id:v.id,i:at[0],by};
      const c=home(p,pa);c.intro=intro;
      let y=c;
      if(by){y=['and',c,home(q,qa)];y.intro=intro;y.home=pa}
      parts=[...parts.slice(0,i),[y,pa],...parts.slice(i+(by?2:1))];
    }
    const own=parts.map(([y,b])=>home(y,b));
    return {vs:binders.map(v=>({...v,fresh:true})),body:own.length===1?own[0]:own.reduce((l,r)=>['and',l,r])};
  }
  // One test that brings somebody in is as short as any other test.
  const brief=(x,at='')=>{if(!flow||x[0]!=='some'||ranged(x)||valued(x))return null;const y=introduced(x,at);return y&&(y.body[0]==='call'||isNew(y.body))?y:null};
  // Reading: whoever comes in with "a" belongs to the smallest group of
  // tests that mentions them, and must come first in it.
  function closed(x,vs) {
    const place=(y,v)=>{
      if(y.intro?.id===v.id)return ['some',v.id,v.sort,y];
      if(y[0]==='call'||!Array.isArray(y))return null;
      const kids=y.map((z,i)=>i&&Array.isArray(z)&&within(z,v.id)?i:0).filter(Boolean);
      if(kids.length===1){const z=place(y[kids[0]],v);return z&&y.with(kids[0],z)}
      if(y[0]!=='and')return null;
      const ps=conjuncts(y,'').map(p=>p[0]),used=ps.filter(p=>within(p,v.id));
      return used[0].intro?.id===v.id&&!used.slice(1).some(p=>JSON.stringify(marks(p)).includes('"'+v.id+'"'))?['some',v.id,v.sort,y]:null;
    };
    const marks=p=>[p.intro?.id,...(Array.isArray(p)?p.filter(Array.isArray).map(marks):[])];
    const order=(function walk(p){return !Array.isArray(p)?[]:[...(p.intro?[p.intro.id]:[]),...p.flatMap(walk)]})(x);
    for(const v of vs.toSorted((a,b)=>order.indexOf(a.id)-order.indexOf(b.id))) {
      if(!order.includes(v.id))return null;
      x=place(x,v);if(!x)return null;
    }
    return x;
  }
  const terms1=[...book.rows.keys()].filter(naming1);
  // "Buyer" inside "the buyer" brings nobody in, also where the article is
  // a letter of the same word.
  const alone=(s,f)=>{
    const letter=c=>c!==undefined&&/\p{L}/u.test(c);
    for(let at=s.indexOf(f);at>=0;at=s.indexOf(f,at+1))if(!letter(s[at+f.length])&&(!letter(s[at-1])||language==='he'&&/[בלכמשו]/u.test(s[at-1])&&!letter(s[at-2])))return true;
    return false;
  };
  function newcomers(s,scope) {
    const vs=all.filter(v=>v.unique&&!v.again&&!scope.some(w=>w.id===v.id)&&([...cases].some(c=>alone(s,kase(v.a,c)))||terms1.some(n=>couldBe(v,book.rows.get(n).declaration.roles[0][1])&&alone(s,naming1(n).term)))).slice(0,5);
    return vs.reduce((acc,v)=>[...acc,...acc.filter(l=>!l.some(w=>w.id===v.id)).map(l=>[...l,{...v,fresh:true}])],[[]]).slice(1);
  }
  const opened=(s,scope,order)=>[...parse(s,scope,order),...newcomers(s,scope).flatMap(vs=>parse(s,[...scope,...vs],order).map(x=>closed(x,vs)).filter(Boolean))];
  const openedGaps=(s,scope,order)=>[...look(s,scope,order).gapped,...newcomers(s,scope).flatMap(vs=>look(s,[...scope,...vs],order).gapped.map(x=>closed(x,vs)).filter(Boolean))];
  const ids=scope=>scope.map(v=>v.id+(v.fresh?'*'+JSON.stringify(v.a):'')).join();

  const sortOf=(x,scope)=>x[0]==='sum'?x[2][1]:x[0]==='role'?scope.find(v=>v.id===x[1])?.sort:x[0]==='measured'?x[2]:x[0]==='add'||x[0]==='sub'?sortOf(x[1],scope)??sortOf(x[2],scope):undefined;
  function relation(frame,a,bs,scope,order,gap=false) {
    let f=oriented(frame,order);
    if(!f)return null;
    if(gap){if(!f.startsWith('{a} '))return null;f=f.slice(4)}
    const sort=sortOf(a,scope)??bs.map(b=>sortOf(b,scope)).find(Boolean);
    const [ta,...tb]=[a,...bs].map(t=>term(t,scope,'nom',sort));
    if(ta===null||tb.includes(null))return null;
    const cop=g.copula?.(nounOf(a,scope)?.g)??{};
    return g.join(f.replace('{is}',cop.is).replace('{isnt}',cop.isnt).replace('{a}',ta).replace('{b}',frame===g.oneof?tb.join(g.comma):tb[0]).replace('{c}',tb[1]??''));
  }

  // --- Planning. A phrase is text pieces plus what the checker needs.
  // Pieces keep the address of the test they print.
  const piece=(t,at)=>({t,at});
  const aDate=(a,b,scope)=>isTerm(a)&&isTerm(b)&&[a,b].some(t=>book.dates.has(sortOf(t,scope)));
  const atomText=(x,scope,order,gap)=>{
    if(isNew(x))return atomText(x[1],scope,order,gap);
    const b=brief(x);
    if(b)return atomText(b.body,[...scope,...b.vs],order,gap);
    if(isJoined(x))return gap?null:together(x,scope,order);
    const [op]=x,y=op==='not'?x[1]:x,e=valued(x);
    if(ranged(y)) {
      const [,c,t]=y[3],v=reach(y[2],t[1],t[3],scope);
      return v&&call(c,op==='not',[...scope,{...v,id:y[1]}],order,gap);
    }
    if(e) {
      const [,c,t]=x[3],the=naming(e,c[2],scope);
      return the===null||gap?null:atomText(['compare',t[1],['role',e.id],t[3]],[...scope,{id:e.id,sort:e.sort,the,noun:e}],order);
    }
    if(y[0]==='call')return call(y,op==='not',scope,order,gap);
    if(y[0]==='applies'){const t=!gap&&call(y[2],false,scope,'main');return t?g.applies[op==='not'?1:0].replace('{n}',spell(y[1]))+t:null}
    if(y[0]==='equal'&&aDate(y[1],y[2],scope))return relation(g.dated[op==='not'?'≠':'='],y[1],[y[2]],scope,order,gap);
    if(y[0]==='equal')return relation(op==='not'?g.isnt:g.is,y[1],[y[2]],scope,order,gap);
    // Only "=" keeps a denial. The others were turned into their opposite.
    if(y[0]==='compare'&&(op!=='not'||y[1]==='=')&&isQuantity(y[2])&&isQuantity(y[3])) {
      const dated=aDate(y[2],y[3],scope);
      return relation((dated?g.dated:g.compare)[op==='not'?'≠':y[1]],y[2],[y[3]],scope,order,gap);
    }
    return null;
  };
  // "A day after 5 February 1988", as if it were a participant.
  function reach(sort,test,limit,scope) {
    const b=term(limit,scope,'nom',sort),noun=nounEntry(sort),dated=book.dates.has(sort)||book.dates.has(sortOf(limit,scope));
    return b===null?null:{id:'@~'+sort,sort,loose:true,noun,the:g.join((dated?g.when:g.range)[test].replace('{a}',kase(noun.a,'nom')).replace('{b}',b))};
  }
  // "The hearing was set for the date" only says which date is meant. It is
  // no test of its own, so the test of that date stays in its sentence.
  // The value must end the words, or "which" would point at something else.
  const joined=(a,b)=>!!g.which&&b?.[0]==='compare'&&b[2][0]==='role'&&isTerm(b[3])&&b[3][0]!=='role'&&ends(a,b[2][1]);
  const isJoined=x=>x[0]==='and'&&joined(x[1],x[2]);
  function together(x,scope,order) {
    const a=atomText(x[1],scope,order),b=atomText(x[2],scope,'main'),the=term(x[2][2],scope)?.replace(/^⟨/u,'')+' ';
    return a!==null&&b?.startsWith(the)?a+g.which+b.slice(the.length):null;
  }
  // The noun phrase for the value, or nothing if it is of another case.
  function naming(e,args,scope) {
    if(e.context&&!(topic&&args[e.context-1][0]==='role'&&args[e.context-1][1]===topic))return null;
    let bad=false;
    const s=e.the.replace(/\{(\d+)\}/gu,(_,i)=>{const t=term(args[i-1],scope,'nom',book.rows.get(e.name).declaration.roles[i-1][1]);if(t===null)bad=true;return t});
    return bad?null:g.join(s);
  }
  // One phrase can print two tests. Cut it where the second begins.
  function cut(x,at,t,scope) {
    const short=brief(x,at);
    if(short)return cut(short.body,short.body.home??at,t,[...scope,...short.vs]);
    if(isNew(x)) {
      const word=newcomer(scope.find(v=>v.id===x.intro.id),x.intro.by,'nom'),n=word===null?-1:t.indexOf(word),a=x[1].home??at;
      return n<0?[piece(t,a)]:[piece(t.slice(0,n),a),piece(word,x[2].home??at),piece(t.slice(n+word.length),a)].filter(p=>p.t);
    }
    const y=x[0]==='not'?x[1]:x,own=y===x?at:at+'.l',both=(n,a,b)=>n>0&&n<t.length?[piece(t.slice(0,n),a),piece(t.slice(n),b)]:[piece(t,at)];
    if(isJoined(x))return both(t.lastIndexOf(g.which),x[1].home??at+'.l',x[2].home??at+'.r');
    const e=valued(x);
    if(!e&&!ranged(y))return [piece(t,at)];
    const [,c,test]=y[3],a=c.home??own+'.r.l',b=test.home??own+'.r.r';
    if(e){const the=naming(e,c[2],scope);return both(the&&t.startsWith(the)?the.length:0,a,b)}
    const v=reach(y[2],test[1],test[3],scope);
    return both(v&&t.endsWith(v.the)?t.length-v.the.length:0,a,b);
  }
  const subjectOf=x=>{
    if(isNew(x))return subjectOf(x[1]);
    const b=brief(x);
    if(b)return subjectOf(b.body);
    const z=x[0]==='not'?x[1]:x,y=ranged(z)?z[3][1]:z;
    if(y[0]==='call'){const w=book.rows.get(y[1])?.languages[language];return w?.about?['about',w.about]:w?.subject?y[2][w.subject-1]:null}
    return y[0]==='equal'?y[1]:y[0]==='compare'?y[2]:null;
  };
  // A subject can be borrowed only from a phrase that begins with it.
  // "This rule does not permit the board to meet" does not.
  const lends=(x,scope,order)=>atomText(x,scope,order,true)!==null;
  // "It is not the case that" would run on into whatever follows.
  const runsOn=x=>isJoined(x)||x[0]==='applies'||x[0]==='not'&&x[1][0]==='applies'||x[0]==='not'&&x[1][0]==='call'&&!!book.rows.get(x[1][1])?.languages[language]&&!modal.has(book.rows.get(x[1][1]).languages[language].kind)&&book.rows.get(x[1][1]).languages[language].no===undefined;
  const same=(a,b)=>a&&b&&(a[0]==='role'||a[0]==='about')&&JSON.stringify(a)===JSON.stringify(b);
  const length=ps=>ps.reduce((n,p)=>n+(p.t?.length??0),0);

  function compose(x,scope,order,options,at='') {
    at=x.home??at;
    const fits=(ps,test=x)=>ps&&ps.every(Boolean)&&decodes(text(ps),test,scope,order)?ps:null;
    // Lists and introductions add a lead and nothing else. Their parts were
    // read already and the finished passage is read again as a whole.
    const later=ps=>options.strict?fits(ps):ps&&ps.every(Boolean)?ps:null;
    const atom=atomText(x,scope,order);
    // An unlucky choice of words costs this one test its phrase, no more.
    const quoted=()=>{const y=x[0]==='not'?x[1]:x,t=y[0]==='call'&&call(y,x[0]==='not',scope,order,false,true);return t?fits([piece(t,at)]):null};
    const said=atom&&(fits(cut(x,at,atom,scope))??quoted());
    // A value without an introduction has no longer form here. The whole
    // provision is then planned again with every introduction in place.
    const short=x[0]==='not'?x[1]:x;
    if(said||x.intro||atom&&x[0]!=='and'||ranged(short)||valued(short))return said||null;
    const [op]=x;
    if(op==='and'||op==='or') {
      const parts=[];
      (function walk(y,a){if(y[0]===op&&!y.intro){walk(y[1],a+'.l');walk(y[2],a+'.r')}else parts.push([y,y.home??a])})(x,at);
      if(op==='and')for(let i=1;i<parts.length;i++)if(joined(parts[i-1][0],parts[i][0]))parts.splice(i-1,2,[['and',home(...parts[i-1]),home(...parts[i])],parts[i-1][1]]);
      const rebuild=ps=>ps.map(p=>p[0]).reduce((l,r)=>[op,l,r]);
      const inline=(ps,joiner,limit=3,form=order)=>{
        if(ps.length>limit||ps.length>1&&ps.some(([y])=>runsOn(y)))return null;
        const out=[];
        for(const [i,[y,a]] of ps.entries()) {
          if(i)out.push(piece(i===ps.length-1?joiner:g.comma,at));
          const shared=i&&options.share&&lends(ps[i-1][0],scope,form)&&same(subjectOf(ps[i-1][0]),subjectOf(y));
          const t=shared&&atomText(y,scope,form,true)||atomText(y,scope,form);
          if(!t)return null;
          out.push(...cut(y,a,t,scope));
        }
        return length(out)<230?out:null;
      };
      const list=(ps,lead,before=[])=>[...before,piece(lead,at),...ps.flatMap(([y,a],i)=>{
        const body=compose(y,scope,'main',options,a);
        return [{open:i+1},...(body??[null]),{close:i+1}];
      })];
      if(options.fluent) {
        if(op==='and'&&parts.length===2) {
          const [[p],[q]]=parts;
          if(p[0]==='compare'&&q[0]==='compare'&&p[1]==='≥'&&q[1]==='≤'&&same(p[2],q[2])&&isTerm(p[3])&&isTerm(q[3])) {
            const t=relation(g.between,p[2],[p[3],q[3]],scope,order),r=t&&fits([piece(t,at)]);
            if(r)return r;
          }
        }
        if(op==='or'&&parts.length>1&&parts.every(([y])=>y[0]==='equal'&&same(y[1],parts[0][0][1])&&isTerm(y[2]))) {
          const t=relation(g.oneof,parts[0][0][1],parts.map(([y])=>y[2]),scope,order),r=t&&fits([piece(t,at)]);
          if(r)return r;
        }
        if(op==='and') {
          let k=parts.length;
          while(k>1&&parts[k-1][0][0]==='not'&&parts[k-1][0][1][0]==='call')k--;
          if(k<parts.length&&k>0&&!(k===1&&runsOn(parts[0][0]))) {
            const out=parts.slice(k).map(([y,a])=>[y[1],a+'.l']);
            const exceptions=inline(out,g.or,2,'main');
            if(exceptions) {
              const base=k===1?compose(parts[0][0],scope,order,options,parts[0][1]):inline(parts.slice(0,k),g.and);
              const r=(base&&fits([...base,piece(g.unless,at),...exceptions]))??
                (k>1&&fits(list(parts.slice(0,k),':',[piece(g.all.slice(0,-1)+g.unless,at),...exceptions])));
              if(r)return r;
            }
          }
        }
        // Right after the "if" of the rule this would read "if if".
        if(op==='or'&&order!=='sub'&&g.then&&parts.length===2&&parts[0][0][0]==='not'&&parts[1][0][0]!=='not') {
          const a=atomText(parts[0][0][1],scope,order),b=a&&compose(parts[1][0],scope,order,options,parts[1][1]);
          const r=b&&fits([piece(g.then[0],at),piece(a,parts[0][1]+'.l'),piece(g.then[1],at),...b]);
          if(r)return r;
        }
        const r=fits(inline(parts,g[op]));
        if(r)return r;
      }
      return later(list(parts,op==='and'?g.all:g.any));
    }
    if(op==='not'&&(x[1][0]==='and'||x[1][0]==='or')) {
      const inner=x[1],parts=[];
      (function walk(y,a){if(y[0]===inner[0]){walk(y[1],a+'.l');walk(y[2],a+'.r')}else parts.push([y,a])})(inner,at+'.l');
      return later([piece(inner[0]==='or'?g.none:g.notall,at),...parts.flatMap(([y,a],i)=>[{open:i+1},...(compose(y,scope,'main',options,a)??[null]),{close:i+1}])]);
    }
    // Whatever is said about a local participant runs to the end of the
    // words that introduce it, so these can only close a phrase.
    if(flow&&op==='some') {
      const y=introduced(x,at),ps=y&&compose(y.body,[...scope,...y.vs],order,options,at);
      if(ps)return later(ps);
    }
    for(const [lead,shape,suffix] of leads) {
      const b=match(shape,x);
      if(!b)continue;
      const v=all.find(v=>v.id===b.id),body=compose(b.body,[...scope,v],'main',options,at+suffix);
      const words=opening(lead,v,b,scope,order);
      return body&&later([piece(leadsList(body[0]?.t)?clipped(words):words,at),...body]);
    }
    const inner=op==='not'?x[1]:x,own=op==='not'?at+'.l':at,items=(ps,lead)=>[piece(lead,at),...ps.flatMap((p,i)=>[{open:i+1},...(p??[null]),{close:i+1}])];
    if(usesTotals(inner)) {
      const names=[],defined=[];
      const hoist=(y,a)=>{
        if(!isTotal(y))return isTerm(y)?y:[y[0],hoist(y[1],a+'.l'),hoist(y[2],a+'.r')];
        const k=g.letters[lettered++]??'?',v=letter(k,y[0]==='sum'?y[2][1]:undefined);
        names.push(v);defined.push([k,y,a]);return ['role',v.id];
      };
      const test=[inner[0],inner[1],hoist(inner[2],own+'.l'),hoist(inner[3],own+'.r')],plain=op==='not'?['not',test]:test;
      const t=atomText(plain,[...scope,...names],order);
      return t&&later(items(defined.map(([k,y,a])=>{
        const [words,vs]=total(y),body=y[0]==='size'?[]:compose(y[3],[...scope,...vs],'main',options,a+'.r');
        return body&&[piece('['+k+']'+g.stands+(leadsList(body[0]?.t)?clipped(words):words),a),...body];
      }),t+g.where));
    }
    if(inner[0]==='across') {
      const [,whole,sources,claim,pairs]=inner,say=(y,a)=>compose(y,scope,'main',options,own+a),A=g.across;
      const change=sources?items(sources.map((y,i)=>say(y,'.l.'+i+'.test')),A.these):[piece(A.open,at)];
      const match=pairs.map(([a,b],i)=>{const h=say(a,'.view.'+i+'.test');if(key(a)===key(b))return h;const t=say(b,'.view.'+i+'.other');return h&&t&&[piece(A.here,at),...h,piece(A.there,at),...t]});
      const body=say(claim,'.r');
      return later(items([change,...(pairs.length?[items(match,A.match)]:[]),body&&[piece(A.claim,at),...body]],A.lead[(whole?0:2)+(op==='not'?1:0)]));
    }
    return null;
  }
  // The words that introduce a total, and the participants they bring in.
  const intro=v=>kase(v.a,'dat')+(v.again?' ('+(g.again[v.noun.g]??g.again.m)+')':'');
  const plainly=v=>v.unique?v.noun.bare:g.bare?.(kase(v.a,'nom'))??kase(v.a,'nom');
  const local=id=>all.find(v=>v.id===id);
  const totals={count:v=>g.total.count.replace('{bare}',plainly(v)),size:sort=>g.total.size.replace('{bare}',nounEntry(sort).bare),
    each:v=>g.total.each.replace('{bare}',plainly(v)),sum:v=>g.total.sum.replace('{v}',kase(v.the,'acc'))};
  function total(y) {
    if(y[0]==='size')return [totals.size(y[1]),[]];
    if(y[0]==='count')return [totals.count(local(y[1])),[local(y[1])]];
    const vs=[...y[1],y[2]].map(([id])=>local(id)),v=vs.at(-1);
    return [vs.length===1?totals.each(v):totals.sum(v)+series(vs.map(intro),g.and)+g.total.over,vs];
  }
  let lettered=0;
  const leads=[['some','some','.r'],['no','none','.l.r'],['every','every','.r'],['notevery','notevery','.l.r'],['many','count','.l.r']];
  function match(shape,x) {
    const inner=x[0]==='not'?x[1]:x;
    if(shape==='count')return x[0]==='compare'&&x[2][0]==='count'&&isQuantity(x[3])?{id:x[2][1],body:x[2][3],test:x[1],limit:x[3]}:null;
    const op=shape==='some'||shape==='none'?'some':'every',negative=shape==='none'||shape==='notevery';
    return inner[0]===op&&(x[0]==='not')===negative?{id:inner[1],body:inner[3]}:null;
  }
  // "Such that it holds: all of these hold:" says it twice.
  const leadsAt=(s,at)=>[g.all,g.any,g.none,g.notall].some(t=>s.startsWith(t,at));
  const leadsList=t=>[g.all,g.any,g.none,g.notall].includes(t);
  const clipped=s=>g.clip&&s.endsWith(g.clip)?s.slice(0,-g.clip.length):s;
  function opening(lead,v,options={},scope=[],order='main') {
    if(options.limit)return introduce(lead,v,options,scope,order);
    const id='opening'+[lead,v.key??v.id,order,options.test,options.words,options.one].join('|');
    if(!cache.has(id))cache.set(id,introduce(lead,v,options,scope,order));
    return cache.get(id);
  }
  function introduce(lead,v,{test,limit,words,one},scope,order) {
    const n=words??(limit&&term(limit,scope)),counted=n!==undefined,name=v.unique?v.noun.bare:g.bare?.(kase(v.a,'nom'))??kase(v.a,'nom'),single=one??limit?.[1]==='1';
    const again=v.again&&!counted?' ('+(g.again[v.noun.g]??g.again.m)+')':'';
    // "Every second person" would mean every other person.
    const frame=single?g.single:!v.unique&&g[lead+'choice']||g[lead];
    return g.join(oriented(frame,order).replace(/\{a(?::(\w+))?\}/u,(_,c)=>kase(v.a,c??'nom')+again).replace('{bare}',name+again).replace('{about}',g.about?.[v.noun.g]??g.about?.m??'')
      .replace('{test}',counted?g.numbers[test].replace('{n}',n):''));
  }
  let all=[],topic=null;

  function text(ps,depth=[]) {
    let out='';const path=[...depth];
    for(const p of ps) {
      if(p===null)return null;
      if(p.open){path.push(p.open);out+='\n'+'  '.repeat(path.length)+path.join('.')+') '}
      else if(p.close)path.pop();
      else out+=p.t;
    }
    return out;
  }

  // --- Reading. Everything below works on the printed words and on the
  // vocabulary of the whole book. It is never told what the rule says.
  const phrased=[...book.rows].filter(([,r])=>r.languages[language]).map(([n])=>n);
  const spelled=new Map(),constants=new Map(),units=new Set(Object.keys(book.units));
  const index=(m,k,x)=>{if(!m.has(k))m.set(k,new Set());m.get(k).add(x)};
  for(const n of book.rows.keys())index(spelled,spell(n),n);
  (function walk(x) {
    if(!Array.isArray(x))return;
    if(x[0]==='value'&&typeof x[1]==='string')index(constants,spell(x[1]),x[1]);
    if(x[0]==='measured')units.add(x[2]);
    x.forEach(walk);
  })(doc.relations.map(r=>[r.coverage,r.clauses.map(c=>c.body)]));
  const labels=new Map(),sizes=new Set();
  (function walk(x){if(!Array.isArray(x))return;if(x[0]==='applies'&&typeof x[1]==='string')index(labels,spell(x[1]),x[1]);if(x[0]==='size'&&typeof x[1]==='string')sizes.add(x[1]);x.forEach(walk)})(doc.relations.map(r=>[r.coverage,r.clauses.map(c=>c.body)]));
  for(const r of doc.relations)for(const c of r.clauses)index(labels,spell(String(c.label)),c.label);
  // Every noun that a participant of this kind may be given in this rule.
  const nouns=new Map();
  function nounsOf(sort) {
    const id=current+'|'+sort;
    if(!nouns.has(id)) {
      const xs=[g.noun(spell(sort)),book.nouns[sort]?.[language],book.local[current]?.[sort]?.[language],
        ...Object.entries(book.binders).filter(([k])=>k.slice(k.indexOf(':')+1)===sort).map(([,n])=>n[language]),
        ...Object.entries(book.roles).filter(([k])=>{const at=k.lastIndexOf(' ');return compatible(book.rows.get(k.slice(0,at))?.declaration.roles[k.slice(at+1)-1]?.[1],sort)}).map(([,n])=>n[language])].filter(Boolean);
      nouns.set(id,[...new Map(xs.map(n=>[JSON.stringify([n.the,n.a,n.bare,n.g]),n])).values()]);
    }
    return nouns.get(id);
  }
  const nounSorts=new Set([...book.rows.values()].flatMap(r=>r.declaration.roles.map(x=>x[1])).filter(Boolean));
  // The kinds of value that some phrase ends with.
  const lastSorts=new Set(phrased.flatMap(n=>book.rows.get(n).declaration.roles.filter((_,i,rs)=>ends(['call',n,rs.map((_,j)=>['role',String(j)])],String(i))).map(r=>r[1])).filter(Boolean));
  // Two sorts can share a noun, also one that a role lends. Then the words
  // fit either. The final reading tries each sort on its own.
  const alias=new Map();
  const couldBe=(v,s)=>{
    if(compatible(v.sort,s))return true;
    if(free)return false;
    const id=current+JSON.stringify(v.noun?.the);
    if(!alias.has(id))alias.set(id,new Set([...nounSorts].filter(s=>nounsOf(s).some(n=>JSON.stringify(n.the)===JSON.stringify(v.noun?.the)))));
    return alias.get(id).has(s);
  };
  const between=(s,a,b)=>{const out=[];for(let i=s.indexOf(a);i>=0;i=s.indexOf(a,i+1)){const j=s.indexOf(b,i+a.length);if(j<0)break;out.push(s.slice(i+a.length,j))}return out};
  // Every constant the words could be naming, by the sort of its place.
  const seen=new Map();
  function mentioned(s) {
    if(seen.has(s))return seen.get(s);
    const numbers=new Set(),dates=new Set(),names=new Set();
    for(const [n] of s.matchAll(/-?\d+(?:[.,]\d{3})*/gu))numbers.add(n.includes(g.group)?n.replaceAll(g.group,''):n);
    for(const [n] of s.matchAll(/-?\d+/gu))numbers.add(n);
    for(const m of s.matchAll(/(\d{1,2})\D{1,16}(\d{4})/gu))
      for(let k=1;k<13;k++){const v=m[2]+String(k).padStart(2,'0')+m[1].padStart(2,'0'),d=g.date(v);if(d&&s.includes(d))dates.add(v)}
    for(const n of between(s,'“','”')){for(const v of constants.get(n)??[])names.add(v);if(!constants.has(n))names.add(n.replaceAll(' ','_'))}
    const out={numbers:[...numbers],dates:[...dates],names:[...names]};
    seen.set(s,out);return out;
  }
  function literals(s,sort) {
    const m=mentioned(s);
    return [...new Set([...Object.keys(book.values[sort]??{}),...Object.keys(book.values['*']??{}),...m.numbers,...m.names,...(book.dates.has(sort)?m.dates:[])])];
  }
  const cases=['nom','acc','dat','gen'];
  // Which quantities can these words be? `pre` is a Hebrew prefix that has
  // already merged with the first word.
  function terms(s,scope,sort,pre='') {
    const id='terms'+ids(scope)+'|'+sort+'|'+pre+'|'+s;
    if(!cache.has(id))cache.set(id,quantities(s,scope,sort,pre));
    return cache.get(id);
  }
  function quantities(s,scope,sort,pre) {
    const end=s.slice(-1),out=[],is=x=>x!==null&&x.endsWith(end)&&g.join(pre+x)===s;
    for(const v of scope)if(cases.some(c=>is(term(['role',v.id],scope,c))))out.push(['role',v.id]);
    for(const v of literals(s,sort))if(cases.some(c=>is(number(v,sort,c))))out.push(['value',v]);
    for(const u of units)for(const n of mentioned(s).numbers)if(is(term(['measured',n,u],scope)))out.push(['measured',n,u]);
    const sum=g.join(pre+g.sum);
    if(s.startsWith(sum))(function step(rest,xs) {
      for(let at=rest.indexOf(g.and);at>=0;at=rest.indexOf(g.and,at+1))
        for(const a of terms(rest.slice(0,at),scope,sort).filter(isTerm))for(const b of terms(rest.slice(at+g.and.length),scope,sort).filter(isTerm))
          out.push([...xs,a,b].reduce((l,r)=>['add',l,r]));
      for(let at=rest.indexOf(g.comma);at>=0;at=rest.indexOf(g.comma,at+1))
        for(const a of terms(rest.slice(0,at),scope,sort).filter(isTerm))step(rest.slice(at+g.comma.length),[...xs,a]);
    })(s.slice(sum.length),[]);
    for(const [op,sign] of Object.entries(signs))for(let at=s.indexOf(sign);at>=0;at=s.indexOf(sign,at+1)) {
      const part=(w,before)=>{
        const own=op==='mul'?undefined:sort,open=before+'(';
        return [...terms(w,scope,own,before).filter(isTerm),...(w.startsWith(open)&&w.endsWith(')')?terms(w.slice(open.length,-1),scope,own).filter(isFormula):[])];
      };
      const left=part(s.slice(0,at),pre);
      if(left.length)for(const b of part(s.slice(at+sign.length),''))for(const a of left)out.push([op,a,b]);
    }
    return out;
  }
  // The constant before a blank, without a prefix that merges into it.
  const stem=s=>{const m=language==='he'?s.match(/^([\s\S]*?)((?:^|(?<=[\s(]))[^\s(]*־)$/u):null;return m?[m[1],m[2]]:[s,'']};
  let cache=new Map(),announcing=false;
  // "× 100) − 50" is a formula, not item 100.
  const mark=/(?<![×+−]) \d+(?:\.\d+)*\) /u;
  function look(s,scope,order) {
    const id=order+ids(scope)+'|'+s;
    if(cache.has(id))return cache.get(id);
    const out={full:[],gapped:[]};cache.set(id,out);
    if(mark.test(s))return out; // one test never spans a list item
    const add=(gap,x)=>{const to=out[gap?'gapped':'full'],k=key(x);if(!to.some(y=>key(y)===k))to.push(x)};
    // One declaration: fill its blanks from left to right.
    const fill=(name,plain)=>{
      const row=book.rows.get(name),sorts=row.declaration.roles.map(([,x])=>x),w=plain?undefined:row.languages[language];
      const options=i=>[...scope.filter(v=>couldBe(v,sorts[i])).map(v=>['role',v.id]),...literals(s,sorts[i]).map(v=>['value',v])];
      const start=w?.subject?options(w.subject-1):[null];
      const news=w?scope.filter(v=>v.fresh).flatMap(v=>sorts.flatMap((x,i)=>couldBe(v,x)?[null,...terms1].map(by=>({id:v.id,i,by,word:c=>newcomer(v,by,c)})):[])).filter(n=>cases.some(c=>{const t=n.word(c);return t&&s.includes(t)})):[];
      for(const fresh of [null,...news])for(const negative of fresh?[false]:[false,true])for(const subject of fresh&&w.subject===fresh.i+1?[['role',fresh.id]]:start) {
        const f=frames(name,negative,order,subject?nounOf(subject,scope):undefined,plain);
        if(!f)continue;
        for(const gap of w?.subject||w?.about?[false,true]:[false])for(const silent of w?.context&&topic?[true,false]:[false]) {
          let form=f.text;
          if(w?.context&&!silent){if(gap)continue;form=g.regarding.replace('{x','{'+w.context)+form}
          if(gap){const own=f.own??'{S} ';if(!form.startsWith(own))continue;form=form.slice(own.length)}
          if(fresh){if(w.context===fresh.i+1)continue;form=unmarked(form,f,fresh.i,scope.find(v=>v.id===fresh.id))}
          const day=dated?dateField(name):-1;
          if(dated){if(day<0||negative||plain||!form.endsWith(onDate(day+1)))continue;form=form.slice(0,-onDate(day+1).length)}
          const parts=form.split(/(\{(?:S|\d+)(?::\w+)?\})/u),args=Array(sorts.length).fill(null);
          if(dated)args[day]=['role',dated];
          if(subject)args[w.subject-1]=subject;
          if(silent){const v=scope.find(v=>v.id===topic);if(v&&!couldBe(v,sorts[w.context-1]))continue;args[w.context-1]=['role',topic]}
          (function step(i,text,args) {
            const [firm]=stem(text+parts[i]);
            if(!s.startsWith(g.join(firm)))return;
            if(i===parts.length-1) {
              const c=['call',name,args];
              if(fresh) {
                c.intro={id:fresh.id,i:fresh.i,by:fresh.by};
                if(args.includes(null)||args.filter(a=>a[1]===fresh.id&&a[0]==='role').length!==1||call(c,false,scope,order,gap)!==s)return;
                const y=fresh.by?['and',c,['call',fresh.by,[['role',fresh.id]]]]:c;y.intro=c.intro;add(gap,y);return;
              }
              if(!args.includes(null)&&call(c,negative,scope,order,gap,plain)===s)add(gap,negative?['not',c]:c);
              return;
            }
            const [,k,c]=parts[i+1].match(/\{(S|\d+)(?::(\w+))?\}/u),at=(k==='S'?f.subject:Number(k))-1;
            for(const x of fresh?.i===at?[['role',fresh.id]]:args[at]?[args[at]]:options(at)) {
              const word=fresh?.i===at?fresh.word(c??'nom'):term(x,scope,c??'nom',sorts[at]);
              if(word===null||!s.startsWith(g.join(text+parts[i]+word)))continue;
              step(i+2,text+parts[i]+word,args.map((y,j)=>j===at?x:y));
            }
          })(0,'',args);
        }
      }
    };
    for(const name of phrased)fill(name,false);
    for(const [i,form] of g.applies.entries())for(const n of between(s,g.quotes[0],g.quotes[1])) {
      const lead=form.replace('{n}',n);
      if(s.startsWith(lead))for(const l of labels.get(n)??[])for(const c of look(s.slice(lead.length),scope,'main').full)
        if(c[0]==='call'){const x=['applies',l,c];add(false,i?['not',x]:x)}
    }
    const [open,close]=g.quotes;
    if(s.includes(open))for(const n of new Set(between(s,open,close)))for(const name of spelled.get(n)??[])fill(name,true);
    if(g.which)for(let at=s.indexOf(g.which);at>=0;at=s.indexOf(g.which,at+1))
      for(const a of look(s.slice(0,at),scope,order).full)if(a[0]==='call')for(const y of a[2])if(y[0]==='role') {
        const the=term(y,scope)?.replace(/^⟨/u,'');
        for(const b of the?look(the+' '+s.slice(at+g.which.length),scope,'main').full:[]) {
          const x=['and',a,b];
          if(b[2]?.[1]===y[1]&&isJoined(x)&&together(x,scope,order)===s)add(false,x);
        }
      }
    // A value that is said only by its limits.
    if(g.when)for(const sort of lastSorts)if(!scope.some(v=>v.loose))
      for(const test of Object.keys(g.when))for(const b of [...scope.map(v=>['role',v.id]),...literals(s,sort).map(v=>['value',v])]) {
        const v=reach(sort,test,b,scope);
        if(!v||!s.includes(v.the))continue;
        const r=look(s,[...scope,{...v,id:v.id+v.the}],order);
        for(const [gap,xs] of [[false,r.full],[true,r.gapped]])for(const z of xs) {
          const c=z[0]==='not'?z[1]:z,own=JSON.stringify(v.id+v.the),x=c[0]==='call'&&['some',v.id,sort,['and',JSON.parse(JSON.stringify(c).replaceAll(own,JSON.stringify(v.id))),plainUnits(['compare',test,['role',v.id],b])]];
          if(x&&ranged(x)&&atomText(z[0]==='not'?['not',x]:x,scope,order,gap)===s)add(gap,z[0]==='not'?['not',x]:x);
        }
      }
    // A value with a name of its own.
    for(const e of byName.values())if(!scope.some(v=>v.id[0]==='@')) {
      const roles=book.rows.get(e.name).declaration.roles,blanks=[...new Set([...e.the.matchAll(/\{(\d+)\}/gu)].map(m=>Number(m[1])-1))];
      const base=roles.map((_,i)=>i===e.field-1?['role',e.id]:i===e.context-1?['role',topic]:null);
      if(e.context&&!topic)continue;
      const sets=blanks.reduce((acc,i)=>acc.flatMap(a=>[...scope.filter(v=>couldBe(v,roles[i][1])).map(v=>['role',v.id]),...literals(s,roles[i][1]).map(v=>['value',v])].map(t=>a.with(i,t))),[base]);
      for(const args of sets) {
        const the=naming(e,args,scope);
        if(the===null||!s.includes(the))continue;
        for(const t of look(s,[...scope,{id:e.id,sort:e.sort,the,noun:e}],order).full)
          if(t[0]==='compare'&&t[2][0]==='role'&&t[2][1]===e.id&&!(t[3][0]==='role'&&t[3][1]===e.id))add(false,['some',e.id,e.sort,['and',['call',e.name,args],t]]);
      }
    }
    // Comparisons: a few frames with a quantity in each blank.
    const sorts=[...new Set([undefined,...scope.map(v=>v.sort),...units])],copulas=[...new Map(['m','f',undefined].map(x=>[JSON.stringify(g.copula?.(x)),g.copula?.(x)??{}])).values()];
    const frame=(form,build)=>{
      const f=oriented(form,order);
      if(!f)return;
      for(const cop of copulas)for(const gap of [false,true]) {
        let text=f.replace('{is}',cop.is).replace('{isnt}',cop.isnt);
        if(gap){if(!text.startsWith('{a} '))continue;text=text.slice(4)}
        const parts=text.split(/\{[abc]\}/u),holes=[...text.matchAll(/\{([abc])\}/gu)].map(m=>m[1]);
        const cuts=[];
        (function cut(i,at,spans) {
          const [firm,pre]=i<holes.length?stem(parts[i]):[parts[i],''];
          if(i===holes.length){if(s.endsWith(firm)&&s.length-firm.length>=at)cuts.push([...spans.slice(0,-1),{...spans.at(-1),end:s.length-firm.length}]);return}
          for(let k=i?s.indexOf(firm,at):s.startsWith(firm)?0:-1;k>=0;k=i?s.indexOf(firm,k+1):-1) {
            const next=spans.length?[...spans.slice(0,-1),{...spans.at(-1),end:k}]:spans;
            cut(i+1,k+firm.length,[...next,{hole:holes[i],from:k+firm.length,pre}]);
          }
        })(0,0,[]);
        for(const spans of cuts)for(const sort of sorts) {
          const found=gap?{a:scope.map(v=>['role',v.id])}:{};
          if(!spans.every(q=>(found[q.hole]=terms(s.slice(q.from,q.end),scope,sort,q.pre)).length))continue;
          for(const a of found.a)for(const b of found.b)for(const c of found.c??[null]) {
            const kinds=[a,b,c].filter(x=>x?.[0]==='role').map(x=>scope.find(v=>v.id===x[1]));
            if(kinds.some(v=>kinds.some(w=>!couldBe(v,w.sort)&&!couldBe(w,v.sort))))continue;
            build(a,b,c,gap);
          }
        }
      }
    };
    const checked=x=>(a,b,c,gap)=>{const z=x(a,b),y=z[0]==='not'?['not',plainUnits(z[1])]:plainUnits(z);if((isTerm(a)&&isTerm(b)||z[0]==='compare'||z[1]?.[0]==='compare')&&atomText(y,scope,order,gap)===s)add(gap,y)};
    frame(g.is,checked((a,b)=>['equal',a,b]));frame(g.isnt,checked((a,b)=>['not',['equal',a,b]]));
    for(const op of ['≥','≤','>','<','='])for(const forms of [g.compare,g.dated])frame(forms[op],checked((a,b)=>['compare',op,a,b]));
    for(const forms of [g.compare,g.dated])frame(forms['≠'],checked((a,b)=>['not',['compare','=',a,b]]));
    frame(g.between,(a,b,c,gap)=>{if(!gap&&isTerm(b)&&isTerm(c)&&relation(g.between,a,[b,c],scope,order)===s)add(false,['and',plainUnits(['compare','≥',a,b]),plainUnits(['compare','≤',a,c])])});
    return out;
  }
  function split(s,path) {
    // Item numbers carry their full address, so nesting is in the words.
    const items=[];let rest=s;
    for(let i=1;;i++) {
      const mark=[...path,i].join('.')+') ',next=' '+[...path,i+1].join('.')+') ';
      if(!rest.startsWith(mark))return items.length?null:null;
      rest=rest.slice(mark.length);
      let at=rest.indexOf(next);
      while(at>0&&/[×+−]/u.test(rest[at-1]))at=rest.indexOf(next,at+1);
      if(at<0){items.push(rest);return items}
      items.push(rest.slice(0,at));rest=rest.slice(at+1);
    }
  }
  // A long list of exceptions would otherwise be read again from every
  // "unless" in it, twice as often for each further item.
  function parse(s,scope,order,path=[]) {
    const id=['parse',order,path.join('.'),ids(scope),s].join('|');
    if(!cache.has(id))cache.set(id,readings(s,scope,order,path));
    return cache.get(id);
  }
  function readings(s,scope,order,path) {
    const found=[...look(s,scope,order).full];
    const product=(xs,op)=>xs.reduce((acc,ys)=>acc===null?ys:acc.flatMap(l=>ys.map(r=>[op,l,r])),null)??[];
    for(const [lead,op,negative] of [[g.all,'and'],[g.any,'or'],[g.none,'or',1],[g.notall,'and',1]]) {
      if(!s.startsWith(lead+' '))continue;
      const items=split(s.slice(lead.length+1),path);
      if(!items||items.length<2)continue;
      const xs=product(items.map((t,i)=>parse(t,scope,'main',[...path,i+1])),op);
      found.push(...(negative?xs.map(x=>['not',x]):xs));
    }
    for(const v of all)if(!scope.includes(v)) {
      const wrap={some:b=>['some',v.id,v.sort,b],no:b=>['not',['some',v.id,v.sort,b]],
        every:b=>['every',v.id,v.sort,b],notevery:b=>['not',['every',v.id,v.sort,b]]};
      const inside=(full,make)=>{for(const lead of new Set([full,clipped(full)]))if(s.startsWith(lead)&&
          (lead===full||leadsAt(s,lead.length)))for(const b of parse(s.slice(lead.length),[...scope,v],'main',path))found.push(make(b))};
      for(const [name,make] of Object.entries(wrap))inside(opening(name,v,{},[],order),make);
      // A count: find the number between the words around it.
      for(const test of ['≥','≤','>','<','='])for(const one of [false,true]) {
        const [before,after]=opening('many',v,{test,words:'\u0001',one},scope,order).split('\u0001'),[firm,pre]=stem(before);
        if(!s.startsWith(firm))continue;
        for(const tail of new Set([after,clipped(after)]))for(let at=s.indexOf(tail,firm.length);at>=0;at=s.indexOf(tail,at+1)) {
          if(tail!==after&&!leadsAt(s,at+tail.length))continue;
          for(const limit of terms(s.slice(firm.length,at),scope,undefined,pre))
            if((limit[1]==='1')===one)for(const b of parse(s.slice(at+tail.length),[...scope,v],'main',path))
              found.push(['compare',test,['count',v.id,v.sort,b],limit]);
        }
      }
    }
    found.push(...totalled(s,scope,order,path),...versions(s,scope,path));
    const one=oriented(g.oneof,order);
    if(one)for(const v of scope) {
      const lead=relation(g.oneof,['role',v.id],[],scope,order);
      if(lead!==null&&s.startsWith(lead)) {
        (function step(rest,xs) {
          for(const c of literals(rest,v.sort))if(number(c,v.sort)===rest&&xs.length)found.push([...xs,c].map(c=>['equal',['role',v.id],['value',c]]).reduce((l,r)=>['or',l,r]));
          for(let at=rest.indexOf(g.comma);at>=0;at=rest.indexOf(g.comma,at+1)) {
            const word=rest.slice(0,at);
            for(const c of literals(word,v.sort))if(number(c,v.sort)===word)step(rest.slice(at+g.comma.length),[...xs,c]);
          }
        })(s.slice(lead.length),[]);
      }
    }
    const but=g.all.slice(0,-1)+g.unless;
    if(s.startsWith(but))for(let at=s.indexOf(': ');at>=0;at=s.indexOf(': ',at+1))
      for(const e of alternatives(s.slice(but.length,at),scope,'main'))
        for(const b of parse(g.all+s.slice(at+1),scope,order,path))found.push(e.reduce((l,x)=>['and',l,['not',x]],b));
    for(let at=s.indexOf(g.unless);at>=0;at=s.indexOf(g.unless,at+1)) {
      const base=parse(s.slice(0,at),scope,order,path);
      if(base.length)for(const e of alternatives(s.slice(at+g.unless.length),scope,'main'))
        for(const b of base)found.push(e.reduce((l,x)=>['and',l,['not',x]],b));
    }
    if(g.then&&s.startsWith(g.then[0]))for(let at=s.indexOf(g.then[1]);at>=0;at=s.indexOf(g.then[1],at+1))
      for(const a of look(s.slice(g.then[0].length,at),scope,order).full)
        for(const b of parse(s.slice(at+g.then[1].length),scope,order,path))found.push(['or',['not',a],b]);
    for(const op of ['and','or'])for(const xs of inlines(s,g[op],scope,order,path))found.push(xs.reduce((l,r)=>[op,l,r]));
    return once(found).slice(0,3);
  }
  // A comparison, then a list that says what each letter stands for.
  function totalled(s,scope,order,path) {
    const out=[];
    for(let at=s.indexOf(g.where+' ');at>=0;at=s.indexOf(g.where+' ',at+1)) {
      const test=s.slice(0,at),items=split(s.slice(at+g.where.length+1),path);
      if(!items||mark.test(test))continue;
      const read=items.map((t,i)=>defined(t,scope,[...path,i+1]));
      if(new Set(items.map(t=>t.slice(0,3))).size<items.length)continue;
      const sets=read.reduce((acc,ds)=>acc.flatMap(l=>ds.map(d=>[...l,d])),[[]]);
      for(const ds of sets)for(const x of look(test,[...scope,...ds.map(d=>d.v)],order).full) {
        const uses=new Map(ds.map(d=>[d.v.id,0])),inner=x[0]==='not'?x[1]:x;
        if(inner[0]!=='compare')continue;
        const put=y=>y[0]==='role'&&uses.has(y[1])?(uses.set(y[1],uses.get(y[1])+1),ds.find(d=>d.v.id===y[1]).x):y[0] in signs?[y[0],...y.slice(1).map(put)]:y;
        const y=[inner[0],inner[1],put(inner[2]),put(inner[3])];
        if([...uses.values()].every(n=>n===1))out.push(x[0]==='not'?['not',y]:y);
      }
    }
    return out;
  }
  function defined(s,scope,path) {
    const [,k,rest]=s.match(/^\[(.)\]([\s\S]*)$/u)??[],out=[];
    if(!k||!rest.startsWith(g.stands))return out;
    const t=rest.slice(g.stands.length),free=all.filter(v=>!scope.includes(v));
    for(const sort of new Set([...sizes,...nounSorts]))for(const n of nounsOf(sort))if(g.total.size.replace('{bare}',n.bare)===t)out.push({v:letter(k),x:['size',sort]});
    const bodies=(full,vs)=>[...new Set([full,clipped(full)])].flatMap(lead=>t.startsWith(lead)&&(lead===full||leadsAt(t,lead.length))?parse(t.slice(lead.length),[...scope,...vs],'main',path):[]);
    for(const v of free) {
      for(const b of bodies(totals.count(v),[v]))out.push({v:letter(k),x:['count',v.id,v.sort,b]});
      const sum=(vs,b)=>out.push({v:letter(k,v.sort),x:['sum',vs.map(u=>[u.id,u.sort]),[v.id,v.sort],b]});
      for(const b of bodies(totals.each(v),[v]))sum([],b);
      if(t.startsWith(totals.sum(v)))(function step(lead,vs) {
        if(vs.length)for(const b of bodies(lead+g.and+intro(v)+g.total.over,[...vs,v]))sum(vs,b);
        for(const u of free)if(u!==v&&!vs.includes(u)){const next=lead+(vs.length?g.comma:'')+intro(u);if(t.startsWith(next))step(next,[...vs,u])}
      })(totals.sum(v),[]);
    }
    return out;
  }
  // What may change, what must match, and what is then claimed.
  function versions(s,scope,path) {
    const A=g.across,out=[],each=(ts,p)=>ts.map((t,i)=>parse(t,scope,'main',[...p,i+1]).filter(x=>x[0]==='call'));
    const all2=xs=>xs.reduce((acc,ys)=>acc.flatMap(l=>ys.map(y=>[...l,y])),[[]]);
    for(const [i,lead] of A.lead.entries()) {
      if(!s.startsWith(lead+' '))continue;
      const items=split(s.slice(lead.length+1),path);
      if(!items||items.length<2||items.length>3||!items.at(-1).startsWith(A.claim))continue;
      const list=(t,head,p)=>t.startsWith(head+' ')?split(t.slice(head.length+1),p):null;
      const change=items[0]===A.open?[null]:(ts=>ts?all2(each(ts,[...path,1])):[])(list(items[0],A.these,[...path,1]));
      let match=[[]];
      if(items.length===3) {
        const ts=list(items[1],A.match,[...path,2]);
        match=ts?all2(ts.map(t=>{
          const found=parse(t,scope,'main').filter(x=>x[0]==='call').map(x=>[x,x]);
          if(t.startsWith(A.here))for(let at=t.indexOf(A.there);at>=0;at=t.indexOf(A.there,at+1)) {
            const [h,o]=[t.slice(A.here.length,at),t.slice(at+A.there.length)].map(w=>parse(w,scope,'main').filter(x=>x[0]==='call'));
            for(const a of h)for(const b of o)if(key(a)!==key(b))found.push([a,b]);
          }
          return found;
        })):[];
      }
      for(const c of change)for(const m of match)for(const b of parse(items.at(-1).slice(A.claim.length),scope,'main',[...path,items.length])) {
        const x=['across',i<2,c,b,m];out.push(i%2?['not',x]:x);
      }
    }
    return out;
  }
  // Exceptions: one test, or several joined by "or", each excluded.
  function alternatives(s,scope,order) {
    return [...look(s,scope,order).full.map(x=>[x]),...inlines(s,g.or,scope,order)].filter(xs=>xs.every(x=>x[0]==='call'));
  }
  // Every way to cut the words into joined items. An item without a
  // subject takes the subject of the item before it. The last item may
  // be longer than one test, which is how attachment becomes ambiguous.
  function inlines(s,joiner,scope,order,path=[]) {
    const out=[];
    const read=(t,prev)=>{const r=look(t,scope,order);return [...r.full,...(prev&&lends(prev,scope,order)?r.gapped.filter(x=>same(subjectOf(x),subjectOf(prev))):[])]};
    (function step(rest,xs){
      const edge=mark.exec(rest)?.index??Infinity;
      for(let at=rest.indexOf(joiner);at>=0&&at<=edge;at=rest.indexOf(joiner,at+1)) {
        const tail=rest.slice(at+joiner.length);
        for(const x of read(rest.slice(0,at),xs.at(-1))) {
          for(const y of read(tail,x))out.push([...xs,x,y]);
          if([g.some,g.no,g.every,g.notevery,g.everychoice,g.noteverychoice,g.single,g.many,...(g.then?[g.then[0]]:[])].some(f=>tail.startsWith(oriented(f,order).split('{')[0])))
            for(const y of parse(tail,scope,order,path))out.push([...xs,x,y]);
        }
      }
      for(let at=rest.indexOf(g.comma);at>=0&&at<=edge;at=rest.indexOf(g.comma,at+1))
        for(const x of read(rest.slice(0,at),xs.at(-1)))step(rest.slice(at+g.comma.length),[...xs,x]);
    })(s,[]);
    return out;
  }
  const carriers=new Map((doc.types?.sorts??[]).filter(s=>Array.isArray(s)&&typeof s[1]==='string'));
  const compatible=(a,b)=>a===b||a===undefined||b===undefined||carriers.get(a)===b||carriers.get(b)===a;
  // "There is" reaches no further than the tests that mention its participant.
  function tight(x) {
    if(!Array.isArray(x)||isTerm(x))return x;
    const y=x.map(tight);
    if(y[0]!=='some')return y;
    const ps=flatten('and',y[3]),bound=ps.filter(p=>within(p,y[1]));
    return bound.length&&bound.length<ps.length?ps.flatMap(p=>p===bound[0]?[['some',y[1],y[2],bound.reduce((l,r)=>['and',l,r])]]:bound.includes(p)?[]:[p]).reduce((l,r)=>['and',l,r]):y;
  }
  function decodes(t,x,scope,order) {
    if(t===null)return false;
    if(!check)return true; // for testing what the check contributes
    const found=once(opened(squeeze(t),scope,order).filter(y=>!dated||happens(y,dated)).map(tight));
    return found.length===1&&key(found[0])===key(tight(x));
  }

  // "25 years" beside a number of years says the unit twice. Both
  // spellings of the constant mean the same and print the same.
  function plainUnits(x,scope=all) {
    if(x[0]!=='compare'&&x[0]!=='equal')return x;
    const [a,b]=x.slice(-2),sort=[a,b].map(function of(y){return y[0]==='sum'?y[2][1]:y[0]==='role'?sortOf(y,scope)??letters.get(y[1])?.sort:y[0]==='add'||y[0]==='sub'?of(y[1])??of(y[2]):undefined}).find(Boolean);
    const plain=y=>y[0]==='measured'&&y[2]===sort?['value',String(y[1])]:y[0]==='add'||y[0]==='sub'?[y[0],...y.slice(1).map(plain)]:y;
    // "Is" and "equals" say the same of two dates.
    if(x[1]==='='&&aDate(a,b,scope))return ['equal',plain(a),plain(b)];
    return [...x.slice(0,-2),plain(a),plain(b)];
  }

  const moved=(x,test)=>['compare',test,x[2],x[3]];

  const kept=(from,y)=>{if(from.home!==undefined)y.home=from.home;return y};
  // Give each binder its own identity before planning.
  function rename(x,scope,path) {
    const y=renamed(x,scope,path);
    if(x.home!==undefined&&Array.isArray(y))y.home=x.home;
    return y;
  }
  function renamed(x,scope,path) {
    if(ranged(x)) {
      const [,v,s,[,c,t]]=x,id='@~'+s,inner=[...scope,{name:v,id,sort:s}];
      return ['some',id,s,['and',rename(c,inner,path),kept(t,plainUnits(['compare',t[1],['role',id],rename(t[3],scope,path)]))]];
    }
    if(x[0]==='role'){const v=scope.findLast(v=>v.name===x[1]);if(!v)throw Error('unbound '+x[1]);return ['role',v.id]}
    if(x[0]==='value'||x[0]==='measured'||x[0]==='size')return x;
    if(x[0]==='call')return ['call',x[1],x[2].map(a=>rename(a,scope,path))];
    // Quantities are ordered, so "not at least" is "less than".
    const e=valued(x[0]==='not'?x[1]:x);
    if(e) {
      const y=x[0]==='not'?x[1]:x,[,c,t]=y[3],inner=[...scope,{name:y[1],id:e.id,sort:e.sort}];
      // Each case has one value, so denying the test denies the whole.
      if(x[0]!=='not'||opposite[t[1]])
        return ['some',e.id,e.sort,['and',rename(c,inner,path),kept(t,plainUnits(['compare',x[0]==='not'?opposite[t[1]]:t[1],['role',e.id],rename(t[3],scope,path)]))]];
    }
    if(x[0]==='not'&&x[1][0]==='compare'&&opposite[x[1][1]])return moved(rename(x[1],scope,path+'.0'),opposite[x[1][1]]);
    if(['some','count','every'].includes(x[0])){const v=all.find(v=>v.path===path);return [x[0],v.id,x[2],rename(x[3],[...scope,v],path+'.r')]}
    if(x[0]==='sum'){const vs=[...x[1],x[2]].map((_,i)=>all.find(v=>v.path===path+'.s'+i)),ids=vs.map(v=>[v.id,v.sort]);return ['sum',ids.slice(0,-1),ids.at(-1),rename(x[3],[...scope,...vs],path+'.r')]}
    const out=x.map((y,i)=>Array.isArray(y)?rename(y,scope,path+'.'+(i-1)):y);
    return plainUnits(out);
  }

  // The head participant that every test treats as its case, if there is
  // just one. The passage opens with it.
  function subjectMatter(rule) {
    const context=n=>book.rows.get(n)?.languages[language]?.context,own=context(rule.name);
    if(own)return rule.roles[own-1][0];
    const names=new Set();
    (function walk(x) {
      if(!Array.isArray(x))return;
      if(x[0]==='call'&&context(x[1])){const a=x[2][context(x[1])-1];names.add(a[0]==='role'?a[1]:null)}
      x.forEach(walk);
    })([rule.coverage,rule.clauses.map(c=>c.body)]);
    const [name]=names;
    // A local participant with the same name would be another case.
    const local=new Set(rule.clauses.flatMap(c=>c.witnesses.map(w=>w[0])));
    return names.size===1&&!local.has(name)&&rule.roles.some(([n])=>n===name)?name:null;
  }
  // The first wording that reads back as this rule and no other. Each
  // attempt gives up some fluency: limits inside a phrase, joined tests,
  // then the nouns of the vocabulary.
  function provision(source,options={}) {
    let why=null;
    for(const p of definitions(source,options)) {
      if(!check)return p;
      const found=read(print(p));
      if(found.length===1&&found[0]===meaning(source))return p;
    }
    for(const p of [acting(source,options)].filter(Boolean)) {
      if(!check)return p;
      const found=read(print(p));
      if(found.length===1&&found[0]===meaning(source))return p;
    }
    for(const [r,from,l,f] of [[true,0,false,true],[true,1,false,true],[true,0],[false,0],[true,1],[false,3],[false,0,true],[false,3,true]]) {
      ranges=r;literal=!!l;flow=!!f;
      let p;
      try{p=planned(source,options,from)}finally{ranges=true;literal=false;flow=true}
      if(p.declined==='too long to check while reading')return p;
      if(p.declined){why??=p.declined;continue}
      if(!check)return p;
      const found=read(print(p));
      if(found.length===1&&found[0]===meaning(source))return p;
      why=found.length?'the whole provision has another reading':'the whole provision cannot be read back';
    }
    return {declined:why};
  }

  // Each ground as a statement of its own, about whoever it is about.
  function acting(source,options) {
    const w=book.rows.get(source.name)?.languages[language];
    if(!concludes(w)||source.coverage||!source.clauses.length||source.clauses.some(c=>c.body===null))return null;
    const parts=[];
    for(const [i,c] of source.clauses.entries()) {
      const p=planned({...source,clauses:[c]},options,0,true);
      if(p.declined||p.lead)return null;
      p.grounds[0].index=i;parts.push(p);
    }
    if(!parts.some(p=>p.acts))return null;
    return parts.length===1?parts[0]:{...parts[0],head:null,parts,grounds:parts.flatMap(p=>p.grounds)};
  }

  // --- Definitions. A statute lists its terms: “used vehicle” means a
  // vehicle that was registered. Later provisions use the term.
  const defining=(w,vs=[])=>w.genus===undefined?g.define.are.replace('{x}',w.term):g.define[w.kind==='definition'?'statute':'ours'].replace('{t}',g.join(g.define.name(w.term).replace(/\{(\d+)(?::(\w+))?\}/gu,(_,k,c)=>kase(vs[k-1].a,c??'nom'))));
  const defined1=w=>w?.about?['about',w.about]:w?.subject&&topicOrHead?['role',topicOrHead]:null;
  let topicOrHead=null;
  const form=g.define?.form??'main',gap=g.define?.gap??' ',relative=w=>w.rel??[g.define.rel].flat().map(r=>typeof r==='function'?r(w.g):r)[0];
  // What follows "a vehicle": "that was registered", or words of its own.
  function clause(x,w,scope) {
    const own=x[0]==='call'&&book.rows.get(x[1])?.languages[language]?.that;
    if(own)return own;
    if(w.genus&&x[0]==='or') {
      const ts=flatten('or',x).map(y=>y[0]!=='or'&&y[0]!=='and'&&same(subjectOf(y),defined1(w))?atomText(y,scope,form,true):null);
      return form==='sub'||ts.length>3||ts.includes(null)?null:relative(w)+ts.join(g.or);
    }
    if(!w.genus||!same(subjectOf(x),defined1(w)))return null;
    const t=atomText(x,scope,form,true);
    return t===null?null:relative(w)+t;
  }
  // The same words, cut so that each test has its own address.
  function clauses(x,w,scope,a) {
    const t=clause(x,w,scope);
    if(t===null)return [null];
    if(x[0]==='or') {
      const ps=[];
      (function walk(y,b){b=y.home??b;if(y[0]==='or'){walk(y[1],b+'.l');walk(y[2],b+'.r')}else ps.push([y,b])})(x,a);
      const out=ps.flatMap(([y,b],i)=>[...(i?[piece(g.or,a)]:[]),piece((i?'':relative(w))+atomText(y,scope,form,true),b)]);
      return text(out)===t?out:[piece(t,a)];
    }
    while(x[0]==='some'&&!ranged(x)&&!valued(x)){a+='.r';x=x[3];a=x.home??a}
    return [piece(t,a)];
  }
  function definitions(source,{fluent=true,limit=Infinity}={}) {
    const w=book.rows.get(source.name)?.languages[language];
    if(!w?.term||!g.define||source.coverage||source.clauses.length!==1||JSON.stringify(source.clauses).length>limit)return [];
    const {witnesses,body:own,label}=spelledOut(source).clauses[0];
    if(witnesses.length||own===null)return [];
    all=people(source,source.clauses[0]);cache=new Map();lettered=0;current=source.name;
    const scope=all.filter(v=>v.path[0]==='h'),head=scope[0]?.id??null;
    topic=w.context?head:null;topicOrHead=head;
    if(scope.some(v=>!v.unique))return [];
    const body=rename(own,scope,'b'),out=[],H=defining(w,scope);
    const made=pieces=>out.push({name:source.name,head:H,lead:null,guard:null,linker:'',kind:w.kind,worded:true,grounds:[{label,pieces,skip:0,index:0}]});
    if(w.genus===undefined) {
      const ps=body[0]==='and'?compose(body,scope,'main',{fluent:false,share:false}):null;
      if(ps?.[0].t===g.all)made([{...ps[0],t:''},...ps.slice(1)]);
      return out;
    }
    const op=body[0]==='or'?'or':'and',parts=[];
    (function walk(y,a){a=y.home??a;if(y[0]===op){walk(y[1],a+'.l');walk(y[2],a+'.r')}else parts.push([y,a])})(body,'');
    // "A person that is a garage and that repaired it" is a garage that did.
    const own1=op==='and'&&w.genus&&parts.length>1&&same(subjectOf(parts[0][0]),defined1(w))&&parts[0][0][0]==='call'?kind1(parts[0][0][1]):null,as1=own1&&termed(own1,parts[0][0][2],scope);
    if(as1) {
      const n={...own1,genus:as1},more=parts.slice(1),ws=more.map(([y])=>clause(y,n,scope));
      if(fluent&&!onlyFirst(n,'nom')&&more.length<4&&!ws.includes(null))
        made([piece(n.genus,parts[0][1]),...ws.flatMap((_,i)=>[piece(i?i===ws.length-1?g.define.and:g.comma:gap,''),...clauses(more[i][0],n,scope,more[i][1])])]);
    }
    if(as1&&parts.length>2) {
      const n={...own1,genus:as1},rest=home(parts.slice(1).map(([y,a])=>home(y,a)).reduce((l,r)=>['and',l,r]),''),ps=compose(rest,scope,'main',{fluent,share:true}),which=g.define.which(n.g);
      if(ps)made([piece(n.genus,parts[0][1]),piece(leadsList(ps[0].t)?clipped(which):which,''),...ps]);
    }
    const words=parts.map(([y])=>clause(y,w,scope));
    if(fluent&&parts.length<4&&!words.includes(null))
      made([...(w.genus?[piece(w.genus+gap,'')]:[]),...words.flatMap((_,i)=>[...(i?[piece(i===words.length-1?g.define[op]:g.comma,'')]:[]),...clauses(parts[i][0],w,scope,parts[i][1])])]);
    if(w.genus) {
      const ps=compose(body,scope,'main',{fluent,share:true}),which=g.define.which(w.g);
      if(ps)made([piece(w.genus+(leadsList(ps[0].t)?clipped(which):which),''),...ps]);
    }
    return out;
  }
  // Which rule defines this term, in these words?
  function definitionsRead(t,pool,local,found) {
    if(!g.define||!t.endsWith('.'))return;
    for(const d of doc.relations) {
      const w=book.rows.get(d.name)?.languages[language];
      if(!w?.term||(book.local[d.name]?d.name:null)!==local)continue;
      const others=d.roles.slice(1).reduce((acc,[,s])=>acc.flatMap(l=>pool.filter(v=>v.sort===s&&v.unique).map(v=>[...l,v])),[[]]);
      for(const v of d.roles.length?[{...unnamed,sort:d.roles[0][1]},...pool.filter(v=>v.sort===d.roles[0][1])]:[null])for(const more of others) {
        const scope=v?[v,...more]:[],bodies=[],H=defining(w,scope);
        if(!t.startsWith(g.start(H))||new Set(scope.map(u=>u.the)).size<scope.length)continue;
        const rest=t.slice(H.length,-1);
        current=d.name;all=pool.filter(u=>!scope.some(v=>JSON.stringify(v.the)===JSON.stringify(u.the)));cache=new Map();topic=w.context?v?.id??null:null;topicOrHead=v?.id??null;
        const all1=bodies,kindsOf=[[w,null],...(w.genus&&w.subject===1?kinds1.filter(n=>n!==d.name&&couldBe(v,book.rows.get(n).declaration.roles[0][1])).flatMap(n=>
          book.rows.get(n).declaration.roles.slice(1).reduce((acc,[,s])=>acc.flatMap(l=>more.filter(u=>couldBe(u,s)).map(u=>[...l,['role',u.id]])),[[['role',v.id]]]).map(args=>[{...kind1(n),genus:termed(kind1(n),args,scope)},['call',n,args]])).filter(([w])=>w.genus):[])];
        if(w.genus===undefined)all1.push(...parse(g.all+rest,scope,'main').filter(x=>x[0]==='and'));
        else for(const [w,test] of kindsOf)if(!w.genus||rest.startsWith(w.genus)) {
          const bodies={push:(...xs)=>all1.push(...xs.map(x=>test?['and',test,x]:x))};
          const which=g.define.which(w.g),after=rest.slice(w.genus.length);
          if(w.genus)for(const lead of new Set([which,clipped(which)]))if(after.startsWith(lead)&&(lead===which||leadsAt(after,lead.length)))bodies.push(...opened(after.slice(lead.length),scope,'main'));
          const one=s=>{
            const out=[],rel=relative(w);
            for(const n of phrased)if(book.rows.get(n).languages[language].that===s&&book.rows.get(n).declaration.roles.length===scope.length)out.push(['call',n,scope.map(u=>['role',u.id])]);
            if(w.genus&&s.startsWith(rel)) {
              const t=s.slice(rel.length);
              out.push(...openedGaps(t,scope,form).filter(x=>clause(x,w,scope)===s));
              (function step(rest,xs) {
                for(let at=rest.indexOf(g.or);at>=0;at=rest.indexOf(g.or,at+1))for(const x of openedGaps(rest.slice(0,at),scope,form)) {
                  for(const y of openedGaps(rest.slice(at+g.or.length),scope,form)){const z=[...xs,x,y].reduce((l,r)=>['or',l,r]);if(clause(z,w,scope)===s)out.push(z)}
                  if(!xs.length)step(rest.slice(at+g.or.length),[x]);
                }
              })(t,[]);
            }
            return out;
          };
          const s=w.genus?after.slice(gap.length):after;
          if(!w.genus||after.startsWith(gap)) {
            bodies.push(...one(s));
            for(const op of ['and','or'])(function step(rest,xs) {
              for(let at=rest.indexOf(g.define[op]);at>=0;at=rest.indexOf(g.define[op],at+1))
                for(const x of one(rest.slice(0,at)))for(const y of one(rest.slice(at+g.define[op].length)))bodies.push([...xs,x,y].reduce((l,r)=>[op,l,r]));
              if(xs.length<2)for(let at=rest.indexOf(g.comma);at>=0;at=rest.indexOf(g.comma,at+1))for(const x of one(rest.slice(0,at)))step(rest.slice(at+g.comma.length),[...xs,x]);
            })(s,[]);
          }
        }
        for(const body of bodies) {
          const rule={name:d.name,roles:scope.map(u=>[u.id,u.sort]),coverage:null,clauses:[{witnesses:[],body}]};
          found.set(meaning(rule),rule);
        }
      }
      current=local;
    }
  }

  // --- An independent reading. `text` is all it knows about the rule.
  // What a rule says, without the names of its variables or the order in
  // which its introductions and tests were nested. Two rules with one
  // meaning here have the same answers.
  function meaning({name,roles,coverage,clauses}) {
    const sorts=new Map();
    const fresh=(env,binders)=>binders.reduce((m,[n,s])=>{const id='u'+sorts.size;sorts.set(id,s);return new Map(m).set(n,id)},env);
    const unique=(x,env)=>{
      if(!Array.isArray(x))return x;
      if(x[0]==='role')return ['role',env.get(x[1])??'?'+x[1]];
      if(['value','measured','size'].includes(x[0]))return x;
      if(x[0]==='call')return ['call',x[1],x[2].map(a=>unique(a,env))];
      if(['some','every','count'].includes(x[0])){const e=fresh(env,[[x[1],x[2]]]);return [x[0],e.get(x[1]),x[2],unique(x[3],e)]}
      if(x[0]==='sum'){const bs=[...x[1],x[2]],e=fresh(env,bs),ids=bs.map(([n,s])=>[e.get(n),s]);return ['sum',ids.slice(0,-1),ids.at(-1),unique(x[3],e)]}
      return x.map(y=>unique(y,env));
    };
    const typed=()=>[...sorts].map(([id,sort])=>({id,sort}));
    const settled=x=>{
      if(!Array.isArray(x)||['role','value','measured','size'].includes(x[0]))return x;
      const y=x[0]==='call'?x:x.map(settled);
      if(y[0]==='not'&&y[1][0]==='compare'&&opposite[y[1][1]])return ['compare',opposite[y[1][1]],y[1][2],y[1][3]];
      if(y[0]==='not'&&y[1][0]==='some'&&single(y[1])&&opposite[y[1][3][2][1]]){const [,v,s,[,c,t]]=y[1];return ['some',v,s,['and',c,['compare',opposite[t[1]],t[2],t[3]]]]}
      if(y[0]==='some') {
        const ps=flatten('and',y[3]),bound=ps.filter(p=>within(p,y[1]));
        if(bound.length&&bound.length<ps.length)return ps.flatMap(p=>p===bound[0]?[['some',y[1],y[2],bound.reduce((l,r)=>['and',l,r])]]:bound.includes(p)?[]:[p]).reduce((l,r)=>['and',l,r]);
      }
      return plainUnits(y,typed());
    };
    // Only variables are renamed. A predicate, a value or a kind of thing
    // may have a name that looks like one.
    const numbered=(x,ids)=>{
      const id=u=>{if(!ids.has(u))ids.set(u,'b'+ids.size);return ids.get(u)};
      const walk=x=>!Array.isArray(x)||['value','measured','size'].includes(x[0])?x:x[0]==='role'?['role',sorts.has(x[1])?id(x[1]):x[1]]:x[0]==='call'?['call',x[1],x[2].map(walk)]:
        ['some','every','count'].includes(x[0])?[x[0],id(x[1]),x[2],walk(x[3])]:x[0]==='sum'?['sum',x[1].map(([n,s])=>[id(n),s]),(([n,s])=>[id(n),s])(x[2]),walk(x[3])]:[x[0],...x.slice(1).map(walk)];
      return JSON.stringify(walk(x));
    };
    const env=fresh(new Map(),roles),heads=[...sorts.keys()];
    // What fixes a field of the conclusion stands after the other tests.
    const fixes=x=>x[0]==='equal'&&x[1][0]==='role'&&heads.includes(x[1][1])&&x[2][0]==='value',lastly=x=>x[0]==='and'?['and',...x.slice(1).filter(y=>!fixes(y)),...x.slice(1).filter(fixes).sort((a,b)=>heads.indexOf(a[1][1])-heads.indexOf(b[1][1]))]:x;
    // What says who a field is stands before them.
    const rank=x=>x[0]==='call'&&kind1(x[1])&&x[2][0][0]==='role'&&heads.includes(x[2][0][1])?heads.indexOf(x[2][0][1]):heads.some(u=>book.dates.has(sorts.get(u))&&happens(x,u))?1e3+heads.findIndex(u=>book.dates.has(sorts.get(u))&&happens(x,u)):x[0]==='some'?rank(x[3]):x[0]==='and'?Math.min(...x.slice(1).map(rank)):Infinity;
    const firstly=x=>x[0]==='some'?[...x.slice(0,3),firstly(x[3])]:x[0]==='and'?['and',...x.slice(1).map(firstly).map((y,i)=>[rank(y),i,y]).sort((a,b)=>a[0]===b[0]?a[1]-b[1]:a[0]<b[0]?-1:1).map(y=>y[2])]:x;
    const say=(body,witnesses)=>body===null?'always':numbered(lastly(firstly(ordered(settled(unique(witnesses.reduceRight((b,w)=>['some',...w,b],body),env))))),new Map(heads.map((u,i)=>[u,'h'+i])));
    return JSON.stringify([name,coverage?say(coverage,[]):null,clauses.map(c=>say(c.body,c.witnesses))]);
  }
  // As `normal`, but the parts of a sum stay in their printed order.
  const ordered=x=>!Array.isArray(x)?x:x[0]==='and'||x[0]==='or'||x[0]==='add'?[x[0],...x.slice(1).flatMap(y=>{const z=ordered(y);return z[0]===x[0]?z.slice(1):[z]})]:x.map(ordered);
  // Everyone whom these words could mention, of every kind that the book
  // gives such a noun. The rule itself is not consulted.
  const everySort=new Set([...nounSorts,...sizes]);
  (function walk(x){if(!Array.isArray(x))return;if(['some','every','count'].includes(x[0]))everySort.add(x[2]);if(x[0]==='sum')for(const [,s] of [...x[1],x[2]])everySort.add(s);x.forEach(walk)})(doc.relations.map(r=>[r.coverage,r.clauses.map(c=>c.body)]));
  for(const r of doc.relations)for(const [,s] of [...r.roles,...r.clauses.flatMap(c=>c.witnesses)])everySort.add(s);
  // A Hebrew prefix can take the place of an article, also after "or".
  const seen1=(f,low)=>language!=='he'?low.includes(f.toLowerCase()):[f.slice(1),...(f.includes(' או ה')?['ב','ל','כ'].map(p=>f.slice(1).replaceAll(' או ה',' או '+p)):[])].some(x=>low.includes(x.toLowerCase()));
  function possible(t) {
    const out=new Map(),forms=x=>typeof x==='string'?[x]:Object.values(x??{}),low=t.toLowerCase();
    // A Hebrew prefix can replace the first letter of a noun.
    const shown=x=>forms(x).some(f=>seen1(f,low));
    const add=(sort,noun,the,a,unique,again)=>{const id='~'+sort+'|'+JSON.stringify(the),key=id+JSON.stringify([a,noun.bare,noun.g,again]);if(!out.has(key))out.set(key,{id,key,sort,noun,the,a,unique,again,group:JSON.stringify(noun.the)})};
    for(const sort of everySort)if(sort!==undefined)for(const noun of nounsOf(sort)) {
      // "A used car" can bring in what is called a vehicle elsewhere.
      if(![noun.the,noun.a,noun.bare].some(shown)&&!terms1.some(n=>compatible(book.rows.get(n).declaration.roles[0][1],sort)&&shown(naming1(n).term)))continue;
      add(sort,noun,noun.the,noun.a,true,false);
      for(let i=0;;i++) {
        let the,a;
        try{the=g.label(noun,i);a=g.introduce(noun,i)}catch{break}
        if(!shown(the)&&!shown(a)&&!forms(a).some(f=>g.bare&&shown(g.bare(f))))break;
        add(sort,noun,the,a,false,false);if(i)add(sort,noun,the,a,false,true);
      }
    }
    return [...out.values()];
  }
  // Every rule that the printed text could be, as meanings.
  const read=printed=>[...possibleRules(printed).keys()];
  function possibleRules(printed) {
    const before={ranges,literal,free,flow,current,all,topic,cache,lettered},found=new Map();
    ranges=true;literal=false;free=true;flow=true;
    try {
      // Nouns can belong to one rule. Its name is one more hypothesis.
      for(const local of [null,...Object.keys(book.local)]) {
        current=local;
        const flat=squeeze(printed),pool=possible(flat);
        const matters=pool.map(v=>[v,g.join(g.matter.replace(/\{x(?::(\w+))?\}/u,(_,c)=>term(['role',v.id],[v],c??'nom')))]).filter(([,m])=>printed.startsWith(m));
        for(const [matter,m] of matters.length?matters:[[null,'']])reading(printed.slice(m.length),matter,pool,local,found);
      }
      // Several numbered statements with one conclusion are its grounds.
      if(printed.startsWith('(1) ')) {
        const parts=[];
        for(const l of printed.split('\n'))if(l.startsWith('('+(parts.length+1)+') '))parts.push(l.slice(l.indexOf(' ')+1));else parts[parts.length-1]+='\n'+l;
        const read=parts.length>1?parts.map(p=>[...possibleRules(p).values()].filter(r=>!r.coverage&&r.clauses.length===1)):[];
        const onto=r=>{const to=new Map(r.roles.map(([n],i)=>[n,'\u0006'+i])),put=x=>!Array.isArray(x)?x:x[0]==='role'?['role',to.get(x[1])??x[1]]:x.map(put);return {...r,roles:r.roles.map(([n,s])=>[to.get(n),s]),clauses:r.clauses.map(c=>({...c,body:c.body&&put(c.body)}))}};
        for(const rs of read.length?read.reduce((acc,xs)=>acc.flatMap(l=>xs.filter(x=>!l.length||l[0].name===x.name&&JSON.stringify(l[0].roles.map(r=>r[1]))===JSON.stringify(x.roles.map(r=>r[1]))).map(x=>[...l,x])),[[]]):[]) {
          const own=rs.map(onto),rule={...own[0],clauses:own.flatMap(r=>r.clauses)};
          found.set(meaning(rule),rule);
        }
      }
    } finally {({ranges,literal,free,flow,current,all,topic,cache,lettered}=before)}
    return found;
  }
  function reading(rest,matter,pool,local,found) {
    let scopeText=null;
    if(rest.startsWith(g.guard[0])) {
      const at=rest.indexOf(g.guard[1]+'\n');
      if(at<0)return;
      scopeText=squeeze(rest.slice(g.guard[0].length,at));rest=rest.slice(at+g.guard[1].length+1);
    }
    if(scopeText===null&&!matter)definitionsRead(squeeze(rest),pool,local,found);
    // No word of the vocabulary contains a line break.
    const lines=rest.split('\n'),heads=[];
    if(lines[0].endsWith(g.cases)&&lines[1]?.startsWith('(1) ')) {
      const grounds=[];
      for(const l of lines.slice(1))if(l.startsWith('('+(grounds.length+1)+') '))grounds.push(l.slice(l.indexOf(' ')+1));else if(grounds.length)grounds[grounds.length-1]+='\n'+l;
      grounds[grounds.length-1]=grounds.at(-1).replace(/\.$/u,'');
      heads.push([lines[0].slice(0,-g.cases.length),grounds.map(squeeze),['main']]);
    }
    if(lines.length===1&&rest.endsWith(g.never))heads.push([rest.slice(0,-g.never.length),[],[]]);
    const flat=squeeze(rest);
    // A rule can have no condition of its own.
    if(lines.length===1&&flat.endsWith('.'))heads.push([flat.slice(0,-1),[null],[]]);
    if(flat.endsWith('.'))for(let at=flat.indexOf(g.if);at>=0;at=flat.indexOf(g.if,at+1))
      heads.push([flat.slice(0,at),[flat.slice(at+g.if.length,-1)],['main','sub']]);
    const plain=(h,one)=>[...headings(h,matter,pool,local),...(one?[...new Set([h,h[0].toLowerCase()+h.slice(1)])].filter(t=>t===h||g.start(t)===h).flatMap(t=>announced(t,pool,local)):[])];
    const conclusions=(h,one)=>{
      const out=plain(h,one);
      if(one&&g.dating)for(const which of new Set(['m','f'].map(g.dating.which)))for(let at=h.indexOf(which);at>0;at=h.indexOf(which,at+1))
        for(const r of plain(h.slice(0,at),one))for(const v of r.scope)if(v.noun.bare&&g.dating.which(v.noun.g)===which&&atEnd(h.slice(0,at),v))out.push({...r,when:{v,words:h.slice(at+which.length)}});
      return out;
    };
    for(const [h,grounds,orders] of heads)for(const {name,scope,given,cases,tests=[],news=[],when=null} of conclusions(h,scopeText===null&&!matter&&grounds.length===1)) {
      if(given.length&&(!grounds.length||grounds.includes(null)&&!tests.length&&!when||scopeText!==null))continue;
      current=name;
      for(const c of cases) {
        // Nobody else can carry the same label.
        const known=[...scope,...news],taken=new Set(known.map(v=>JSON.stringify(v.the)));
        all=pool.filter(v=>!taken.has(JSON.stringify(v.the)));topic=c?.id??null;cache=new Map();
        const parsed=(t,os)=>t===null?[null]:[...new Map(os.flatMap(o=>opened(t,known,o)).map(x=>[key(x),x])).values()];
        const bodies=grounds.map(t=>parsed(t,orders)),covers=scopeText===null?[null]:parsed(scopeText,['main','sub']);
        const roles=scope.map(v=>[v.id,v.sort]),events=when?during(when.v,()=>opened(when.words,known,'main').filter(x=>happens(x,when.v.id))):[null];
        for(const event of events)for(const coverage of covers)for(const bs of bodies.reduce((acc,ys)=>acc.flatMap(l=>ys.map(y=>[...l,y])),[[]]))
{
          const rule={name,roles,coverage,clauses:bs.map(body=>({witnesses:news.map(v=>[v.id,v.sort]),body:given.reduce((l,[id,v])=>['and',l,['equal',['role',id],v]],tests.length||event?[...tests,...(event?[event]:[]),...(body?[body]:[])].reduce((l,r)=>['and',l,r]):body)}))};
          found.set(meaning(rule),rule);
        }
      }
      current=local;
    }
  }
  // Which declaration do these words announce, and for whom?
  const unnamed={id:'~case',the:'\u0002',a:'\u0002',noun:{the:'\u0002',a:'\u0002',bare:'\u0002'}};
  function headings(h,matter,pool,local) {
    const out=[],lower=h[0].toLowerCase()+h.slice(1);
    for(const t of new Set([h,lower]))if(t===h||g.start(t)===h)for(const c of matter?[matter]:[null,unnamed]) {
      topic=c?.id??null;cache=new Map();announcing=true;
      let calls;
      try{calls=look(t,c&&!pool.includes(c)?[...pool,c]:pool,'main').full}finally{announcing=false}
      for(const x of calls) {
        const d=x[0]==='call'&&doc.relations.find(r=>r.name===x[1]);
        if(!d||(book.local[d.name]?d.name:null)!==local)continue;
        const context=book.rows.get(d.name).languages[language]?.context,ids=x[2].map((a,i)=>a[0]==='role'?a[1]:a[0]==='value'?'~is'+i:null),given=x[2].flatMap((a,i)=>a[0]==='value'?[['~is'+i,a]]:[]);
        if(ids.includes(null)||new Set(ids).size<ids.length)continue;
        const silent=context&&ids[context-1]===topic&&c;
        if(c===unnamed&&!silent)continue;
        // A case that the heading leaves out may still be named below.
        const own=d.roles.map(([,s],i)=>c===unnamed&&i===context-1?[{...unnamed,sort:s},...pool.filter(v=>v.sort===s)]:ids[i]==='~is'+i?[{...unnamed,id:ids[i],sort:s,the:'\u0003'+i,a:'\u0003'+i}]:pool.filter(v=>v.id===ids[i]&&v.sort===s).slice(0,1));
        for(const scope of own.reduce((acc,vs)=>acc.flatMap(l=>vs.map(v=>[...l,v])),[[]])) {
          if(new Set(scope.map(v=>v.id)).size<scope.length)continue;
          const contexts=phrased.some(n=>book.rows.get(n).languages[language].context);
          out.push({name:d.name,scope,given,cases:silent?[scope[context-1]]:matter?scope.filter(v=>v.id===matter.id):contexts?[null,...scope]:[null]});
        }
      }
    }
    return out;
  }
  function planned(source,{fluent=true,share=true,limit=Infinity}={},from=0,act=false) {
    const rule=spelledOut(source);
    // A page can refuse to wait for a rule the size of a tariff.
    if(limit<Infinity&&JSON.stringify(rule.clauses).length>limit)return {declined:'too long to check while reading'};
    // "Keep it for the period if the period is 7 years": say 7 years at once.
    const fixed=new Map();
    if(flow&&!rule.coverage&&rule.clauses.length)for(const [n] of rule.roles) {
      const is=y=>y[0]==='equal'&&y[1][0]==='role'&&y[1][1]===n&&y[2][0]==='value',own=rule.clauses.map(c=>c.body===null||c.witnesses.some(w=>w[0]===n)?[]:conjuncts(c.body,'.r'.repeat(c.witnesses.length)));
      const vs=own.map(ps=>ps.filter(([y])=>is(y)).map(([y])=>y[2][1]));
      if(!vs.every(v=>v.length===1&&v[0]===vs[0][0])||own.some(ps=>ps.length<2||ps.some(([y])=>!is(y)&&within(y,n))))continue;
      fixed.set(n,vs[0][0]);
      rule.clauses=rule.clauses.map((c,i)=>({...c,body:own[i].filter(([y])=>!is(y)).map(([y,a])=>home(y,a)).reduce((l,r)=>['and',l,r])}));
    }
    const heads=[],grounds=[];
    let head,guard=null,lead=null,acted=false;
    const matter=subjectMatter(rule);
    // A coverage test is one more passage. It limits what the rule decides.
    const passages=[...(rule.coverage?[{label:'coverage',witnesses:[],body:rule.coverage,guard:true}]:[]),...rule.clauses];
    for(const clause of passages) {
      const i=clause.guard?'coverage':'ground '+(rule.clauses.indexOf(clause)+1);
      all=people(rule,clause);cache=new Map();lettered=0;current=rule.name;topic=all.find(v=>v.path[0]==='h'&&v.name===matter)?.id??null;
      const outer=all.filter(v=>/^[hw]/.test(v.path)&&!(v.path[0]==='h'&&fixed.has(v.name)));
      let body;
      let always=clause.body===null;
      try{body=rename(clause.body??['value','0'],outer,'b')}catch{return {declined:'unbound variable'}}
      const witnesses=all.filter(v=>v.path[0]==='w'),heading=all.filter(v=>v.path[0]==='h'),scope=heading.filter(v=>!fixed.has(v.name));
      let acts=false;
      let whole=witnesses.reduceRight((b,v)=>['some',v.id,v.sort,b],body),said=null;
      if(act) {
        const inner='.r'.repeat(witnesses.length),ps=conjuncts(body,inner),w=book.rows.get(rule.name).languages[language],tests=[],rest=[];
        if((w.context?heading[w.context-1].id:null)!==topic)return {declined:'its case is named'};
        for(const [y,a] of ps) {
          const v=y[0]==='call'&&kind1(y[1])&&y[2][0][0]==='role'&&scope.find(v=>v.id===y[2][0][1]);
          if(v&&v.id!==topic&&carries(kind1(y[1]),v)&&!tests.some(([q])=>q[2][0][1]===v.id))tests.push([y,a]);else rest.push([y,a]);
        }
        const args=heading.map(v=>fixed.has(v.name)?['value',fixed.get(v.name)]:['role',v.id]);
        said=announce(rule.name,args,tests.map(([q])=>q),[...scope,...witnesses]);
        if(!said)return {declined:'no single heading'};
        // Whoever the conclusion mentions is known from there on.
        const news=witnesses.filter(v=>tests.some(([q])=>within(q,v.id))),done=[...news];
        scope.push(...news);
        for(const v of heading)if(g.dating&&!said.when&&!fixed.has(v.name)&&v.id!==topic&&atEnd(said.text,v))for(const [i,[y,a]] of rest.entries()) {
          const own=witnesses.filter(u=>!news.includes(u)&&within(y,u.id));
          if(said.when||!happens(y,v.id)||own.some(u=>rest.some(([z],j)=>j!==i&&within(z,u.id))))continue;
          const x=own.reduceRight((b,u)=>['some',u.id,u.sort,b],y);
          const words=during(v,()=>[{fluent,share},{fluent,share:false},{fluent,share:false,strict:true}].map(o=>compose(x,scope,'main',o,a)).find(ps=>ps&&!ps.some(p=>p.open)&&decodes(text(ps),x,scope,'main')));
          if(words){done.push(...own);said.when=[{t:g.dating.which(v.noun.g)},...words];rest.splice(i,1);break}
        }
        acts=!!said.when||!!tests.length;
        said.at=new Map(tests.map(([q,a])=>[q[2][0][1],a]));
        always=!rest.length;
        whole=rest.length?witnesses.reduceRight((b,v,i)=>done.includes(v)?b:home(['some',v.id,v.sort,b],'.r'.repeat(i)),rest.length>1?home(rest.map(([y,a])=>home(y,a)).reduce((l,r)=>['and',l,r]),inner):home(...rest[0])):null;
      }
      const single=rule.clauses.length===1||clause.guard;
      const order=single?'sub':'main';
      let ps=always?[]:null;
      if(!always){const styles=[{fluent,share},{fluent,share:false},{fluent:false,share:false}];
      for(const o of [styles[0],...styles.map(s=>({...s,strict:true}))].slice(from)) {
        // The list lead is a main clause even in the only ground.
        for(const form of new Set([order,'main'])) {
          lettered=0;
          const made=compose(whole,scope,form,o,said&&whole.home||'');
          if(made&&(o.strict||decodes(text(made),whole,scope,form))){ps=made;break}
        }
        if(ps)break;
      }}
      if(!ps)return {declined:'no unambiguous wording for '+i};
      if(said) {
        let t=g.start(said.text);const cut=[];
        for(const [id,x] of said.spans) {
          const at=t.toLowerCase().indexOf(x.toLowerCase());if(at<0)return {declined:'no single heading'};
          if(at)cut.push({t:t.slice(0,at)});cut.push({t:t.slice(at,at+x.length),at:said.at.get(id)});t=t.slice(at+x.length);
        }
        head=said.text;lead=null;acted=acts;
        grounds.push({always,label:clause.label,pieces:ps,skip:witnesses.length,index:0,head:[...cut,...(t?[{t}]:[]),...(said.when??[])]});
        continue;
      }
      const h=call(['call',rule.name,heading.map(v=>fixed.has(v.name)?['value',fixed.get(v.name)]:['role',v.id])],false,scope,'main');
      if(h===null||head!==undefined&&h!==head)return {declined:'no single heading'};
      // The conclusion too must identify one declaration and its fields,
      // also when an "if" inside the words could end it earlier.
      if(look(h,scope,'main').full.length!==1)return {declined:'the heading has another reading'};
      const line=always?h:single&&!clause.guard?h+g.if+squeeze(text(ps)):h+g.cases;
      for(let at=line.indexOf(g.if);at>=0;at=line.indexOf(g.if,at+1))
        if(at!==h.length&&look(line.slice(0,at),scope,'main').full.length&&['main','sub'].some(o=>parse(line.slice(at+g.if.length),scope,o).length))
          return {declined:'the heading and the condition can be divided elsewhere'};
      head=h;
      // One case and nothing to confuse it with needs no announcement.
      const v=all.find(v=>v.id===topic);
      // Two people of one kind could each be the case, unless the heading
      // itself is about it.
      const either=topic&&!book.rows.get(rule.name)?.languages[language]?.context&&scope.some(w=>w!==v&&compatible(w.sort,v.sort));
      if(topic&&(!v.unique||either))lead=g.join(g.matter.replace(/\{x(?::(\w+))?\}/u,(_,c)=>term(['role',topic],scope,c??'nom')));
      const part={always,label:clause.label,pieces:ps,skip:witnesses.length,index:rule.clauses.indexOf(clause)};
      if(clause.guard)guard=part;else grounds.push(part);
    }
    // A withdrawn rule has a heading and no grounds.
    if(head===undefined) {
      all=people(rule);cache=new Map();current=rule.name;topic=all.find(v=>v.name===matter)?.id??null;
      head=call(['call',rule.name,all.map(v=>['role',v.id])],false,all,'main');
      if(head===null||look(head,all,'main').full.length!==1)return {declined:'the heading has another reading'};
      if(topic&&!all.find(v=>v.id===topic).unique)lead=g.join(g.matter.replace(/\{x(?::(\w+))?\}/u,(_,c)=>term(['role',topic],all,c??'nom')));
    }
    return {name:rule.name,...(acted?{acts:true}:{}),head,lead,guard,grounds,kind:book.rows.get(rule.name).entry?.kind??'condition',
      worded:!!book.rows.get(rule.name).languages[language]};
  }
  function print(p) {
    if(p.declined)return null;
    return sections(p).map(s=>s.map(x=>x.pieces?text(x.pieces):x.t).join('')).join('\n');
  }
  // The same words for every medium: paragraphs of plain and planned text.
  function sections(p) {
    if(p.parts)return p.parts.flatMap((q,i)=>sections(q).map((s,j)=>j?s:[{t:'('+(i+1)+') '},...s]));
    const [first]=p.grounds,lead=first?.head?{...first,pieces:first.head,head:true}:{t:p.lead&&!p.guard?p.head:g.start(p.head),head:true};
    const out=[...(p.guard?[[{t:g.guard[0]},p.guard,{t:g.guard[1]}]]:[]),
      ...(!first?[[lead,{t:g.never}]]:first.always?[[lead,{t:'.'}]]:p.grounds.length===1?[[lead,{t:p.linker??g.if},first,{t:'.'}]]:
        [[lead,{t:g.cases}],...p.grounds.map((c,i)=>[{t:'('+(i+1)+') '},c,...(i===p.grounds.length-1?[{t:'.'}]:[])])])];
    if(p.lead)out[0].unshift({t:p.lead});
    return out;
  }
  // --- A whole book. "This Law applies" is a condition of many rules, and
  // a statute says it once: the commencement section names the sections it
  // governs. So number the rules, leave the condition out of each, and let
  // the statement of the condition list them.
  // Which such tests are a condition of this rule in every one of its
  // grounds? The rule must have one participant that the test can be about.
  function general(rule) {
    if(!rule.clauses.length||rule.coverage)return [];
    const about=x=>{
      const row=book.rows.get(x[1]),d=row.declaration,[a]=x[2];
      if(!d.roles.length)return true;
      return d.roles.length===1&&row.languages[language].context===1&&a[0]==='role'&&
        !rule.clauses.some(c=>c.witnesses.some(([n])=>n===a[1]))&&rule.roles.filter(([,s])=>compatible(s,d.roles[0][1])).map(([n])=>n).join('\n')===a[1];
    };
    const tests=c=>flatten('and',c.body).filter(x=>x[0]==='call'&&book.rows.get(x[1])?.languages[language]?.kind==='applicability'&&x[1]!==rule.name&&about(x)).map(x=>x[1]);
    return [...new Set(tests(rule.clauses[0]))].filter(n=>rule.clauses.every(c=>tests(c).includes(n)));
  }
  const governed=(x,names)=>x[0]==='call'&&names.includes(x[1]);
  function without(rule,names) {
    if(!names.length)return rule;
    const clauses=rule.clauses.map(c=>{
      const ps=[];
      (function walk(y,at){if(y[0]==='and'){walk(y[1],at+'.l');walk(y[2],at+'.r')}else if(!governed(y,names))ps.push(home(y,at))})(c.body,'.r'.repeat(c.witnesses.length));
      return {...c,body:ps.length?ps.reduce((l,r)=>['and',l,r]):null};
    });
    return clauses.some(c=>c.body===null)&&(clauses.length>1||clauses[0].witnesses.length)?null:{...rule,clauses};
  }
  // The tests that more than one of these rules depends on.
  function shared(rules) {
    const uses=new Map();
    for(const r of rules)for(const n of general(r))if(without(r,[n]))uses.set(n,(uses.get(n)??0)+1);
    return r=>{const names=general(r).filter(n=>uses.get(n)>1).sort();return without(r,names)?names:[]};
  }
  const listed=(ns,forms)=>{
    const runs=[];
    for(const n of ns)if(runs.at(-1)?.at(-1)===n-1)runs.at(-1).push(n);else runs.push([n]);
    const words=runs.flatMap(r=>r.length>2?[r[0]+g.govern.to+r.at(-1)]:r.map(String));
    return forms[ns.length>1?1:0].replace('{n}',series(words,g.govern.and));
  };
  // Who is governed? Take the numbers out and print them again.
  const unlisted=(line,forms)=>{
    const ns=[],words=line.match(/\d+/gu)??[];
    for(let i=0,at=0;i<words.length;i++) {
      const from=line.indexOf(words[i],at),range=i&&line.slice(at,from)===g.govern.to;
      if(range)for(let n=ns.at(-1)+1;n<Number(words[i]);n++)ns.push(n);
      ns.push(Number(words[i]));at=from+words[i].length;
      if(ns.length&&line.startsWith(listed(ns,forms)))return [ns,line.slice(listed(ns,forms).length)];
    }
    return null;
  };
  // `rules` come in the order in which they are printed. An entry has its
  // number, its provision, the rules it governs and what governs it.
  // What a book assumes about the facts limits what its rules mean, and no
  // rule says it. Each assumption is planned as the condition of a rule of
  // its own, and is read back in the same way.
  const calls=x=>!Array.isArray(x)?[]:x[0]==='call'?[x[1]]:x.flatMap(calls);
  const assuming=new Map();
  // One at a time, so that no two have the same heading.
  function assumer(i) {
    if(assuming.has(i))return assuming.get(i);
    const name='\u0001assumption',[yes,no]=g.assume.holds,rule={name,roles:[],coverage:null,clauses:[{label:'assumption',witnesses:[],body:doc.assumptions[i]}]};
    const inner=planner({...doc,assumptions:[],relations:[...doc.relations,rule]},{...contract,declarations:{...contract?.declarations,[name]:{signature:'define()',kind:'condition',subject:0,[language]:{yes,no}}}},language,{check});
    assuming.set(i,{inner,rule,head:g.start(yes)+g.if});return assuming.get(i);
  }
  // Every assumption on whatever these rules rest on, through other rules.
  function assumed(rules=doc.relations) {
    if(!doc.assumptions?.length)return [];
    const rests=new Set(),visit=n=>{if(rests.has(n))return;rests.add(n);const r=doc.relations.find(r=>r.name===n);if(r)[r.coverage,...r.clauses.map(c=>c.body)].flatMap(calls).forEach(visit)};
    rules.forEach(r=>visit(r.name));
    return doc.assumptions.flatMap((a,index)=>{
      if(rules!==doc.relations&&!calls(a).some(n=>rests.has(n)))return [];
      const {inner,rule,head}=assumer(index),t=inner.print(inner.provision(rule));
      return [{index,text:t?.startsWith(head)&&!t.includes('\n')?g.assume.open+t.slice(head.length):g.assume.mute.replace('{n}',index+1),worded:!!t?.startsWith(head)&&!t.includes('\n')}];
    });
  }
  function readAssumed(line) {
    const i=doc.assumptions.findIndex((_,i)=>line===g.assume.mute.replace('{n}',i+1));
    if(i>=0)return i;
    const {inner,head}=assumer(0),found=inner.read(head+line.slice(g.assume.open.length));
    return found.length===1?doc.assumptions.findIndex((_,i)=>inner.meaning(assumer(i).rule)===found[0]):-1;
  }
  function whole(rules=doc.relations,options={}) {
    const book=wholeRules(rules,options),assumptions=assumed(rules);
    return {...book,assumptions,text:[...assumptions.map(a=>a.text),book.text].join('\n')};
  }
  function wholeRules(rules,options) {
    const names=shared(rules),number=new Map(rules.map((r,i)=>[r.name,i+1])),build=share=>{
      const entries=rules.map((rule,i)=>{
        const needs=share?names(rule):[];
        return {number:i+1,rule,needs,provision:provision(without(rule,needs),options)};
      });
      const before=[];
      for(const n of new Set(entries.flatMap(e=>e.needs))) {
        const ns=entries.filter(e=>e.needs.includes(n)).map(e=>e.number),own=entries[number.get(n)-1];
        if(own&&!own.provision.declined){own.governs=ns;own.then=listed(ns,g.govern.then)}
        else before.push(listed(ns,g.govern.when)+condition(n)+'.');
      }
      return {entries,before};
    };
    const book=build(true);
    book.text=printed(book);
    if(!check)return book;
    const found=readRules(book.text);
    if(found&&book.entries.every((e,i)=>e.provision.declined||found[i]===meaning(fronted(e.rule,e.needs))))return book;
    const plainly=build(false);
    return {...plainly,text:printed(plainly)};
  }
  const printed=({entries,before})=>[...before,...entries.map(e=>e.number+'. '+(print(e.provision)??'—')+(e.then?'\n'+e.then:''))].join('\n');
  // The bare words for a condition that no printed rule defines.
  function condition(name) {
    const d=book.rows.get(name).declaration;
    all=d.roles.map(([,s])=>({...unnamed,sort:s}));topic=unnamed.id;announcing=true;
    try{return call(['call',name,d.roles.map(()=>['role',unnamed.id])],false,all,'main')}finally{announcing=false}
  }
  const fronted=(rule,names)=>names.reduceRight((r,n)=>({...r,clauses:r.clauses.map(c=>{
    const x=flatten('and',c.body).find(y=>governed(y,[n])),rest=flatten('and',c.body).filter(y=>!governed(y,[n]));
    return {...c,body:[x,...rest].reduce((l,y)=>['and',l,y])};
  })}),rule);
  // Read a numbered book and put each shared condition back.
  function readWhole(t) {
    // The assumptions come first. A reader who misses one, or finds
    // another, has a different book.
    const says=doc.assumptions?.length?t.split('\n').findIndex(l=>!l.startsWith(g.assume.open)&&!doc.assumptions.some((_,i)=>l===g.assume.mute.replace('{n}',i+1))):0;
    const assumptions=says>0?t.split('\n').slice(0,says).map(readAssumed):[];
    if(assumptions.includes(-1))return null;
    const rules=readRules(says>0?t.split('\n').slice(says).join('\n'):t);
    return rules&&Object.defineProperty(rules,'assumptions',{value:assumptions});
  }
  function readRules(t) {
    const top=[],parts=[];
    for(const l of t.split('\n'))if(l.startsWith((parts.length+1)+'. '))parts.push([l.slice(String(parts.length+1).length+2)]);else (parts.at(-1)??top).push(l);
    const needs=parts.map(()=>[]),give=(ns,name)=>ns.every(n=>needs[n-1]?.push(name));
    for(const l of top) {
      const at=unlisted(l,g.govern.when);
      if(!at)return null;
      const names=[...book.rows.keys()].filter(n=>book.rows.get(n).languages[language]?.kind==='applicability'&&condition(n)+'.'===at[1]);
      if(names.length!==1||!give(at[0],names[0]))return null;
    }
    const rules=[];
    for(const p of parts) {
      const last=p.length>1&&unlisted(p.at(-1),g.govern.then);
      if(last)p.pop();
      const found=p.join('\n')==='—'?[]:[...possibleRules(p.join('\n')).values()];
      rules.push(found.length===1?found[0]:null);
      if(last&&(last[1]||!rules.at(-1)||!give(last[0],rules.at(-1).name)))return null;
    }
    return rules.map((r,i)=>{
      if(!r)return null;
      for(const n of needs[i].sort().reverse()) {
        const roles=book.rows.get(n).declaration.roles,who=r.roles.filter(([,s])=>compatible(s,roles[0]?.[1]));
        if(roles.length&&who.length!==1)return null;
        const x=['call',n,roles.map(()=>['role',who[0][0]])];
        r={...r,clauses:r.clauses.map(c=>({...c,body:c.body===null?x:['and',x,c.body]}))};
      }
      return meaning(r);
    });
  }
  // One declaration as a sentence with numbered blanks, for a publisher
  // that has a grammar of its own.
  function phrase(name,negative=false) {
    const row=book.rows.get(name),w=row?.languages[language];
    if(!w)return null;
    const noun=book.nouns[row.declaration.roles[w.subject-1]?.[1]]?.[language],f=frames(name,negative,'main',noun);
    return f&&(w.context?g.regarding.replace('{x','{'+w.context):'')+f.text.replace(/\{S\b/gu,'{'+f.subject);
  }
  // The separate tests of a one-ground rule, each with its denial, under
  // the names the whole provision uses.
  function facts(source) {
    const rule=spelledOut(source),[clause]=rule.clauses,matter=subjectMatter(rule);
    const pair=x=>{
      if(x[0]!=='and')return x.map(y=>Array.isArray(y)&&typeof y[0]==='string'?pair(y):y);
      const ps=flatten('and',x).map(pair);
      for(let i=1;i<ps.length;i++)if(joined(ps[i-1],ps[i]))ps.splice(i-1,2,['and',ps[i-1],ps[i]]);
      return ps.reduce((l,r)=>['and',l,r]);
    };
    all=people(rule,clause);topic=all.find(v=>v.path[0]==='h'&&v.name===matter)?.id??null;
    const body=pair(rename(clause.body,all.filter(v=>/^[hw]/.test(v.path)),'b')),found=new Map();
    (function walk(x) {
      if(valued(x)||ranged(x)||isJoined(x)||['call','equal','compare'].includes(x[0])&&!(x[0]==='compare'&&!(isQuantity(x[2])&&isQuantity(x[3]))))
        found.set(JSON.stringify(x),x);
      else if(Array.isArray(x))x.forEach(y=>Array.isArray(y)&&walk(y));
    })(body);
    const flip={'≥':'<','≤':'>','>':'≤','<':'≥'};
    return {body,locals:all.filter(v=>v.path[0]!=='h').map(v=>kase(v.the,'nom')),
      tests:[...found].map(([key,x])=>({key,yes:atomText(x,all,'main'),
        no:isJoined(x)?atomText(['and',x[1],opposite[x[2][1]]?['compare',opposite[x[2][1]],x[2][2],x[2][3]]:['not',x[2]]],all,'main'):valued(x)?atomText(['some',x[1],x[2],['and',x[3][1],['compare',opposite[x[3][2][1]],x[3][2][2],x[3][2][3]]]],all,'main'):atomText(['not',x],all,'main')??(flip[x[1]]&&atomText(['compare',flip[x[1]],x[2],x[3]],all,'main'))}))};
  }
  // Which of these words did somebody write for this book? The rest comes
  // from the grammar. `names` are the declarations that the text prints.
  function authored(t,names) {
    const own=new Set(),add=s=>{for(const x of [s].flat())if(typeof x==='string')for(const y of x.split(/\{[^}]*\}/u)){const z=y.trim().replace(/־$/u,'');if(z.length>1)own.add(z)}};
    for(const n of names) {
      const w=book.rows.get(n)?.languages[language];
      if(w)for(const x of w.term?[w.term,g.define?.name(w.term),w.genus,w.about]:[w.yes,w.no,w.to,w.as,w.by?.text,w.about,w.that])add(x);
    }
    for(const part of [book.nouns,book.roles,...Object.values(book.local)])for(const n of Object.values(part))for(const x of [n[language]?.the,n[language]?.a])add(x);
    for(const n of Object.values(book.names))add(n[language]?.the);
    const mark=new Array(t.length).fill(false),low=t.toLowerCase();
    // A sentence starts with a capital that the phrase does not have.
    for(const f of [...own].map(f=>f.toLowerCase()).sort((a,b)=>b.length-a.length))for(let at=low.indexOf(f);at>=0;at=low.indexOf(f,at+1)) {
      const edge=c=>c===undefined||!/\p{L}/u.test(c);
      if(edge(t[at+f.length])&&(edge(t[at-1])||language==='he'&&/[בלכמשוה]/u.test(t[at-1])))mark.fill(true,at,at+f.length);
    }
    const out=[];
    [...t].forEach((c,i)=>{const m=mark[i]||!!mark[i-1]&&!!mark[i+1]&&/\s/u.test(c);if(out.at(-1)?.own===m)out.at(-1).t+=c;else out.push({t:c,own:m})});
    return out;
  }
  // What each participant of a rule is called, before any numbering.
  function called(rule,clause) {
    const before=[current,literal];current=rule.name;literal=false;
    try{return people(rule,clause).map(v=>({name:v.name,sort:v.sort,the:v.noun.the}))}finally{[current,literal]=before}
  }
  return {authored,called,assumed,whole,readWhole,shared,without,provision,print,phrase,facts,sections,read,meaning,book,text,language};
}
