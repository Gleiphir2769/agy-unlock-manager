const test = require('node:test');
const assert = require('node:assert/strict');
const {stop,yes} = require('./stop-agy');
test('Enter defaults to yes, explicit no cancels', () => {
  for(const x of ['','Y','yes']) assert.ok(yes(x));
  for(const x of ['n','no','other']) assert.ok(!yes(x));
});
for(const scenario of ['cancel','normal','force','restart','reuse']) {
  test(scenario, async () => {
    let active = [{pid:21,start:'1',exe:'/a/agy'},{pid:22,start:'2',exe:'/b/agy'}];
    const calls = [];
    let ms = 0;
    const ok = await stop('/a/agy',{
      list:()=>active.slice(), get:pid=>active.find(r=>r.pid===pid),
      confirm:()=>scenario!=='cancel', sleep:async n=>{ms+=n;},
      kill:(pid,sig)=>{
        calls.push([pid,sig,ms]);
        if(pid===22 && sig==='SIGTERM' && scenario==='force') return;
        active=active.filter(r=>r.pid!==pid);
        if(pid===21 && scenario==='restart') active.push({pid:23,start:'3',exe:'/a/agy'});
        if(pid===21 && scenario==='reuse') active.push({pid:21,start:'4',exe:'/a/agy'});
      }
    });
    assert.equal(ok,['normal','force'].includes(scenario));
    const expected = scenario==='cancel'?[]:[[21,'SIGTERM',0],[22,'SIGTERM',0]];
    if(scenario==='force') expected.push([22,'SIGKILL',5000]);
    assert.deepEqual(calls,expected);
  });
}
