// What a declaration asserts, who is involved and how to say it. The
// record stays beside the book. A changed interface disables an entry.
// A changed definition keeps the words and asks for a review.
import {createHash} from 'node:crypto';

export const direct=new Set(['condition','event','state','validity','applicability','breach']);
export const modal=new Set(['obligation','prohibition','permission','power','entitlement','classification']);
// These say what follows from a rule. The source has to say it first.
export const quoted=new Set([...modal,'validity','breach']);
export const defects=new Set(['hidden participant','bundled tests','bundled assertions','quantity in head','unanchored noun','missing condition','extra condition']);

const digest=x=>createHash('sha256').update(JSON.stringify(x)).digest('hex').slice(0,12);
export const signature=d=>('mode' in d?'input':'define')+'('+d.roles.map(([n,s])=>n?n+':'+s:s).join(',')+')';
export const fingerprint=d=>'mode' in d?undefined:digest([d.coverage,d.clauses.map(c=>[c.witnesses,c.body])]);
const slots=text=>[...text.matchAll(/\{(\d+)(?::\w+)?\}/gu)].map(m=>Number(m[1]));

// A line break or a list number inside a phrase would forge the layout.
const forges=x=>typeof x==='string'?/[\n\r\u0001]|(?:^|\s)\(?\d+(?:\.\d+)*\)\s/u.test(x):!!x&&typeof x==='object'&&Object.values(x).some(forges);

function words(entry,language,arity) {
  const w=entry[language];
  if(!w)return 'no words';
  if(forges(w))return 'a line break or a list number inside the words';
  const need=modal.has(entry.kind)?[entry.kind==='classification'?'as':'to']:w.no===undefined?['yes']:['yes','no'];
  // German says a duty in two forms, and each must name every field.
  if(w.zu!==undefined)need.push('zu');
  const subject=w.by?0:w.subject===undefined?entry.subject:w.subject;
  for(const key of need) {
    if(typeof w[key]!=='string'&&!Array.isArray(w[key]))return 'missing form '+key;
    // An omitted participant would be invisible to the reader.
    const used=slots([w[key]].flat().join(' ')).concat(subject?[subject]:[],entry.context?[entry.context]:[]).toSorted((a,b)=>a-b);
    if(used.length!==arity||used.some((n,i)=>n!==i+1))return key+' must mention each field once';
  }
}

// A shared sense names its own roles. An entry says which declared field
// fills each. Both sides must be used up, so a declaration about custody
// at a time cannot borrow the words for handing over an item.
function borrow(e,senses,roles) {
  const sense=senses?.[e.sense];
  if(!sense)return {why:'no sense '+e.sense};
  const place={};
  for(const role of sense.roles) {
    const at=roles.flatMap(([n],i)=>n&&n===e.fields?.[role]?[i+1]:[]);
    if(at.length!==1)return {why:'sense '+e.sense+' needs a field for '+role};
    place[role]=at[0];
  }
  if(Object.keys(e.fields).some(r=>!sense.roles.includes(r))||new Set(Object.values(place)).size!==roles.length)
    return {why:'sense '+e.sense+' leaves a field unused'};
  const fill=x=>typeof x==='string'?x.replace(/\{(\p{L}+)(:\w+)?\}/gu,(_,r,c)=>'{'+place[r]+(c??'')+'}'):Array.isArray(x)?x.map(fill):x;
  const out={...e,kind:sense.kind,quote:e.quote??sense.quote,subject:place[sense.subject]??0};
  for(const l of ['he','en','de'])if(sense[l]&&!e[l])
    out[l]=Object.fromEntries(Object.entries(sense[l]).map(([k,v])=>[k,k==='subject'?place[v]??0:fill(v)]));
  return {entry:out};
}

export function resolve(doc,contract={}) {
  const entries=contract.declarations??{},all=[...doc.inputs,...doc.relations];
  const rows=new Map(),notes=[];
  for(const d of all) {
    let e=Object.hasOwn(entries,d.name)?entries[d.name]:undefined;
    const row={declaration:d,signature:signature(d),languages:{}};
    rows.set(d.name,row);
    if(!e)continue;
    const reject=why=>notes.push({name:d.name,status:'disabled',why});
    if(e.signature!==row.signature){reject('interface changed from '+e.signature);continue}
    if(e.sense){const {entry,why}=borrow(e,contract.senses,d.roles);if(why){reject(why);continue}e=entry}
    if(!direct.has(e.kind)&&!modal.has(e.kind)){reject('unknown kind '+e.kind);continue}
    if(quoted.has(e.kind)&&!e.quote){reject(e.kind+' without a quotation');continue}
    if(e.fingerprint&&e.fingerprint!==fingerprint(d))
      notes.push({name:d.name,status:'review',why:'the definition changed after these words were chosen'});
    row.entry=e;
    for(const language of ['he','en','de']) {
      if(!e[language])continue;
      const why=words(e,language,d.roles.length);
      if(why)reject(language+' · '+why);
      else row.languages[language]={...e[language],kind:e.kind,context:e.context,
        subject:e[language].by?0:e[language].subject===undefined?e.subject:e[language].subject};
    }
  }
  // The shared vocabulary obeys the same rule as the phrases.
  const plain={};
  for(const part of ['nouns','binders','roles','names','local','values','units']) {
    plain[part]={};
    for(const [k,v] of Object.entries(contract[part]??{}))
      if(forges(v))notes.push({name:k,status:'disabled',why:'a line break or a list number inside the words'});else plain[part][k]=v;
  }
  for(const name of Object.keys(entries))if(!rows.has(name))notes.push({name,status:'disabled',why:'no such declaration'});
  return {rows,notes,...plain,dates:new Set(contract.dates??[])};
}

// Editorial checks that need the enacted text.
export function audit(doc,contract,text) {
  const {notes}=resolve(doc,contract),flat=s=>s.normalize('NFC').replace(/["'״׳“”„]/gu,'').replace(/[–—־]/gu,'-').replace(/\s+/gu,' ');
  const source=flat(text??'');
  for(const [name,e] of Object.entries(contract.declarations??{})) {
    if(e.quote&&text!==undefined&&!source.includes(flat(e.quote)))notes.push({name,status:'disabled',why:'quotation not found: '+e.quote});
    for(const d of e.defects??[])if(!defects.has(d.type))notes.push({name,status:'disabled',why:'unknown defect '+d.type});
  }
  return notes;
}
