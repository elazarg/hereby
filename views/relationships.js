// Walk calls in the checked projection, before any layout or shortening.
// A path describes one use in the rules, independent of the example record.
// Follow each target once so a recursive definition cannot grow the walk.
function relatedRoles(edition,lang,selected){
  if(selected.kind!=='rule'||selected.mention)return [];
  const {references,signatures}=edition;
  const parts=new Map(),calls=new Map(),seen=new Set();
  for(const block of edition[lang]){
    const head=block.origin.split('.')[0]+'.head';
    for(const p of block.parts){
      if(!p.node||parts.has(p.node))continue;
      parts.set(p.node,p);
      if(p.mention||!['rule','input'].includes(p.kind)||p.node===p.target||
         !references[head]?.reads.includes(p.target))continue;
      if(!calls.has(head))calls.set(head,[]);
      calls.get(head).push(p);
    }
  }
  const root=parts.get(selected.node);
  if(!root||root.target!==selected.target||root.mention)return [];
  const width=signatures[root.target].length;
  const queue=[{call:root,path:[],bindings:new Map()}],result=[];
  for(const {call,path,bindings} of queue){
    const id=call.target;
    if(seen.has(id))continue;
    seen.add(id);
    // A callee's nth formal receives the nth actual argument at this
    // occurrence. New local witnesses refer to their own binding nodes.
    const fields=signatures[id];
    const args=fields.map((_,i)=>{
      const arg=parts.get(call.node+'.'+(i+1));
      if(arg?.kind==='value')return arg;
      if(!['role','implicit'].includes(arg?.kind))return;
      return bindings.get(arg.target)||parts.get(arg.target);
    });
    if(args.some(a=>!a))continue;
    if(fields.length>width){
      const name=references[id]?.name||id.slice('input.'.length);
      result.push({id,name,fields,args,path});
    }
    const next=new Map(args.map((a,i)=>[id+'.'+(i+1),a]));
    for(const child of calls.get(id)||[]){
      if(!seen.has(child.target))queue.push({call:child,path:[...path,child],bindings:next});
    }
  }
  // Start with the most roles, preferring a nearby definition on a tie.
  return result.sort((a,b)=>b.fields.length-a.fields.length||a.path.length-b.path.length);
}

function clearRoleColors(){
  for(const el of document.querySelectorAll('.word[data-linked-slot]'))delete el.dataset.linkedSlot;
}

function showRelationships(word,call){
  const box=byId('relationships'),{lang}=word;
  box.replaceChildren();
  box.hidden=true;
  const results=relatedRoles(styledEdition,lang,call);
  if(!results.length){
    // Already explicit. Preserve slot identity even when the sentence
    // puts the arguments in a different order from the signature.
    const fields=signatures[call.target];
    if(!call.mention&&fields?.length>1){
      if(call.resultSlots){
        for(const {el,part} of words){
          const i=call.resultSlots.findIndex(id=>part.node===id||part.covers?.includes(id));
          if(i>=0)el.dataset.linkedSlot=i+1;
        }
        return;
      }
      const bindings=new Map();
      for(let i=1;i<=fields.length;i++){
        const id=call.node+'.'+i;
        const arg=inherited(id,lang)||findWord(id,lang)?.part;
        if(!['role','implicit'].includes(arg?.kind))continue;
        // A role filling two slots has no unique color away from the call.
        bindings.set(arg.target,bindings.has(arg.target)?null:i);
      }
      for(const {el,part:p} of words){
        const slot=p.slot&&parentOf(p.node)===call.node?p.slot:
          p.kind==='role'&&bindings.get(p.target);
        if(slot)el.dataset.linkedSlot=slot;
      }
    }
    return;
  }
  setLanguage(box,lang);
  box.hidden=false;
  const title=add(box,'div','','relTitle');
  add(title,'small',t('moreRoles',lang));
  const body=add(box,'div','');
  const choice=add(title,'select','');
  choice.setAttribute('aria-label',t('moreRoles',lang));
  choice.hidden=results.length<2;
  for(const r of results)add(choice,'option',r.name).dir='ltr';
  choice.onchange=()=>{render(results[choice.selectedIndex]);position(word)};

  function render({id,name,fields,args,path}){
    body.replaceChildren();
    // Color only arguments actually present at the selected call. A
    // witness introduced deeper in the path has no span in the law here.
    clearRoleColors();
    for(const {el,part:p} of words){
      if(!p.slot||parentOf(p.node)!==call.node)continue;
      const matches=args.flatMap((a,i)=>a.node===(p.kind==='value'?p.node:p.target)?[i+1]:[]);
      if(matches.length===1)el.dataset.linkedSlot=matches[0];
    }
    const head=findWord(id,lang);
    const typed=fields.map(([field,sort],i)=>(field||'$'+(i+1))+':'+sort);
    const part=(parent,text,i)=>{
      const slot=add(parent,'span',text,'relSlot');
      slot.dataset.linkedSlot=i+1;
      slot.title=typed[i];
      if(word.part.kind==='role'&&args[i].node===word.part.target)slot.classList.add('relMatch');
      return slot;
    };
    const code=add(body,'code','');
    code.dir='ltr';
    add(code,'bdi',name);
    code.append('(');
    fields.forEach(([field,sort],i)=>{
      if(i)code.append(', ');
      formalText(part(code,'',i),field||sort);
    });
    code.append(')');
    // A definition has its own heading. An input has only call sites,
    // which may be negated, so do not invent a heading from a test.
    if(head){
      const line=add(body,'div','','relPhrase');
      const block=headOf(styledEdition,lang,name);
      const pieces=locales[lang].joinRoles?.(block.parts)||block.parts;
      for(const p of pieces){
        if(p.kind==='heading')continue;
        if(p.slot)part(line,p.text.replace(/[‹›]/g,''),p.slot-1);
        else line.append(p.text);
      }
    }
    const tools=add(body,'div','','relTools');
    const route=add(body,'div','','relRoute');
    route.hidden=true;
    const toggle=add(tools,'button',t('rolePath',lang));
    toggle.setAttribute('aria-expanded','false');
    toggle.onclick=()=>{
      route.hidden=!route.hidden;
      toggle.setAttribute('aria-expanded',String(!route.hidden));
      position(word);
    };
    const go=p=>navigate(word.el,findWord(p.node,lang),p.node);
    const follow=add(tools,'button',head?t('follow',lang):t('inputUse',lang));
    follow.onclick=()=>go(head?.part||path.at(-1));
    if(head)add(tools,'button',t('ask',lang)).onclick=()=>{
      dismiss();
      openDesk('quick');
      view.query.choose(name);
    };
    add(route,'small',t('boundHere',lang));
    for(const [i,arg] of args.entries()){
      const link=add(route,'button','','relBinding');
      formalText(part(link,'',i),typed[i]);
      add(link,'bdi',arg.text.replace(/[‹›]/g,''));
      formalText(add(link,'bdi',''),arg.code);
      link.onclick=()=>go(arg);
    }
    add(route,'small',t('callPath',lang));
    const list=add(route,'ol','');
    for(const p of path){
      const item=add(list,'li','');
      const origin=p.node.split('.').slice(0,2).join('.');
      const ground=findWord(origin+'.label',lang);
      if(ground)add(item,'bdi',ground.part.code);
      const link=formalText(add(item,'button','','textAction'),p.code);
      link.onclick=()=>go(p);
    }
    add(route,'div',t('structural',lang),'relNote');
  }
  render(results[0]);
}
