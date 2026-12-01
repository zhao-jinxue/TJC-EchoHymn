# Android UI 动作测试报告（2026-12-01）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**piano** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411.4x914.3dp
> 被测包：`com.echohymn.app.lite` v1.9.12 ｜ 截图目录：`_shots/android/`（6 张）
> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。

## 一、结论

- 共 **6** 条：**OK 6** ／ **NG 0** ／ N/A 0
- **本轮无 NG。**

## 二、OK / NG 明细

### A. 启动与首启（lite 无素材）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| A02 | 导入 piano(+scores) 后重启 | **本版期望**：顶部 56dp 顶栏 + 模式行（「歌词」，有扫描图时含「简谱/五线谱」）+ 歌词区 + **播放条**；**无 28dp 浏览条**；版本栏**左组为空** | OK | [A02.png](../../_shots/android/A02.png)<br>断言全部通过 |

### C. 左抽屉三 Tab（lite）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| C02 | 点击第 2 首 | **本版期望**：切歌 **并开始播放**（进度从 0:00 前进）；不弹「无音频文件」 | OK | [C02.png](../../_shots/android/C02.png)<br>断言全部通过 |
| C06 | 选择诗歌后 | 左抽屉**自动收起** | OK | [C06.png](../../_shots/android/C06.png)<br>断言全部通过 |

### F. 歌词页

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| F01 | 歌词区顶部 | **不显示诗歌名称**（只有歌词行） | OK | [F01.png](../../_shots/android/F01.png)<br>断言全部通过 |
| F03 | 翻页条 | 「＜ 第 N / M 节 ＞」紧凑（32dp 热区），不遮挡歌词 | OK | [F03.png](../../_shots/android/F03.png)<br>断言全部通过 |

### O. 返回栈与系统交互

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| O07 | 旋屏（竖↔横） | 布局切换；当前诗歌/节数/**播放状态与进度**不丢 | OK | [O07.png](../../_shots/android/O07.png)<br>断言全部通过（第 2 / 4 节） |

## 三、NG 现象详情

（无）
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

