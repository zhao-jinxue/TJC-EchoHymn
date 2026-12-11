# Android UI 动作测试报告（2026-12-11）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**lite** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411.4x914.3dp
> 被测包：`com.echohymn.app.lite` v1.9.18 ｜ 截图目录：`_shots/android/`（1 张）
> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。

## 一、结论

- 共 **1** 条：**OK 1** ／ **NG 0** ／ N/A 0
- **本轮无 NG。**

## 二、OK / NG 明细

### J. 数据导入与完整性校验（形态轮）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| J01 | 导入 `scores-all.zip` | 单一「数据导入」→ 进度对话框 → 结果「**扫描图**导入完成：N 个（已逐文件校验）」（类别自动识别）；**选择器支持多选**（一次多个包 → 逐个导入，结果按合计回报、类别拼接如「扫描图 / 钢琴音频」，标题显示「共 N 个」、进度显示「第 i / N 个包」） | OK | [J01.png](../../_shots/android/J01.png)<br>断言全部通过（vocal-part1.zip → 导入 402 / 丢弃 0 / 失败 0；文件 0 → 402） |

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

