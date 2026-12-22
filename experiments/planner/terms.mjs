// Read the existing bilingual vocabulary rows as a contract. One author
// entry then serves the controlled publisher and this planner.
import {signature} from './contract.mjs';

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
