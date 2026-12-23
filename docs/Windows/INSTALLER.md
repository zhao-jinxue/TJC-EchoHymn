# 📦 EchoHymn 安装/卸载指南（Windows）

> 面向：普通用户（安装）与发布者（构建）。
> 分发形态（2026-09-05 起**双文件**）：`EchoHymn_Setup_v<版本>.exe`（v1.8.0 实测 **38.76 MB**，内嵌主程序）+ `EchoHymn_Data_v<版本>.7z`（v1.8.0 实测 **3039.70 MB**，外置加密诗歌素材）。**两个文件必须放在同一目录**再双击安装包。

---

## 一、用户安装流程（三步向导）

> **安装前**：请确认 `EchoHymn_Setup_v<版本>.exe` 与 `EchoHymn_Data_v<版本>.7z` 已在同一个文件夹内——素材文件缺失时，第一步环境检查会显示 ✘ 并给出指引，补齐后点「重新检测」即可。素材拆分后安装包仅约 38.8 MB（v1.8.0 实测 38.76 MB），双击后 UAC 授权弹窗基本即时出现（旧 3GB 单文件时代的 5~15 秒系统扫描空档已消除）。

1. **系统兼容性检查（首屏）**：自动检测 64 位系统、Windows 10+、Media Foundation（音频播放命脉，Win N/KN 版需先装"媒体功能包"）、**诗歌素材文件是否同目录就位**、磁盘空间（系统盘 ≥2GB 缓冲 / 安装盘 ≥ 素材 3GB + 程序 + 5GB 缓冲）、VC++ 运行库（随包内置无需安装）。全部 ✔ 才能继续；修复环境后可点「重新检测」。
2. **选择安装位置**：默认 `D:\Program Files\EchoHymn`；**无 D 盘或 D 盘剩余空间不足时自动回退 `C:\Program Files\EchoHymn`**，也可手动更改。
3. **誓言宣誓**：屏幕展示宣誓词（**只读展示，禁止复制/粘贴**），需照抄逐字输入。校验为"忽略空白 + 半角标点自动归一为全角"后的全文比对；输入有误会红字提示并停留在本页，**不会开始安装**。防旁路：展示框为静态文本（无右键菜单可复制）；输入框对**一切非键盘引发的内容变化**（右键粘贴、菜单删除/撤消、鼠标拖放）即时回滚并红字告警，仅逐字键入（含中文输入法）被接受。

安装过程分两段解密释放：先释放程序文件（秒级），再释放诗歌素材（约 3 GB，视磁盘速度需数分钟，页面显示百分比进度）。安装尾步：程序自动获得安装目录的 Users 修改权限（保障 `state.json` 与 `logs/` 可写）、创建开始菜单/桌面快捷方式，可选择立即启动。

### 升级安装

直接运行新版安装包即可：环境检查后选择同一目录，自动覆盖程序文件，**个人歌单数据库（`data/tjc_hymn.db`）、`state.json` 与日志自动保留**（安装前备份、解包后还原）。

> **2026-12-21 覆盖升级改造（用户要求：不用先卸载旧版，也不应出现升级后启动异常）**：
> `ExtractArchive` 只会覆盖同名条目，旧版本残留的程序文件（旧 `data\flutter_assets`、旧 dll、
> 已移除的资源）会与新版混在安装目录里 → 启动异常。现在安装前（`ssInstall`）先
> **清理安装目录里的程序文件**，只保留用户数据：
> `state.json`、`logs\`、`data\tjc_hymn.db`、`data\Hymn_Downloads\`、`data\pack_manifests\`、
> `unins000.exe/.dat`；随后再释放新载荷（`ssPostInstall`）并还原数据库。
> 效果 = **等价于「卸载旧版 + 安装新版」**，但个人歌单 / 设置 / 已解压素材一字不动、无需手工卸载。

> **2026-12-23 升级后数据库内容同步（修「新数据到不了老用户」）**：
> 覆盖升级时「备份旧库 → 解包新库 → 还原旧库」会让**出厂库被旧库整份覆盖** →
> 数据库侧的更新（新列 `audio_intros` / `chord_png_path`、按简谱 PDF 修正的标题、
> 改名后的素材路径…）对升级用户**静默失效**（老库 31 列，新库 32 列）。
> 现在：还原旧库**之前**先把刚解包的出厂库另存为 `data\tjc_hymn.release.db`；
> 应用启动（`SqliteRepository.open()` → `DesktopDbSync.tryApply()`）把出厂库的
> **内容表**（`tjc_hymn` / `hymn_category` / `jianpu_score` / `jianpu_row` / `jianpu_cell`）
> 整体覆盖进用户库，**`playlist_hymn`（个人歌单）一字不动**，成功后自删副本；
> 同步失败则保留副本、下次启动重试（以旧库继续工作，不阻塞启动）。
> 同步前还会把用户库整份留存为 `tjc_hymn.db.preSync.bak`。
> 全新安装 / Android（走 `DbBootstrap` 整库重拷 + 歌单快照）不受影响。

### 静默安装（管理员/批量部署）

```
EchoHymn_Setup_v1.8.0.exe /VERYSILENT /NORESTART /TASKS="desktopicon"
```

前提同样是 `EchoHymn_Data_v<版本>.7z` 与安装包同目录（素材缺失时环境检查阻断，静默模式直接失败退出）。静默模式跳过誓言交互页（属发布者/批量部署通道；环境检查仍生效）；日志参数 `/LOG=C:\eh_install.log` 便于远程排障。

### SmartScreen 提示

安装包未购买代码签名证书，首次运行可能提示「Windows 已保护你的电脑 → 更多信息 → 仍要运行」，属正常现象。

---

## 二、卸载

开始菜单 `EchoHymn · 聆听赞美诗 → 卸载 EchoHymn`，或控制面板"程序和功能"。
卸载会询问**是否保留个人数据**（个人歌单数据库 + state.json + 日志），默认建议保留；选「否」则彻底删除整个安装目录。

**软件正在运行时卸载**（含已最小化到系统托盘的情形）：卸载程序先弹中文提示，点「是」即**自动结束 `echo_hymn.exe`**（`taskkill /F /T`，含子进程）再清理安装目录；点「否」则**干净中止卸载**（不动任何文件、不删注册表项）。静默卸载（`/VERYSILENT`）不弹窗、直接结束进程。删除后还会**复核目录是否清空**：未清空则列出残留路径并提示手动删除，不会静默留下半截目录。

> 修复背景（2026-09-24）：`CloseApplications=yes` 只覆盖安装程序自身 `[Files]`/`[InstallDelete]` 条目（走 Windows Restart Manager），而本安装包的主程序与素材由 `ExtractArchive` 直接释放、卸载时由 `DelTree` 整树删除——运行中的实例会因 `echo_hymn.exe` 与进程工作目录被占用使删除**静默失败**，安装目录残留；而此时 `unins000.exe` 与注册表卸载项已被删除，用户再也无法通过「设置 → 应用」清理（只能手工删目录）。现由 `[Code]` 显式处理：互斥体 `EchoHymn_SingleInstanceMutex` + 窗口标题双通道检测，安装前（`PrepareToInstall`）与卸载前（`InitializeUninstall`）结束进程，删除失败时重试并报告残留。**注意：托盘隐藏的实例同样被检测到**（窗口隐藏但进程与外置单实例互斥体仍在）。

---

## 三、发布者：构建安装包

### 前置一次性准备

1. 安装 **Inno Setup 6**（`winget install JRSoftware.InnoSetup`，需管理员）
2. 安装 Python 依赖：`pip install py7zr`

### 构建命令

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File E:\EchoHymn\tools\build_installer.ps1
```

流程（全自动）：读 `hymn_app/pubspec.yaml` 版本号 → 取最新 `release/windows/echohymn_win_*` 为载荷源（**平台分层后**；旧布局 `release/echohymn_win_*` 仍兼容）→ 按 `installer/payload_manifest.txt`（数据库实际引用清单；`Hymn_Downloads` 内只收引用文件，数据库与 Flutter 运行时资产全收）组装**双暂存区**（`staging`＝主程序区、`staging_data`＝素材区）→ 分别生成 AES-256 加密 7z（主载荷内嵌安装包，素材载荷外置）→ **素材打包完整性校验**（防 `release` 拷贝竞态静默缺文件）→ ISCC 编译 → 输出 `installer/output/windows/` 下**双产物**：`EchoHymn_Setup_v<版本>.exe`（v1.9.12 实测 **68.7 MB**；v1.8.0 = 38.76 MB）+ `EchoHymn_Data_v<版本>.7z`（v1.9.12 实测 **2.97 GB**；v1.8.0 = 3039.70 MB）+ 两份 `.sha256` 校验文件。中文语言文件为**仓库固化的官方简体中文翻译**（`installer/ChineseSimplified.isl`，Inno 6.5.0+ 配套，维护者 Zhenghan Yang/Kira，源: jrsoftware.org/files/istrans/；2026-09-05 起替代原离线生成器方案——后者只译 57 键导致向导内置页中英混杂与占位符错误，已删除）。

> **2026-11-28 回归修复**：默认载荷目录与 `.iss` 的 `OutputDir` 原仍写 `release\` / `output`（平台分层前布局）→
> 前者会退化 stage 整棵 `release\`（实测 17.9 GB），后者产物落到 `installer/output/` 而非 `output/windows/`；
> 现已改为 `release/windows` + `output\windows`，并加「release 目录必须含 `data/`」防御。

> **2026-12-11 多数据包改造（当前形态）**：素材不再打成一个加密 7z，而是**6 个明文 zip 数据包**
> （与 Android 共用 `installer/output/android` 下的同一套产物）：
> `scores-all`（948）/ `piano-0-237` / `piano-238-474`（各 237）/ `vocal-part1` / `vocal-part2`（人声全量 658）/
> `chords-all`（**2026-12-21 新增**：和弦谱 **472 张**（每首 1 张；占 2 页的 8 首已**上下拼成一张**，
> 同 `317_简谱.png` 做法，App 端无翻页），去「試行本」水印 + 裁白边）。
> **2026-12-21 响度归一化**：全部可播放音频已按 EBU R128 归一化到 **−15 LUFS / 真峰值 ≤ −1 dBFS**
>（`tools/normalize_audio_loudness.py`，1199 个文件重编码；默认音量与网易云等主流播放器一致、
> 曲目间不再忽大忽小）。因音频重编码，piano / vocal 两包体积变大（~2.80 GB → ~3.9 GB 合计）。
> - 构建：`prepare_staging.py` 只组装**主程序区**（`data/Hymn_Downloads` 不进载荷）；`make_payload.py` 产出**不加密** 7z；
>   构建脚本把 5 个 zip 就位到 `installer/output/windows/`（同卷用硬链接，不额外占盘），`-DDataBytes` 按「5 包合计 × 2」注入。
> - 安装：`ssPostInstall` 把每个包复制到 `%LOCALAPPDATA%\EchoHymn\packs`，再用**系统 `tar.exe -xf`** 解压到
>   `%LOCALAPPDATA%\EchoHymn\data`（包内已含 `Hymn_Downloads/` 前缀），最后把包内 `ECHOHYMN-MANIFEST.json`
>   归档为 `data\pack_manifests\<包名>.json`（供软件「素材自检」）。**不用 Inno 的 `ExtractArchive` 解 zip**：
>   实测本机 is7zxa 只认 7z（`The archive format is unsupported`）。
> - 卸载：选「不保留个人数据」时连 `%LOCALAPPDATA%\EchoHymn` 一并清理；选保留则原样留给下次安装。
> - 分发：`EchoHymn_Setup_v<版本>.exe` + 5 个 zip + `SHA256SUMS.txt` 放在同一目录。
> - 软件侧入口：用户手册弹窗底部「数据导入」「素材自检」两个按钮（来源即 `packs` 目录）。
> - **已知边界（多用户机器）**：`PrivilegesRequired=admin` + `{localappdata}` ⇒ 素材解到**安装者**的
>   profile；同一账户安装并使用（家用单用户场景）无影响；管理员替别的账户安装时，别的账户需自己
>   「数据导入」（包里在 `packs` 目录，可手工复制）。

**增量重编译（只改了 `installer/echohymn.iss` 时，秒级）**：

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File E:\EchoHymn\tools\build_installer.ps1 -IssOnly
```

`-IssOnly` 复用既有 `installer/payload.7z` 与 `installer/output/windows/EchoHymn_Data_v<版本>.7z`，只重跑 ISCC 编译并重出两份 `.sha256`（素材包字节未变 → 其 SHA256 不变）；首次构建或角色数据变更必须走完整流程。另有 `-SkipStaging` / `-SkipPayload` 两个更细的增量开关。

### 素材清单再生成

当歌曲/音频数据更新后，运行 `python tools/scan_db_refs.py` 重新扫描数据库引用并生成 `installer/payload_manifest.txt`，再执行构建。

### 安全说明（能力边界）

载荷使用 AES-256 + **加密头**（文件名列表不可见，主载荷与外置素材载荷同一口令），密钥以 XOR 混淆内嵌于安装向导——足以阻止普通用户右键解压/解包工具提取内容；但安装包必须可被任何用户免密安装，故**不具备对抗专业逆向的强度**，属"抬高门槛"级防护。分发时安装包与素材包各自的 `.sha256` 校验值须一并提供。

### 载荷密码

定义在 `installer/make_payload.py`（`PASSWORD`）与 `installer/echohymn.iss`（`DecodeKey` 的混淆字节数组，二者必须同步）。更换密码：改 `make_payload.py`，再把新口令逐字符 XOR `0x5A` 的结果填入 iss 的 `Enc` 数组。
