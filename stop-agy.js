'use strict';
const fs = require('node:fs');
const path = require('node:path');
const {setTimeout: wait} = require('node:timers/promises');

function identify(pid, target) {
  const root = '/proc/' + pid;
  try {
    const stat = fs.readFileSync(root + '/stat', 'utf8');
    const start = stat.slice(stat.lastIndexOf(')') + 2).split(' ')[19];
    if (!start || fs.statSync(root).uid !== process.getuid()) return;
    const exe = fs.readlinkSync(root + '/exe').replace(/ \(deleted\)$/, '');
    if (exe !== target && path.basename(exe) !== 'agy') return;
    return {pid, start, exe};
  } catch (e) {
    if (!['ENOENT','ESRCH','EACCES','EPERM'].includes(e.code)) throw e;
  }
}

function yes(input) { return /^(y|yes)?$/i.test(input.trim()); }

async function stop(target, deps = {}) {
  const get = deps.get || (pid => identify(pid, target));
  const list = deps.list || (() => fs.readdirSync('/proc').filter(p => /^[1-9]\d*$/.test(p)).map(Number).map(get).filter(Boolean));
  const kill = deps.kill || process.kill;
  const sleep = deps.sleep || wait;
  const rows = list();
  if (!rows.length) { console.log('未检测到当前用户可见的 agy 进程。'); return true; }
  for (const r of rows) console.log('PID',r.pid,JSON.stringify(r.exe));
  const confirm = deps.confirm || (() => {
    if (!process.stdin.isTTY) { console.error('非交互输入，取消结束进程。'); return false; }
    process.stdout.write('将中断以上所有会话，未保存的内容可能丢失。是否结束当前用户所有 agy 进程（5 秒后强制结束残留）？[Y/n] ');
    const b = Buffer.alloc(1);
    let s = '';
    while (fs.readSync(0,b,0,1,null)) {
      if (b[0] === 10) return yes(s);
      s += b.toString('latin1');
    }
    return false;
  });
  if (!confirm()) { console.log('已取消本次操作。'); return false; }
  const same = r => {
    const now = get(r.pid);
    return now && now.start === r.start && now.exe === r.exe;
  };
  for (const sig of ['SIGTERM','SIGKILL']) {
    for (const r of rows) {
      if (!same(r)) continue;
      try { kill(r.pid,sig); console.log(sig,r.pid); }
      catch (e) { if (e.code !== 'ESRCH') throw e; }
    }
    for (let i=0; i<(sig==='SIGTERM'?25:5) && rows.some(same); i++) await sleep(200);
  }
  const left = list();
  if (left.length) {
    console.error('发现残留或重新启动的 agy，已停止本次操作。PID',left.map(r => r.pid).join(','));
    return false;
  }
  console.log('已确认列表中的 agy 进程退出。');
  return true;
}
module.exports = {stop, yes};
if (require.main === module) {
  if (process.platform !== 'linux') { console.error('进程管理仅支持 Linux / WSL2。'); process.exit(1); }
  stop(process.argv[2]).then(ok => { process.exitCode = ok ? 0 : 1; })
    .catch(e => { console.error(e.message); process.exitCode=1; });
}
