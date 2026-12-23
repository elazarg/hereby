#!/usr/bin/env node
// Which participants does a rule lose sight of, and does it matter?
//   identities.mjs BOOK.law [DECISIONS]
//
// A result keeps some of the participants it was found through and forgets
// the rest: "the keeper may take the action" forgets for which thing. A
// rule that uses the result may have such a thing in hand itself. Nothing
// then says whether the two are one.
//
// 1. What was lost? A participant of the rule and a forgotten one stand in
//    the same field of the same declaration, beside a participant that both
//    share. The kind of thing alone is no evidence.
// 2. Can it matter? The smallest record found in which the answer changes
//    if the two must be one.
// 3. Should it matter? That is for a person to say. DECISIONS has a line
//    for each: KEY | apart or open | case | why. A pair that must be one is
//    repaired in the rules, and is then no longer listed. A KEY that
//    starts with * speaks of a forgotten participant in every rule.
import {existsSync,readFileSync,writeFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';

const isRole=a=>a?.[0]==='role';
export function identities(doc) {
  const rules=new Map(doc.relations.map(r=>[r.name,r])),inputs=new Map(doc.inputs.map(i=>[i.name,i]));
  // --- Every use of a rule, opened up. A frame is one clause of one use.
  let next=0;
  const open=(rule,k,args,parent,site)=>{
    const clause=rule.clauses[k],f={rule,k,parent,site,vars:new Map(),atoms:[],calls:[]};
    rule.roles.forEach(([n,s],i)=>f.vars.set(n,args[i]??{id:next++,name:n,sort:s,frame:f,ors:[]}));
    const bind=(n,s,env,ors=[])=>new Map(env).set(n,{id:next++,name:n,sort:s,frame:f,ors});
    const at=(a,env)=>isRole(a)?env.get(a[1]):{value:String(a[1])};
    // `ands` is the path through "or": two branches of it never meet.
    const walk=(x,env,sign,ors)=>{
      if(!Array.isArray(x))return;
      const [op]=x;
      if(op==='call'){const as=x[2].map(a=>at(a,env));f.atoms.push({name:x[1],args:as,sign,ors});if(rules.has(x[1]))f.calls.push({name:x[1],args:as,sign,ors,x});return}
      if(op==='not')return walk(x[1],env,-sign,ors);
      if(op==='some'||op==='every'||op==='count')return walk(x[3],bind(x[1],x[2],env,ors),op==='count'?0:sign,ors);
      if(op==='sum'){let e=env;for(const [n,s] of [...x[1],x[2]])e=bind(n,s,e);return walk(x[3],e,0,ors)}
      const apart=sign<0?op==='and':op==='or',id=next++;
      x.slice(1).forEach((y,i)=>walk(y,env,sign,apart?[...ors,[id,i]]:ors));
    };
    let env=f.vars;for(const [n,s] of clause.witnesses)env=bind(n,s,env);
    walk(clause.body,env,1,[]);
    return f;
  };
  const chains=new Map(),above=f=>{if(!f)return [];if(!chains.has(f))chains.set(f,[f,...above(f.parent)]);return chains.get(f)};
  const under=(f,out=[])=>{
    out.push(f);
    for(const c of f.calls)if(!above(f).some(g=>g.rule.name===c.name))rules.get(c.name).clauses.forEach((_,k)=>under(open(rules.get(c.name),k,c.args,f,c),out));
    return out;
  };
  // Two tests inside one use of a result are the business of that result,
  // and are reported there. Otherwise every rule above would repeat them.
  const meet=(a,b)=>{const x=above(a).at(-2),y=above(b).at(-2);return !x||x!==y};
  // The path from the top: which use, which clause, which branch of "or".
  const branches=(f,ors)=>[...(f.parent?[...branches(f.parent,f.site.ors),[f.site,f.k]]:[]),...ors];
  const together=(a,b)=>!a.some(([id,i])=>b.some(([id2,j])=>id===id2&&i!==j));

  // Does the rule that brought somebody in say this of them, or deny it?
  // "Somebody who is not an owner" is no evidence of an owner.
  const said=(a,v)=>{let s=a.sign;for(let f=a.frame;f!==v.frame&&f.parent;f=f.parent)s*=f.site.sign;return s};

  // Is this test part of every way in which that participant comes in? If it
  // stands in one branch of "or", in one of several grounds, or in a rule
  // whose answer may come from elsewhere, the others are left open.
  const always=(a,v)=>{
    let ors=a.ors;
    for(let f=a.frame;f!==v.frame;f=f.parent) {
      if(!f.parent||ors.length||f.rule.clauses.length>1||f.rule.coverage)return false;
      ors=f.site.ors;
    }
    return ors.length<=v.ors.length;
  };

  // --- What the book promises: "every loss is of at most one thing".
  const fixed=new Map();
  for(const a of doc.assumptions??[])(function one(x,given){
    if(x[0]==='every')return one(x[3],[...given,x[1]]);
    if(x[0]==='and')return x.slice(1).forEach(y=>one(y,given));
    if(x[0]!=='compare'||!['≤','='].includes(x[1])||x[2][0]!=='count'||String(x[3][1])!=='1'||x[2][3][0]!=='call')return;
    const [,y,,[,name,args]]=x[2],i=args.findIndex(b=>b[1]===y);
    if(args.every(isRole)&&args.every((b,j)=>j===i||given.includes(b[1])))fixed.set(name+' '+i,true);
  })(a,[]);

  const found=new Map();
  for(const rule of doc.relations)rule.clauses.forEach((_,k)=>{
    const top=open(rule,k,[],null,null),frames=under(top);
    const atoms=frames.flatMap(f=>f.atoms.map(a=>({...a,frame:f,path:branches(f,a.ors)})));
    const links=[],key=(a,b)=>[a.id,b.id].sort((x,y)=>x-y).join();
    const pairs=new Map();
    // Only what this rule has in hand itself is reported here.
    const named=Map.groupBy(atoms,a=>a.name),mine=new Set(atoms.filter(a=>a.args.some(v=>v.frame===top)));
    for(const a of atoms)for(const b of named.get(a.name))if((mine.has(a)||mine.has(b))&&a.frame!==b.frame&&meet(a.frame,b.frame)&&(above(b.frame).includes(a.frame)||!above(a.frame).includes(b.frame)&&a.path.length<=b.path.length)&&together(a.path,b.path))
      a.args.forEach((v,i)=>{
        const w=b.args[i];
        if(v.id===undefined||w.id===undefined||v.id===w.id||v.frame===w.frame||v.frame!==top&&w.frame!==top||said(a,v)<0||said(b,w)<0)return;
        const shared=a.args.flatMap((u,j)=>j!==i&&(u.id!==undefined?u.id===b.args[j].id:u.value===b.args[j].value)?[j]:[]);
        if(!shared.length)return;
        // One of the two must be beyond the reach of the other's rule.
        const [p,q]=v.id<w.id?[v,w]:[w,v],id=key(p,q);
        if(!pairs.has(id))pairs.set(id,{v:p,w:q,by:new Set(),one:false});
        const pair=pairs.get(id);pair.by.add(a.name+' '+(i+1));
        if(a.args.every((_,j)=>j===i||shared.includes(j))&&fixed.has(a.name+' '+i)&&said(a,v)>0&&said(b,w)>0&&always(a,v)&&always(b,w)&&inputs.has(a.name))pair.one=true;
      });
    // What an assumption makes one is one for everything else as well.
    for(const p of pairs.values())if(!p.one&&!(p.v.frame!==top&&p.w.frame!==top))links.push(p);
    const near=new Map();
    for(const p of pairs.values())if(!p.one)for(const [x,y] of [[p.v,p.w],[p.w,p.v]]){if(!near.has(x))near.set(x,[]);near.get(x).push(y)}
    for(const {v,w,by} of links) {
      const here=v.frame===top?v:w,there=here===v?w:v;
      // Already told by the result in between.
      if(above(there.frame).some(g=>g!==top&&g!==there.frame&&near.get(there).some(u=>u.frame===g&&pairs.has(key(u,here)))))continue;
      const name=rule.name+'.'+here.name+' ~ '+there.frame.rule.name+'.'+there.name;
      const row=found.get(name)??{key:name,rule,sort:here.sort,here:here.name,there:{rule:there.frame.rule.name,name:there.name,sort:there.sort},by:new Set(),spots:[],chain:above(there.frame).map(f=>f.rule.name).reverse()};
      by.forEach(b=>row.by.add(b));row.spots.push({k,ks:there.frame.k,path:above(there.frame).toReversed().slice(1).map(f=>[f.site.name,f.k])});found.set(name,row);
    }
  });
  // The record is looked for only if somebody asks.
  return [...found.values()].map(r=>{let own;return {...r,get record(){return own===undefined?own=record(doc,rules,r):own}}});
}

// --- Answers in one small record. With `join`, a forgotten participant has
// to be the one that the rule has in hand.
export function evaluate(doc,facts,domain,join) {
  const rules=new Map(doc.relations.map(r=>[r.name,r]));
  const val=(a,env)=>isRole(a)?env[a[1]]:String(a[1]);
  const number=x=>Number(String(x).replace(/\D/gu,''));
  // `at` is the rule being read and the uses that led to it. `held` is the
  // participant that the rule under test has in hand.
  const forced=(at,n)=>join&&at.held&&n===join.there.name&&at.path.join('\n')===join.chain.join('\n');
  const holds=(x,env,at)=>{
    const [op,a,b,c]=x;
    switch(op){
      case 'and':return x.slice(1).every(y=>holds(y,env,at));
      case 'or':return x.slice(1).some(y=>holds(y,env,at));
      case 'not':return !holds(a,env,at);
      case 'some':return (domain[b]??[]).some(m=>(!forced(at,a)||m===at.held.value)&&holds(c,{...env,[a]:m},at));
      case 'every':return (domain[b]??[]).every(m=>holds(c,{...env,[a]:m},at));
      case 'equal':return val(a,env)===val(b,env);
      case 'compare':{const v=y=>y[0]==='count'?domain[y[2]].filter(m=>holds(y[3],{...env,[y[1]]:m},at)).length:number(val(y,env)),l=v(b),r=v(c);return {'≥':l>=r,'<':l<r,'≤':l<=r,'>':l>r,'=':l===r}[a]}
      case 'call':return ask(a,b.map(y=>val(y,env)),{path:[...at.path,a],held:at.held??(join&&at.path.at(-1)===join.rule.name&&env[join.here]!==undefined?{value:env[join.here]}:undefined)});
    }
    throw Error('not tried: '+op);
  };
  // An answer is the same wherever it is used, except on the way to the
  // participant that is being held to be somebody else.
  const memo=new Map(),chain=join?.chain;
  const ask=(name,args,at)=>{
    const r=rules.get(name),fact=name+'('+args+')';
    if(!r)return facts.has(fact);
    const k=(chain&&at.path.length<=chain.length&&at.path.every((p,i)=>p===chain[i])?at.path.join('>')+'|'+(at.held?.value??'')+'|':'')+fact;
    if(!memo.has(k))memo.set(k,look(r,args,at));
    return memo.get(k);
  };
  // Each condition is tried as soon as everybody in it is known.
  const plans=new Map(),plan=(r,cl)=>{
    if(!plans.has(cl)){
      const all=x=>x[0]==='and'?x.slice(1).flatMap(all):[x],free=(x,own)=>!Array.isArray(x)?[]:isRole(x)?own.includes(x[1])?[]:[x[1]]:['some','every','count'].includes(x[0])?free(x[3],[...own,x[1]]):x.flatMap(y=>free(y,own));
      // The rule under test hands its own participant down, and has to know it.
      const steps=[[],...cl.witnesses.map(()=>[])],first=join&&r===join.rule?cl.witnesses.findIndex(w=>w[0]===join.here)+1:0;
      for(const x of cl.body===null?[]:all(cl.body))steps[Math.max(first,...free(x,[]).map(v=>cl.witnesses.findIndex(w=>w[0]===v)+1))].push(x);
      plans.set(cl,steps);
    }
    return plans.get(cl);
  };
  const look=(r,args,at)=>r.clauses.some(cl=>{
    const steps=plan(r,cl);
    const go=(i,env)=>{
      if(!steps[i].every(x=>holds(x,env,at)))return false;
      if(i===cl.witnesses.length)return true;
      const [n,s]=cl.witnesses[i];
      return (domain[s]??[]).some(m=>(!forced(at,n)||m===at.held.value)&&go(i+1,{...env,[n]:m}));
    };
    return go(0,Object.fromEntries(r.roles.map(([n],i)=>[n,args[i]])));
  });
  return {ask:(name,...args)=>ask(name,args,{path:[name]}),allowed:()=>(doc.assumptions??[]).every(a=>holds(a,{},{path:[]}))};
}

// “The person is the State”: whom a ground names.
export const named=(x,n)=>!Array.isArray(x)?undefined:x[0]==='and'?named(x[1],n)??named(x[2],n):x[0]==='equal'&&x[1][1]===n&&x[2][0]==='value'?x[2][1]:undefined;

// The rule and the result are each made true by facts of their own, about
// different participants. What is not needed for the difference is removed.
function record(doc,rules,row) {
  // In a large book one trial is slow, and a person has to read the pair anyway.
  let n=0,n_=0,tried=0,best=null,budget=6000;const until=Date.now()+5000,late=()=>Date.now()>until;
  const LIMIT=400,member=(name,sort,more)=>{const m=/^(תאריך|יום_נבדק|Day|Date)/u.test(sort)?String(20200101+ ++n):name+(more?++n:'');return m};
  // Ways to make a condition true, as sets of facts.
  const ways=(x,env,made,deep)=>{
    if(late())return [];
    const [op,a,b,c]=x,val=y=>isRole(y)?env[y[1]]:String(y[1]);
    if(op==='and')return x.slice(1).reduce((all,y)=>all.flatMap(w=>ways(y,env,made,deep).map(v=>[...w,...v])).slice(0,LIMIT),[[]]);
    if(op==='or')return x.slice(1).flatMap(y=>ways(y,env,made,deep)).slice(0,LIMIT);
    if(op==='some'){const m=member(a,b,true);made.push([b,m]);return ways(c,{...env,[a]:m},made,deep)}
    if(op==='call'){
      const as=b.map(val),r=rules.get(a);
      if(!r)return [[a+'('+as+')']];
      if(deep>8)return [];
      return r.clauses.flatMap(cl=>{const e=Object.fromEntries(r.roles.map(([n],i)=>[n,as[i]]));for(const [n,s] of cl.witnesses){const m=member(n,s,true);made.push([s,m]);e[n]=m}return cl.body===null?[[]]:ways(cl.body,e,made,deep+1)}).slice(0,LIMIT);
    }
    // For "unless the result", the result is what has to be made true.
    if(op==='not'&&a[0]==='call'&&rules.has(a[1])&&row.chain.includes(a[1]))return [[],...ways(a,env,made,deep)];
    return [[]];
  };
  const values=new Map();
  const look=(x,env)=>{if(!Array.isArray(x))return;let e=env;if(['some','every','count'].includes(x[0]))e={...env,[x[1]]:x[2]};if(x[0]==='equal'||x[0]==='compare'){const [l,r]=x[0]==='equal'?[x[1],x[2]]:[x[2],x[3]];if(isRole(l)&&r?.[0]==='value'&&/^\d+$/u.test(r[1])&&e[l[1]])values.set(e[l[1]],[...new Set([...(values.get(e[l[1]])??[]),String(r[1])])])}x.forEach(y=>look(y,e))};
  for(const r of doc.relations)for(const cl of r.clauses)look(cl.body,Object.fromEntries([...r.roles,...cl.witnesses]));
  const {rule}=row;
  // If nothing is found, the days in the conclusion are put after all others.
  const isDay=s=>/^(תאריך|יום_נבדק|Day|Date)/u.test(s);
  for(const last of rule.roles.some(([,s])=>isDay(s))?[false,true]:[false])for(const k of new Set(row.spots.map(s=>s.k))) {
    if(last&&best)break;tried=0;
    const cl=rule.clauses[k],made=[],env={};
    for(const [n,s] of [...rule.roles,...cl.witnesses]){const m=named(cl.body,n)??(last&&isDay(s)&&rule.roles.some(([r])=>r===n)?String(20900101+ ++n_):rule.roles.some(([r])=>r===n)&&values.has(s)?values.get(s)[0]:member(n,s,false));made.push([s,m]);env[n]=m}
    const options=ways(cl.body,env,made,0),domain={};
    for(const [s,m] of made)(domain[s]??=[]).includes(m)||domain[s].push(m);
    for(const [s,vs] of values)for(const v of vs)(domain[s]??=[]).includes(v)||domain[s].push(v);
    for(const i of doc.inputs)for(const [,s] of i.roles)domain[s]??=['nobody'];
    const args=rule.roles.map(([n])=>env[n]),own=s=>[...new Set(Object.values(env))].filter(m=>domain[s].includes(m));
    const extra=doc.inputs.flatMap(i=>i.roles.reduce((ts,[,s])=>ts.flatMap(t=>own(s).map(m=>[...t,m])),[[]]).map(t=>i.name+'('+t+')'));
    const differ=facts=>{const s=new Set(facts),a=evaluate(doc,s,domain);if(!a.allowed())return null;const x=a.ask(rule.name,...args),y=evaluate(doc,s,domain,row).ask(rule.name,...args);return x===y?null:[x,y]};
    for(const o of options.sort((a,b)=>a.length-b.length)) {
      if(late()||tried++>LIMIT||best&&o.length>=best.facts.length+3)break;
      let facts=[...new Set(o)],d=differ(facts);
      // Another ground may give the same answer. One more fact can rule it out.
      if(!d&&!best&&budget>0)for(const f of extra){if(budget--<=0||late())break;if(!facts.includes(f)&&(d=differ([...facts,f]))){facts=[...facts,f];break}}
      if(!d)continue;
      for(const f of [...facts]){const less=facts.filter(g=>g!==f),e=differ(less);if(e){facts=less;d=e}}
      if(!best||facts.length<best.facts.length)best={facts,question:rule.name+'('+args+')',now:d[0],joined:d[1],domain};
    }
  }
  return best;
}

export function decisions(text) {
  return new Map(text.split('\n').filter(l=>l.trim()&&!l.startsWith('#')).map(l=>{const [key,verdict,cases,why]=l.split('|').map(s=>s.trim());return [key,{verdict,cases:cases?.split(/[ ,]+/u).filter(Boolean)??[],why}]}));
}

const group=key=>'*'+key.slice(key.indexOf(' ~ ')),deciding=(key,known)=>known.has(key)?key:known.has(group(key))?group(key):undefined;
// A line that starts with * decides a group. Somebody looked at the pairs
// that were in it then, and those are listed in FILE.lock.json. A pair that
// a later change adds to the group is new, and has to be looked at.
export const uncovered=(rows,known,seen)=>rows.map(r=>r.key).filter(k=>deciding(k,known)?.startsWith('*')&&!seen.has(k));
export function coverage(rows,known) {
  const by=rows.map(r=>deciding(r.key,known)).filter(Boolean),n=v=>by.filter(k=>known.get(k).verdict===v).length;
  return {pairs:rows.length,decisions:new Set(by).size,apart:n('apart'),open:n('open'),undecided:rows.length-by.length};
}

if(process.argv[1]&&import.meta.url===pathToFileURL(process.argv[1]).href) {
  const {structure}=await import('./model/solve.mjs'),[file,decided]=process.argv.slice(2).filter(a=>!a.startsWith('--')),lock=decided+'.lock.json';
  const rows=identities(structure(file)),known=decided&&existsSync(decided)?decisions(readFileSync(decided,'utf8')):new Map();
  let bad=0;const told=new Set();
  for(const r of rows) {
    const all='*'+r.key.slice(r.key.indexOf(' ~ ')),d=known.get(r.key)??known.get(all);
    if(d&&['apart','open'].includes(d.verdict)){if(d===known.get(all)&&told.has(all))continue;told.add(all);console.log('  '+d.verdict+'  '+r.key+' · '+d.cases.join(', ')+' · '+d.why);continue}
    bad++;
    console.log('LOST  '+r.key+'   ('+r.sort+')\n    through '+r.chain.join(' → ')+' · both stand in '+[...r.by].join(', '));
    console.log(r.record?'    matters in '+r.record.facts.join('  ')+'\n    '+r.record.question+' is '+(r.record.now?'yes':'no')+'. If they must be one, '+(r.record.joined?'yes':'no')+'.':'    no record found in which it matters, in five seconds at most');
  }
  for(const k of known.keys())if(!rows.some(r=>r.key===k||k[0]==='*'&&r.key.endsWith(k.slice(1)))){bad++;console.log('STALE  '+k+' is decided but no longer found')}
  if(process.argv.includes('--lock'))writeFileSync(lock,JSON.stringify(rows.map(r=>r.key).filter(k=>deciding(k,known)?.startsWith('*')).sort(),null,0).replaceAll('","','",\n"')+'\n');
  for(const k of uncovered(rows,known,new Set(existsSync(lock)?JSON.parse(readFileSync(lock,'utf8')):[]))){bad++;console.log('NEW  '+k+' falls under a group decision that was made without it. Look at it, and run --lock')}
  const c=coverage(rows,known);
  console.log((bad?'FAILED  ':'ok  ')+c.pairs+' participants out of sight, under '+c.decisions+' decisions: '+c.apart+' need not be the same, '+c.open+' are open questions'+(c.undecided?', '+c.undecided+' undecided':''));
  process.exitCode=bad?1:0;
}
