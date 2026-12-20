// Signed comparisons on partial records. Run with node views/check-bounds.cjs.
const assert=require('node:assert/strict');
const {investigate,runCircuit,pairReadings}=require('./circuit.js');
const gate=(op,t,weights,...args)=>[op,String(t),weights.map(String),...args];
const program=(size,code,allowed=true)=>({version:1,code,allowed,
  params:Array.from({length:size},(_,i)=>({kind:'finding',name:'x'+i}))});

// A budget of one allows the initial evaluation and no case splits.
const votes=Array.from({length:110},(_,i)=>i);
const ballot=program(110,[gate('>=',9,votes.map(()=>1),...votes)]);
const roll=votes.map(i=>i<10?true:null);
assert.deepEqual(investigate(ballot,roll,1)(110),{kind:'yes',yes:[],no:null});
const watch=program(1,[['!',0],0,gate('=',1,[1,1],1,2)]);
assert.equal(investigate(watch,[null],1)(3).kind,'yes');

// An interval can contain a hole. An impossible constraint takes priority
// even if a separate answer would follow on every completion.
const hole=gate('=',1,[2],0);
assert.equal(investigate(program(1,[hole]),[null])(1).kind,'no');
assert.equal(investigate(program(1,[true],hole),[null])(1).kind,'empty');
assert.equal(investigate(program(1,[true],gate('<',-1,[-1],0)),[null],1)(1).kind,'empty');

// x and y∧x can both suggest splitting on x. Treating them as one bit
// would rule out the answer 1 when x holds and y does not.
const different=program(2,[0,['&',1,0],gate('=',1,[1,1],2,3)]);
assert.equal(investigate(different,[null,null])(4).kind,'depends');

// Independently calculate the eligible completions and their answers.
// Include copies, complements, a repeated compound and a zero coefficient.
const huge=2n**71n;
const code=[0,['!',3],['&',1,0],5,['!',6],['|',1,2]];
const weights=[-4,2,7,-3,1,0,huge];
const args=[3,4,5,6,7,8,2];
const tuples=xs=>xs.flatMap(x=>xs.flatMap(y=>xs.map(z=>[x,y,z])));
const records=tuples([false,true]).map(([x,y,z])=>{
  const xy=x&&y;
  const sum=-4n*BigInt(x)+2n*BigInt(!x)+4n*BigInt(xy)+BigInt(!xy)+huge*BigInt(z);
  return {bits:[x,y,z],sum};
});
const compare={'<':(s,t)=>s<t,'<=':(s,t)=>s<=t,'=':(s,t)=>s===t,
  '>=':(s,t)=>s>=t,'>':(s,t)=>s>t};
const thresholds=[-5n,-3n,0n,1n,3n,4n,huge-3n,huge,huge+3n,huge+4n];
let checked=0;
for(const [op,test] of Object.entries(compare))for(const t of thresholds){
  const model=program(3,[...code,gate(op,t,weights,...args)],gate('<=',1,[1,-1,1],0,1,2));
  for(const pins of tuples([false,true,null])){
    const matches=records.filter(({bits})=>pins.every((v,i)=>v===null||bits[i]===v));
    const admitted=({bits:[x,y,z]})=>!(x&&!y&&z);
    const result=investigate(model,pins)(9);
    const {allowed,registers}=runCircuit(model,pins);
    for(const r of matches){
      if(typeof allowed==='boolean')assert.equal(allowed,admitted(r));
      if(typeof registers[9]==='boolean')assert.equal(registers[9],test(r.sum,t));
    }
    for(const v of [false,true]){
      const witness=result[v?'yes':'no'];
      const supports=r=>admitted(r)&&test(r.sum,t)===v;
      assert.equal(!!witness,matches.some(supports));
      if(!witness)continue;
      const completions=matches.filter(r=>witness.every(([i,b])=>r.bits[i]===b));
      assert(completions.length&&completions.every(supports));
    }
    checked++;
  }
}

// Readings can put the same finding in different registers. Keep its
// value fixed across both runs even when the parameter order is reversed.
const left=program(2,[gate('>',0,[1,-1],0,1)]);
const right=program(2,[gate('<',0,[1,-1],0,1)]);
right.params.reverse();
const side={settings:[]};
const pair=pins=>pairReadings(left,pins,{cells:[]},side,right,side);
assert.equal(pair([null,null]).difference(2,2),null);
assert.equal(pair([null,null]).both(2,2).kind,'depends');
assert.equal(pair([true,false]).both(2,2).kind,'yes');
assert.equal(pair([false,null]).both(2,2).kind,'no');
console.log(checked+' signed comparisons on partial records · 100 open votes settled without splitting');
