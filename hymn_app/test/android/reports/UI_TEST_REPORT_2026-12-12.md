# Android UI 动作测试报告（2026-12-12）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**lite** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411.4x914.3dp
> 被测包：`com.echohymn.app.lite` v1.9.19 ｜ 截图目录：`_shots/android/`（1 张）
> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。

## 一、结论

- 共 **1** 条：**OK 1** ／ **NG 0** ／ N/A 0
- **本轮无 NG。**

## 二、OK / NG 明细

### J. 数据导入与完整性校验（形态轮）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| J05 | 点「素材自检」 | 等待态只触发**一次**（按钮禁用 + 进度框；连点不会跑第二次）；正常 = 实体文件数（清单按 path 去重），缺失 0、损坏 0，且**按类型无序列表 3 条**（标题/明细/状态） | OK | [J05.png](../../_shots/android/J05.png)<br>断言全部通过（已校验 3 / 正常 3 / 缺失 0 / 损坏 0 / 设备文件 3） |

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

