// The planned words as a page and as speech. Both keep every item number
// in the text, so copying or hearing it does not lose the grouping.
const escape=s=>s.replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));

// `rule` is the rule's address in lawbooks/reading.mjs, such as r3.
export function html(planner,p,rule) {
  if(p.declined)return null;
  const span=(id,t)=>'<span data-node="'+id+'">'+escape(t)+'</span>';
  const paragraph=parts=>parts.map(part=>{
    if(!part.pieces)return part.head?span(rule+'.head',part.t):escape(part.t);
    const base=part.index<0?rule+'.scope.test':rule+'.c'+part.index+'.body';
    // The words that introduce a witness link to the witness, not the test.
    const id=at=>{
      const outer=at.match(/^(?:\.r)*/)[0].length/2;
      return outer<part.skip?rule+'.c'+part.index+'.w.'+outer:base+at.slice(2*part.skip);
    };
    let out='',path=[],open=[];
    for(const x of part.pieces) {
      if(x.open) {
        if(x.open===1)out+='<ol class="items">';
        path.push(x.open);out+='<li><span class="mark">'+path.join('.')+') </span>';
      } else if(x.close) {
        path.pop();out+='</li>';open.push(out.length);
      } else {
        out+=span(x.at===undefined?rule+'.head':id(x.at),x.t);
      }
    }
    return out;
  }).join('');
  // A list ends where its last item is not followed by another.
  // The full stop of the sentence stays with that item.
  const close=s=>s.replace(/<\/li>(?!<li>)/g,'</li></ol>').replace(/((?:<\/li><\/ol>)+)\.$/,'.$1');
  const label=s=>{const g=s.find(x=>x.index>=0);return g?(g.label?' data-label="'+escape(String(g.label))+'"':'')+' data-ground="'+g.index+'"':''};
  return '<div class="provision">'+planner.sections(p).map(s=>'<div'+label(s)+'>'+close(paragraph(s))+'</div>').join('')+'</div>';
}

const say={
  en:{item:'Item ',end:' End of list',top:' under the opening words. ',name:['quote, ',', end quote,']},
  he:{item:'פריט ',end:' סוף הרשימה',top:' שבפתיחה. ',name:['במירכאות, ',', סוף המירכאות,']},
  de:{item:'Punkt ',end:' Ende der Liste',top:' nach den Eingangsworten. ',name:['Zitat, ',', Zitat Ende,']}};
// A listener has no indentation, so each list is closed aloud.
export function speech(planner,p) {
  if(p.declined)return null;
  const s=say[planner.language],out=[];
  for(const section of planner.sections(p)) {
    let line='';
    for(const part of section) {
      if(!part.pieces){line+=part.t.replace(/^\((\d+)\) /u,(_,n)=>s.item+n+'. ');continue}
      const path=[],marks=part.pieces;
      marks.forEach((x,i)=>{
        if(x.open){path.push(x.open);line+=' '+s.item+path.join('.')+': '}
        else if(x.close){
          path.pop();
          if(marks[i+1]?.open)line+=';';
          else line+=';'+s.end+(path.length?' '+path.join('.')+'.':s.top);
        } else line+=x.t;
      });
    }
    out.push(line.replace(/ {2,}/g,' ').replace(/\. ?\.$/,'.').trim());
  }
  // Quotation marks are silent.
  return out.join('\n').replace(/[“״„]([^”״“]*)[”״“]/gu,(_,n)=>s.name[0]+n+s.name[1]).replace(/,([;.,])/g,'$1');
}
