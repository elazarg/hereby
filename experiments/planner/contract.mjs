// What a declaration asserts, who is involved and how to say it. The
// record stays beside the book. A changed interface, unit or category
// disables an entry. A changed definition keeps the words and asks for a
// review.
import {createHash} from 'node:crypto';

export const direct=new Set(['condition','event','state','validity','applicability','breach','definition','term','requirements']);
export const modal=new Set(['obligation','prohibition','permission','power','entitlement','classification']);
// These say what follows from a rule. The source has to say it first.
export const quoted=new Set([...modal,'validity','breach','definition','requirements']);
export const defects=new Set(['hidden participant','bundled tests','bundled assertions','quantity in head','unanchored noun','missing condition','extra condition']);

export const digest=x=>createHash('sha256').update(JSON.stringify(x)).digest('hex').slice(0,12);
export const signature=d=>('mode' in d?'input':'define')+'('+d.roles.map(([n,s])=>n?n+':'+s:s).join(',')+')';
export const declared=(doc,sort)=>doc?.types?.sorts?.find(r=>r[0]===sort)?.[1]??null;
export const category=(doc,name)=>doc?.types?.categories?.find(r=>r[0]===name)?.[1]??null;
// What the words were chosen for: the definition, the declared category and
// the unit of each field that has one.
export const fingerprint=(d,doc)=>{
  const units=d.roles.map(([,s])=>declared(doc,s)).map(r=>r?.[0]==='unit'?r:null),kind=category(doc,d.name);
  const own='mode' in d?null:[d.coverage,d.clauses.map(c=>[c.witnesses,c.body])],more=units.some(Boolean)||kind?[units,kind]:null;
  return own||more?digest([...(own??[]),...(more?[more]:[])]):undefined;
};
// A book that calls something a duty cannot have words for a permission.
const contradicts=(kind,declared)=>{const c=declared?.toLowerCase();return (direct.has(c)||modal.has(c))&&c!==kind&&(modal.has(c)||modal.has(kind))};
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
    if(contradicts(e.kind,category(doc,d.name))){reject('the words are for '+e.kind+', the book declares '+category(doc,d.name));continue}
    if(quoted.has(e.kind)&&!e.quote){reject(e.kind+' without a quotation');continue}
    if(e.fingerprint!==undefined&&(e.fingerprint??undefined)!==fingerprint(d,doc))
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
  // "Days" may now be counted in months. The number is then printed with
  // the name of its sort, never with the old unit.
  const lapsed=new Set();
  for(const [sort,row] of Object.entries(contract.types??{})) {
    if(JSON.stringify(row)===JSON.stringify(declared(doc,sort)))continue;
    const said=plain.units[sort]||plain.values[sort];
    if(said){lapsed.add(sort);delete plain.units[sort];delete plain.values[sort]}
    notes.push({name:sort,status:said?'disabled':'review',why:'the declaration of this sort changed after its words were chosen'});
  }
  // A noun for one field, such as "the sender", belongs to the fields that
  // the declaration had then. It must not pass to whoever stands there now.
  for(const [name,old] of Object.entries(contract.fields??{})) {
    const now=rows.get(name)?.signature;
    if(now===old)continue;
    for(const part of ['roles','names'])for(const k of Object.keys(plain[part]))if(k.slice(0,k.lastIndexOf(' '))===name)delete plain[part][k];
    notes.push({name,status:'disabled',why:'the names of its fields were chosen for '+old});
  }
  for(const name of Object.keys(entries))if(!rows.has(name))notes.push({name,status:'disabled',why:'no such declaration'});
  return {rows,notes,lapsed,...plain,dates:new Set(contract.dates??[])};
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
