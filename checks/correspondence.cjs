// Check the declared identities of the dimensions reached by the saved
// programs. Source-to-program correspondence remains a separate review.
const assert = require('node:assert/strict');
const {atomText}=require('../runtime/circuit.js');

function declaration(obj, name) {
  assert(Object.hasOwn(obj,name),'missing declaration for '+name);
  return obj[name];
}

function columns(shape) {
  assert(Array.isArray(shape.roles)&&shape.roles.every(pair=>
    Array.isArray(pair)&&pair.length===2&&typeof pair[0]==='string'&&
    typeof pair[1]==='string'&&pair[1]),'invalid role declaration');
  assert(Array.isArray(shape.types)&&shape.types.every(x=>typeof x==='string'&&x),'invalid declarations');
}

function port(book,name) {
  const p=declaration(book.declarations.ports,name);
  assert(typeof p.input==='boolean'&&typeof p.category==='string'&&p.category,'invalid port');
  columns(p.columns);
  return p;
}

// Cells are printed atoms. Declarations use raw names. Consume one
// escape, then check canonical spelling before looking up a declaration.
// Nonbreaking space is a legitimate part of an identifier.
function cell(book,text,input) {
  const match=/^([^(), \t\r\n]+)\(([^()]*)\)$/u.exec(text);
  assert(match,'invalid cell '+text);
  const raw=s=>s.replace(/^\\/u,'');
  const name=raw(match[1]),args=match[2]?match[2].split(', ').map(raw):[];
  assert(args.every(v=>v&&!/[ \t\r\n,]/u.test(v))&&atomText(name,args)===text,'invalid cell '+text);
  const p=port(book,name);
  if(input!==undefined)assert.equal(p.input,input,'wrong port kind');
  assert.equal(args.length,p.columns.roles.length,'evidence arity');
  return name;
}

function witnesses(book,relation) {
  const p=port(book,relation);
  assert(!p.input,'expected a defined output');
  const output=book.program.relations.find(r=>r.name===relation);
  assert.deepEqual(output?.roles,p.columns.roles,'output role mismatch');
  const result=new Map();
  for(const row of output.rows)for(const g of row.grounds) {
    const w=declaration(book.declarations.witnesses,g.label);
    columns(w);
    assert.deepEqual(g.witnesses.map(x=>x[0]),w.roles.map(x=>x[0]),'witness role mismatch');
    result.set(JSON.stringify([row.args,g.label,g.witnesses]),w);
  }
  return result;
}

function aliases(book,name,expected) {
  const p=book.program.params.find(p=>p.kind==='finding'&&p.name===name);
  assert(p?.uses?.length,'missing evidence for '+name);
  assert.deepEqual([...expected].sort(),[...p.uses].sort(),'finding aliases differ');
  const uses=p.uses.map(u=>u.replace(/^not /u,''));
  assert.equal(new Set(uses).size,uses.length,'duplicate evidence');
  return new Set(uses.map(x=>cell(book,x,true)));
}

function correspondence(s,ids) {
  const {relation,alignment:{findings}}=s.result;
  const [l,r]=s.books;
  const compare=name=>assert.deepEqual(port(l,name),port(r,name),'incompatible signatures for '+name);
  compare(relation);
  const [a,b]=s.books.map(book=>witnesses(book,relation));
  for(const [id,w] of a)if(b.has(id))assert.deepEqual(w,b.get(id),'incompatible witnesses');
  const common=new Set();
  for(const [kind,x,y] of ids.shared) {
    if(kind==='finding')common.add(x);
    else if(kind==='pending'||kind==='provider') {
      compare(cell(l,x,kind==='pending'?true:undefined));
      if(kind==='provider')compare(cell(l,y,false));
    } else assert.fail('unknown comparison key');
  }
  const oneSide=(side,name)=>ids[side].some(([kind,n])=>kind==='finding'&&n===name);
  assert(Array.isArray(findings),'expected finding decisions');
  const seen=new Set();
  const declared=s.books.map(book=>new Set(book.declarations.findings));
  const separated=new Set();
  for(const f of findings) {
    const {name,afterName,explicit,before,after}=f;
    assert(typeof explicit==='boolean'&&!seen.has(name),'invalid or duplicate finding choice');
    seen.add(name);
    const left=aliases(l,name,before), right=aliases(r,afterName,after);
    if(afterName===name) {
      assert(common.delete(name),'spurious shared finding');
      if(!explicit)assert.deepEqual([...before].sort(),[...after].sort(),'unconfirmed change of evidence');
      for(const k of left)if(right.has(k))compare(k);
    } else {
      assert(explicit&&afterName==='after.'+name,'invalid separation');
      assert(!declared.some(xs=>xs.has(afterName)),'separation collision');
      separated.add(name);
      assert(oneSide('beforeOnly',name)&&oneSide('afterOnly',afterName),'unknown separated finding');
    }
  }
  assert.equal(common.size,0,'missing shared finding');
  for(const [i,book] of s.books.entries()) {
    const actual=book.program.params.filter(p=>p.kind==='finding').map(p=>p.name);
    const expected=[...declared[i]].map(name=>i&&separated.has(name)?'after.'+name:name);
    assert.deepEqual(actual.sort(),expected.sort(),'unexplained finding rename');
  }
  return findings;
}
module.exports={correspondence};
