// Select complete examples, always within the sampling frame of the
// exercise. Rows carry one value per independently changed feature and
// one truth value per interpretation. Keep both ends of a comparison.
const assert=require('node:assert/strict');

function probes(rows){
  assert(rows.length>0&&rows.length<=16,'expected a small table of up to 16 cases');
  const {features,answers}=rows[0];
  const needs=new Map();
  function requireOne(key,bits){
    if(!needs.has(key))needs.set(key,[]);
    needs.get(key).push(bits);
  }
  for(const [i,row] of rows.entries()){
    assert.equal(row.features.length,features.length);
    assert.equal(row.answers.length,answers.length);
    assert(row.answers.every(a=>typeof a==='boolean'));
    requireOne('result '+row.answers.join(','),1<<i);
    for(let j=0;j<i;j++){
      const other=rows[j];
      const changes=row.features.flatMap((x,k)=>x===other.features[k]?[]:[k]);
      assert(changes.length,'two cases indistinguishable to the reader');
      if(changes.length!==1)continue;
      row.answers.forEach((a,k)=>{
        if(a!==other.answers[k])requireOne('change '+changes[0]+' in '+k,(1<<i)|(1<<j));
      });
    }
  }
  // A feature can be redundant, or admissibility can rule out all
  // single-feature changes. Only demand the contrasts that actually exist.
  const covers=set=>[...needs.values()].every(options=>options.some(bits=>(bits&set)===bits));
  function choose(start,count,set){
    if(count===0)return covers(set)?set:0;
    for(let i=start;i<=rows.length-count;i++){
      const solution=choose(i+1,count-1,set|(1<<i));
      if(solution)return solution;
    }
    return 0;
  }
  for(let n=1;n<=rows.length;n++){
    const answer=choose(0,n,0);
    if(answer)return rows.filter((_,i)=>answer&(1<<i));
  }
  throw Error('No selection covers the source table');
}
module.exports={probes};
