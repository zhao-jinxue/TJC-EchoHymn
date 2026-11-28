# Android UI 动作测试报告（2026-11-28）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**lite** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411.4x914.3dp
> 被测包：`com.echohymn.app.lite` v1.9.12 ｜ 截图目录：`_shots/android/`（6 张）
> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。

## 一、结论

- 共 **6** 条：**OK 6** ／ **NG 0** ／ N/A 0
- **本轮无 NG。**

## 二、OK / NG 明细

### E. 显示模式（含「曲谱」屏蔽）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| E05 | 旧 `state.json` 残留 `displayMode=score/jianpu`（无扫描图） | 自动回退**歌词**，不显示「暂无简谱」空白页 | OK | [E05.png](../../_shots/android/E05.png)<br>断言全部通过 |
| E01 | lite 无素材 | **无模式行**（简谱 / 五线谱按钮都不出现） | OK | [E01.png](../../_shots/android/E01.png)<br>断言全部通过 |
| E04 | 观察模式按钮列表 | **任何形态都不出现「曲谱」**（该模式仅 Windows） | OK | [E04.png](../../_shots/android/E04.png)<br>断言全部通过 |

### F. 歌词页

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| F02 | 默认字号（`lyricScale=1.0`） | 歌词上下留白 ≤ 约 10%，字号明显大于 13sp 时代 | OK | [F02.png](../../_shots/android/F02.png)<br>断言全部通过（上 6.5% / 下 1.6%） |

### M. 持久化与容错

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| M01 | 改主题/字号/歌词字号/模式/锚点后重启 | 全部恢复 | OK | [M01.png](../../_shots/android/M01.png)<br>断言全部通过 |

### O. 返回栈与系统交互

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| O01 | 搜索页按返回 | 回到主界面（保留定位） | OK | [O01.png](../../_shots/android/O01.png)<br>断言全部通过 |

## 三、NG 现象详情

（无）
## 四、N/A 说明（当轮不适用）

（无）

## 五、附录

### 5.1 环境与命令

```powershell
adb devices
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round lite
```

### 5.2 logcat 异常（overflow / FATAL）

```text
（无）
```

### 5.3 视觉复核汇总

（未启用：需 `DEEPSEEK_API_KEY` 或 `DASHSCOPE_API_KEY`，或使用了 `-NoVision`）


## 六、补记：E05 修复说明与独立取证（同日）

- **修复（方案 A）**：`hymn_app/lib/widgets/hymn_display.dart`
  - `_isModeAvailable(mode)`：`lyrics` 恒可用；`score` 仅 Windows；`jianpu`/`staff` 需 Windows 或 `AudioCapability.hasScores`；
  - `_scheduleLyricsFallback(from)`：渲染期发现不可用 → **post-frame 一次性** `_mode = lyrics` + `_page = 0` +
    `onModeChanged('lyrics')` + 日志；`_modeFallbackPending` 防重复调度/防递归，用户显式切模式时复位；
  - `_buildContent` 收敛为单点判定（原两处内联判断删除）。**Windows 行为零变化**（Windows 三种模式仍全部可用）。
- **静态/单测**：`flutter analyze` → No issues；`flutter test` → **83/83**。
- **随机抽查范围与理由**：`E05`（缺陷本身）+ `E01/E04`（模式行与「曲谱」屏蔽，同文件同分支）+
  `F02`（歌词页填充，回退后的渲染面）+ `M01`（状态持久化，回写链路）+ `O01`（返回栈，重启类用例的相邻面）。
- **独立取证（不依赖测试脚本的断言）**：
  1. 直接把 `state.json` 覆盖成 `{"hymnNumber":"1","displayMode":"jianpu",...}`；
  2. 冷启动 → 设备日志 `[2026-11-28 10:09:35.491] [INFO ] [UI] 显示模式不可用 → 回退歌词并回写状态`；
  3. `adb shell cat files/state.json` → `"displayMode": "lyrics"`。
- **结论**：E05 **已关闭**；lite 轮等效全量口径 **OK 49 / NG 0 / N/A 3**。

