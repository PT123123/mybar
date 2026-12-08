# mybar — 自用的 WinRust topbar

来源：[Lemxy/WinRust](https://github.com/Lemxy/WinRust)（`MIT OR Apache-2.0`），基于 `main` 的 `c46def6`。`upstream/` 是随仓库一起提交的源码副本（含本次改动；为了独立成库，上游自己的 `.git` 历史已剥离），`bin/topbar.exe` 是在本机构建的产物，可直接运行；不需要管理员权限，也不会替换 shell，只在 explorer.exe 之上接管任务栏。

## 已验证

- 能在非管理员权限下运行：隐藏 Windows 任务栏、保留其工作区、注册自己的 `Shell_TrayWnd` 接管托盘、时钟和窗口按钮。
- 退出（右键任务栏 → 关闭任务栏，或 `tools\stop-topbar.ps1`）后 Windows 任务栏恢复。
- 进程崩溃/被强杀后可用 `bin\topbar.exe --restore` 把任务栏和工作区还原。

### 内存（2026-12-09，本机 2560×1440，空闲 8 秒后采 6 秒）

| 进程 | 工作集 | 私有内存 | 6 秒 CPU |
|---|---|---|---|
| explorer.exe（原任务栏/外壳） | 398.5 MB | 406.7 MB | — |
| topbar.exe（本构建，默认设置） | **42.4 MB** | **8.5 MB** | 0.0000 s |

结论：工作集约原来的 **1/9**，私有内存约 **1/48**，空闲 CPU 为 0——满足“不比原来的高”。
说明：工作集包含与系统共享的 DLL 页，私有内存更适合做占用对比；上游 README 的 46 MB 是 `topbar + rust-explorer + rs-shell + reshell` 四个进程的口径。数值会随图标缓存、托盘图标数量波动，但量级不变。

注意口径：这里比较的是“topbar 进程 vs explorer 进程”。当前是非管理员 **overlay** 模式：explorer.exe 仍在运行（桌面图标、开始菜单等），topbar 只取代它的任务栏，所以**系统总占用 = explorer + topbar**，会比只用 explorer 多出 topbar 的这部分。若要让系统总内存真的低于原来的外壳，需要按上游的完整安装方式用 `rs-shell` + `rust-explorer` 取代 explorer（需要管理员、替换 shell，风险和代价都更大），那不是当前这套“单 exe 覆盖”的做法。

## 使用

```powershell
# 启动（也可直接双击 bin\topbar.exe）
powershell -ExecutionPolicy Bypass -File tools\start-topbar.ps1

# 停止（把 Windows 任务栏还回来）
powershell -ExecutionPolicy Bypass -File tools\stop-topbar.ps1

# 开机自启（写 HKCU\...\Run，仅当前用户；不会立刻启动）
powershell -ExecutionPolicy Bypass -File tools\set-autostart.ps1
powershell -ExecutionPolicy Bypass -File tools\set-autostart.ps1 -Remove
```

设置：右键栏的空白处 → **任务栏设置**（或齿轮）。左侧分区依次是主题与颜色、已保存的外观、位置与大小、任务栏按钮、窗口与通知、语言、重置。所有更改立即生效。

## just 命令

项目根目录的 `justfile` 把常用操作收在一起（`just` 已在 PATH）：

| 命令 | 作用 |
|---|---|
| `just build` | 编译 release，同步到 `bin\topbar.exe` |
| `just test` | `cargo test -p topbar -p winrust-common` |
| `just run` | 构建并启动栏（会隐藏 Windows 任务栏） |
| `just stop` | 停止栏并恢复 Windows 任务栏 |
| `just deploy` | **patch 版本 +1 → 编译 → 部署到 `C:\workshop\mybar-<version>`** |
| `just deploy-current` | 不推进版本，用当前版本重新部署（覆盖同版本目录） |
| `just bump` | 只推进 patch 版本号 |
| `just measure` | 复测内存并恢复任务栏 |
| `just clean` | `cargo clean` |

`just deploy` 的目录命名沿用 workshop 里其他项目的格式（`Flowtary-1.3.49`、`aura-1.2.60` 这种）：`C:\workshop\mybar-0.1.2`。每次 deploy 先把 `upstream/plugins/topbar/Cargo.toml` 的 patch 位 +1（因此 `Cargo.lock` 会跟着更新），目录里的 `topbar.exe` 与版本号对应；同时复制 `LICENSE-MIT` / `LICENSE-APACHE`。因为版本目录每次都是新的，正在运行的旧 bar 不会被覆盖。

## Win 键接管

topbar 用一个低级键盘钩子（独立高优先级线程）接管 Win 键；单独按 Win 不再打开 Windows 开始菜单，而是打开 topbar 自己的开始菜单。相关快捷键：

| 按键 | 行为 |
|---|---|
| 单独 Win | topbar 开始菜单 |
| Win+1..9 | 栏上第 N 个应用按钮 |
| Win+R | 运行框（有 rs-launcher 时用它的历史/补全，否则 Windows 运行框） |
| Win+S | 搜索（有 rs-launcher 时） |
| Win+V | 剪贴板历史（无 explorer 时用内置） |
| Win+X | 电源用户菜单 |
| Win+Space | 切换输入法 |
| Win+Shift+S / PrtSc | 区域截图（由设置决定） |
| **Win+D** | 显示桌面（本次并入 topbar，原先由 ReShell 提供） |
| **Win+E** | 文件管理器（本次并入；有 rust-explorer 时用它，否则 explorer.exe） |
| **Win+I** | Windows 设置（本次并入） |
| **Win+Ctrl+1..3** | 切到桌面 1..3（本次并入） |
| **Win+`** | 上一个桌面（本次并入） |
| Alt+Tab | topbar 自带的切换器（支持方向键/回车/Esc、可选预览） |

新增动作都带自动重复保护，并沿用上游的“E8 伪按键”技巧，避免松 Win 时 Windows 再弹开始菜单。若同时运行 ReShell，它也有同类钩子；谁先接到谁处理，行为一致。现在只跑 topbar 也不缺 `Win+D/E/I` 和桌面切换。

## 大小

设置 → **位置与大小**：

- **任务栏**：小 / 正常 / 大 / 特大 = 34 / 40 / 48 / 56 逻辑像素（100% DPI；侧边栏宽度 54 / 60 / 68 / 76）。
- **图标**（应用）：50–100%，默认 60%。
- **托盘图标**：75 / 100 / 125 / 150%，默认 100%——本次新增的独立开关，以前托盘图标跟随应用图标；100% 即 16 逻辑像素，150% 即 24 逻辑像素，槽位不变。
- **文字**：85 / 100 / 110 / 125%。
- 另有位置（底/顶/左/右）、自动隐藏及隐藏延迟。

持久化位置 `%ProgramData%\WinRust\`：`bar-size.txt`、`icon-size.txt`、`tray-icon-size.txt`、`style.txt`、`themes.txt` 等。删除对应文件即回到默认值。

## 本次对上游的改动

| 文件 | 改动 |
|---|---|
| `common/src/style.rs` | 新增 `tray_icon_size()` / `set_tray_icon_size()`（独立持久化，50–150%）；`bar_size` 增加第 4 档“特大”；重置时托盘图标回到 100%。 |
| `plugins/topbar/src/main.rs` | 新增 `tray_sc()`；水平栏、垂直栏的托盘图标改用它；栏高数组支持 4 档。 |
| `plugins/topbar/src/second.rs` | 副屏任务栏的托盘图标同样使用 `tray_sc()`。 |
| `plugins/topbar/src/settings.rs` | 新增“托盘图标”设置行；任务栏高度 4 档。 |
| `plugins/topbar/src/run.rs` | 新增 Win+D / Win+E / Win+I、Win+Ctrl+1..3、Win+` 的处理（含自动重复保护）。 |

未改动上游的托盘宿主、AppBar/工作区、窗口按钮、主题等功能。

## 重新构建

要求 Rust 1.98+（`edition 2024`）：

```powershell
just build          # 只构建到 bin\
just deploy         # 推进 patch 版本并部署到 C:\workshop\mybar-<version>
```

等价的底层命令：

```powershell
cd upstream
cargo build --release -p topbar
copy target\release\topbar.exe ..\bin\topbar.exe
```

`tools\measure-topbar.ps1` 可复测内存；`tools\capture-bar.ps1` 会用“特大栏 + 100% 应用图标 + 150% 托盘图标”启动并截取栏区域，便于检查布局，结束后自动还原设置并关闭。

## 卸载 / 回退

1. `tools\stop-topbar.ps1`
2. `tools\set-autostart.ps1 -Remove`
3. 删除本目录即可。`%ProgramData%\WinRust\` 下的设置文件可按需一并删除。

如果栏异常消失但 Windows 任务栏没回来：运行 `bin\topbar.exe --restore`。
