# 📚 EchoHymn 文档总纲（docs 主索引）

> 本文件是 `docs/` 目录的**唯一主文档（总纲 + 索引）**，按平台归档全部开发文档。
> 整理定稿：2026-09-13（2026-09-24 增补软著材料归档规则；**2026-09-30 封版前校验**：Windows 索引补 `SCORE_SELFTEST.md`、版本口径由 v1.5.2 更正为 v1.8.0；**2026-10-03 增补 `CODE_REFERENCE.md` 代码说明文档**；**2026-10-11 增补 Android 重订计划（手机 / 平板双分支，手机优先）与立项初版归档索引**；**2026-10-12 版本口径更新为 v1.8.2（曲谱副歌有词修复 + 逐节规则按用户裁定收口）；2026-10-13 更新为 v1.8.4（单声部只留最上一行音符 + 记谱字号调至 0.50）**；**2026-10-17 会话档案改为按月归档 `sessions/YYYY-MM/`**）。规则：**Windows 开发归纳到 `Windows/`，
> Android 归纳到 `Android/`，鸿蒙归纳到 `OpenHarmony/`，苹果归纳到 `iOS/`；跨平台通用知识在 `knowledge/`；
> 软著（计算机软件著作权）材料——含其编辑工作区——**唯一归档到 `ruanzhu/`**（入口 `ruanzhu/README.md`，
> 禁止在仓库根或其他位置另建软著工作区）；会话档案在 `sessions/`（独立流程，不参与归档整理）**。

---

## 一、目录结构

```text
docs/
├── README.md                # 📍 本文件：文档总纲（目录索引 + 平台导航 + 附录：C++ 原生引擎）
├── Windows/                 # ✅ Windows 平台开发全套文档（主战场，v1.0~v1.8.4）
├── Android/                 # 🚧 Android 移植文档（2026-09-11 立项，阶段 0 已完成；含开发总结）
├── OpenHarmony/             # 📦 OpenHarmony 鸿蒙（占位，为后续开发做准备）
├── iOS/                     # 📦 苹果平台 iOS/macOS（占位，为后续开发做准备）
├── Album/                   # 🎵 专辑模块（2026-12-27 立项）：官网【專輯】源 —— 计划 / 状态 / 数据口径
├── knowledge/               # 🛠 跨平台通用知识（与具体平台无关）
├── ruanzhu/                 # 📜 软著申请材料**唯一归档位置**（入口 README.md；含 v<版本>/ 材料与 workspace/ 工作区）
└── sessions/                # 🗂 逐会话开发档案（.clinerules 强制流程，**按月归档** YYYY-MM/）
```

## 二、各平台文档导航

### Windows（`Windows/`）

| 文档 | 用途 |
| --- | --- |
| [SESSION_SUMMARY.md](Windows/SESSION_SUMMARY.md) | 📋 **Windows 主线 + 跨平台工程史**开发总结（新会话续接**必读**）：完整里程碑、技术栈、逐会话决策、遗留任务（Android 侧记录见 `docs/Android/SESSION_SUMMARY.md`） |
| [UI_CONFIRMATION.md](Windows/UI_CONFIRMATION.md) | ✅ UI 还原确认单（最终定稿 **v1.8.4**），验收基准 |
| [UI_DESIGN_TEMPLATE.md](Windows/UI_DESIGN_TEMPLATE.md) | 🎨 UI 设计规范（组件/交互/主题/间距），迭代与人工验收基准 |
| [SCORE_SELFTEST.md](Windows/SCORE_SELFTEST.md) | 🔬 简谱谱面自测方案（APK CSV 网格管线）：数据流、L0~L3 自测层级、基线口径、变更流程 |
| [CODE_REFERENCE.md](Windows/CODE_REFERENCE.md) | 🧩 **代码说明文档（接口 / 类 / 函数）**：C ABI · MethodChannel · SQLite 契约、类与关键函数契约、入参安全审查（SEC 风险表）、Mermaid 时序图与调用图 |
| [theme_preview.html](Windows/theme_preview.html) | 🎨 五套配色交互式效果图预览（与实机像素一致） |
| [DEPLOY.md](Windows/DEPLOY.md) | 🚚 绿色目录打包与跨机迁移（Windows） |
| [INSTALLER.md](Windows/INSTALLER.md) | 📦 安装/卸载指南（用户三步向导 + 发布者构建双产物安装包） |
| [RELEASE_RULES.md](Windows/RELEASE_RULES.md) | 📐 安装包发布规范 18 条 + 发布前验证基线 |
| [BUGFIX_REPORT_2026-09-05.md](Windows/BUGFIX_REPORT_2026-09-05.md) | 🩺 全局诊断修复报告（P0 零发现 / P1×1 / P2×4，回滚检查点 tag） |
| [INSTALL_VISUAL_STUDIO.md](Windows/INSTALL_VISUAL_STUDIO.md) | 🛠 VS 2022「C++ 桌面开发」安装步骤（Windows 构建前置） |
| [INSTALL_CMAKE.md](Windows/INSTALL_CMAKE.md) | 🛠 CMake 安装步骤（Windows 构建前置） |
| [RECOMMENDED_TOOLS.md](Windows/RECOMMENDED_TOOLS.md) | 🛠 推荐开发工具清单 |

### Android（`Android/`）

| 文档 | 用途 |
| --- | --- |
| [SESSION_SUMMARY.md](Android/SESSION_SUMMARY.md) | 📋 **Android 开发总结**（里程碑 / 决策 / 教训）：阶段 0 环境留档、计划演进、进度与待办 |
| [STATE.md](Android/STATE.md) | 📍 **开发状态（唯一续接入口，≤40 行）**：当前阶段 / 下一工单 / 阻塞 / 验收命令 —— **每会话先读、离开前更新** |
| [IMPLEMENTATION_PLAN.md](Android/IMPLEMENTATION_PLAN.md) | 🧭 **实施计划（按阶段执行）**：阶段→工单（WP）拆解 + 每工单验收标准与自检命令 + **会话轮换 / 压缩恢复协议** + 资料分层与不读清单 |
| [UI_CONFIRMATION_ANDROID.md](Android/UI_CONFIRMATION_ANDROID.md) | ✅ **Android UI 确认单 v1.0**（像素级验收基准）：13 个界面稿 + 平板草图；令牌/五态/导航/深色/缩放等规则见计划 §3.0、§3.9~§3.11 |
| [ANDROID_PLAN.md](Android/ANDROID_PLAN.md) | 🚧 **Android 开发计划（规则与结果）**：系统基线（API 36 五项硬要求）· 四变体（全量/钢琴/人声/无音频）· 设计基础与 16 张规则/设计稿索引 · **曲谱按小节分页 §3.14** · 46 项任务（A~F）· 代码管理 · 模拟测试 · 软件发布 · 风险 R1~R15 · 里程碑 M0~M7 · 数据治理 · 安全合规 · 运维闭环 · 需求基线 |
| ~~ANDROID_PLAN_2026-09-11_初版.md~~ | 已删除（阶段 0 全流程并入 `ANDROID_PLAN.md` 附录 A；需要时从 git 历史取回） |

### 专辑模块（`Album/`，2026-12-27 立项）

官网 **【專輯】** 模块（`sacredmusic.tjc.org.tw/album`）的第二内容源：与【讚美詩】（474 首）**完全独立**，
共用 `data/tjc_hymn.db` 与 `data/Hymn_Downloads/`，但表结构（`album` / `album_track` / `album_playlist`）、
目录命名（`A01_…`）、打包 kind（`album`）与自检数字各自独立。

| 文档 | 用途 |
| --- | --- |
| [Album/STATE.md](Album/STATE.md) | 📍 **专辑模块续接入口**（≤40 行）：当前阶段 / 下一工单 / 阻塞 / 验收命令 |
| [Album/ALBUM_PLAN.md](Album/ALBUM_PLAN.md) | 🧭 规则与工单：阶段 P0~P7、每工单范围与验收、风险 R1~R7、禁读清单、会话提示词模板 |
| [Album/DATA_SPEC.md](Album/DATA_SPEC.md) | 📐 **唯一口径表**：官网 API / 三张表 DDL / 目录与命名 / 打包与自检数字 / **决策点 D1~D5（待裁定）** |
| [Album/README.md](Album/README.md) | 🎵 模块索引与现状（17 专辑 / 258 曲 / 235 音频） |

### OpenHarmony 鸿蒙（`OpenHarmony/`，占位）

| 文档 | 用途 |
| --- | --- |
| [README.md](OpenHarmony/README.md) | 📦 占位说明：接入前提（OpenHarmony Flutter SDK、插件支持校验） |

### 苹果平台（`iOS/`，占位）

| 文档 | 用途 |
| --- | --- |
| [README.md](iOS/README.md) | 📦 占位说明：iOS/macOS 接入前提与已知适配点 |

### 跨平台知识（`knowledge/`）

| 文档 | 用途 |
| --- | --- |
| [CLINE_CONTEXT_MINIMIZE.md](knowledge/CLINE_CONTEXT_MINIMIZE.md) | 🛠 Cline 新会话上下文最小化策略（规则分层、按需读取、会话日志机制） |
| [PROJECT_LAYOUT.md](knowledge/PROJECT_LAYOUT.md) | 🗂 **项目目录职责与平台边界**（2026-10-24）：`installer` / `release` / `hymn_app` 三处目录职责、产物流向（commit → windows+android 双平台对齐；tag → installer）、`lib/platform/` 平台能力落点与两种分派机制、鸿蒙预留 —— **改目录结构前必读** |
| [TJC_APK_JIANPU_RENDER.md](knowledge/TJC_APK_JIANPU_RENDER.md) | 🔍 第三方 TJC 赞美诗 Android APK 逆向复原：简谱/歌词/五线谱三视图渲染机制、CSV 网格「同列=同拍点」同步模型、符号字典（含 `E`=延长记号的判定链）、对 EchoHymn 曲谱渲染的对照与借鉴 |
| [BLUETOOTH_AUDIO_ROUTE.md](knowledge/BLUETOOTH_AUDIO_ROUTE.md) | 🔵 **蓝牙输出设备断开 → 自动暂停**（2026-12-25）：实现清单 / 通道契约 `echo_hymn/audio_route` / **Windows 与 Android 踩坑清单**（Android 17 新增 BLE 类型 33-35、becoming-noisy 时序、applicationContext、播放中轮询兜底、模拟器与 adb 测试坑）——**动蓝牙相关功能前必读** |

### 软著材料（`ruanzhu/`，**唯一归档位置**）

| 文档 | 用途 |
| --- | --- |
| [ruanzhu/README.md](ruanzhu/README.md) | 📜 **软著材料总入口**：目录结构、现行/历史版本材料索引、生成器与迁移工具、流程文档、迁移记录；**归档规则：软著材料只进 `docs/ruanzhu/`，禁止另建工作区** |
| `ruanzhu/v<版本>/` | 逐版本递交材料（现行 **v1.8.0**：源程序 11002 行/221 页、说明书 11 章；v1.7.4 历史留档） |
| `ruanzhu/workspace/` | 软著编辑工作区（V1.5 期留档：01~05 流程文档、`progress_state.json`、当期 `output/` 与 `tools_clean/`） |

> 生成/迁移工具：`tools/make_ruanzhu_source.py`、`tools/make_ruanzhu_manual.py`、`tools/migrate_ruanzhu_docs.py`（版本随 `pubspec.yaml` 单源）。

### 会话档案（`sessions/`，独立流程）

逐会话的提问 / 解决思路 / 最终结果留档，由 `.clinerules`「会话日志强制流程」驱动写入，
规范见 [sessions/README.md](sessions/README.md)（含月份索引），模板见 [sessions/_template.md](sessions/_template.md)。
**本目录不属于平台归档范围；2026-10-17 起按月归档**（`sessions/YYYY-MM/YYYY-MM-DD_HH-MM-SS.md`，
月份取会话开始时间的年月）：当前有 `2026-08/`（23 篇）、`2026-09/`（14 篇）、`2026-10/`（6 篇）。

---

## 三、新会话续接入口

1. 读 [Windows/SESSION_SUMMARY.md](Windows/SESSION_SUMMARY.md)（开发总结）——按需全文或关键章节
2. 读 [Windows/UI_CONFIRMATION.md](Windows/UI_CONFIRMATION.md) 的「最终设计定稿」章节
3. `git log --oneline -15` 查看提交历史

> **续接 Android 开发**时改读 [Android/SESSION_SUMMARY.md](Android/SESSION_SUMMARY.md) + [Android/ANDROID_PLAN.md](Android/ANDROID_PLAN.md)。
> **续接专辑模块**（2026-12-27 立项）时改读 [Album/STATE.md](Album/STATE.md)（唯一入口）+ [Album/ALBUM_PLAN.md](Album/ALBUM_PLAN.md)
> 的当前阶段一节 + [Album/DATA_SPEC.md](Album/DATA_SPEC.md) 的相关小节（**决策点 D1~D5 未裁定前不得开工对应阶段**）。

---

## 附录：C++ 原生引擎构建指南（hymn_engine）

> 本附录即原 `docs/README.native.md`（2026-09-13 并入本文档并更名）。
> ⚠️ **现状说明（2026-08-21）**：当前 Flutter 侧**已不再通过 `dart:ffi` 调用** `hymn_engine.dll`。
> 简繁转换已改为**纯 Dart 查表**（`lib/data/chinese_convert_map.dart`），搜索/排序全部在 Dart 层完成。
> `hymn_app/native/` 为**可选的历史组件**，保留源码与原生单元测试，如需恢复 FFI 调用可参考下文。

### 目录结构

```text
hymn_app/native/
├── CMakeLists.txt              # CMake 构建脚本
├── hymn_engine/
│   ├── hymn_engine.h           # C++ 引擎头文件（HymnEngine 类）
│   ├── hymn_engine.cpp         # 引擎实现（含轻量 JSON 解析器，无第三方依赖）
│   ├── hymn_engine_capi.h      # C ABI 头文件（供 dart:ffi 调用）
│   └── hymn_engine_capi.cpp    # C ABI 实现
└── test/
    └── test_main.cpp           # 原生单元测试
```

### 依赖

- **CMake** ≥ 3.14
- **C++17 编译器**：
  - Windows：Visual Studio Build Tools（MSVC）
  - Linux：gcc / clang
  - macOS：Xcode Command Line Tools

### 构建（Windows 示例）

```bash
# 在 hymn_app/native 目录执行
cd hymn_app/native

# 1) 配置
cmake -S . -B build

# 2) 构建动态库
cmake --build build --config Release

# 3) 构建并运行原生单元测试
cmake -S . -B build -DHYMN_ENGINE_BUILD_TESTS=ON
cmake --build build --config Release --target hymn_engine_test
./build/Release/hymn_engine_test.exe
```

构建产物：

| 平台 | 输出 |
| --- | --- |
| Windows | `build/Release/hymn_engine.dll` |
| Linux | `build/libhymn_engine.so` |
| macOS | `build/libhymn_engine.dylib` |

### 在 Flutter 中使用（如果恢复 FFI）

> 当前 Dart 侧**没有引用** `hymn_engine`（`lib/` 下无 `hymn_engine` / `HymnEngine` / `nativeLib` 符号）。
> 若未来恢复，需按以下方式接入：

1. 在 `lib/services/` 下新增 FFI 绑定文件，用 `DynamicLibrary.open` 加载动态库
2. `HymnEngineNative.load()` 自动按平台查找动态库；找不到时抛出提示
3. 手动指定路径（推荐开发阶段）：

```dart
// 直接传入构建产物路径
final engine = HymnEngineNative.load('native/build/Release/hymn_engine.dll');
```

### 架构说明（历史设计）

```text
┌─────────────────────────────┐
│  Flutter / Dart（UI 层）      │
│  lib/main.dart               │
│  lib/screens/ (界面)          │
│  lib/widgets/ (组件)          │
├─────────────────────────────┤
│  lib/services/               │
│  SqliteRepository            │  ← 直接查 SQLite，不经过原生引擎
│  AudioService (audioplayers) │
├─────────────────────────────┤
│  native/ (C++ 引擎，可选)     │
│  hymn_engine_capi.h/cpp      │  ← C ABI 接口
│  hymn_engine.h/cpp           │  ← 核心逻辑
└─────────────────────────────┘
```

### 扩展指引（恢复时）

新增 C++ 能力时：

1. 在 `hymn_engine.h` / `.cpp` 中添加实现；
2. 在 `hymn_engine_capi.h` / `.cpp` 中导出 C ABI 函数；
3. 在 Dart 侧声明 `lookupFunction` 签名；
4. 在服务中调用。

> ⚠️ 修改 C ABI 签名后，Dart 侧必须同步更新，否则会导致运行时 `ArgumentError`。

### 当前替代方案（纯 Dart）

| 原 C++ 能力 | 当前实现 |
| --- | --- |
| JSON 解析 | Dart `jsonDecode`（`sqlite_repository.dart`） |
| 简繁转换 | 纯 Dart 查表（`chinese_convert_map.dart`，繁→简 1052 / 简→繁 1025） |
| 搜索排序 | Dart `where` / 前缀匹配（`hymn_list_panel.dart` 搜索定位） |

> 纯 Dart 方案无原生依赖、不阻塞 UI、跨平台稳定，是当前首选。
