# Android UI 动作测试报告（2026-12-03）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**vocal** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411.4x914.3dp
> 被测包：`com.echohymn.app.lite` v1.9.12 ｜ 截图目录：`_shots/android/`（3 张）
> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。

## 一、结论

- 共 **3** 条：**OK 3** ／ **NG 0** ／ N/A 0
- **本轮无 NG。**

## 二、OK / NG 明细

### A. 启动与首启（lite 无素材）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| A03 | 首启/首播通知权限 | **应弹出**通知权限请求；拒绝后前台播放正常、无通知卡片 | OK | [A03.png](../../_shots/android/A03.png)<br>断言全部通过（形态=vocal；会话=True/state=PLAYING；通知=1；权限=True） |

### J. 数据导入与完整性校验（形态轮）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| J04 | 导入后免重启 | 模式行/播放条/标题语义即时刷新 | OK | [J04.png](../../_shots/android/J04.png)<br>断言全部通过（刷新日志 7 行；能力=vocal） |

### M. 持久化与容错

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| M01 | 改主题/字号/歌词字号/模式/锚点后重启 | 全部恢复 | OK | [M01.png](../../_shots/android/M01.png)<br>断言全部通过 |

## 三、NG 现象详情

（无）
## 四、N/A 说明（当轮不适用）

（无）

## 五、附录

### 5.1 环境与命令

```powershell
adb devices
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round vocal
```

### 5.2 logcat 异常（overflow / FATAL）

```text
（无）
```

### 5.3 视觉复核汇总

（未启用：需 `DEEPSEEK_API_KEY` 或 `DASHSCOPE_API_KEY`，或使用了 `-NoVision`）

