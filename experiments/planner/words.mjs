#!/usr/bin/env node
// Compile an annotator's lines into the record kept beside a book.
//   words.mjs LINES STRUCTURE.json [--text ENACTED.txt] [--out RECORD.json] [--print he|en|de]
//             [--lock | --accept NAME[,NAME] | --accept all]
// NAME.lock.json beside NAME.txt says which definition each line was written
// for. Compiling never renews it: --lock adds new and edited lines, and
// --accept NAME says that somebody checked an old line against a new rule.
import {readFileSync,writeFileSync,existsSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {signature,fingerprint,declared,digest,audit,modal} from './contract.mjs';
import {planner} from './planner.mjs';
import {languages} from './languages.mjs';

const field=s=>s.split(';').map(x=>x.trim());
export function compile(lines,doc,lock,accepted=[]) {
  const pins={},unlocked=[];
  // An unedited line keeps the definition it was written for.
  const pin=(key,row,now)=>{
    const old=lock?.lines[key],words=digest(row.split('|').map(s=>s.trim()));
    if(lock&&old?.[0]!==words)unlocked.push(key);
    const kept=old?.[0]===words&&!accepted.includes('all')&&!accepted.includes(key.replace(/^\S+ /u,''));
    return (pins[key]=[words,kept?old[1]:now])[1];
  };
  const typed=(key,row,sort)=>{
    const now=declared(doc,sort),old=pin(key,row,now);
    if(!Object.hasOwn(out.types,sort)||JSON.stringify(old)!==JSON.stringify(now))out.types[sort]=old;
  };
  const out={nouns:{},values:{},units:{},dates:[],types:{},declarations:{}},errors=[];
  const known=new Map([...doc.inputs,...doc.relations].map(d=>[d.name,d]));
  lines.split('\n').forEach((line,i)=>{
    const row=line.replace(/^\s*#.*/,'').trim();
    if(!row)return;
    const [head,...cells]=row.split('|').map(s=>s.trim()),[verb,...rest]=head.split(/\s+/u),name=rest.join(' ');
    // Words for one field of a declaration depend on its fields.
    const fielded=rel=>{const now=signature(known.get(rel)),old=pin(key,row,now);if(((out.fields??={})[rel]??now)===now)out.fields[rel]=old};
    const by=Object.fromEntries(cells.filter(c=>/^(he|en|de|quote|defect|subject|context|bearer|section|role)\b/.test(c)).map(c=>{const [,k,v]=c.match(/^(\S+?):?\s+(.*)$/u)??[c,c,''];return [k,v]}));
    const bad=why=>errors.push('line '+(i+1)+' · '+why);
    const key=verb+' '+name;
    if(verb==='date'){typed(key,row,name);return void out.dates.push(name)}
    if(verb==='noun'||verb==='role') {
      const entry={};
      for(const l of ['he','en','de'])if(by[l]) {
        const [the,a,bare,g]=field(by[l]);
        if(!the||!a||!bare)return bad('noun needs definite; indefinite; bare');
        const cases=s=>s.includes('/')?Object.fromEntries(s.split('/').map((x,j)=>[['nom','acc','dat','gen'][j],x.trim()])):s;
        entry[l]={the:cases(the),a:cases(a),bare,...(g?{g}:{})};
      }
      if(verb==='noun') {
        const [sort,rule]=name.split(/ in /u);
        if(rule===undefined){out.nouns[name]=entry;return}
        if(!doc.relations.some(r=>r.name===rule))return bad('no rule '+rule);
        ((out.local??={})[rule]??={})[sort]=entry;return;
      }
      const m=name.match(/^(.*) (\d)$/u);
      if(!m||!known.has(m[1])||Number(m[2])>known.get(m[1]).roles.length||m[2]==='0')return bad('role needs a declaration and one of its fields');
      fielded(m[1]);return void((out.roles??={})[name]=entry);
    }
    if(verb==='names') {
      const m=name.match(/^(.*) (\d)$/u),entry={};
      if(!m||!known.has(m[1])||!(Number(m[2])>=1&&Number(m[2])<=known.get(m[1]).roles.length))return bad('names needs a declaration and one of its fields');
      for(const l of ['he','en','de'])if(by[l]){const [the,g]=field(by[l]);entry[l]={the,...(g?{g}:{})}}
      fielded(m[1]);return void((out.names??={})[name]=entry);
    }
    if(verb==='unit'){typed(key,row,name);out.units[name]={he:by.he,en:by.en,de:by.de};return}
    if(verb==='value'){const [sort,v]=rest;typed(key,row,sort);(out.values[sort]??={})[v]={he:by.he,en:by.en,de:by.de?.includes('/')?Object.fromEntries(by.de.split('/').map((x,j)=>[['nom','acc','dat','gen'][j],x.trim()])):by.de};return}
    if(verb!=='say')return bad('expected noun, role, names, value, unit, date or say');
    const d=known.get(name);
    if(!d)return bad('no declaration '+name);
    if(out.declarations[name])return bad('second entry for '+name);
    const kind=cells[0],[signed,made]=pin(key,row,[signature(d),fingerprint(d,doc)??null]),entry={signature:signed,fingerprint:made,kind,subject:Number(by.subject??(d.roles.length&&by.context!=='1'?1:0))};
    if(by.context)entry.context=Number(by.context);
    for(const k of ['quote','bearer','section'])if(by[k])entry[k]=by[k];
    const wrongs=cells.filter(c=>c.startsWith('defect')).map(c=>c.replace(/^defect:?\s*/u,'').split(/\s*[-–—]\s+/u));
    if(wrongs.length)entry.defects=wrongs.map(([type,...note])=>({type,note:note.join(' - ')}));
    for(const l of ['he','en','de']) {
      if(!by[l])continue;
      let v=by[l],own={};
      const m=v.match(/^\(subject (\d)\)\s*/u);
      if(m){own.subject=Number(m[1]);v=v.slice(m[0].length)}
      const fixed=v.match(/^\(by ([^)]*?)(?: ([mfn]))?\)\s*/u);
      if(fixed){own.by={text:fixed[1].includes('/')?Object.fromEntries(fixed[1].split('/').map((x,j)=>[['nom','acc','dat'][j],x.trim()])):fixed[1],g:fixed[2]??'m'};v=v.slice(fixed[0].length)}
      const about=v.match(/^\(about ([^)]*)\)\s*/u);
      if(about){own.about=about[1];v=v.slice(about[0].length)}
      // The words for using a term and for denying it follow from the term.
      const G=languages[l];
      if(['definition','term','requirements'].includes(kind)) {
        if(!G.define)return bad(kind+' has no form in '+l);
        const [term,genus,about,g,rel]=field(v);
        if(!term||kind!=='requirements'&&genus===undefined)return bad(kind+' needs its term'+(kind==='requirements'?'':'; what kind of thing it is, or nothing; who or what is tested'));
        if(d.roles.some((_,i)=>i&&!new RegExp('\\{'+(i+1)+'[:}]').test(term)))return bad('the term must mention every other field');
        const [yes,no,subject]=kind==='requirements'?G.allmet(term):G.isa(term,g);
        entry[l]={...own,term,...(kind==='requirements'?subject?{about:subject}:{}:{genus,...(about?{about}:{}),...(g?{g}:{}),...(rel?{rel:rel+' '}:{})}),yes,no};continue;
      }
      const [a,b,that]=field(v),split=s=>l==='de'&&s?.includes(' / ')?s.split(' / '):s;
      entry[l]=modal.has(kind)?{...own,[kind==='classification'?'as':'to']:a,...(l==='de'&&b?{zu:b}:{})}:{...own,yes:split(a),no:split(b)||undefined,...(that?{that}:{})};
    }
    out.declarations[name]=entry;
  });
  return {record:out,errors,lock:{format:'hereby.words-lock/1',lines:pins},unlocked};
}

// The words of a book, for a program that shows them. They must fit the
// book as it is now: a line written for other fields would put somebody in
// another's place, and nothing in the sentence would tell.
export function vocabulary(file,doc) {
  const beside=file.replace(/\.txt$/u,'')+'.lock.json';
  if(!existsSync(beside))throw Error(file+' has no lock. Check its lines against the book and run words.mjs --lock');
  const {record,errors,unlocked}=compile(readFileSync(file,'utf8'),doc,JSON.parse(readFileSync(beside,'utf8'))),bad=planner(doc,record,'en').book.notes.filter(n=>n.status==='disabled');
  if(errors.length||unlocked.length||bad.length)throw Error([file,...errors,...unlocked.map(u=>'not in the lock: '+u),...bad.map(n=>n.name+' · '+n.why)].join('\n  '));
  return record;
}

if(process.argv[1]&&import.meta.url===pathToFileURL(process.argv[1]).href) {
  const args=process.argv.slice(2),option=n=>{const i=args.indexOf(n);return i<0?undefined:args.splice(i,2)[1]};
  const text=option('--text'),target=option('--out'),show=option('--print'),book=option('--book'),accept=option('--accept')?.split(',');
  const renew=args.includes('--lock')||!!accept,beside=args[0].replace(/\.txt$/u,'')+'.lock.json';
  let doc=JSON.parse(readFileSync(args[1],'utf8'));
  if(book!==undefined)doc=sampled(doc[Number(book)-1]);
  // A sample leaves most definitions out, so its lines are not compared.
  const lock=book===undefined&&existsSync(beside)?JSON.parse(readFileSync(beside,'utf8')):undefined;
  const {record,errors,lock:next,unlocked}=compile(readFileSync(args[0],'utf8'),doc,lock,accept);
  if(renew&&book===undefined&&!errors.length)writeFileSync(beside,'{"format":'+JSON.stringify(next.format)+',"lines":{\n'+Object.entries(next.lines).map(([k,v])=>JSON.stringify(k)+':'+JSON.stringify(v)).join(',\n')+'\n}}\n');
  else if(unlocked.length)console.error('not in the lock yet: '+unlocked.join(', '));
  const notes=audit(doc,record,text&&readFileSync(text,'utf8'));
  for(const e of errors)console.error(e);
  for(const n of notes)console.error(n.name+' · '+n.status+' · '+n.why);
  const missing=[...doc.inputs,...doc.relations].filter(d=>!record.declarations[d.name]).map(d=>d.name);
  if(missing.length)console.error('no words for '+missing.join(', '));
  if(target)writeFileSync(target,JSON.stringify(record,null,1)+'\n');
  if(show) {
    const p=planner(doc,record,show);
    for(const r of doc.relations)if(r.clauses.length){const q=p.provision(r);console.log(p.print(q)??r.name+' declined · '+q.declined);console.log()}
  }
  process.exitCode=errors.length||notes.some(n=>n.status==='disabled')?1:0;
}

// The sample keeps only the drawn provisions and what they call.
export function sampled(b) {
  return {inputs:b.declarations.filter(d=>d.input).map(({name,roles})=>({name,roles,mode:'open'})),
    relations:b.declarations.filter(d=>!d.input).map(d=>b.provisions.find(p=>p.name===d.name)??{name:d.name,roles:d.roles,coverage:null,clauses:[]}),
    types:{categories:[],domains:[],sorts:[]}};
}
