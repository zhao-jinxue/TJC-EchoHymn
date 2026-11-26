# EchoHymn Android UI 复测用例（缺陷修复后）

> **用途**：2026-11-23 lite 轮查出 1×P0 + 4×P1（见 `reports/UI_TEST_REPORT_2026-11-23.md`、`docs/Android/STATE.md`）。
> 本文件是**修复后**的复测清单：① 缺陷逐条复测；② 关键路径回归抽查；③ **随机动作 soak**（枚举固定序列，可复现）。
>
> **前置**：被测 APK 与 `ui_action_test_cases.md` 同口径（lite 变体 x86_64 本地构建，或真机 arm64 安装包）；
> 设备已 `adb root`；每次复测从**干净安装**开始（`-Fresh`），结束后保留 `_shots/android/` 截图。
>
> **判定**：结果填 `OK / NG`；NG 记「P0/P1 · 现象 + 截图 + 日志时间点」；随机动作只以
> **崩溃 / RenderFlex overflow / 无法复位** 判负（BACK 退到后台属正常，仅记录）。
>
> **产物**：复测报告写 `reports/UI_RETEST_REPORT_<日期>.md`（与本目录的 lite 轮报告同层），截图 `_shots/android/retest_*.png`。

---

## 一、缺陷复测（必须全绿）

| 编号 | 对应缺陷 | 动作 | 预期结果 | 实际结果 | 状态 |
| --- | --- | --- | --- | --- | --- |
| R01 | A05（**P0**：state.json 被删） | 改主题暖阳金 + 字号大 + A+ 一次 + 展开左抽屉 → `force-stop` → 启动，**连续 10 次** | 每次启动后 `/data/data/<pkg>/files/state.json` 均存在；标题/配色/字号/`lyricScale`/抽屉保持 | | |
| R02 | A04（手册 8 节） | 设置→用户手册（或首启自动弹出） | 手册 **9 节**，且新增的第 4 节为「阅读与浏览」（口径已定：**补 1 节**，不改用例） | | |
| R03 | C02（抽屉不收起） | 打开「诗歌列表」→ 点第 2 首 | 标题切到第 2 首，**左抽屉自动收起**，无「无音频文件」 | | |
| R04 | C06（抽屉不收起） | 打开「诗歌列表」→ 点第 5 首 | 同上（第 5 首） | | |
| R05 | O01（搜索返回） | 🔍 打开搜索 → 按**一次**返回 | 回到主界面，当前诗歌/页码定位不变 | | |
| R06 | O07（旋屏丢节次） | 第 7 首翻到第 2 节 → 转横屏 → 转回竖屏 | 曲目与**节次（第 2 / N 节）**均保持 | | |
| R07 | 回归（P0 关联面） | 跑 `-Cases A01,A02,A03,F02,F06,M01,M02,M03` | 全 OK；M02（坏 state）不崩、M03（删 files）可自愈 | | |

**R01 执行建议**（脚本 + 手工混合，10 次循环）：

```powershell
1..10 | ForEach-Object {
  adb shell am force-stop com.echohymn.app.lite
  adb shell am start -n com.echohymn.app.lite/com.echohymn.app.MainActivity
  Start-Sleep 8
  adb shell "test -f /data/data/com.echohymn.app.lite/files/state.json && echo EXIST || echo MISSING"
  adb shell uiautomator dump /sdcard/u.xml | Out-Null
  # 记录标题 = 第 3 首 + 抽屉状态
}
```

---

## 二、关键路径回归抽查（原 43 条 OK 项，至少抽 15 条）

| 编号 | 抽查项 | 预期 | 实际结果 | 状态 |
| --- | --- | --- | --- | --- |
| G-A | A02 首屏结构 | 无模式行 / 无播放条 / 28dp 浏览条 | | |
| G-B | B01/B02 抽屉宽度与标题格式 | 84% 宽；`第 N 首《名称》` 无前缀 | | |
| G-C | B05 长标题省略号（320dp + 特大） | 单行 + 省略号 + 不溢出 | | |
| G-D | C01/C03 列表 474 首 / 分页 | 第 1/14 页；首末页按钮禁用 | | |
| G-E | C04 默认歌单两级 | 二级目录 + 返回箭头 | | |
| G-F | C05 歌单新建/改名/删除 | 弹窗正常、二次确认、即时刷新 | | |
| G-G | D01~D04 源考抽屉 | 92% 宽、三档字号递增、可滚动、遮罩关闭 | | |
| G-H | E01/E04 无曲谱 | 任何形态不出现「曲谱」 | | |
| G-I | F02/F03/F05 歌词排版 | 留白 ≤12%、翻页条 32dp、A± 生效 | | |
| G-J | F07 长句折行（349 首第 3 节） | 无横向溢出、按高度填满 | | |
| G-K | G01~G04 浏览条 | 28dp、切歌/循环/文字格式 | | |
| G-L | N01~N05 尺寸矩阵 | 5 视口 + 3 字号无 overflow | | |
| G-M | O02~O06 返回栈 | 设置/手册/抽屉返回正常、主界面返回退后台 | | |

---

## 三、随机动作复测（soak，固定种子可复现）

脚本内置随机动作模式（tap 70% / swipe 20% / back 10%，每 10 步做一次
「进程存活 + RenderFlex overflow + 前台焦点」检查并复位到主界面）：

```powershell
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Package com.echohymn.app.lite -RandomActions 200 -Seed 20261123
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Package com.echohymn.app.lite -RandomActions 300 -Seed 20261124
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Package com.echohymn.app.lite -RandomActions 300 -Seed 20261125
```

- 产物：`_shots/android/soak_<种子>_<时间戳>.md`（结论 + 失败项 + 完整动作序列）+ `soak_XXX.png`（每 50 步 1 张，最多 10 张）。
- 三个种子覆盖不同路径；**全部通过**才算本轮 soak 通过。
- 判定：出现 `进程消失` / `overflow>0` / `无法复位到主界面` 任一 → NG（记 P0/P1）。

### 3.1 枚举的随机动作序列（手工/半自动复现重点场景）

> 用于无法跑脚本的场合（如真机走查）；坐标按 411×914dp（1080×2400px / 420dpi）换算，
> 其他视口按比例缩放。每组执行后截图 `_shots/android/retest_<组号>.png`。

| 组 | 步骤（枚举） | 断言 |
| --- | --- | --- |
| S-A 主界面乱点 40 次 | 在 `x∈[0.1W,0.9W]`、`y∈[0.18H,0.82H]` 内随机点 40 次（间隔 0.4s） | 不崩溃；无 overflow；点完仍能回主界面 |
| S-B 抽屉/返回交替 20 次 | `≡` → 返回，重复 10 轮；`≡` → 点第 N 首（N 随机 1~30），重复 10 轮 | 抽屉开合正常；选歌后**自动收起**（R03/R04 语义）；曲目与列表高亮一致 |
| S-C 弹窗风暴 20 次 | `⋮`→设置→返回 ×5；`⋮`→诗歌源考→点遮罩 ×5；`⋮`→关于→返回 ×5；设置→手册→返回 ×5 | 每次都能关闭；不残留遮罩；返回栈不越级 |
| S-D 翻页/切歌交替 40 次 | 下一首 ×10、下一页 ×10、上一首 ×10、上一页 ×10（交替执行） | 第 1 首循环到最大编号（469）；节次不越界（1..N）；标题/节数/浏览条三处一致 |
| S-E 配色×字号矩阵 15 次 | 设置内 5 配色 × 3 字号逐一点选（每次返回再进） | 全界面即时换色/缩放；无 overflow；重启后保持（与 R01 联动） |
| S-F 旋屏抖动 10 次 | 竖→横→竖 ×5（`wm size 2400x1080/420` ↔ `reset`） | 曲目保留；节次保留（R06 语义）；无 overflow |
| S-G 后台/前台抖动 10 次 | Home → 最近任务 → 回应用 ×10（`keyevent 3` / `am start`） | 进程不被杀；曲目/节次/配色保持 |
| S-H 手势组合 20 次 | 歌词区左右滑动 ×8、上下滑动 ×4、双击 ×4、长按 ×4 | 左右滑切节；上下滑可滚动；双击不误触；长按无异常菜单 |
| S-I 极端尺寸抖动 9 次 | 320×640 / 360×800 / 411×914 依次切换（各 3 档字号） | 顶栏/翻页条不重叠；无 overflow（等价 N05） |

---

## 四、记录模板

```markdown
### R01 ［P0 复测］state.json 持久化
- 执行时间：YYYY-MM-DD HH:MM
- 步骤：……
- 结果：OK / NG
- 证据：`_shots/android/retest_R01_*.png` + 10 次 EXIST/MISSING 输出
- 备注：
```

## 五、通过标准（本轮复测出口）

1. **一、缺陷复测 R01~R07 全 OK**（R02 若决定改用例，需同步提交用例文档变更）；
2. 二、关键路径抽查 **0 退化**（≥15 条全 OK）；
3. 三、soak **S1/S2/S3 三个种子全通过**（无崩溃 / 无 overflow / 均可复位）；
4. 若出现新 NG：按 P0/P1 记入 `docs/Android/STATE.md`，不并入本轮“通过”。
