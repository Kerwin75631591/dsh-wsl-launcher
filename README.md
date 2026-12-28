# DSH Web WSL 双击启动器

在 Windows 桌面上双击 **DSH Web**，自动完成两件事：

1. 在 WSL（Ubuntu-24.04）里启动 `dsh web`（若已运行则跳过，幂等）；
2. 用默认浏览器自动打开前端 `http://127.0.0.1:3080`（WSL2 localhost 转发）。

---

## 一、文件清单

| 文件 | 作用 |
|---|---|
| `start-dsh-web.cmd` | Windows 双击入口（启动）：调 `wsl.exe` 跑 WSL 内脚本，成功后 `start` 打开浏览器 |
| `dsh-web.sh` | WSL 内脚本（启动）：补全 PATH → 探测端口 → `setsid dsh web` 完全脱离会话后台启动 → 轮询就绪 |
| `stop-dsh-web.cmd` | Windows 双击入口（停止）：一键彻底关闭 dsh web 后端 |
| `stop-dsh-web.sh` | WSL 内脚本（停止）：杀 dsh web 进程及其 dsh-doctor 守护，等待端口释放 |
| `install.ps1` | 一键安装：把上述文件复制到 `%USERPROFILE%\dsh-launcher` 并生成桌面快捷方式 |
| `dsh.ico` | 桌面快捷方式图标 |
| `README.md` | 本文档 |

## 二、安装（只需一次）

在 Windows 上（或在 WSL 里执行，注意用户）：

```bat
powershell -ExecutionPolicy Bypass -File C:\Users\你的用户名\dsh-launcher\install.ps1
```

脚本会把文件复制到 `%USERPROFILE%\dsh-launcher\`，并在桌面创建 **DSH Web** 快捷方式（带 dsh 图标）。

## 三、使用

双击桌面 **DSH Web** 即可。控制台窗口会显示进度（`[1/2]`、`[2/2]`），随后浏览器自动打开。

- **服务已在运行**：直接打开浏览器，几秒完成。
- **电脑重启后首次使用**：WSL 冷启动约需数秒～数十秒，脚本会等待最多 90 秒。

### 彻底关闭

双击桌面 **DSH Web Stop**（或直接双击 `stop-dsh-web.cmd`）：它会杀掉 WSL 内的 `dsh web` 进程及其 **dsh-doctor 守护进程**（防止守护把服务自动拉起，并补刀清理竞态），随后等待 `127.0.0.1:3080` 释放并显示结果。若想连 WSL 虚拟机一起停掉，再在 Windows 侧执行 `wsl --shutdown`。

## 四、工作原理

```
双击 DSH Web.lnk
 └─ start-dsh-web.cmd
     ├─ wsl.exe -d Ubuntu-24.04 -u kerwin --cd <本目录> bash ./dsh-web.sh http://127.0.0.1:3080
     │    ├─ 补 PATH（~/.npm-global/bin、~/.local/bin、~/go/bin）── 修复桌面拉起进程 PATH 不全的问题
     │    ├─ curl 探测 127.0.0.1:3080，已在跑 → 直接成功退出
     │    ├─ 否则 setsid dsh web >> ~/.dsh/logs/dsh-web.log 2>&1 </dev/null &
     │    └─ 轮询端口，就绪 → exit 0（最多 90s，中途进程死亡则打印日志后 exit 3）
     └─ start "" http://127.0.0.1:3080   ← Windows 默认浏览器打开
```

要点：

- **浏览器统一在 Windows 侧打开**：`dsh web` 本身不会自动开浏览器（启动时只打印一行 URL），因此启动命令不需要任何多余 CLI 参数（也不接受 `--no-open`），不依赖 Linux 侧 xdg-open/zenity/WSLg；
- **完全脱离 wsl.exe 会话**：必须 `setsid "$DASH" web </dev/null &` 启动。实测复现（备用端口 3099）：仅 `nohup` 的后台进程会在启动它的 wsl.exe 会话关闭时被连带杀掉——这正是"网页能打开但 dsh 后台不存活"的根因；`setsid` 使进程进入独立会话后即不受影响；
- **PATH 修复**：`dsh web` 子进程继承完整 PATH，`dsh-mnemon` 等插件可找到 `~/go/bin/mnemon`（对应桌面启动缺 PATH 的历史问题）；
- **日志**：`~/.dsh/logs/dsh-web.log`（WSL 内，跨实例重启持久；失败时 `.cmd` 窗口会直接显示末尾日志）。

> 排错备注一：dsh 的 `web` 子命令**不接受** `--no-open`（早期桌面启动器脚本里出现过该参数，当前版本报 `unknown option '--no-open'` 并退出），只接受 `--host/--port/--trusted-host`——不要加多余参数。
>
> 排错备注二：**冷启动后"网页能开、后台不存活"的根因不是 dsh 而是启动方式**——仅 `nohup` 启动的进程会随 wsl.exe 会话关闭被杀（WSL 实测，systemd=true 亦然）；必须 `setsid ... </dev/null` 完全脱离会话（即本脚本现行做法）。验证方法：`wsl --shutdown` 后双击启动器，等浏览器打开后过 10 秒再刷新页面，应仍正常。

## 五、自定义

编辑 `start-dsh-web.cmd` 顶部三个变量：

```bat
set "DISTRO=Ubuntu-24.04"   rem 你的发行版：wsl --list --verbose
set "WSL_USER=kerwin"       rem WSL 用户名；若与默认用户一致可整行删除
set "URL=http://127.0.0.1:3080"
```

## 六、GitHub 同类项目检索结论

检索了 GitHub 上"Windows 侧脚本/WSL 服务启动/打开浏览器"相关项目，**没有找到专门针对 DeepSeek Harness `dsh web` 的现成启动器**（npm 上有个同名 `dsh-wsl-launcher` 包，与本项目无关，未验证）。但存在大量同模式的开源先例，本启动器正是吸取了它们的通用做法：

| 项目 | 说明 | 借鉴点 |
|---|---|---|
| [HsunGong/Jupyter-WSL-bat](https://github.com/HsunGong/Jupyter-WSL-bat) | 用 `.bat` 在 WSL 后台跑 Jupyter 并打开浏览器 | 最接近的完整模式：bat + wsl.exe + 后台服务 + 浏览器 |
| [peppy0510/wsl-service](https://github.com/peppy0510/wsl-service) | Windows 侧脚本帮 WSL 开机自启服务 | wsl.exe 调用方式、服务保活思路 |
| [thumperward/wsl-launchers](https://github.com/thumperward/wsl-launchers) | 把 Linux GUI 应用以 `.lnk` 集成进 Windows 开始菜单 | 快捷方式 + 图标 + wsl.exe 启动参数 |
| [wslutilities/wslu](https://github.com/wslutilities/wslu)（文档见 [wslutilities/documentation](https://github.com/wslutilities/documentation)） | `wslview` 等：从 WSL 打开 Windows 默认浏览器 | 若想在 Linux 侧开浏览器可改用 `wslview` |
| [wowoniu/wsl-docker](https://github.com/wowoniu/wsl-docker) | WSL2 下 Docker 便捷启动脚本 | bat 脚本组织方式 |

> 本机其实还装着官方插件 **`@linxin666/dsh-desktop-launcher`**（`settings.yaml` 中 `desktop-launcher.enabled: true`），它生成的是 **Linux 侧** 的 `~/.dsh/desktop-launcher/launcher.sh`（依赖 xdg-open/zenity，面向 WSLg/Linux 桌面；其中 `--no-open` 参数已过时）。本项目补的是 **Windows 桌面双击** 的入口，并从 Windows 侧开浏览器，二者互补。

## 七、常见问题

- **提示 Cannot reach WSL / wsl.exe 报错** → 确认发行版名：`wsl --list --verbose`；未安装则 `wsl --install -d Ubuntu-24.04`。
- **`[ERROR] dsh web did not become ready`** → 打开 WSL 执行 `tail -n 50 ~/.dsh/logs/dsh-web.log` 看原因；最常见是 3080 已被占用（换个端口需同时改 URL 与 `dsh web` 的 `--port` 配置）。
- **报 `unknown option '--no-open'`** → 说明本机 dsh 版本不接受该参数，用本仓库新版 `dsh-web.sh`（已去掉该参数）覆盖安装目录里的同名文件即可。
- **浏览器打开是空白页/连接失败** → 稍等 1–2 秒刷新一次（WSL2 localhost 转发瞬态延迟）。
- **冷启动后 dsh 后台不存活（网页短暂能开）** → 旧版仅 `nohup`，进程随 wsl.exe 会话关闭被杀；现版已用 `setsid ... </dev/null` 完全脱离。若仍失败，看 `~/.dsh/logs/dsh-web.log` 并反馈。
- **想彻底停止 dsh web** → 推荐双击桌面 **DSH Web Stop**（或 `stop-dsh-web.cmd`）：先杀 `dsh web`、再杀 **dsh-doctor 守护**并补刀，防止守护自动拉起。纯手工等价命令（WSL 内执行）：

  ```bash
  pkill -f "[n]pm-global/bin/dsh web"; pkill -f "[d]sh-doctor/lib/cli.mjs supervisor"; pkill -f "[n]pm-global/bin/dsh web"
  ```

  方括号写法可避免 pkill 误杀正在执行命令的 shell 自身。若希望连 WSL 虚拟机一起关闭（会停掉其中所有进程），再执行 Windows 侧 `wsl --shutdown`。
- **换了一台机器** → 把本目录拷过去，改 `start-dsh-web.cmd` 里 `DISTRO`/`WSL_USER`，再跑 `install.ps1`。

## 八、可选的后续增强（未包含）

- Windows 登录时自启：任务计划程序（登录触发器）指向 `start-dsh-web.cmd`，再把"打开浏览器"拆到另一个仅启动模式；
- 隐藏控制台窗口：把入口换成 `.vbs`（`WScript.Shell.Run ... , 0`）包一层；
- 开机自启 WSL 服务：参考 [peppy0510/wsl-service](https://github.com/peppy0510/wsl-service)。

## 许可证

本仓库原创内容采用 [MIT + No Capture（MITNC-1.1）](LICENSE)，属于源码可用许可（非 OSI 开源许可证）。

原有版本及第三方材料继续适用原许可证。参见 [Anthropic 使用声明](ANTHROPIC-NOTICE.md)。
