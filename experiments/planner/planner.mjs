// Compose a provision, then read it back. The recognizer sees only the
// printed words and the vocabulary. If it finds no structure, a second
// structure or a different one, the construction is refused.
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
  return x;
};
const key=x=>JSON.stringify(normal(x));
const squeeze=s=>s.replace(/\s+/gu,' ').trim();
function once(xs){const seen=new Map();for(const x of xs)seen.set(key(x),x);return [...seen.values()]}

export function planner(doc,contract,language,{check=true}={}) {
  const book=resolve(doc,contract),g=languages[language];
  // A fragment can call a test that another book declares. Its fields are
  // unknown here, but every argument is still said.
  for(const r of doc.relations)(function walk(x) {
    if(!Array.isArray(x))return;
    if(x[0]==='call'&&typeof x[1]==='string'&&Array.isArray(x[2])&&!book.rows.has(x[1]))
      book.rows.set(x[1],{declaration:{name:x[1],roles:x[2].map(()=>['',undefined])},languages:{},external:true});
    x.forEach(walk);
  })([r.coverage,r.clauses.map(c=>c.body)]);
  const spell=s=>s.replaceAll('_',' ');
  const nounEntry=sort=>book.nouns[sort]?.[language]??g.noun(spell(sort));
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
    const all=rule.clauses.map(c=>c.body);
    rule.roles.forEach(([n,s],i)=>add(n,s,'h'+i,all));
    clause?.witnesses.forEach(([n,s],i)=>add(n,s,'w'+i,[clause.body]));
    (function walk(x,path){
      if(!Array.isArray(x))return;
      if(['some','count','every'].includes(x[0])){add(x[1],x[2],path,x[0]==='every'?[]:[x[3]]);walk(x[3],path+'.r');return}
      x.slice(1).forEach((y,i)=>walk(y,path+'.'+i));
    })(clause?.body,'b');
    for(const v of list) {
      v.noun=book.binders[v.name+':'+v.sort]?.[language]??book.local[rule.name]?.[v.sort]?.[language]??nounEntry(v.sort);
      for(const [key,role] of Object.entries(book.roles)) {
        const at=key.lastIndexOf(' '),name=key.slice(0,at),field=Number(key.slice(at+1))-1;
        const assigned=body=>flatten('and',body).some(t=>t[0]==='call'&&t[1]===name&&t[2][field]?.[0]==='role'&&t[2][field][1]===v.name);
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
      const apart=v.scopes.length&&v.scopes.every(b=>flatten('and',b).some(t=>t[0]==='not'&&t[1][0]==='equal'&&t[1].slice(1).some(a=>a[1]===v.name)));
      v.again=i>0&&peers.length>1&&!apart;
    }
    return list;
  }

  const definite=s=>g.definite&&/^ה/u.test(s)?g.definite(s):s;
  function number(v,sort,c='nom') {
    const named=(book.values[sort]?.[v]??book.values['*']?.[v])?.[language];
    if(named)return kase(named,c);
    if(book.dates.has(sort))return g.date(v)??v;
    const digits=/^-?\d{4,}$/.test(v)&&book.units[sort]?v.replace(/\B(?=(\d{3})+(?!\d))/g,g.group):v;
    const unit=book.units[sort]?.[language];
    return unit?digits+' '+unit:/^-?\d+$/.test(v)?digits:'“'+spell(v)+'”';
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
    if(vp===undefined)return {subject:w.subject,text:oriented(g.false,order)+(w.subject?'{S} ':'')+w.yes};
    if(Array.isArray(vp))vp=order==='sub'?vp[1]+' '+vp[0]:vp[0]+' '+vp[1];
    return {subject:w.subject,text:(s+' '+vp).trim()};
  }
  const nounOf=(x,scope)=>x[0]==='role'?scope.find(v=>v.id===x[1])?.noun:undefined;
  function term(x,scope,c='nom',sort) {
    if(x[0]==='role'){const v=scope.find(v=>v.id===x[1]);return v?definite(kase(v.the,c)):null}
    if(x[0]==='value')return number(x[1],sort,c);
    if(x[0]==='measured')return number(x[1],x[2]);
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
    if(gap){if(!text.startsWith('{S} '))return null;text=text.slice(4)}
    let bad=false;
    text=text.replace(/\{(S|\d+)(?::(\w+))?\}/gu,(_,k,c)=>{
      const i=(k==='S'?f.subject:Number(k))-1,t=term(args[i],scope,c??'nom',row?.declaration.roles[i][1]);
      if(t===null)bad=true;
      return t;
    });
    return bad?null:g.join(text);
  }
  const sortOf=(x,scope)=>x[0]==='role'?scope.find(v=>v.id===x[1])?.sort:x[0]==='measured'?x[2]:x[0]==='add'||x[0]==='sub'?sortOf(x[1],scope)??sortOf(x[2],scope):undefined;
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
  const atomText=(x,scope,order,gap)=>{
    const [op]=x,y=op==='not'?x[1]:x;
    if(y[0]==='call')return call(y,op==='not',scope,order,gap);
    if(y[0]==='equal')return relation(op==='not'?g.isnt:g.is,y[1],[y[2]],scope,order,gap);
    if(op==='compare'&&isQuantity(x[2])&&isQuantity(x[3])) {
      const dated=[x[2],x[3]].every(isTerm)&&[x[2],x[3]].some(t=>book.dates.has(sortOf(t,scope)));
      return relation((dated?g.dated:g.compare)[x[1]],x[2],[x[3]],scope,order,gap);
    }
    return null;
  };
  const subjectOf=x=>{
    const y=x[0]==='not'?x[1]:x;
    if(y[0]==='call'){const s=book.rows.get(y[1])?.languages[language]?.subject;return s?y[2][s-1]:null}
    return y[0]==='equal'?y[1]:y[0]==='compare'?y[2]:null;
  };
  const same=(a,b)=>a&&b&&a[0]==='role'&&JSON.stringify(a)===JSON.stringify(b);
  const length=ps=>ps.reduce((n,p)=>n+(p.t?.length??0),0);

  function compose(x,scope,order,options,at='') {
    const fits=(ps,test=x)=>ps&&ps.every(Boolean)&&decodes(text(ps),test,scope,order)?ps:null;
    // Lists and introductions add a lead and nothing else. Their parts were
    // read already and the finished passage is read again as a whole.
    const later=ps=>options.strict?fits(ps):ps&&ps.every(Boolean)?ps:null;
    const atom=atomText(x,scope,order);
    // An unlucky choice of words costs this one test its phrase, no more.
    const quoted=()=>{const y=x[0]==='not'?x[1]:x,t=y[0]==='call'&&call(y,x[0]==='not',scope,order,false,true);return t?fits([piece(t,at)]):null};
    if(atom)return fits([piece(atom,at)])??quoted();
    const [op]=x;
    if(op==='and'||op==='or') {
      const parts=[];
      (function walk(y,a){if(y[0]===op){walk(y[1],a+'.l');walk(y[2],a+'.r')}else parts.push([y,a])})(x,at);
      const rebuild=ps=>ps.map(p=>p[0]).reduce((l,r)=>[op,l,r]);
      const inline=(ps,joiner,limit=3,form=order)=>{
        if(ps.length>limit)return null;
        const out=[];
        for(const [i,[y,a]] of ps.entries()) {
          if(i)out.push(piece(i===ps.length-1?joiner:g.comma,at));
          const shared=i&&options.share&&same(subjectOf(ps[i-1][0]),subjectOf(y));
          const t=shared&&atomText(y,scope,form,true)||atomText(y,scope,form);
          if(!t)return null;
          out.push(piece(t,a));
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
          if(k<parts.length&&k>0) {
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
        if(op==='or'&&g.then&&parts.length===2&&parts[0][0][0]==='not'&&parts[1][0][0]!=='not') {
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
    for(const [lead,shape,suffix] of leads) {
      const b=match(shape,x);
      if(!b)continue;
      const v=all.find(v=>v.id===b.id),body=compose(b.body,[...scope,v],'main',options,at+suffix);
            const words=opening(lead,v,b,scope,order);
      return body&&later([piece(leadsList(body[0]?.t)?clipped(words):words,at),...body]);
    }
    return null;
  }
  const leads=[['some','some','.r'],['no','none','.l.r'],['every','every','.r'],['notevery','notevery','.l.r'],['many','count','.l.r']];
  function match(shape,x) {
    const inner=x[0]==='not'?x[1]:x;
    if(shape==='count')return x[0]==='compare'&&x[2][0]==='count'&&isQuantity(x[3])?{id:x[2][1],body:x[2][3],test:x[1],limit:x[3]}:null;
    const op=shape==='some'||shape==='none'?'some':'every',negative=shape==='none'||shape==='notevery';
    return inner[0]===op&&(x[0]==='not')===negative?{id:inner[1],body:inner[3]}:null;
  }
  // "Such that it holds: all of these hold:" says it twice.
  const leadsList=t=>[g.all,g.any,g.none,g.notall].includes(t);
  const clipped=s=>g.clip&&s.endsWith(g.clip)?s.slice(0,-g.clip.length):s;
  function opening(lead,v,{test,limit}={},scope=[],order='main') {
    const n=limit&&term(limit,scope),name=v.unique?v.noun.bare:g.bare?.(kase(v.a,'nom'))??kase(v.a,'nom'),single=limit?.[1]==='1';
    const again=v.again&&!limit?' ('+(g.again[v.noun.g]??g.again.m)+')':'';
    // "Every second person" would mean every other person.
    const frame=single?g.single:!v.unique&&g[lead+'choice']||g[lead];
    return g.join(oriented(frame,order).replace(/\{a(?::(\w+))?\}/u,(_,c)=>kase(v.a,c??'nom')+again).replace('{bare}',name+again).replace('{about}',g.about?.[v.noun.g]??g.about?.m??'')
      .replace('{test}',limit?g.numbers[test].replace('{n}',n):''));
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

  // --- Reading. Everything below works on words.
  const limitsOf=()=>[...new Set([...literals.values()].flatMap(s=>[...s]))].map(v=>['value',v]);
  // Declarations with words of their own can be confused with one another
  // even when the rule does not call them.
  const phrased=[...book.rows].filter(([,r])=>r.languages[language]).map(([n])=>n);
  function lexicon(scope,order) {
    // No reading can use a participant or a constant whose words are not
    // in the text. A Hebrew prefix can absorb the first letter of a noun.
    const there=t=>typeof t==='string'?current.includes(language==='he'?t.slice(1):t):Object.values(t).some(there);
    const shown=scope.filter(v=>v.id===topic||there(v.the)),stated=(s,v)=>['nom','acc','dat','gen'].some(c=>current.includes(number(v,s,c)));
    const live=[...literals].map(([s,vs])=>[s,[...vs].filter(v=>stated(s,v))]),usable=new Map(live);
    const id=order+shown.map(v=>v.id).join()+JSON.stringify(live.filter(x=>x[1].length))+ranged;
    if(cache.has(id))return cache.get(id);
    scope=shown;
    const full=new Map(),gapped=new Map(),put=(m,t,x)=>{if(t){if(!m.has(t))m.set(t,[]);m.get(t).push(x)}};
    const constants=sort=>(usable.get(sort)??[]).map(v=>['value',v]);
    for(const name of new Set([...relevant,...phrased])) {
      const sorts=book.rows.get(name).declaration.roles.map(([,s])=>s);
      let tuples=[[]];
      for(const s of sorts) {
        const choices=[...scope.filter(v=>compatible(v.sort,s)).map(v=>['role',v.id]),...constants(s)];
        tuples=tuples.flatMap(t=>choices.map(c=>[...t,c]));
        if(tuples.length>4000)return null;
      }
      for(const args of tuples)for(const negative of [false,true]) {
        const c=['call',name,args],x=negative?['not',c]:c;
        const worded=call(c,negative,scope,order),plain=call(c,negative,scope,order,false,true);
        put(full,worded,x);if(plain!==worded)put(full,plain,x);
        const s=book.rows.get(name).languages[language]?.subject;
        if(s)put(gapped,call(c,negative,scope,order,true),x);
      }
    }
    // Comparisons share the same few frames. Try every pair of terms.
    const visible=sums.filter(s=>every(s,t=>t[0]!=='role'||scope.some(v=>v.id===t[1])));
    const terms=[...scope.map(v=>['role',v.id]),...visible];
    for(const a of terms) {
      const sort=sortOf(a,scope),others=[...terms.filter(b=>b!==a&&(b[0] in signs||a[0] in signs||compatible(sortOf(b,scope),sort))),...(a[0] in signs?limitsOf():constants(sort))];
      for(const b of others)for(const x of [['equal',a,b],['not',['equal',a,b]],...['≥','≤','>','<','='].map(t=>['compare',t,a,b])]) {
        if((b[0] in signs||a[0] in signs)&&x[0]!=='compare')continue;
        put(full,atomText(x,scope,order),x);put(gapped,atomText(x,scope,order,true),x);
      }
      if(ranged&&a[0]==='role')for(const b of constants(sort))for(const c of constants(sort))
        put(full,relation(g.between,a,[b,c],scope,order),['and',['compare','≥',a,b],['compare','≤',a,c]]);
    }
    const r={full,gapped};
    cache.set(id,r);
    return r;
  }
  function split(s,path) {
    // Item numbers carry their full address, so nesting is in the words.
    const items=[];let rest=s;
    for(let i=1;;i++) {
      const mark=[...path,i].join('.')+') ',next=' '+[...path,i+1].join('.')+') ';
      if(!rest.startsWith(mark))return items.length?null:null;
      rest=rest.slice(mark.length);
      const at=rest.indexOf(next);
      if(at<0){items.push(rest);return items}
      items.push(rest.slice(0,at));rest=rest.slice(at+1);
    }
  }
  function parse(s,scope,order,path=[]) {
    const lex=lexicon(scope,order);
    if(!lex)return [];
    const found=[...(lex.full.get(s)??[])];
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
          (lead===full||[g.all,g.any,g.none,g.notall].some(t=>s.startsWith(t,lead.length))))for(const b of parse(s.slice(lead.length),[...scope,v],'main',path))found.push(make(b))};
      for(const [name,make] of Object.entries(wrap))inside(opening(name,v,{},[],order),make);
      for(const limit of limits)for(const test of ['≥','≤','>','<','='])
        if(every(limit,t=>t[0]!=='role'||scope.some(w=>w.id===t[1])))
          inside(opening('many',v,{test,limit},scope,order),b=>['compare',test,['count',v.id,v.sort,b],limit]);
    }
    const one=oriented(g.oneof,order);
    if(one)for(const v of scope) {
      const lead=relation(g.oneof,['role',v.id],[],scope,order);
      if(lead!==null&&s.startsWith(lead)) {
        const names=new Map([...(literals.get(v.sort)??[])].map(c=>[number(c,v.sort),c]));
        const vs=s.slice(lead.length).split(g.comma).map(t=>names.get(t));
        if(vs.length>1&&!vs.includes(undefined))found.push(vs.map(c=>['equal',['role',v.id],['value',c]]).reduce((l,r)=>['or',l,r]));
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
      for(const a of lex.full.get(s.slice(g.then[0].length,at))??[])
        for(const b of parse(s.slice(at+g.then[1].length),scope,order,path))found.push(['or',['not',a],b]);
    for(const op of ['and','or'])for(const xs of inlines(s,g[op],scope,order,path))found.push(xs.reduce((l,r)=>[op,l,r]));
    return once(found).slice(0,3);
  }
  // Exceptions: one test, or several joined by "or", each excluded.
  function alternatives(s,scope,order) {
    const lex=lexicon(scope,order);
    return [...(lex.full.get(s)??[]).map(x=>[x]),...inlines(s,g.or,scope,order)].filter(xs=>xs.every(x=>x[0]==='call'));
  }
  // Every way to cut the words into joined items. An item without a
  // subject takes the subject of the item before it. The last item may
  // be longer than one test, which is how attachment becomes ambiguous.
  function inlines(s,joiner,scope,order,path=[]) {
    const lex=lexicon(scope,order),out=[];
    const read=(t,prev)=>[...(lex.full.get(t)??[]),...(prev?(lex.gapped.get(t)??[]).filter(x=>same(subjectOf(x),subjectOf(prev))):[])];
    (function step(rest,xs){
      for(let at=rest.indexOf(joiner);at>=0;at=rest.indexOf(joiner,at+1)) {
        const tail=rest.slice(at+joiner.length);
        for(const x of read(rest.slice(0,at),xs.at(-1))) {
          for(const y of read(tail,x))out.push([...xs,x,y]);
          if([g.some,g.no,g.every,g.notevery,g.everychoice,g.noteverychoice,g.single,g.many,...(g.then?[g.then[0]]:[])].some(f=>tail.startsWith(oriented(f,order).split('{')[0])))
            for(const y of parse(tail,scope,order,path))out.push([...xs,x,y]);
        }
      }
      for(let at=rest.indexOf(g.comma);at>=0;at=rest.indexOf(g.comma,at+1))
        for(const x of read(rest.slice(0,at),xs.at(-1)))step(rest.slice(at+g.comma.length),[...xs,x]);
    })(s,[]);
    return out;
  }
  let cache=new Map(),literals=new Map(),relevant=new Set(),sums=[],limits=[],ranged=false,current='';
  const carriers=new Map((doc.types?.sorts??[]).filter(s=>Array.isArray(s)&&typeof s[1]==='string'));
  const compatible=(a,b)=>a===b||a===undefined||b===undefined||carriers.get(a)===b||carriers.get(b)===a;
  function decodes(t,x,scope,order) {
    if(t===null)return false;
    const cue=oriented(g.between,order).split(/\{\w+\}/u)[2];
    ranged||=t.includes(cue);
    if(!check)return true; // for testing what the check contributes
    current=squeeze(t);
    const found=parse(current,scope,order);
    return found.length===1&&key(found[0])===key(x);
  }

  // Give each binder its own identity before planning.
  function rename(x,scope,path) {
    if(x[0]==='role'){const v=scope.findLast(v=>v.name===x[1]);if(!v)throw Error('unbound '+x[1]);return ['role',v.id]}
    if(x[0]==='value'||x[0]==='measured'||x[0]==='size')return x;
    if(x[0]==='call')return ['call',x[1],x[2].map(a=>rename(a,scope,path))];
    if(['some','count','every'].includes(x[0])){const v=all.find(v=>v.path===path);return [x[0],v.id,x[2],rename(x[3],[...scope,v],path+'.r')]}
    const out=x.map((y,i)=>Array.isArray(y)?rename(y,scope,path+'.'+(i-1)):y);
    // "25 years" beside a number of years says the unit twice. Both
    // spellings of the constant mean the same and print the same.
    if(x[0]==='compare'||x[0]==='equal')for(const [i,j] of [[out.length-2,out.length-1],[out.length-1,out.length-2]])
      if(out[i][0]==='measured'&&out[j][0]==='role'&&sortOf(out[j],all)===out[i][2])out[i]=['value',String(out[i][1])];
    return out;
  }
  function collect(x,sorts=new Map()) {
    // Which constants occur, by the sort of the position they fill.
    if(!Array.isArray(x))return;
    const note=(s,v)=>{if(!literals.has(s))literals.set(s,new Set());literals.get(s).add(v)};
    if(x[0]==='call'&&typeof x[1]==='string') {
      relevant.add(x[1]);
      const roles=book.rows.get(x[1])?.declaration.roles;
      x[2].forEach((a,i)=>a[0]==='value'&&roles&&note(roles[i][1],a[1]));
    }
    if(x[0]==='equal'||x[0]==='compare') {
      const [a,b]=x.slice(-2);
      for(const [p,q] of [[a,b],[b,a]])if(q?.[0]==='value'){const s=sortOf(p,all);if(s)note(s,q[1])}
    }
    if(x[0]==='compare'&&x[2][0]==='count'&&isQuantity(x[3]))limits.push(x[3]);
    if(x[0] in signs){sums.push(x);return}
    x.forEach(y=>collect(y));
  }

  function unsupported(x) {
    const found=new Set();
    (function walk(y){if(Array.isArray(y)){if(typeof y[0]==='string'&&['across','applies','sum','size'].includes(y[0]))found.add(y[0]);y.forEach(walk)}})(x);
    return found.size?' · '+[...found].join(', ')+' has no wording yet':'';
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
  function provision(rule,{fluent=true,share=true,limit=Infinity}={}) {
    // A page can refuse to wait for a rule the size of a tariff.
    if(limit<Infinity&&JSON.stringify(rule.clauses).length>limit)return {declined:'too long to check while reading'};
    const heads=[],grounds=[];
    let head,guard=null,lead=null;
    const matter=subjectMatter(rule);
    // A coverage test is one more passage. It limits what the rule decides.
    const passages=[...(rule.coverage?[{label:'coverage',witnesses:[],body:rule.coverage,guard:true}]:[]),...rule.clauses];
    for(const clause of passages) {
      const i=clause.guard?'coverage':'ground '+(rule.clauses.indexOf(clause)+1);
      all=people(rule,clause);cache=new Map();literals=new Map();relevant=new Set([rule.name]);topic=all.find(v=>v.path[0]==='h'&&v.name===matter)?.id??null;sums=[];limits=[];ranged=false;
      const outer=all.filter(v=>/^[hw]/.test(v.path));
      let body;
      try{body=rename(clause.body,outer,'b')}catch{return {declined:'unbound variable'+unsupported(clause.body)}}
      collect(body);
      const witnesses=all.filter(v=>v.path[0]==='w'),scope=all.filter(v=>v.path[0]==='h');
      const whole=witnesses.reduceRight((b,v)=>['some',v.id,v.sort,b],body);
      const single=rule.clauses.length===1||clause.guard;
      const order=single?'sub':'main';
      let ps=null;
      const styles=[{fluent,share},{fluent,share:false},{fluent:false,share:false}];
      for(const o of [styles[0],...styles.map(s=>({...s,strict:true}))]) {
        // The list lead is a main clause even in the only ground.
        for(const form of new Set([order,'main'])) {
          const made=compose(whole,scope,form,o);
          if(made&&(o.strict||decodes(text(made),whole,scope,form))){ps=made;break}
        }
        if(ps)break;
      }
      if(!ps)return {declined:'no unambiguous wording for '+i+unsupported(whole)};
      const h=call(['call',rule.name,scope.map(v=>['role',v.id])],false,scope,'main');
      if(h===null||head!==undefined&&h!==head)return {declined:'no single heading'};
      // The conclusion too must identify one declaration and its fields.
      current=h;
      const same=lexicon(scope,'main')?.full.get(h);
      if(same?.length!==1)return {declined:'the heading has another reading'};
      head=h;
      if(topic)lead=g.join(g.matter.replace(/\{x(?::(\w+))?\}/u,(_,c)=>term(['role',topic],scope,c??'nom')));
      const part={label:clause.label,pieces:ps,skip:witnesses.length,index:rule.clauses.indexOf(clause)};
      if(clause.guard)guard=part;else grounds.push(part);
    }
    return {name:rule.name,head,lead,guard,grounds,kind:book.rows.get(rule.name).entry?.kind??'condition',
      worded:!!book.rows.get(rule.name).languages[language]};
  }
  function print(p) {
    if(p.declined)return null;
    return sections(p).map(s=>s.map(x=>x.pieces?text(x.pieces):x.t).join('')).join('\n');
  }
  // The same words for every medium: paragraphs of plain and planned text.
  function sections(p) {
    const lead={t:p.lead&&!p.guard?p.head:g.start(p.head),head:true},[first]=p.grounds;
    const out=[...(p.guard?[[{t:g.guard[0]},p.guard,{t:g.guard[1]}]]:[]),
      ...(!first?[[lead,{t:g.never}]]:p.grounds.length===1?[[lead,{t:g.if},first,{t:'.'}]]:
        [[lead,{t:g.cases}],...p.grounds.map((c,i)=>[{t:'('+(i+1)+') '},c,...(i===p.grounds.length-1?[{t:'.'}]:[])])])];
    if(p.lead)out[0].unshift({t:p.lead});
    return out;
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
  function facts(rule) {
    const [clause]=rule.clauses,matter=subjectMatter(rule);
    all=people(rule,clause);topic=all.find(v=>v.path[0]==='h'&&v.name===matter)?.id??null;
    const body=rename(clause.body,all.filter(v=>/^[hw]/.test(v.path)),'b'),found=new Map();
    (function walk(x) {
      if(['call','equal','compare'].includes(x[0])&&!(x[0]==='compare'&&!(isQuantity(x[2])&&isQuantity(x[3]))))
        found.set(JSON.stringify(x),x);
      else if(Array.isArray(x))x.forEach(y=>Array.isArray(y)&&walk(y));
    })(body);
    const flip={'≥':'<','≤':'>','>':'≤','<':'≥'};
    return {body,locals:all.filter(v=>v.path[0]!=='h').map(v=>kase(v.the,'nom')),
      tests:[...found].map(([key,x])=>({key,yes:atomText(x,all,'main'),
        no:atomText(['not',x],all,'main')??(flip[x[1]]&&atomText(['compare',flip[x[1]],x[2],x[3]],all,'main'))}))};
  }
  return {provision,print,phrase,facts,sections,book,text,language};
}
