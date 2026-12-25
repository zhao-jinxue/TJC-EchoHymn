# 📐 EchoHymn 发布规则（19 条 · 定稿 2026-09，2026-12-25 追加第 19 条）

> 本文件是 EchoHymn Windows 安装包的**发布规范基线**：第 1~8 条源自产品需求，第 9~19 条为专业发布者视角审核补全。
> 每次制作/修订安装包时逐条核对；修订本文件须经与安装包工程（`installer/`）同步验证。
> 配套文档：`docs/Windows/INSTALLER.md`（操作手册）；构建入口：`tools/build_installer.ps1`。

---

## 一、基础需求（1~8）

| # | 规则 | 实现载体 / 说明 |
| --- | --- | --- |
| 1 | **仅限 Windows 平台分发** | `installer/echohymn.iss`（Inno Setup 6，x64 安装模式）；Android/鸿蒙另行规划，不使用本安装包工程 |
| 2 | **必须获取管理员权限** | `[Setup] PrivilegesRequired=admin`，双击安装自动弹 UAC 提权，用于写 Program Files、注册表与目录授权 |
| 3 | **向导首页为系统兼容性检查** | 自定义页"第一步 · 系统兼容性检查"（欢迎页已禁用，检查页即首屏）；存在 ✘ 项时禁用"下一步"，修复后可点「重新检测」 |
| 4 | **第二页选择安装位置** | 内置目录选择页，默认 `D:\Program Files\EchoHymn`；**D 盘不存在或剩余 <8GB 自动回退 `C:\Program Files\EchoHymn`**，允许用户改路径；程序全部内容复制至该目录 |
| 5 | **第三页誓言宣誓（宗教仪式关卡）** | 自定义页展示**祷告版**宣誓词（`OATH_TEXT` 常量）；展示框为**静态文本**（无右键菜单，杜绝复制源头）；输入框拦截 复制/粘贴/全选/撤消（Ctrl+C/V/X/Z/A、Shift+Insert），并对**一切非键盘引发的内容变化**（右键菜单粘贴/删除/撤消、拖放）经 OnChange 守卫即时回滚+红字告警（中文输入法走键事件通道不受影响）；校验=去空白+半角标点归一全角后全文比对；**失败红字提示且不开始安装**。定位：敬畏感仪式，非安全机制（拍照抄写不可防） |
| 6 | **压缩使安装包尽量小** | **主体/素材双载荷拆分（2026-09-05）**：安装包仅内嵌主程序载荷（7z LZMA2 solid preset 1；v1.8.0 实测 `payload.7z` **36.7 MB** → `EchoHymn_Setup_v1.8.0.exe` **38.76 MB**）；诗歌素材 `Hymn_Downloads`（约 3 GB，媒体不可再压取物理下限）打包为**外置加密数据文件** `EchoHymn_Data_v<版本>.7z`（v1.8.0 实测 **3039.70 MB**）单独分发，安装向导检测其必须在安装包同级目录，缺失则环境检查 ✘ 阻断；打包清单过滤无引用素材（`payload_manifest.txt`，由 `tools/scan_db_refs.py` 生成）；外壳 ISCC `Comp=none`（加密数据不再压） |
| 7 | **加密使安装包不可被轻易破解** | 主载荷与外置素材载荷均为 **AES-256 + 加密头**（文件清单不可见，同一口令），密钥 XOR 混淆内嵌于向导代码（`DecodeKey`），拦截右键解压/解包工具。**能力边界**：安装包必须可被任何用户免密安装，故不宣称"不可破解"，定位为抬高门槛级防护 |
| 8 | **提供可独立执行的卸载程序** | `unins000.exe` + 开始菜单"卸载 EchoHymn"+ 控制面板入口；卸载弹窗询问是否保留个人数据（歌单库 `tjc_hymn.db`/`state.json`/日志），**默认保留**，静默卸载=保留 |

## 二、发布者补全规则（9~19）

| # | 规则 | 实现载体 / 说明 |
| --- | --- | --- |
| 9 | **代码签名策略明示** | 首期不签名（无证书预算），SmartScreen「未知发布者」的处理指引写入 `docs/Windows/INSTALLER.md`；后续购 OV 证书则在构建脚本追加 SignTool。**历史代价与现状**：3GB 未签名单文件时代双击后有 5~15 秒系统安全扫描空档（Defender 全文件扫描+SmartScreen 哈希信誉查询）；2026-09-05 素材拆分后安装包仅约 38.8 MB（v1.8.0 实测 38.76 MB），空档基本消除，签名收益降为消除「未知发布者」提示与批量部署信任链 |
| 10 | **兼容性检查项完整定义** | ① 64 位 Windows；② Windows 10 及以上；③ Media Foundation 可用（`{sys}\mfplat.dll`，N/KN 版须装媒体功能包，音频命脉）；④ **外置素材文件就位**（`EchoHymn_Data_v<版本>.7z` 与安装包同目录，缺失 ✘ 阻断并指引）；⑤ 磁盘空间（系统盘 ≥2GB 缓冲；安装盘 ≥ 素材+程序+5GB 缓冲，两值均编译期注入真实字节数）；⑥ VC++ 运行库随包内置说明；⑦ 旧版本检测提示（升级路径） |
| 11 | **升级安装保留用户数据** | 安装前备份 `{app}\data\tjc_hymn.db` → 解包 → 还原（个人歌单不丢）；`state.json`/`logs/` 不在载荷内天然保留；AppId 固定 GUID 保证同产品覆盖升级 |
| 12 | **安装目录授权普通用户可写** | `[Run] icacls {app} /grant *S-1-5-32-545:(OI)(CI)M /T`——应用便携设计将 `state.json`/`logs/` 写在 exe 同级，Program Files 下不授权则状态保存 100% 失败（分发后致命项） |
| 13 | **快捷方式体系完备** | 开始菜单组（启动 + 卸载）+ 桌面快捷方式（可选勾选）+ 图标与应用 exe 同源（`app_icon.ico` 构建时自动复制） |
| 14 | **支持静默安装与安装日志** | `/SILENT` `/VERYSILENT` `/NORESTART` `/DIR=` `/TASKS=` `/LOG=`；静默属发布者/批量部署通道：**跳过誓言交互校验，环境检查仍生效**（规则 5 的唯一豁免通道，须知情使用） |
| 15 | **版本号单源注入** | `hymn_app/pubspec.yaml` `version` → 构建脚本解析 → ISCC `/DAppVersion` → 安装包文件名/产品版本/注册表 DisplayVersion；禁止手工散落维护版本号（2026-09 曾发生 pubspec 落后两个大版本）；**递增与取值规则见第 19 条**（`tools/next_version.ps1`） |
| 16 | **发布附 SHA256 校验值** | 构建自动产出 `EchoHymn_Setup_v<版本>.exe.sha256` 与 `EchoHymn_Data_v<版本>.7z.sha256` 两份；对外分发时必须连同校验值一并提供（用户可验证下载完整性，防篡改/防损坏） |
| 17 | **失败处理与回滚** | 解包异常捕获 → 明确报错并中止安装（提示核对 SHA256）；**运行中实例的占用必须由 `[Code]` 显式处理**（2026-09-24 修复）：`CloseApplications=yes` 只覆盖安装程序自身 `[Files]`/`[InstallDelete]`（Windows Restart Manager），主程序/素材由 `ExtractArchive` 释放、卸载由 `DelTree` 整树删除，均不在其感知范围——安装前 `PrepareToInstall`、卸载前 `InitializeUninstall` 双通道检测（互斥体 `EchoHymn_SingleInstanceMutex` + 窗口标题）→ 中文提示确认后 `taskkill /F /T` 结束进程（含托盘隐藏实例；静默模式免交互直结束）；卸载删除后**复核目录并报告残留**（绝不静默留下半截目录：否则 `unins000.exe` 与注册表项已删，用户无从再卸）。**不采用 `AppMutex`**：其官方交互允许「确定继续」，仍会留残留。磁盘满等 IO 错误由向导原生报错弹窗承载 |
| 18 | **构建全程脚本化、可重复** | `tools/build_installer.ps1` 一键完成（版本→release 定位→语言文件→双暂存区 staging/staging_data→主/素材双加密载荷→ISCC 编译→双 SHA256），支持 `-SkipStaging/-SkipPayload` 增量与 **`-IssOnly`**（仅重编译安装程序：复用既有主载荷 + `output/` 素材载荷，改 `.iss` 后秒级迭代）；安装包**不并入** post-commit 自动发布（素材压缩耗时长，保持手动触发）；构建产物（payload.7z/EchoHymn_Data_v*.7z/staging//staging_data//output/）一律 .gitignore 排除 |
| 19 | **版本号 / tag 递增规则（0~10 逐级进位，2026-12-25 追加）** | tag 为三段号 `v<A>.<B>.<C>`，**第 2、3 位只能在 0~10 之间**（含 10 为上限）；递增 C+1，C 已 =10 → C=0 且 B+1，B 已 =10 → B=0 且 A+1（`2.0.10 → 2.1.0`、`2.10.10 → 3.0.0`）；**禁止 11 及以上**（`v2.0.11` 非法）。`pubspec version: A.B.C+build` 与 tag 同号、`+build` 每次发版 +1；配对 tag `v<X>` + `android-v<X>-phone` 指向同一 commit。工具 `tools/next_version.ps1`（默认打印下一个版本 / `-Check` 校验当前 pubspec / `-Apply` 写回并同步 app_version / `-SelfTest` 内置用例自测）。历史 tag 不改写，规则只对后续生效（v2.0.10 之后 → **v2.1.0**） |

---

## 三、验证基线（发布前必过清单）

1. 静默装到非默认目录 → 文件数/目录结构与 staging+staging_data 之和一致（含 `tjc_hymn.db`、`flutter_assets`、`icudtl.dat`、`Hymn_Downloads`）；
2. **普通（非提权）权限启动程序**，确认 `state.json` 与 `logs/` 成功写入（规则 12 终极证明）；
3. 静默卸载 → 程序文件全清、个人数据保留、注册表项自清；**并且：程序运行中（含托盘隐藏）卸载同样必须清干净**——
   已脚本化为 `tools/verify_installer.ps1`（`-Baseline <修复前安装包>` 可跑 A/B 对照）。2026-09-24 实测基线（本机 D 盘测试目录，静默装 → 拉起程序 → 运行中静默卸）：
   | 阶段 | 结果 | 证据 |
   | --- | --- | --- |
   | A 修复前 | **残留 5 个程序文件**（bug 复现） | 卸载后进程仍在（实例数 1）；残留 `echo_hymn.exe`、`flutter_windows.dll`、`msvcp140.dll`、`sqlite3.dll`、`vcruntime140*.dll`、`audioplayers_windows_plugin.dll`、`sqlite3_flutter_libs_plugin.dll`（合计 13 条目），耗时 135 s |
   | B 修复后 | **程序文件零残留**（仅按设计保留个人数据） | 卸载后进程被结束（实例数 0）；`echo_hymn.exe`/`unins000.exe`/`data\app.so`/`flutter_windows.dll`/`flutter_assets` 均不存在，仅剩 `data\tjc_hymn.db`、`state.json`、`logs\`，耗时 77 s |
4. 三页向导人工走查：环境 ✘ 阻断 / 素材文件缺失 ✘ 阻断与指引 / 誓言错字拦截与不可复制（含右键粘贴回滚） / 无 D 盘回退；
5. `release/auto-release.log` 核对（提交触发）+ 安装包与素材包两份 `.sha256` 留档。

## 四、维护提示

- 素材（歌曲/音频/谱图）更新后：先 `python tools/scan_db_refs.py` 再生成 `installer/payload_manifest.txt`，后构建（规则 6 的数据侧保障）。
- 更换载荷密码：改 `installer/make_payload.py` 的 `PASSWORD`，并将新口令逐字符 XOR `0x5A` 的结果同步填入 `echohymn.iss` 的 `DecodeKey`（主载荷与外置素材载荷共用同一密钥，两处必须一致）。
- 修订宣誓词：仅改 `echohymn.iss` 的 `OATH_TEXT` 常量（校验归一化逻辑随之生效），修改属规则 5 变更，需重新走查誓言页。
- **分发形态（2026-09-05 起）**：`EchoHymn_Setup_v<版本>.exe`（v1.8.5 实测 38.77 MiB = 40,650,409 B，仅内嵌主程序）+ `EchoHymn_Data_v<版本>.7z`（v1.8.5 实测 3043.05 MiB = 3,190,873,500 B 外置素材）两文件必须置于用户电脑同一目录后双击安装包；素材不再入包使 UAC 前系统扫描空档从 ~10 秒降至 1 秒内。（历史实测：v1.8.2 = 38.77 MB / 3042.85 MB；v1.8.1 = 38.77 MB / 3042.85 MB；v1.8.0 = 38.76 MB / 3039.70 MB）
