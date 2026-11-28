# Android UI 动作测试报告（2026-11-28）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**lite** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411.4x914.3dp
> 被测包：`com.echohymn.app.lite` v1.9.12 ｜ 截图目录：`_shots/android/`（3 张）
> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。

## 一、结论

- 共 **3** 条：**OK 3** ／ **NG 0** ／ N/A 0
- **本轮无 NG。**

## 二、OK / NG 明细

### H. 搜索页

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| H06 | 点「✕」清空 | 保持当前定位与列表位置 | OK | [H06.png](../../_shots/android/H06.png)<br>断言全部通过（全屏搜索页：清空 → 占位态（无内嵌列表可恢复），定位不重置） |

### I. 设置页

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| I04 | 点「素材自检」 | 弹出报告：已校验 / 正常 / 缺失 / 损坏 | OK | [I04.png](../../_shots/android/I04.png)<br>断言全部通过（已校验 0 / 正常 0 / 缺失 0 / 损坏 0；无记录提示=True） |
| I05 | 点「用户手册」 | 打开 9 节朴素手册 | OK | [I05.png](../../_shots/android/I05.png)<br>断言全部通过（可见章节 常见问题 / 打开与关闭手册 / 歌词、简谱与五线谱 / 设置 / 诗歌列表与歌单 / 数据导入 / 音频 / 阅读与浏览 / 主界面） |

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

