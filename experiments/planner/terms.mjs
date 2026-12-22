// Read the existing bilingual vocabulary rows as a contract. One author
// entry then serves the controlled publisher and this planner.
import {signature} from './contract.mjs';
import {planner} from './planner.mjs';
import {languages as grammars} from './languages.mjs';

// The other direction. Print a record as rows for the publisher whose
// output `law inspect` recovers, so both readers use one author entry.
export function toTerms(doc,contract,languages=['en','he']) {
  const out=['language | '+languages.join(' | ')],books=languages.map(l=>planner(doc,contract,l)),seen=new Set(),nth=new Map();
  const spare=/[{}|$]/;
  for(const d of [...doc.inputs,...doc.relations]) {
    if(d.roles.some(([n])=>!n)&&d.roles.length>1)continue; // unnamed fields have no stable address
    const rows=[false,true].map(no=>books.map(b=>b.phrase(d.name,no)));
    if(rows.flat().includes(null))continue;
    const fields=d.roles.map(([n,s],i)=>(n||'x'+i)+':'+s).join(', ');
    const words=(ws)=>ws.map(w=>w.replace(/\{(\d+)(?::\w+)?\}/gu,(_,i)=>'$('+(d.roles[i-1][0]||'x'+(i-1))+')'));
    for(const [j,ws] of rows.entries()) {
      const t=words(ws);
      if(t.some(x=>spare.test(x.replace(/\$\([^)]*\)/gu,''))))continue;
      out.push((j?'!':'')+d.name+'('+fields+') | '+t.join(' | '));
    }
  }
  for(const r of doc.relations)for(const c of [{witnesses:[],body:null},...r.clauses]) {
    const binders=[...r.roles,...c.witnesses];
    (function walk(x){if(Array.isArray(x)){if(['some','count','every'].includes(x[0]))binders.push([x[1],x[2]]);x.forEach(walk)}})(c.body);
    for(const [n,s] of binders) {
      if(seen.has(n)||!books.every(b=>b.book.nouns[s]?.[b.language]))continue;
      seen.add(n);
      // This publisher needs different words for different variables.
      const k=nth.get(s)??0;nth.set(s,k+1);
      out.push('role '+n+' '+s+' | '+books.map(b=>{const noun=b.book.nouns[s][b.language],the=k?grammars[b.language].label(noun,k):noun.the;
        return typeof the==='string'?the:the.nom}).join(' | '));
    }
  }
  return out.join('\n')+'\n';
}

export function fromTerms(texts,doc) {
  const known=new Map([...doc.inputs,...doc.relations].map(d=>[d.name,d]));
  const categories=new Map(doc.types?.categories??[]);
  const contract={nouns:{},binders:{},values:{},declarations:{}},subjects=new Map(),rows=new Map(),constants=new Map();
  for(const text of texts) {
    let columns=[];
    for(const line of text.split('\n')) {
      const cells=line.split('|').map(s=>s.trim());
      if(!line.trim()||line.startsWith('#'))continue;
      if(cells[0]==='language'){columns=cells.slice(1);continue}
      const by=Object.fromEntries(columns.map((l,i)=>[l,cells[i+1]??'']));
      const m=cells[0].match(/^(role|noun|subject|short|value|type|name)\s+(.*)$/u);
      if(m?.[1]==='role'){const [variable,sort]=m[2].split(/\s+/u);contract.binders[variable+':'+sort]=by;continue}
      if(m?.[1]==='noun'&&/^role /.test(m[2])){(contract.genders??={})[m[2].slice(5)]=by;continue}
      if(m?.[1]==='subject'){subjects.set(m[2],by);continue}
      if(m?.[1]==='value'){constants.set(m[2],by);continue}
      if(m&&m[1]!=='name')continue;
      const [,no,name,fields]=cells[0].match(/^(!?)(.*?)(?:\((.*)\))?$/u);
      if(!known.has(name)){constants.set(cells[0],by);continue}
      const row=rows.get(name)??{};rows.set(name,row);
      row[no?'no':'yes']=by;
      if(fields!==undefined)row.fields=fields.split(',').map(s=>s.trim().split(':')[0]);
    }
  }
  const {genders={}}=contract;delete contract.genders;
  for(const [key,by] of Object.entries(contract.binders)) {
    const feature=genders[key.split(':')[0]]?.he??'';
    const g=/feminine/.test(feature)?'f':/masculine/.test(feature)?'m':undefined,entry={};
    if(by.en){const bare=by.en.replace(/^(the|an?) /,'');entry.en={the:by.en,a:/^the /.test(by.en)?(/^[aeiou]/i.test(bare)?'an ':'a ')+bare:by.en,bare}}
    if(by.he){const bare=/^ה/.test(by.he)&&!by.he.includes(' ')?by.he.slice(1):by.he;entry.he={the:by.he,a:bare,bare,...(g?{g}:{})}}
    contract.binders[key]=entry;
  }
  for(const [v,by] of constants)(contract.values['*']??={})[v]=by;
  for(const [name,row] of rows) {
    if(!row.yes)continue;
    const d=known.get(name),entry={signature:signature(d),kind:'condition',category:categories.get(name),subject:0};
    const order=new Map((row.fields??d.roles.map(r=>r[0])).map((n,i)=>[n,i+1]));
    const slots=s=>s.replace(/\$\(([^)]+)\)|\$(\d+)/gu,(_,n,i)=>'{'+(i??order.get(n)??n)+'}');
    for(const l of ['en','he']) {
      if(!row.yes[l])continue;
      let yes=slots(row.yes[l]),no=row.no?.[l]&&slots(row.no[l]),own={subject:0};
      const m=yes.match(/^\{(\d+)\} (?=\S)/u);
      if(m&&(!no||no.startsWith(m[0]))){own.subject=Number(m[1]);yes=yes.slice(m[0].length);no=no?.slice(m[0].length)}
      entry[l]={...own,yes,...(no?{no}:{})};
    }
    contract.declarations[name]=entry;
  }
  return contract;
}
