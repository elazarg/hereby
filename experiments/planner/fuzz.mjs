// Can two different rules print the same words? Generate small rules over
// a vocabulary chosen to mislead, including a name with "and" inside it.
import assert from 'node:assert/strict';
import {planner,normal} from './planner.mjs';
const roles=[['p','Person'],['q','Person'],['h','House'],['n','Days']];
const inputs=[['owns',['Person','House']],['met',['Person','Person']],['open',['House']],['wait',['House','Days']],['war',[]],['old and tall',['Person']],['old',['Person']],['tall',['Person']]]
  .map(([name,s])=>({name,mode:'open',roles:s.map(x=>['',x])}));
const sig=(n,s)=>'input('+s.join(',')+')';
const words={
  owns:[2,1,{yes:'owns {2}',no:'does not own {2}'},{yes:['besitzt','{2:acc}'],no:['besitzt','{2:acc} nicht']},{yes:'מחזיק ב־{2}',no:'אינו מחזיק ב־{2}'}],
  met:[2,1,{yes:'met {2}',no:'did not meet {2}'},{yes:['traf','{2:acc}'],no:['traf','{2:acc} nicht']},{yes:'פגש את {2}',no:'לא פגש את {2}'}],
  open:[1,1,{yes:'is open',no:'is not open'},{yes:['ist','offen'],no:['ist','nicht offen']},{yes:'פתוח',no:'אינו פתוח'}],
  wait:[2,1,{yes:'was empty for {2}',no:'was not empty for {2}'},{yes:['war','für {2:acc} leer'],no:['war','nicht für {2:acc} leer']},{yes:'עמד ריק במשך {2}',no:'לא עמד ריק במשך {2}'}],
  war:[0,0,{yes:'there is a war',no:'there is no war'},{yes:['herrscht','Krieg'],no:['herrscht','kein Krieg']},{yes:'יש מלחמה',no:'אין מלחמה'}],
  'old and tall':[1,1,{yes:'is old and is tall',no:'is not old and is tall'},{yes:['ist','alt und groß'],no:['ist','nicht alt und groß']},{yes:'זקן וגם גבוה',no:'אינו זקן וגם גבוה'}],
  old:[1,1,{yes:'is old',no:'is not old'},{yes:['ist','alt'],no:['ist','nicht alt']},{yes:'זקן',no:'אינו זקן'}],
  tall:[1,1,{yes:'is tall',no:'is not tall'},{yes:['ist','groß'],no:['ist','nicht groß']},{yes:'גבוה',no:'אינו גבוה'}]};
const contract={units:{Days:{en:'days',he:'ימים',de:'Tage'}},
  nouns:{Person:{en:{the:'the person',a:'a person',bare:'person'},he:{the:'האדם',a:'אדם',bare:'אדם',g:'m'},de:{the:{nom:'der Mensch',acc:'den Menschen',dat:'dem Menschen'},a:{nom:'ein Mensch',acc:'einen Menschen',dat:'einem Menschen'},bare:'Mensch',g:'m'}},
    House:{en:{the:'the house',a:'a house',bare:'house'},he:{the:'הבית',a:'בית',bare:'בית',g:'m'},de:{the:'das Haus',a:'ein Haus',bare:'Haus',g:'n'}},
    Days:{en:{the:'the period',a:'a period',bare:'period'},he:{the:'התקופה',a:'תקופה',bare:'תקופה',g:'f'},de:{the:'die Frist',a:'eine Frist',bare:'Frist',g:'f'}}},
  declarations:Object.fromEntries(inputs.map(d=>{const [,s,en,de,he]=words[d.name];return [d.name,{signature:sig(d.name,d.roles.map(r=>r[1])),kind:'state',subject:s,en,de,he}]}))};
let seed=Number(process.argv[3]??7);
// mulberry32. A short cycle would repeat a handful of rules.
const rnd=n=>{seed=(seed+0x6D2B79F5)|0;let t=Math.imul(seed^seed>>>15,1|seed);t=t+Math.imul(t^t>>>7,61|t)^t;return ((t^t>>>14)>>>0)%n};
const v=(s,env)=>{const c=env.filter(r=>r[1]===s);return ['role',c[rnd(c.length)][0]]};
let fresh=0;
function tree(depth,env) {
  const k=depth?rnd(12):rnd(5);
  if(k<4){const [name,s]=[inputs[rnd(inputs.length)]].map(d=>[d.name,d.roles.map(r=>r[1])])[0];const c=['call',name,s.map(x=>v(x,env))];return rnd(3)?c:['not',c]}
  if(k===4){const op=['≥','≤','='][rnd(3)],c=['compare',op,v('Days',env),['value',String(3+rnd(2))]];return op==='='&&rnd(2)?['not',c]:c}
  if(k===11&&fresh<2){const name='x'+(++fresh),s=['Person','House'][rnd(2)],t=['some',name,s,tree(depth-1,[...env,[name,s]])];return rnd(2)?t:['not',t]}
  if(k===9&&fresh<2){const name='x'+(++fresh),t=[['every',name,'Person'],['count',name,'House']][rnd(2)],b=tree(depth-1,[...env,[name,t[2]]]);
    const y=[...t,b];return t[0]==='count'?['compare',['≥','<','='][rnd(3)],y,['value',String(1+rnd(2))]]:rnd(2)?y:['not',y]}
  if(wide&&k===8&&fresh<2)return special(depth,env);
  const op=k%2?'and':'or';const t=[op,tree(depth-1,env),tree(depth-1,env)];
  return k===10?['not',t]:t;
}
// Totals, versions of the facts and single grounds.
let wide=false;
function special(depth,env) {
  const own=(s,f)=>{const n='x'+(++fresh);return f(n,[...env,[n,s]])},test=['≥','<','='][rnd(3)],k=rnd(7),flip=x=>rnd(3)?x:['not',x];
  const calls=()=>Array.from({length:1+rnd(2)},()=>{let c;do c=tree(0,env);while(c[0]!=='call');return c});
  const count=()=>own(['Person','House'][rnd(2)],(n,e)=>['count',n,e.at(-1)[1],tree(depth-1,e)]);
  if(k===0){const c=count(),n=['size',['Person','House'][rnd(2)]];return flip(['compare',test,['mul',['value','2'],c],n])}
  if(k===1)return flip(own('Days',(n,e)=>['compare',test,['sum',[],[n,'Days'],tree(depth-1,e)],v('Days',env)]));
  if(k===2)return flip(own('House',(h,e)=>{const n='x'+(++fresh);return ['compare',test,['sum',[[h,'House']],[n,'Days'],tree(depth-1,[...e,[n,'Days']])],['value',String(3+rnd(2))]]}));
  // A period that is only compared, and one of the heading that is set first.
  if(k===5)return flip(own('Days',(n,e)=>['some',n,'Days',['and',['call','wait',[v('House',env),['role',n]]],['compare',['≥','≤','>','<','='][rnd(5)],['role',n],rnd(3)?['value',String(3+rnd(2))]:v('Days',env)]]]));
  if(k===6)return ['and',['call','wait',[v('House',env),['role','n']]],['compare',test,['role','n'],['value',String(3+rnd(2))]]];
  if(k===3)return flip(['applies',['Main','Second'][rnd(2)],calls()[0]]);
  return flip(['across',!!rnd(2),rnd(2)?calls():null,tree(depth-1,env),rnd(2)?calls().map(a=>[a,rnd(2)?a:calls()[0]]):[]]);
}
// "Not less than" is "at least". The planner says both the same way.
const opposite={'≥':'<','≤':'>','>':'≤','<':'≥'};
const direct=x=>!Array.isArray(x)?x:x[0]==='not'&&x[1][0]==='compare'&&opposite[x[1][1]]?['compare',opposite[x[1][1]],...x[1].slice(2).map(direct)]:x.map(direct);
const total=Number(process.argv[2]??1500),counts={};
// In the second vocabulary, being old or open lends a person and a house
// one noun. A rule about houses must still differ from one about persons.
const lent={en:{the:'the member',a:'a member',bare:'member'},he:{the:'החבר',a:'חבר',bare:'חבר',g:'m'},de:{the:'das Mitglied',a:'ein Mitglied',bare:'Mitglied',g:'n'}};
const shared={...contract,roles:{'old 1':lent,'open 1':lent},declarations:{...contract.declarations,open:{...contract.declarations.old,signature:sig('open',['House'])}}};
// Small rules, so that near twins turn up often.
function small() {
  const s=['Person','House'][rnd(2)],name='x'+(++fresh),env=[[name,s]],own=s==='House'?'open':'old',war=['call','war',[]];
  const c=['call',own,[v(s,env)]],b=[c,['and',c,rnd(2)?war:['not',war]],['and',c,['call','owns',[s==='House'?['role','p']:v(s,env),s==='House'?v(s,env):['role','h']]]]][rnd(3)];
  const y=[['some',name,s,b],['compare',['≥','<'][rnd(2)],['count',name,s,b],['value',String(2+rnd(2))]],['every',name,s,b]][rnd(3)];
  return rnd(3)?y:['not',y];
}
for(const [set,language] of [['','en'],['','he'],['','de'],['shared ','en'],['shared ','he'],['shared ','de']]) {
  const seen=new Map();let printed=0,declined=0,refused=0;
  const doc={inputs,relations:[{name:'result',roles,clauses:[]},{name:'other',roles:[],clauses:['Main','Second'].map(label=>({label,witnesses:[],body:['call','war',[]]}))}],types:{}};
  // The rule itself is never in the book, so its reader cannot consult it.
  const P=planner(doc,set?shared:contract,language);
  for(let i=0;i<(set?total/5:total);i++) {
    fresh=0;wide=i%2===1;
    const body=set?small():tree(3,roles),rule={name:'result',roles,clauses:[{label:'a',witnesses:[],body}]};
    const p=P.provision(rule),t=P.print(p);
    if(!t){declined++;if(process.argv[4])console.log(p.declined,JSON.stringify(body));continue}
    printed++;
    // Local names are not visible, so compare up to renaming.
    const names=new Map(),shape=JSON.stringify(normal(direct(body))).replace(/"x\d"/g,x=>names.get(x)??(names.set(x,'"y'+names.size+'"'),names.get(x)));
    const flat=t.replace(/\s+/g,' ');
    if(seen.has(flat))assert.equal(seen.get(flat),shape,language+'\n'+t);
    seen.set(flat,shape);
  }
  counts[set+language]={printed,declined,distinct:seen.size};
}
console.log("ok "+JSON.stringify(counts));
// The check is what separates these two. One has "and" inside a name.
const pair=[['call','old and tall',[['role','p']]],['and',['call','old',[['role','p']]],['call','tall',[['role','p']]]]];
const words2=check=>pair.map(body=>{const P=planner({inputs,relations:[{name:'result',roles,clauses:[]}],types:{}},contract,'en',{check});
  return P.print(P.provision({name:'result',roles,clauses:[{label:'a',witnesses:[],body}]}))});
const [a,b]=words2(false),[c,d]=words2(true);
assert.equal(a,b);assert.notEqual(c,d);
console.log('ok  the recognizer separates\n    '+c+'\n    '+d);
