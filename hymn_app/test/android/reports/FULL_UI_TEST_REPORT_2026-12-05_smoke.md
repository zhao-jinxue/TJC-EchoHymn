# Android UI 动作测试报告（2026-12-05）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**full** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411.4x914.3dp
> 被测包：`com.echohymn.app.lite` v1.9.12 ｜ 截图目录：`_shots/android/`（2 张）
> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。

## 一、结论

- 共 **2** 条：**OK 2** ／ **NG 0** ／ N/A 0
- **本轮无 NG。**

## 二、OK / NG 明细

### J. 数据导入与完整性校验（形态轮）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| J07 | 6 包导完后重启 | **形态=`full`**：出现「钢琴 / 人声」双按钮；日志 `钢琴=true / 人声=true → full` | OK | [J07.png](../../_shots/android/J07.png)<br>断言全部通过（| 抽样 10 首：钢琴=true / 人声=true / 扫描图=true → full） |

### L. 形态差异（形态轮）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| L03 | full 形态总览 | 有播放条 + **「钢琴 / 人声」版本按钮**；可切音源；通知/媒体会话存在 | OK | [L03.png](../../_shots/android/L03.png)<br>断言全部通过（形态=full；411.4dp；标题=第 1 首《颂赞独一真神》） |

## 三、NG 现象详情

（无）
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

