# Android UI 动作测试报告（2026-12-01）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**piano** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411.4x914.3dp
> 被测包：`com.echohymn.app.lite` v1.9.12 ｜ 截图目录：`_shots/android/`（1 张）
> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。

## 一、结论

- 共 **1** 条：**OK 0** ／ **NG 1** ／ N/A 0
- NG 清单（按严重度）：

| 编号 | 严重度 | 现象 | 截图 |
| --- | --- | --- | --- |
| A03 | P1 | 媒体会话状态 = PLAYING（实测 PAUSED）；通知栏存在本包播放通知（NotificationRecord 命中 0）（形态=piano；会话=True/state=PAUSED；通知=0；权限=True） | [A03.png](../../_shots/android/A03.png) |

## 二、OK / NG 明细

### A. 启动与首启（lite 无素材）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| A03 | 首启/首次播放的通知权限 | **本版期望**：弹出通知权限请求（有音频形态初始化媒体会话）；拒绝后前台播放仍正常、仅无通知卡片 | NG | [A03.png](../../_shots/android/A03.png)<br>**NG**：媒体会话状态 = PLAYING（实测 PAUSED）；通知栏存在本包播放通知（NotificationRecord 命中 0）（形态=piano；会话=True/state=PAUSED；通知=0；权限=True） |

## 三、NG 现象详情

### A03［P1］首启/首次播放的通知权限

- 预期：**本版期望**：弹出通知权限请求（有音频形态初始化媒体会话）；拒绝后前台播放仍正常、仅无通知卡片
- 实测：媒体会话状态 = PLAYING（实测 PAUSED）；通知栏存在本包播放通知（NotificationRecord 命中 0）（形态=piano；会话=True/state=PAUSED；通知=0；权限=True）
- 截图：[A03.png](../../_shots/android/A03.png)

## 四、N/A 说明（当轮不适用）

（无）

## 五、附录

### 5.1 环境与命令

```powershell
adb devices
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round piano
```

### 5.2 logcat 异常（overflow / FATAL）

```text
（无）
```

### 5.3 视觉复核汇总

（未启用：需 `DEEPSEEK_API_KEY` 或 `DASHSCOPE_API_KEY`，或使用了 `-NoVision`）

