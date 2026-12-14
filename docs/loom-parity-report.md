# Orca Electron 与 Loom 桌面壳的 1:1 对照

这份对照描述 `native/loom/` 里的并行 macOS 壳，对照现有 Electron 桌面端。Electron 的 `src/main`、`src/preload`、`src/renderer` 和 `package.json` 没有改。Web 入口仍是 `config/vite.web.config.ts`，桌面打包入口仍是仓库根目录的 `electron.vite.config.ts`。

Loom 画面在 `native/loom/Documents/shell.loom`。窗口、红绿灯、毛玻璃和 JSON 桥在 `native/loom/host/`。能在 Linux 上核对的布局、色值、快捷键和通道名在 `native/loom/Sources/OrcaLoomCore` 与 `native/loom/protocol/`。

下面凡是写「布局 1:1」的，都是和 Electron 源码里的常量对齐，不是像素验收。Linux 上用 Swift 6.2.3 跑过 `cd native/loom && swift test`（11 个测试通过），并用钉住的 LoomCompiler 编译了 `shell.loom`（`native/loom/check`，0 个 warning 才算通过）。AppKit 宿主、`loomc test` 和 `loomc shot` 仍然要在 macOS 上跑，因为 Loom 的 Linux 切片没有 `LoomUI`。

## 宿主边界

| 层 | 现在在哪 | Loom 壳怎么对待它 |
| --- | --- | --- |
| 窗口、红绿灯、毛玻璃、单实例、深链、通知 | `src/main/index.ts`、`src/main/window/` | 原生 `NSWindow`。`hidden` 标题栏、`fullSizeContentView`、红绿灯 x=16 y=12。材质沿用 `off` / `blur` / `translucent`。`blur` 使用 `under-window`。 |
| 预加载 IPC | `src/preload/index.ts` 把上百个桥挂到 `window.api` | 不嵌入预加载脚本。`protocol/ipc-boundary.json` 记下真实通道名。 |
| React 壳 | `src/renderer/src/App.tsx`、`app-shell/` | 不加载这棵 React 树。壳层用 Loom 重画。 |
| 已有的无头协议和类型 | `src/shared/`（工作树、快捷键定义、agent 状态词汇、窗口材质） | Swift 侧按同样的数字和词汇重写了壳层需要的那一小段，没有改 shared，也没有把它编进 Swift。 |
| 执行宿主 | daemon、PTY、git、文件系统、SSH | 仍归执行宿主。Loom 进程只发 JSON 帧。失联是 `offline` 或 `unverifiable`，不是进程已退出。 |
| 终端字节 | `native/orca-terminal-host` | 未接入。帧名字是已有的 `pty:write`。 |

渲染器同时服务桌面和 `vite.web.config.ts` 的网页客户端。Loom 壳不走这条打包链，所以网页客户端不受影响。

## 还原度

状态用三档：

- **布局 1:1**：几何或默认快捷键和 Electron 常量一致。还没有 macOS 截图。
- **近似**：结构在，交互或视觉少了一截，差异写在同一行。
- **受限**：Loom 文档或这个进程表达不了，要另接原生桥。

| 模块 | 状态 | 和 Electron 的差异 |
| --- | --- | --- |
| `window-frame` 窗口与标题栏 | 布局 1:1 | 标题栏 36pt，红绿灯 x=16、y=12，左侧让位 80pt，卡片内边距 6、圆角 8。材质 `off` 时用主题底色；`blur` 用 `NSVisualEffectView.underWindow`，对应 Electron 的 `vibrancy: under-window`。 |
| `app-rail` 左侧导航轨 | 近似 | 宽 40pt，默认关闭，和 `experimentalAppRail` 一致。Tasks、Automations、Artifacts、Skills、Plugins、Mobile 只有按钮，没有那些整页。 |
| `sidebar` 项目与工作树列表 | 近似 | 默认宽 280，夹紧 220–500。按项目分组、过滤、选中、状态点。没有看板、拖拽排序、创建向导、睡眠工作树。 |
| `agents` 多 Agent 并行列表 | 近似 | 行上使用 `live` / `unverifiable` / `exited`。没有订阅执行主机的 agent status store，也没有提问、中断和未读。 |
| `session` 会话与消息流 | 近似 | 日期、左右气泡、引用、输入框、空草稿不能发送。标签条只画前 12 个。没有 Markdown、工具卡片、流式输出、多会话。 |
| `terminal` 终端与命令输出 | 受限 | 底部是等宽文本回放加输入框，提交编码成 `pty:write`。没有 xterm、真色、滚动缓冲、分屏、ConPTY。180pt 只是这个壳的默认参数，不是 Electron 记住的分割高度。拖动分割条会改这个参数。 |
| `diff` Diff 与文件预览 | 近似 | 右侧栏是文件列表和增删行颜色。没有 Pierre diff、编辑保存、符号跳转，也不是真正的文件树。 |
| `settings-theme` 设置与主题 | 近似 | 暗色底 `#0a0a0a`、字 `#f0f0f0`、工作树栏 `#2a2a2a`、卡片 `#171717`；亮色底 `#ffffff`、工作树栏 `#f5f5f5`、分隔 `#e5e5e5`。设置里只有外观、材质和桥接状态，并且只画前 12 行。 |
| `shortcuts` 快捷键 | 布局 1:1 | Darwin 默认键和 `src/shared/keybindings/definitions-core-*.ts` 里这一组相同：Cmd+B、Cmd+L、Cmd+T、Cmd+逗号、Cmd+N、Cmd+Shift+N、Cmd+W、Cmd+K、Cmd+P、Cmd+Option+A。其余动作、用户覆盖、终端优先策略不在这个壳里。Cmd+K、Cmd+P 和浮动终端会被标成还没有界面。 |
| `ipc-daemon` IPC 与 daemon 桥 | 受限 | 帧是一行 JSON：`v`、`kind`、`id`、`name`、`args`。`name` 使用现有通道 `pty:write`、`pty:resize`、`worktrees:create`，以及尚未在 main 注册的 `nativeChat:send`。`src/main` 故意不听这些帧。 |
| `browser` 内置浏览器 | 受限 | 标签可以是 browser，中间只显示需要 WKWebView。没有扩展、密码、元素抓取。 |
| `notifications-deeplink` 通知与深链 | 受限 | 没有 `orca://`，没有通知中心，没有从 Finder 打开文件。 |
| `ssh-wsl` SSH、WSL 与远程执行 | 受限 | 帧可以带 `worktreeId`。这个进程不连 SSH 或 WSL，也不把断线当成进程退出。 |
| `plugins` 插件与扩展页 | 受限 | Electron 的 webview、扩展进程和插件 iframe 没有对应的 Loom 画面。 |
| `storage` 本地配置存储 | 近似 | 演示读 `fixtures/desktop-snapshot.json`。没有 profile Store、IndexedDB 或快捷键覆盖文件。 |

## 架构和性能

Electron 桌面是主进程加 Chromium 渲染进程。这个壳是一个 AppKit 进程，画面编译成 Loom 的二进制文档，用 Core Animation 层画出来。标题栏和红绿灯不再靠渲染进程里的透明区域点击。

还没有在 macOS 上量过内存和启动时间。可以预期少掉的是 Chromium 渲染进程和它的 GPU 进程。PTY、agent CLI、浏览器一旦接上，那些进程仍在，内存收益就只剩「壳不再是 Chromium」。启动路径是 `swift build` 出来的 `orca-loom`，不是 Electron 的 asar。

当前阻塞：

- 壳层 Swift 测试和 `shell.loom` 的编译已经在 Linux 上通过。窗口、`loomc test` 和截图还没有，因为这里没有 AppKit。
- main 进程没有桥，所以发送、创建工作树、终端输入都停在帧里。
- 终端、浏览器、插件、通知、深链、远程执行都还没有原生视图。

## 在 macOS 上验收

```sh
node native/loom/scripts/check-loom-contract.mjs

cd native/loom
swift test
cd check && swift run -c release orca-loom-check ../Documents/shell.loom

cd host
swift build -c release

# 在 TelegramMessenger/Loom 里先 swift build -c release --product loomc
loomc check /path/to/orca/native/loom/Documents
loomc test /path/to/orca/native/loom/Documents/shell.loom --trust app
loomc shot /path/to/orca/native/loom/Documents/shell.loom /tmp/orca-loom-shell.png --dark
loomc shot /path/to/orca/native/loom/Documents/shell.loom /tmp/orca-loom-shell-light.png

/path/to/orca/native/loom/scripts/macos-run.sh
```

把 `/tmp/orca-loom-shell.png` 和同一套快照下的 Electron 窗口（1280×800、暗色、侧栏 280、右侧栏 280）并排看。脚本也可以加 `--socket /tmp/orca-loom.sock`。对端按行读 JSON，需要回终端输出时发 `kind: event`、`name: pty:data`、`args.data`。

Loom 依赖钉在 `807243a9130147713cc12ff1c9c9e2dcf3e2a189`。

## 要补到像素级 1:1 时做这些

1. 跑通上面的 `swift test`、`loomc check`、`loomc test`，并保存暗色和亮色截图。
2. 用同一窗口尺寸截 Electron，逐项对标题栏、侧栏、卡片圆角、状态栏 24pt、标签条 32pt。
3. 在 macOS 上确认红绿灯 superview 是否翻转，把 x=16、y=12 调到和 `setWindowButtonPosition` 一致。
4. 加一个可选的 main 进程适配器，把帧转成已有的 `pty:*`、`worktrees:*`、`git:*`、`fs:*` 处理函数。默认 Electron 入口仍然不加载它。
5. `nativeChat:send` 要接到真正的会话发送，而不是只在本地追加一行。
6. 终端改成 Loom 的 hosted view，喂 `native/orca-terminal-host` 的字节，而不是纯文本列表。
7. 浏览器标签用 WKWebView。扩展和访客预加载另算，不在第一轮。
8. 侧栏宽度拖拽使用和 Electron 相同的 220–500 与右侧 320pt 保留。
9. 读 profile 里的主题、侧栏宽度、快捷键覆盖。写回要和现有 Store 同一份数据。
10. 快捷键覆盖、终端优先策略，以及 definitions 里其余动作。
11. 工作树创建向导、看板、睡眠工作树、agent 提问和未读。
12. 通知、`orca://`、Finder 打开文件。
13. 每条帧带上执行宿主 id。SSH 和 WSL 仍由执行宿主处理。
14. 插件决定去留：继续用 Electron 画插件，或给不受信任的 Loom 文档单独开一个 trust 更低的画面。
