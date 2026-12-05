# Android UI 动作测试报告（2026-12-05）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**full** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411.4x914.3dp
> 被测包：`com.echohymn.app.lite` v1.9.12 ｜ 截图目录：`_shots/android/`（1 张）
> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。

## 一、结论

- 共 **1** 条：**OK 0** ／ **NG 1** ／ N/A 0
- NG 清单（按严重度）：

| 编号 | 严重度 | 现象 | 截图 |
| --- | --- | --- | --- |
| J01 | P1 | 文件数增量 = 导入 − 丢弃（1422 → 1656，增量 234；期望 237；重导同名包时为 0）（vocal-0-237.zip → 导入 237 / 丢弃 0 / 失败 0；文件 1422 → 1656） | [J01.png](../../_shots/android/J01.png) |

## 二、OK / NG 明细

### J. 数据导入与完整性校验（形态轮）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| J01 | 逐包导入 6 个 zip | 每包：「导入 N 个（已逐文件校验）」；总耗时记录 | NG | [J01.png](../../_shots/android/J01.png)<br>**NG**：文件数增量 = 导入 − 丢弃（1422 → 1656，增量 234；期望 237；重导同名包时为 0）（vocal-0-237.zip → 导入 237 / 丢弃 0 / 失败 0；文件 1422 → 1656） |

## 三、NG 现象详情

### J01［P1］逐包导入 6 个 zip

- 预期：每包：「导入 N 个（已逐文件校验）」；总耗时记录
- 实测：文件数增量 = 导入 − 丢弃（1422 → 1656，增量 234；期望 237；重导同名包时为 0）（vocal-0-237.zip → 导入 237 / 丢弃 0 / 失败 0；文件 1422 → 1656）
- 截图：[J01.png](../../_shots/android/J01.png)

## 四、N/A 说明（当轮不适用）

（无）

## 五、附录

### 5.1 环境与命令

```powershell
adb devices
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round full
```

### 5.2 logcat 异常（overflow / FATAL）

```text
（无）
```

### 5.3 视觉复核汇总

（未启用：需 `DEEPSEEK_API_KEY` 或 `DASHSCOPE_API_KEY`，或使用了 `-NoVision`）

