#!/usr/bin/env bash
set -euo pipefail
umask 077
url=https://github.com/Gleiphir2769/agy-unlock-manager.git
dir="$HOME/.local/share/agy-unlock-manager"
bin="$HOME/.local/bin/agy-menu"
[[ -z ${SUDO_USER:-} ]] || { echo '请用自己的账号运行，不需要 sudo。'; exit 1; }
command -v git >/dev/null || { echo '请先安装 git'; exit 1; }
node -e 'const [a,b]=process.versions.node.split(".").map(Number);process.exit(a>18||a===18&&b>=18?0:1)' || { echo '请先安装 Node.js >= 18.18.0'; exit 1; }
mkdir -p "$HOME/.local/bin" "$HOME/.local/share"
if [[ -e $bin || -L $bin ]]; then
  [[ -L $bin && $(readlink "$bin") == "$dir/agy-menu.sh" ]] || { echo "已存在其他命令，停止安装 $bin"; exit 1; }
fi
if [[ -e $dir ]]; then
  [[ -d $dir/.git && $(git -C "$dir" remote get-url origin) == "$url" && $(git -C "$dir" branch --show-current) == main && -z $(git -C "$dir" status --porcelain) ]] || { echo "目录来源不同或有本地修改，停止更新 $dir"; exit 1; }
  git -C "$dir" pull --ff-only origin main
else
  git clone --branch main --single-branch "$url" "$dir"
fi
bash -n "$dir/agy-menu.sh"
node --check "$dir/AntiGravity-Unlocked/unlock.js"
[[ -L $bin ]] || ln -s "$dir/agy-menu.sh" "$bin"
echo "安装完成 $bin"
case ":$PATH:" in
  *":$HOME/.local/bin:"*) echo '下次运行 agy-menu' ;;
  *) echo '下次运行 ~/.local/bin/agy-menu 或将 ~/.local/bin 加入 PATH' ;;
esac
if [[ -t 0 && -t 1 && ${AGY_NO_MENU:-0} != 1 ]]; then exec "$bin"; fi
