# Android UI 动作测试报告（2026-12-05）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**full** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411.4x914.3dp
> 被测包：`com.echohymn.app.lite` v1.9.12 ｜ 截图目录：`_shots/android/`（1 张）
> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。

## 一、结论

- 共 **1** 条：**OK 0** ／ **NG 1** ／ N/A 0
- NG 清单（按严重度）：

| 编号 | 严重度 | 现象 | 截图 |
| --- | --- | --- | --- |
| J05 | P1 | 正常 1896 = 设备文件数 1886（已校验 1896 / 正常 1896 / 缺失 0 / 损坏 0 / 设备文件 1886） | [J05.png](../../_shots/android/J05.png) |

## 二、OK / NG 明细

### J. 数据导入与完整性校验（形态轮）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| J05 | 素材自检 | 一致 | NG | [J05.png](../../_shots/android/J05.png)<br>**NG**：正常 1896 = 设备文件数 1886（已校验 1896 / 正常 1896 / 缺失 0 / 损坏 0 / 设备文件 1886） |

## 三、NG 现象详情

### J05［P1］素材自检

- 预期：一致
- 实测：正常 1896 = 设备文件数 1886（已校验 1896 / 正常 1896 / 缺失 0 / 损坏 0 / 设备文件 1886）
- 截图：[J05.png](../../_shots/android/J05.png)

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

