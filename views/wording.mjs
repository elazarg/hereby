// Connect the controlled printer's pieces to the underlying syntax. This
// checks annotations, including those on omitted words. Lean independently
// reads the actual controlled text back. No matching by display strings.
import {wordLinks} from './reading.mjs';
import {fixedLinks} from './identity.mjs';
import {classifiedFields} from './classification.mjs';

function quoted(name) {
  const reserved=['some','every','across','applies','count','sum','size','not'];
  return (name.startsWith('\\')||reserved.includes(name)?'\\':'')+name;
}
function callCode(name,args) {
  const term=x=>x.op==='value'?'@'+x.name:quoted(x.name);
  return quoted(name)+'('+args.map(term).join(', ')+')';
}
const comparison={'<':'lt','≤':'le','=':'eq','≥':'ge','>':'gt'};

export function linkProjection(index,blocks,mentions=[]) {
  const links=wordLinks(index), claims=new Map(mentions);
  const binders=new Map(), written=new Map(), positions=new Map();
  function require(ok,id,reason) {
    if (!ok) throw Error('Projection at '+id+' · '+reason);
  }
  require(!index.unresolved.length,index.unresolved[0]?.id,'unresolved reference');
  require(blocks.length===index.paragraphs.length,'document','paragraph count');
  function paragraph(part,block) {
    const {id,op,source}=part;
    require(block.kind===op && block.origin===source.origin,id,'wrong paragraph');
    const pending=new Map();
    for (const p of block.parts) {
      if (!p.node) {
        require(!p.kind && !p.target && !/[^ (),.\n]/.test(p.text),id,'unmapped words');
        continue;
      }
      if (!pending.has(p.node)) pending.set(p.node,[]);
      pending.get(p.node).push(p);
    }
    function take(path,kind,items,expected={},count=1) {
      const rest=pending.get(path)??[];
      const parts=rest.filter(p=>p.kind===kind);
      require(count===null?parts.length>0:parts.length===count,path,'expected '+kind);
      if (parts.length===rest.length) pending.delete(path);
      else pending.set(path,rest.filter(p=>p.kind!==kind));
      for (const p of parts) {
        for (const [key,value] of Object.entries({target:'',slot:0,...expected}))
          require(p[key]===value,path,kind+' '+key);
        require(Boolean(p.mention)===(kind==='claim'),path,'unexpected claim');
        require(!p.antecedent||kind==='implicit',path,'unexpected antecedent');
        links.attach(p,...items);
        for (const item of items) {
          if (!positions.has(path)) positions.set(path,new Set());
          positions.get(path).add(item);
        }
      }
      return parts;
    }
    const has=(path,kind)=>pending.get(path)?.some(p=>p.kind===kind);
    function term(args,path,slot=0) {
      const [arg]=args, value=arg.op==='value', declaration=arg.op==='binder';
      if (declaration) binders.set(arg.id,path);
      const target=value?'type.'+arg.sort:binders.get(declaration?arg.id:arg.target);
      const code=value?'@'+arg.name:arg.name+':'+arg.sort;
      const kind=has(path,'implicit')?'implicit':value?'value':'role';
      const [p]=take(path,kind,args,{target,code,slot});
      if (kind==='implicit') {
        const prior=written.get(p.antecedent);
        require(!p.text&&slot&&!declaration,path,'hidden declaration');
        if (p.antecedent) {
          const call=index.byId.get(arg.parent), join=index.byId.get(call?.parent);
          const left=index.byId.get(join?.id+'.l');
          const sibling=left?.op==='and'&&join.op==='and'?index.byId.get(left.id+'.r'):left;
          require(prior&&prior.target===target&&prior.code===code&&['and','or'].includes(join?.op)&&
            call.key==='r'&&sibling?.op==='call'&&
            sibling.args.some(x=>links.meaning(prior).includes(x)),path,'different antecedent');
        } else require(index.byId.get(arg.target)?.scope==='head',path,'missing subject');
      }
      written.set(path,p);
    }
    function predicate(items,path,negation) {
      const [call]=items, head=call.op==='head', args=head?call.binders:call.args;
      const target=head?call:index.byId.get(call.target);
      const kind=target.op==='head'?'rule':'input';
      const code=(negation?'not ':'')+callCode(call.name,args);
      take(path,kind,negation?[...items,negation]:items,
        {target:target.id,code,typing:target.category??'Proposition'},null);
      args.forEach((arg,i)=>term(head?[arg]:items.map(x=>x.args[i]),path+'.'+(i+1),i+1));
      const claim=claims.get((negation?'!':'')+call.name);
      if (!claim) return;
      const fields=claim.slots.map(i=>args[i-1]);
      const dest=index.declaration(claim.name);
      require(fields.length===claim.sorts.length && fields.every((a,i)=>a?.sort===claim.sorts[i]),
        path,'wrong claim signature');
      const parts=take(path+'.claim','claim',items,
        {target:dest?.id??'',code:callCode(claim.name,fields)},null);
      for (const p of parts) {
        require(JSON.stringify(p.mention.slots)===JSON.stringify(claim.slots),p.node,'wrong claim fields');
      }
    }
    function expression(x,path=x.id) {
      const {op,node:[,a,b,,reports]}=x;
      const child=key=>index.byId.get(x.id+'.'+key);
      const visit=key=>expression(child(key),path+'.'+key);
      const token=(kind,extra={},count=1)=>take(path,kind,[x],extra,count);
      function local(q,kind) {
        take(path,kind,q===x?[x]:[x,q]);
        take(path,'where',[q]);
        term(q.binders,path+'.l');
        expression(index.byId.get(q.id+'.r'),path+'.r');
      }
      function equality(q,kind) {
        take(path,kind,q===x?[x]:[x,q],{},null);
        for (const i of [1,2]) term([index.byId.get(q.id+'.'+i)],path+'.'+i,i);
      }
      switch (op) {
        case 'role': return term([x],path);
        case 'value': return token('number',{code:a});
        case 'call': return predicate([x],path);
        case 'equal': return equality(x,'same');
        case 'count': case 'some': case 'every': return local(x,op);
        case 'not': {
          const q=child('l');
          if (q.op==='equal') return equality(q,'different');
          if (q.op==='some') return local(q,'none');
          if (q.op==='call'&&!has(path,'neg')) {
            if (!has(path+'.not','neg')) return predicate([q],path,x);
            take(path+'.not','neg',[x]);
            return predicate([q],path);
          }
          token('neg'); return visit('l');
        }
        case 'and': case 'or': case 'add': case 'sub': case 'mul': case 'compare':
          token(op==='compare'?comparison[a]:op); visit('l'); return visit('r');
        case 'size': case 'measured': {
          const sort=op==='size'?a:b;
          if (op==='size') token('size');
          else token('number',{code:a+':'+(b.startsWith('\\')?'\\':'')+b});
          return take(path+'.l','type',[x],{code:sort,target:'type.'+sort});
        }
        case 'sum':
          token('sum'); token('where'); token('over',{},a.length);
          for (const binder of x.binders) term([binder],path+binder.id.slice(x.id.length));
          return visit('r');
        case 'applies':
          token('clause'); token('supports');
          take(path+'.l','application',[x],{code:a,target:x.ground});
          return visit('r');
        case 'across':
          token((a?'all':'some')+(b===null?'Records':'Cases'));
          token('holds');
          b?.forEach((_,i)=>{
            const key='l.'+i;
            take(path+'.'+key,'whether',[child(key+'.test')]);
            visit(key+'.test');
          });
          if (reports.length) take(path+'.view','matching',[x]);
          reports.forEach((_,i)=>{
            const key='view.'+i, here=child(key+'.test'), there=child(key+'.other');
            const prefix=path+'.'+key;
            take(prefix,'report',[here,there]);
            if (JSON.stringify(here.node)===JSON.stringify(there.node)) {
              predicate([here,there],prefix+'.test');
            } else {
              take(prefix,'counterpart',[here,there]);
              visit(key+'.test'); visit(key+'.other');
            }
          });
          return visit('r');
        default: throw Error('Unknown expression '+op);
      }
    }
    if (op==='clause') {
      take(part.label.id,'label',[part.label,part],{code:part.label.name});
      if (part.witnesses.length) {
        take(id+'.w','witness',part.witnesses);
        for (const w of part.witnesses) term([w],w.id);
      }
    } else take(id,op,[part],{},null);
    if (part.head) predicate([part.head],part.head.id);
    else expression(part.body);
    require(!pending.size,pending.keys().next().value,'unexpected annotation');
  }
  index.paragraphs.forEach((part,i)=>paragraph(part,blocks[i]));
  return {index,blocks,mentions,meaning:links.meaning,words:links.words,
    at:path=>[...positions.get(path)??[]]};
}

// A conclusion repeated in a ground can draw its arguments from the
// ground's own tests. Reconstruct the tuple in signature order without
// relying on the translated order, vocabulary or position of a word.
function checkResult(projection,block,p) {
  const shape=classifiedFields(projection.index,projection.index.byId.get(block.origin));
  if(!shape||p.kind!=='rule'||p.target!==shape.head.id||!shape.joins.includes(p.node)||
     p.code!==projection.words(shape.head.id)[0].code||p.resultSlots.length!==shape.slots.length||
     shape.slots.some((id,i)=>p.resultSlots[i]!==id))
    throw Error('Invalid conclusion at '+p.node);
  return shape.head;
}

// A layout can combine several controlled tokens into one word. Keep
// silent contributions separate from visible phrases so an inspector
// can always return to the full wording without guessing a location.
export function linkLayout(projection,blocks) {
  const links=wordLinks(projection.index), silent=new Map();
  if (blocks.length!==projection.blocks.length) throw Error('Layout changed paragraph count');
  // "Unless" can use the explicit negative even with compact wording
  // selected. Link its actual input instead of inferring missing nodes.
  const bases=blocks.map((b,i)=>b.wording??projection.blocks[i]);
  if (bases.some((b,i)=>b!==projection.blocks[i]))
    projection=linkProjection(projection.index,bases,projection.mentions);
  const fixed=fixedLinks(projection,blocks), earlier=new Map();
  blocks.forEach((block,i)=>{
    const original=projection.blocks[i];
    if (block.origin!==original.origin || block.kind!==original.kind)
      throw Error('Layout changed paragraph at '+original.origin);
    const local=new Map(original.parts.filter(p=>p.node).map(p=>[p.node,projection.at(p.node)]));
    const isTerm=p=>['role','value','implicit'].includes(p.kind);
    const terms=new Map(original.parts.filter(isTerm).map(p=>[p.node,p]));
    const missing=new Set([...local.values()].flat());
    for (const p of block.parts) {
      // A surface reference may point to a heading or an earlier use
      // in this paragraph. Two uses of the same spelling, or even the
      // same variable name under different binders, do not suffice.
      const base=terms.get(p.node);
      if (base || isTerm(p) || p.antecedent) {
        if (!base || p.kind!==base.kind && p.kind!=='implicit' ||
            p.slot!==base.slot || p.code!==base.code || p.target!==base.target ||
            (p.kind==='implicit')!==!p.text.trim())
          throw Error('Layout changed participant at '+p.node);
        if (p.antecedent) {
          const prev=earlier.get(p.antecedent);
          if (!prev || prev.target!==p.target || prev.code!==p.code ||
              prev.node!==p.target && !terms.has(prev.node) ||
              prev.kind==='implicit' && p.kind!=='implicit')
            throw Error('Layout changed antecedent at '+p.node);
        }
        earlier.set(p.node,p);
      }
      if (!p.node || !p.text.trim()) continue;
      if (p.resultSlots) links.attach(p,checkResult(projection,block,p));
      if (p.binds) {
        const binder=terms.get(p.binds);
        const item=projection.index.byId.get(p.node);
        const arg=item?.op==='role'?item:item?.args?.find(a=>a.target===p.binds);
        if (!binder || binder.target!==binder.node || earlier.has(p.binds) ||
            !p.covers?.includes(p.binds) || arg?.target!==p.binds ||
            (arg!==item&&!p.covers.includes(arg.id)))
          throw Error('Invalid introduction at '+p.node);
        earlier.set(p.binds,binder);
      }
      const more=fixed.get(p);
      if (more) {
        links.attach(p,...more);
        for (const item of more) missing.delete(item);
      }
      for (const path of [p.node,...p.covers??[]]) {
        if (!local.has(path)) throw Error('Layout refers outside paragraph at '+path);
        const items=local.get(path);
        links.attach(p,...items);
        for (const item of items) missing.delete(item);
      }
    }
    if (missing.size) silent.set(block,[...missing]);
  });
  return {index:projection.index,projection,words:links.words,meaning:links.meaning,silent};
}

// Fall back by whole definition. A heading and its grounds can share
// one sentence, so restoring just a single paragraph could change it.
export function checkedLayout(projection,blocks) {
  const layout=linkLayout(projection,blocks);
  const group=b=>b.origin.split('.')[0], restored=new Set();
  for (const [block,items] of layout.silent) {
    if (items.some(x=>layout.projection.words(x.id).some(p=>p.kind!=='implicit')))
      restored.add(group(block));
  }
  if (!restored.size) return {...layout,blocks,restored};
  const safe=blocks.map((b,i)=>restored.has(group(b))?projection.blocks[i]:b);
  return {...linkLayout(projection,safe),blocks:safe,restored};
}
