#!/usr/bin/env bash
# Linux / WSL2 · AntiGravity-Unlocked CLI menu
# AG_UNLOCK_DIR=/path/to/AntiGravity-Unlocked AGY_BIN=/path/to/agy bash agy-menu.sh
set -uo pipefail
umask 077
export AG_LANG=zh
here=$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")") || exit 1
if [[ ${1:-} == --help ]]; then
  echo 'bash agy-menu.sh [仓库目录] [agy 路径]   也可设置 AG_UNLOCK_DIR 和 AGY_BIN'
  exit 0
fi
if [[ -n ${SUDO_USER:-} ]]; then echo '请使用运行 T3 Code 的账号直接启动，不要 sudo。'; exit 1; fi
node -e 'const [a,b]=process.versions.node.split(".").map(Number);process.exit(a>18||a===18&&b>=18?0:1)' || { echo '需要 Node.js >= 18.18.0'; exit 1; }
ask(){ IFS= read -r -p "$1" answer || exit 0; }
repo=${1:-${AG_UNLOCK_DIR:-}}
if [[ -z $repo ]]; then
  for dir in "$here" "$here/AntiGravity-Unlocked" "$PWD" "$PWD/AntiGravity-Unlocked" "$HOME/AntiGravity-Unlocked"; do
    if [[ -f $dir/unlock.js && -f $dir/lib/unlock-manager.js ]]; then repo=$dir; break; fi
  done
fi
while [[ ! -f $repo/unlock.js || ! -f $repo/lib/unlock-manager.js ]]; do
  echo '未找到仓库。可使用离线包，或 git clone https://github.com/iliaoke/AntiGravity-Unlocked.git'
  ask '已有仓库的完整目录（直接回车退出）> '
  [[ -n $answer ]] || exit 0
  repo=$answer
done
repo=$(cd -- "$repo" && pwd -P) || exit 1
bin=${2:-${AGY_BIN:-$(type -P agy || true)}}
[[ -n $bin ]] || bin=$HOME/.local/bin/agy
tool(){ node "$repo/unlock.js" "$@"; }
resolve_target(){
  [[ -f $bin && -x $bin ]] || { echo '未找到可执行文件，请选择 6 设置路径。'; return 1; }
  target=$(node -e 'console.log(require("fs").realpathSync(process.argv[1]))' -- "$bin") || return 1
  printf '目标  %s\n' "$target"
}
inspect_target(){
  resolve_target || return 1
  report=$(tool status --binary "$target" --json) || { echo "状态查询失败 $report"; return 1; }
  summary=$(printf '%s' "$report" | node -e '
    const r=JSON.parse(require("fs").readFileSync(0,"utf8")), t=r.targets?.[0];
    if(r.targets?.length!==1 || t.realPath!==process.argv[1] || !Array.isArray(t.runningPids))process.exit(1);
    console.log(t.status,t.runningPids.length,t.sha256||"-",t.runningPids.join(",")||"-");
    console.error("备份清单  "+r.manifestPath);
    if(t.error)console.error(t.error)' -- "$target") || { echo '无法确认唯一目标或进程状态，已停止。'; return 1; }
  read -r state count hash pids <<< "$summary"
  printf '状态  %s    运行 PID  %s\nSHA256  %s\n' "$state" "$pids" "$hash"
}
change_target(){
  local action=$1 before fingerprint word expected
  inspect_target || return 1
  [[ -w $(dirname -- "$target") && $hash != - ]] || { echo '目标目录不可写或无法校验文件。'; return 1; }
  before=$target; fingerprint=$hash
  if [[ $action == patch ]]; then
    [[ $state == unpatched ]] || { echo '只对明确标记为 unpatched 的目标应用。'; return 1; }
    tool patch --dry-run --binary "$target" || return 1
    echo '将由上游工具备份并修改上面的单个文件。更新 agy 后请重新检查。'
    word=APPLY; expected=patched
  else
    echo '将按上游备份清单恢复所选文件，不强制覆盖。'
    word=RESTORE; expected=unpatched
  fi
  if [[ $count != 0 ]]; then
    node "$here/stop-agy.js" "$target" || return 1
    inspect_target || return 1
    [[ $before == "$target" && $fingerprint == "$hash" && $count == 0 ]] || { echo '文件变化或仍有进程占用，取消操作。'; return 1; }
  fi
  ask "输入 $word 确认，其他输入取消 > "
  [[ $answer == "$word" ]] || { echo '已取消'; return 0; }
  inspect_target || return 1
  [[ $before == "$target" && $fingerprint == "$hash" && $count == 0 ]] || { echo '文件或进程状态变化，请重试。'; return 1; }
  tool "$action" --binary "$target" || return 1
  inspect_target || return 1
  [[ $state == "$expected" ]] || { echo "未验证到预期状态 ${expected}，请检查上游输出。"; return 1; }
  echo "已验证 ${state}。此结果不代表账号或额度接口可用。"
}
printf '工具目录  %s\n仅运行可信来源的 unlock.js。默认不写入，不自动更新或安装后台任务。\n' "$repo"
while :; do
  printf '\n── agy CLI 管理 ──  %s\n' "$bin"
  echo '1 状态与进程    2 预览修改    3 备份并应用    4 恢复原版'
  echo '5 版本与额度    6 选择路径    7 全客户端状态  8 结束所有 agy 进程  0 退出'
  ask '选择 [1] > '
  case "$answer" in
    1|'') inspect_target ;;
    2) resolve_target && tool patch --dry-run --binary "$target" ;;
    3) change_target patch ;;
    4) change_target restore ;;
    5) resolve_target && {
         echo '仅测试当前终端账号，不读取 T3 Code 独立凭证。输出可能含账号信息。'
         "$target" --version && "$target" usage --json || echo '查询失败。若提示 location，请核实账号所属地区及运行环境。'
       } ;;
    6) ask 'agy 可执行文件绝对路径（回车取消）> '
       if [[ $answer == /* && -f $answer && -x $answer ]]; then bin=$answer; elif [[ -n $answer ]]; then echo '路径无效，保留原路径。'; fi ;;
    7) tool status ;;
    8) node "$here/stop-agy.js" "$(readlink -f -- "$bin" 2>/dev/null || true)" ;;
    0|q|Q) exit 0 ;;
    *) echo '请输入菜单编号' ;;
  esac || echo '本次操作未完成，请检查上方信息。'
done
