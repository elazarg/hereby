#!/usr/bin/env node
// Score answer sheets. Each line of an answer file is "NUMBER yes|no".
//   score.mjs KEY.json LANGUAGE ANSWERS_DIR
import {readFileSync,existsSync} from 'node:fs';
const [keyFile,language,dir]=process.argv.slice(2),key=JSON.parse(readFileSync(keyFile)),out={};
const answers=new Map();
for(const style of new Set(key.map(k=>k.style)))for(const sheet of [0,1]) {
  const f=dir+'/'+language+'-'+style+'-'+sheet+'.txt';
  if(existsSync(f))answers.set(style+sheet,new Map(readFileSync(f,'utf8').split('\n').map(l=>l.match(/^\s*(\d+)\D+?(yes|no)\b/i)).filter(Boolean).map(m=>[Number(m[1]),m[2].toLowerCase()])));
}
const hit=k=>answers.get(k.style+k.sheet)?.get(k.item)===k.answer;
for(const k of key) {
  if(!answers.has(k.style+k.sheet))continue;
  const o=out[k.style]??={read:0,right:0,pairs:0,both:0,edits:{}};
  o.read++;if(hit(k))o.right++;
  const other=key.find(j=>j.style===k.style&&j.pair===k.pair&&j.side!==k.side);
  if(k.side===0&&answers.has(other.style+other.sheet)) {
    const both=hit(k)&&hit(other),e=o.edits[k.edit]??=[0,0];
    o.pairs++;e[1]++;if(both){o.both++;e[0]++}
  }
}
for(const [style,o] of Object.entries(out))console.log(style.padEnd(8),'right '+o.right+'/'+o.read,'· both of a pair '+o.both+'/'+o.pairs,'· '+Object.entries(o.edits).map(([e,[a,b]])=>e+' '+a+'/'+b).join(', '));
