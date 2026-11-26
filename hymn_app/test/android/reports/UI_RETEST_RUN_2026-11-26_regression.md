# Android UI 动作测试报告（2026-11-26）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**lite** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411.4x914.3dp
> 被测包：`com.echohymn.app.lite` v1.9.12 ｜ 截图目录：`_shots/android/`（8 张）
> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。

## 一、结论

- 共 **8** 条：**OK 8** ／ **NG 0** ／ N/A 0
- **本轮无 NG。**

## 二、OK / NG 明细

### A. 启动与首启（lite 无素材）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| A01 | 安装主体 APK 后首次启动 | 直接进入主界面（**不出现**「还没有导入诗歌数据」引导页） | OK | [A01.png](../../_shots/android/A01.png)<br>断言全部通过 |
| A02 | 观察首屏结构 | 顶栏（≡ / 第 1 首《名称》 / 🔍 / ⋮）+ **歌词区无诗歌名称** + 翻页条 + **28dp 浏览条**；**无模式行、无播放条** | OK | [A02.png](../../_shots/android/A02.png)<br>断言全部通过 |
| A03 | 首启通知权限 | **不弹**权限请求（lite 不初始化媒体会话） | OK | [A03.png](../../_shots/android/A03.png)<br>断言全部通过 |

### F. 歌词页

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| F02 | 默认字号（`lyricScale=1.0`） | 歌词上下留白 ≤ 约 10%，字号明显大于 13sp 时代 | OK | [F02.png](../../_shots/android/F02.png)<br>断言全部通过（上 6.5% / 下 1.6%） |
| F06 | 连续点 `A+` 两次后重启 | `state.json` 的 `lyricScale` 递增（如 1.30），重启保持 | OK | [F06.png](../../_shots/android/F06.png)<br>断言全部通过 |

### M. 持久化与容错

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| M01 | 改主题/字号/歌词字号/模式/锚点后重启 | 全部恢复 | OK | [M01.png](../../_shots/android/M01.png)<br>断言全部通过 |
| M02 | 故意写坏 `state.json` 后启动 | 回退默认状态，**不崩溃** | OK | [M02.png](../../_shots/android/M02.png)<br>断言全部通过 |
| M03 | 删除 `files/` 数据目录后启动 | 自动重装 DB + 样本素材（或按无素材形态进入） | OK | [M03.png](../../_shots/android/M03.png)<br>断言全部通过 |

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

