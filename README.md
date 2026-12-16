# agy-unlock-manager

Linux / WSL2 中文 CLI 管理菜单。需要已安装 agy、Bash、Git、curl 和 Node.js 18.18+。使用运行 agy 的普通账号，无需 sudo。

## 一键安装或更新

确认信任此仓库后执行。安装器会下载 main 分支并打开菜单，默认不修改 agy。

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/Gleiphir2769/agy-unlock-manager/main/install.sh)"
```

下次运行 `agy-menu`，若 PATH 不包含用户命令目录则运行 `~/.local/bin/agy-menu`。安装目录为 `~/.local/share/agy-unlock-manager`。重复安装只允许快进更新。

## 使用

- 1 查看路径、状态、哈希、进程及备份清单。6 切换目标。7 查看其他客户端状态。
- 2 预览，3 输入 APPLY 后由上游工具备份并修改当前 CLI。先保存工作并结束对应会话。进程检测受系统权限限制。
- 4 输入 RESTORE 恢复。请保留备份清单和备份文件。
- 5 检查版本并联网查询终端账号额度。T3 Code 可独立登录，补丁不保证额度可用。
- 0 退出。无后台任务。升级 agy 后重新检查。

如需卸载，先按需恢复原版，再删除安装器创建的命令软链接及安装目录。

## 来源

内含 [AntiGravity-Unlocked](https://github.com/iliaoke/AntiGravity-Unlocked/tree/00d1ec6748cf6e07aeee0d6390faf54f3aefc6a6) 的运行文件，保留原作者 MIT 许可。修改第三方客户端可能影响更新与完整性，请在了解相关服务条款后使用。
