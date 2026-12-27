# 【EchoHymn · 修复轮：piano 轮 4 条缺陷 + 脚本增强 + 通知链复测】

> 用途：**本文件整份就是新会话提示词**（直接粘贴即可）；按「一次重建覆盖全部代码改动」拆 **2 个会话**：
> **会话 1 = 工单 1~4（代码修复，一次 APK 重建 + 一次重导验证）** → **会话 2 = 工单 5~6（工具增强 + full 变体包通知链复测）**
> → 之后 **会话 3 = vocal 轮**。
> 上下文入口：`docs/Android/STATE.md` → 本文件 → `hymn_app/test/android/reports/PIANO_UI_TEST_REPORT_2026-11-29.md` 的 §六。

## ■ 会话提示词（新会话开头照抄）

```text
【EchoHymn · piano 修复轮（一次会话只做 1~2 个工单）】

■ 会话开头（照抄执行）
1) 读 docs/Android/STATE.md（唯一续接入口）
2) 整读 docs/Android/UI_TEST_PROMPT_PIANO_FIX.md（本文件：工单 1~6 / 验收 / 收尾 / 硬约束）
3) 读 hymn_app/test/android/reports/PIANO_UI_TEST_REPORT_2026-11-29.md 的「§六 NG 明细」（NG-3~NG-7 的现象与根因）
4) git log --oneline -3 ; git status --short ; adb devices ; adb shell id ;
   adb shell wm size ; adb shell wm density

■ 门禁（任一不满足 → 停下报告，不要开工）
- git status --short 为空（脏树不得改代码/跑回归）
- HEAD ≥ e021539
- adb devices 有 device；adb shell id = uid=0(root)
- 视口 = 1080x2400 / 420（否则 adb shell wm size reset; adb shell wm density reset）

■ 本次会话范围（二选一，不要跨组）
- **会话 1 = 工单 1~4（代码修复）**：`packAllowed` 白名单 / 进度框 `pop()` / 播放条 `initialData` / 设置页文案
  → 一次 `flutter analyze`+`test` → **一次 lite x64 重建** → 清素材后重导 piano 2 包 + 2 个 scores → 逐条复测
  → **保留素材不复原（供会话 2 用），并在 STATE 里写明「设备当前为 piano 素材、下会话 B 组用」**
- **会话 2 = 工单 5~6（工具 + 通知链）**：`Get-Ui` 不看旧树 / `-CaseFile` / `A03` 补 `dumpsys` 断言
  → 用会话 1 留下的素材复跑假 NG 那 6 条 → 换 `AUDIO_VARIANT=full` 的 x64 包（`install -r` 保数据）验 A03/K04/O08
  → **本会话收尾时复原 lite**
- 会话 3 = vocal 轮（`vocal_ui_action_test_cases.md`），必须先确认工单 1 已修（vocal 包含 9 首鋼琴版替代）

■ 硬约束
- 零改 Windows 桌面行为；不新增依赖/权限
- 禁止改测试口径 / 放宽断言 / 只凭截图判 OK / 脏树跑回归
- 改了 Kotlin 必须重建 APK 并复验（先例 cdcead4：后台线程派发通道会崩）
- 改了 Dart：cd hymn_app; $env:PUB_CACHE='E:\EchoHymn\external\pub-cache'; flutter analyze（0）+ flutter test（全绿）
- 播放中 uiautomator dump 会失败（could not get idle state）→ 断言前先暂停播放
- 每条新 NG 记「编号 · P0/P1/P2 · 现象 · 截图 · 日志时间点（UTC = 主机 −8h）」，是否修由我决定

■ 收尾（缺一不算完成）
1) 复测工单对应条目并留证（截图 + 应用日志时间点）
2) 更新报告（§六 各条加「修复 + 复测」段或新开 …_fix.md）+ 用例「实际结果」列
3) 回写 STATE（阻塞表 4 行 → 状态；「下一步」改为 vocal 轮）
4) 会话日志 docs/sessions/<YYYY-MM>/<会话开始时间>.md
5) 提交「fix(android): …」→ git status 干净 → 核对 release/auto-release-summary.log
6) 复原 lite：删 files/Hymn_Downloads + files/pack_manifests → 冷启动应为 → lite
```

## 〇、本轮目标（用户已批准）

| 缺陷 | 级别 | 修法（已定向） |
| --- | --- | --- |
| **NG-4** 249 替代音源被「导入钢琴」规则丢弃 | P1 | **导入白名单对齐打包白名单**（`ANDROID_PLAN §1.4`） |
| **NG-3** 导入完成进度框永不关闭 | P1 | 用 `Navigator.pop()` 替代 `maybePop()`（保留 `PopScope` 防误返回） |
| **NG-5** 旋屏后播放条进度/总时长归零 | P2 | 播放条 `StreamBuilder` 用 `initialData:` 回读缓存值；换歌/失败时清零 |
| **NG-6** 设置页播放开关置灰 + 陈旧文案 | P2 | **方案 A（最小、诚实）**：文案改实态 + 去掉假开关 |
| 脚本 `Get-Ui` dump 失败读旧树 | 工具 | dump 前 `rm -f`、失败不 pull、超时记 N/A |
| 形态轮跑 `-CaseFile` | 工具 | 支持 `piano_ui_action_test_cases.md` 口径 |
| `A03` 漏检平台侧 media session | 测试口径 | 增补 `dumpsys media_session` 断言 |
| K04/K05/A03/O08 未验证 | 环境 | `AUDIO_VARIANT=full` 的 x64 包复测 |

## 一、门禁（任一不满足 → 停下报告）

```powershell
git status --short                  # 必须为空
git log --oneline -3                # HEAD ≥ 346286e
adb devices ; adb shell id          # device + uid=0(root)
adb shell wm size ; adb shell wm density   # 1080x2400 / 420（否则先 reset）
```

## 二、现状交接（别重复劳动）

- 设备：`com.echohymn.app.lite`（lite x64 包）+ **已复原 lite**（`files/Hymn_Downloads`、`pack_manifests` 已删）；
  `/sdcard/Download` 仍有 4 个 zip（`piano-0-237` / `piano-238-474` / `scores-0-237` / `scores-238-474`）
- 导入 4 包实测耗时：24 / 36 / 74 s（首个 49 s）；文件数曲线 237 → 711 → 1185 → 1421
- **播放中 `uiautomator dump` 必失败**（`ERROR: could not get idle state.`）→ 断言前先暂停播放
- 本轮结论：可判定 72 条 OK 65 / NG 2（K07 = NG-4、O07 = NG-5）/ N/A 5

## 三、工单 1［P1］导入白名单对齐打包白名单（NG-4）

**问题**：`packAllowed()` 对 `kind=piano` 只认「必須含 鋼琴版」，而钢琴包按白名单把 `249_人聲版.mp3` 也打进来了
→ 被当作规则外丢弃 → 第 249 首（piano 唯一替代音源）永远播不出。
**同类隐患**：`vocal-0-237` / `vocal-238-474` 内含 **9 首鋼琴版替代**（`103/107/178/255/268/274_b/308/386/387`），
`kind=vocal` 只认「人聲版 / 合唱」→ **vocal 轮会重演同一缺陷**，本轮一并修。

**改动**：`hymn_app/android/app/src/main/kotlin/com/echohymn/app/MainActivity.kt` 的 `packAllowed()`（L336~L353）

```text
name 编号提取：Regex("^([0-9]+(_b)?)_") 的第一组（274_b 不能丢 _b）
kind=piano  ：ext != png && (name 含「鋼琴版」 || (name 含「人聲版」 && 编号 == "249"))
kind=vocal  ：ext != png && (name 含「人聲版」 || name 含「合唱」 ||
                            (name 含「鋼琴版」 && 编号 in {103,107,178,255,268,274_b,308,386,387}))
kind=scores ：ext == png && (name 含「简谱」|| name 含「五线谱」)     # 不变
```

**不动构建产物**：`installer/output/android/*.zip` 与 `SHA256SUMS.txt` 保持原样（白名单本来就是这样打的）。

**验收（必须全绿）**

1. 重建 lite x64 包（`--flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=lite`）→ `adb install -r`
2. 清素材后重导 `piano-0-237` + `piano-238-474`（+ 两个 scores）：
   `piano-238-474` 必须变成 **导入 237 / 丢弃 0 / 失败 0**，文件数 1421 → **1422**
3. 冷启动 `钢琴=true / 人声=false / 扫描图=true → piano`；
   第 249 首：日志出现 `替代音频：第 249 首…` + 出声（不再有 `FileNotFoundException`）
4. 素材自检：`已校验 1422 / 正常 1422 / 缺失 0 / 损坏 0`
5. `adb logcat -d`：`FATAL EXCEPTION` 0（Kotlin 改动必须先验后台线程不崩）

## 四、工单 2［P1］导入完成进度框永久停留（NG-3）

**根因**：`lib/screens/settings_page.dart` `_PackProgressDialogState.initState`（L855~L862）在 `doneStream` 回调里调用
`Navigator.of(context).maybePop(result)`，而该弹窗包在 `PopScope(canPop: false)` 里 → `maybePop` 因
`popDisposition == doNotPop` 直接返回，**永不弹栈**（3/3 复现；日志与文件数均正常）。

**改法**：`maybePop(result)` → `Navigator.of(context).pop(result)`（`pop` 不受 `canPop` 限制，仍保留 `PopScope` 挡返回键）；
可顺手把 `if (!mounted) return;` 放在取 `Navigator` 之前。

**验收**：导入任一包 → 进度框**自动关闭** → 出现 SnackBar「导入完成 N 个」；不需要强杀；
再导入第二个包仍正常（连做 2 次）。

## 五、工单 3［P2］旋屏后播放条进度/总时长归零（NG-5）

**根因**：`lib/widgets/hymn_display.dart` `_buildProgress()`（L1532~L1572）用 `StreamBuilder` 订阅
`AudioService.positionStream` / `durationStream`（**broadcast 流，无重放**）；旋屏重建部件后没有最新值 → 显示 `0:00 / 0:00`，
直到下一次 position 事件才刷新（实际播放器位置未丢，续播能衔接 1:42）。

**改法**

1. `lib/services/audio_service.dart`：缓存 `Duration _lastPosition/_lastDuration`（在 `positionStream` / `durationStream` 的产出点同步更新），
   暴露 `Duration get currentPosition` / `currentDuration`；
2. `_buildProgress()` 的两个 `StreamBuilder` 加 `initialData: widget.audio.currentPosition / currentDuration`；
3. **换歌 / 加载失败时清零**：`playHymn()` 开头把缓存置 `Duration.zero`（顺带修「249 失败后残留上一首 2:00/2:24」的显示）。

**验收**：播放到 1:38 暂停 → 转横 → 转竖 → 播放条仍 `1:38 / 2:24`；再播从 1:38 衔接；
换歌后进度归零；`flutter analyze` 0 issue、`flutter test` 全绿。

## 六、工单 4［P2］设置页播放开关置灰 + 文案陈旧（NG-6，方案 A）

**位置**：`lib/screens/settings_page.dart` `_buildPlaybackSection()` L410~L421（`value: false, onChanged: null` 硬编码）。

**改法（最小、诚实，不新增依赖/权限）**

| 行 | 现状 | 改为 |
| --- | --- | --- |
| 后台播放 / 媒体通知 | 开关禁用 + 「试用版暂未开启（计划 M4 系统集成）」 | 只读一行：`播放时自动启用（前台服务 + 通知卡片）`，**去掉 Switch** |
| 屏幕常亮（歌词 / 谱面页） | 同上 | 只读一行：`播放时自动常亮`（`AudioContext.stayAwake` 已生效），**去掉 Switch** |

> 若用户后续要「真正可开关」，另立工单（需 `state.json` 持久化 + 平台实现），本轮不做。

**验收**：piano 形态设置页不再出现「试用版暂未开启」字样；lite 形态该分组本就隐藏（`if (kHasAudio)`）；
`flutter analyze` 0 issue + `flutter test` 全绿；Windows 桌面行为零改动（`settings_page.dart` 仅 mobile 使用）。

## 七、工单 5［工具］脚本三处增强（配合后续形态轮）

位置：`tools/android_ui_action_test.ps1`

1. **`Get-Ui` 不看旧树**（本轮 6 条假 NG 的根因）：
   `uiautomator dump` 前 `Adb shell rm -f <remote>`；dump 返回非 `UI hierchary dumped` 时**不得** `pull`
   （重试 3 次仍失败 → 抛错并让该用例记 `N/A`，理由「播放中语义树不可读」）；建议 dump 前自动 `input keyevent 127`（暂停）可选开关。
2. **形态轮口径**：`-CaseFile hymn_app\test\android\piano_ui_action_test_cases.md` 可直接跑；
   给 `piano/vocal/full` 各补一张 `NotApplicable` 表（piano：E01；vocal/full：E01、A01 视情况）；
   并把 `-Round piano` 编排项落成真实 `Case_*`（J01/J04/J05/J07/L02）。
3. **`Case_A03` 增补平台侧断言**：`dumpsys media_session` 中本包会话断言（lite 期望「无会话」，
   当前实测有空会话 `state=NONE` → 先把现态记为 NG，再定修法）。

**验收**：`-Cases A02,C02,C06,F01,F03,O07` 在 **piano 形态 + 播放中**跑出不产生「读数空/旧值」的假 NG；
`A03` 在 lite 形态给出「空会话」判定；脚本退出码与统计行正确。

## 八、工单 6［复测］通知链：用 full 变体 x64 包验 K04/K05/A03/O08

```powershell
cd hymn_app; $env:PUB_CACHE='E:\EchoHymn\external\pub-cache'
flutter build apk --release --flavor lite --target-platform android-x64 --dart-define=AUDIO_VARIANT=full
cd ..
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round lite -Package com.echohymn.app.lite `
  -Apk hymn_app\build\app\outputs\flutter-apk\app-lite-release.apk -Cases A03
```

- 期望：`main()` 的 `kHasAudio` 为 true → 请求 `POST_NOTIFICATIONS`、初始化 `audio_service`；
  `dumpsys media_session` 出现 `state=PLAYING(3)`；下拉通知栏可见 `EchoHymn 播放` 卡片（K04）；息屏 30 分钟不断音（O08）。
- 顺带核对：运行期形态仍是 **piano**（构建变体不再影响 UI），K08 版本栏仍为空。
- ⚠️ **不要**在建 full 变体包时导入 `vocal-*`（会变 full 形态，结论失效）。

## 九、收尾（缺一不算完成）

1. `flutter analyze` 0 issue + `flutter test` 全绿（改了 Dart）；改了 Kotlin → 重建 APK 并复验（先例：后台线程派发通道会崩）
2. 复测 6 条：NG-3（导入 2 次）/ NG-4（piano-238-474 丢弃 0 + 249 出声 + 自检缺失 0）/ NG-5（旋屏进度）/ NG-6（设置页文案）
3. 更新 `reports/PIANO_UI_TEST_REPORT_2026-11-29.md`（§六 各条加「修复 + 复测」段）或新开 `…_fix.md`
4. 回写 `docs/Android/STATE.md`（阻塞表 4 行 → 状态；「下一步」改为 vocal 轮）
5. 会话日志 `docs/sessions/<YYYY-MM>/<会话开始时间>.md`（含提问/思路/最终结果）
6. 提交（`fix(android): piano 轮 4 条缺陷…`）→ `git status` 干净 → 核对 `release/auto-release-summary.log`
7. 复原 lite（删 `files/Hymn_Downloads` + `pack_manifests` → 冷启动 `→ lite`）
   —— **例外：会话 1 保留 piano 素材给会话 2，由会话 2 收尾时复原**

## 十、硬约束

- 零改 Windows 桌面行为（改 `lib/` 公共文件前确认 mobile-only 或加平台守卫）
- 不新增依赖 / 权限；不改测试口径 / 不放宽断言 / 不凭截图判 OK / 脏树不跑回归
- 每条 NG 必须记「编号 · 级别 · 现象 · 截图 · 日志时间点（UTC = 主机 −8h）」，是否修由用户决定
