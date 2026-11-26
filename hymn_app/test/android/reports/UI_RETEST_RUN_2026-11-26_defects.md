# Android UI 动作测试报告（2026-11-26）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**lite** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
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
| A04 | 「启动时显示本手册」为开 | 自动弹出用户手册；内容为 **9 节朴素说明**（无「Android 版没有…」类对比） | OK | [A04.png](../../_shots/android/A04.png)<br>断言全部通过（可见章节 9） |
| A05 | 杀进程后重启 | 恢复上次曲目 / 配色 / 字号档 / 歌词字号（`lyricScale`）/ 抽屉状态 | OK | [A05.png](../../_shots/android/A05.png)<br>断言全部通过（picker=True） |

### C. 左抽屉三 Tab（lite）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| C02 | 点击第 2 首 | **浏览切换**（标题/歌词/节数更新），**不弹「无音频文件」** | OK | [C02.png](../../_shots/android/C02.png)<br>断言全部通过 |
| C06 | 选择诗歌后 | 左抽屉自动收起 | OK | [C06.png](../../_shots/android/C06.png)<br>断言全部通过 |

### O. 返回栈与系统交互

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| O01 | 搜索页按返回 | 回到主界面（保留定位） | OK | [O01.png](../../_shots/android/O01.png)<br>断言全部通过 |
| O07 | 旋屏（竖↔横） | 布局切换，当前诗歌/节数/播放状态不丢 | OK | [O07.png](../../_shots/android/O07.png)<br>断言全部通过（第 2 / 4 节） |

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

