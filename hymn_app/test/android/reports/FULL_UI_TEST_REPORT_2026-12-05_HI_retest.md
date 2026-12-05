# Android UI 动作测试报告（2026-12-06）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**full** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411.4x914.3dp
> 被测包：`com.echohymn.app.lite` v1.9.12 ｜ 截图目录：`_shots/android/`（1 张）
> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。

## 一、结论

- 共 **5** 条：**OK 1** ／ **NG 0** ／ N/A 4
- **本轮无 NG。**

## 二、OK / NG 明细

### H. 搜索页

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| H04 | 点击结果 | 切歌并播放（保持版本偏好） | OK | [H04.png](../../_shots/android/H04.png)<br>断言全部通过（第 249 首《灵洗各人》（形态 full）） |

### I. 设置页

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| I01 | 配色 5 套逐一点选 | 全界面即时换色（含抽屉 / 播放条 / 版本按钮） | N/A | 播放中语义树不可读（uiautomator dump 连续失败）→ 先暂停播放再重跑 |
| I03 | 数据导入三按钮 | 三入口均可用（本版三类素材都要导入） | N/A | 播放中语义树不可读（uiautomator dump 连续失败）→ 先暂停播放再重跑 |
| I06 | 「关于」 | 显示版本号（1.9.12）与形态信息 | N/A | 播放中语义树不可读（uiautomator dump 连续失败）→ 先暂停播放再重跑 |
| I07 | 返回 | 回到主界面，设置即时生效且已持久化 | N/A | 播放中语义树不可读（uiautomator dump 连续失败）→ 先暂停播放再重跑 |

## 三、NG 现象详情

（无）
## 四、N/A 说明（当轮不适用）

| 编号 | 动作组合 | 原因 |
| --- | --- | --- |
| I01 | 配色 5 套逐一点选 | 播放中语义树不可读（uiautomator dump 连续失败）→ 先暂停播放再重跑 |
| I03 | 数据导入三按钮 | 播放中语义树不可读（uiautomator dump 连续失败）→ 先暂停播放再重跑 |
| I06 | 「关于」 | 播放中语义树不可读（uiautomator dump 连续失败）→ 先暂停播放再重跑 |
| I07 | 返回 | 播放中语义树不可读（uiautomator dump 连续失败）→ 先暂停播放再重跑 |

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

