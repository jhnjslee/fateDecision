// Run with node tests/dungeon-broker.cjs from the project root.
const assert=require('node:assert/strict')
const fs=require('node:fs')
const vm=require('node:vm')
const html=fs.readFileSync('games/tomas/dungeon-broker/index.html','utf8')
const js=html.split('<script>').pop().split('</script>')[0]
function boot(values={}){
 const app={},box={showModal(){this.open=true},close(){this.open=false}}
 const context=vm.createContext({document:{getElementById:id=>id==='box'?box:app},
  localStorage:{getItem:key=>values[key],setItem:(key,v)=>values[key]=v}})
 const run=code=>vm.runInContext(code,context)
 run('let rng=5;Math.random=()=>((rng=rng*16807%2147483647)/2147483647)')
 run(js)
 return run
}
const data={},run=boot(data)
assert.equal(run('city.length'),35)
assert.equal(run('new Set(city.map(c=>c.owner)).size'),16)
assert.equal(run('R().length'),84)
assert.equal(run('R().filter(h=>h.household).length'),55)
assert.equal(run('R().filter(h=>h.local!=null).length'),4)
assert.equal(run('new Set(people).size'),36)
assert(run('R().every(h=>adj(h).every(t=>t.z===h.z&&adj(t).includes(h)))'))
assert(run('districts.every((d,z)=>R().filter(h=>h.z===z&&!h.household).length===d[2])'))
run('register();register();next();choose(1);seal()')
assert.equal(run('s.n'),0)
run('ask(0);ask(1);ask(2);ask(3)')
assert.equal(run('s.guests[0].asked.length'),3)
run('confirmDeal();closeBox()')
assert.equal(run('s.total'),0)
run('seal();seal();closeBox();choose(0);ask(1);seal();closeBox()')
assert.equal(run('s.total'),350)
assert.equal(run('s.rep'),5)
assert.equal(boot(data)('s.contracts.length'),2)
run('office("tea");closeBox();next();next();next();next()')
assert.equal(run('s.day'),2)
run(`for(let day=2;day<=7;day++){
 while(s.offer.length&&count()<cap()){i=s.offer[0];register()}
 next()
 while(s.guests.length){
  const h=R().find(t=>free(t)&&!problem(s.guests[0],t))
  if(!h){hold();continue}
  choose(h.id);ask(0);ask(1);ask(2);ask(3);seal();closeBox()
 }
 next()
 for(const t of R())if(t.g?.warn)remedy(t.id)
 next();next()
 if(day!==7)next()
}`)
assert.equal(run('s.day'),7)
assert.equal(run('s.p'),4)
assert(run('s.total>=1200'))
assert.equal(run('s.contracts.length'),run('s.n'))
console.log('BROKER PASS',run('s.total'),run('s.n'))
const legacy=boot({'broker16c':JSON.stringify({s:{...JSON.parse(data.brokerCity31).s,city:false,rooms:[{id:0,b:0,f:1,r:100,tags:[],ban:[]}],p:0,offer:[0]},q:0,m:-1,i:0})})
assert.equal(legacy('H(R()[0])'),'까마귀 탑 1F')
const check=boot()
check('register();register();next();choose(1);ask(0);negotiate(10);negotiate(5)')
assert.equal(check('R()[1].r'),171)
check('seal();s.p=2;R()[1].g.warn=1;remedy(1);remedy(1)')
assert.equal(check('trust(R()[1])'),45)
assert.equal(check('s.cash'),151)
console.log('LEGACY / NEGOTIATION / COMPLAINT PASS')
