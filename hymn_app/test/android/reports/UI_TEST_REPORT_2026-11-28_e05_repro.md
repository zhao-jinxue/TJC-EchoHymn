# Android UI 动作测试报告（2026-11-28）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**lite** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411.4x914.3dp
> 被测包：`com.echohymn.app.lite` v1.9.12 ｜ 截图目录：`_shots/android/`（1 张）
> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。

## 一、结论

- 共 **1** 条：**OK 0** ／ **NG 1** ／ N/A 0
- NG 清单（按严重度）：

| 编号 | 严重度 | 现象 | 截图 |
| --- | --- | --- | --- |
| E05 | P1 | state.json displayMode 已回退：jianpu | [E05.png](../../_shots/android/E05.png) |

## 二、OK / NG 明细

### E. 显示模式（含「曲谱」屏蔽）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| E05 | 旧 `state.json` 残留 `displayMode=score/jianpu`（无扫描图） | 自动回退**歌词**，不显示「暂无简谱」空白页 | NG | [E05.png](../../_shots/android/E05.png)<br>**NG**：state.json displayMode 已回退：jianpu |

## 三、NG 现象详情

### E05［P1］旧 `state.json` 残留 `displayMode=score/jianpu`（无扫描图）

- 预期：自动回退**歌词**，不显示「暂无简谱」空白页
- 实测：state.json displayMode 已回退：jianpu
- 截图：[E05.png](../../_shots/android/E05.png)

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

