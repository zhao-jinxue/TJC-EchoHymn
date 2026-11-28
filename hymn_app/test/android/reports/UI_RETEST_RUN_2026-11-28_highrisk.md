# Android UI 动作测试报告（2026-11-28）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**lite** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411.4x914.3dp
> 被测包：`com.echohymn.app.lite` v1.9.12 ｜ 截图目录：`_shots/android/`（7 张）
> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。

## 一、结论

- 共 **7** 条：**OK 7** ／ **NG 0** ／ N/A 0
- **本轮无 NG。**

## 二、OK / NG 明细

### B. 顶栏

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| B03 | 点击 🔍 | 打开搜索页（全屏） | OK | [B03.png](../../_shots/android/B03.png)<br>断言全部通过 |
| B04 | 点击 ⋮ | 菜单 = 诗歌源考 / 设置 / 关于（三项） | OK | [B04.png](../../_shots/android/B04.png)<br>断言全部通过 |

### C. 左抽屉三 Tab（lite）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| C04 | 「默认歌单」展开一级分类 → 点二级 | 显示该目录诗歌；标题栏出现目录名 + 返回箭头 | OK | [C04.png](../../_shots/android/C04.png)<br>断言全部通过（一级分类 圣哉，圣哉，圣哉，全能大主宰！） |
| C05 | 「我的歌单」→ 新建 / 改名 / 删除 | 弹窗正常；删除有二次确认；列表即时刷新 | OK | [C05.png](../../_shots/android/C05.png)<br>断言全部通过 |

### O. 返回栈与系统交互

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| O01 | 搜索页按返回 | 回到主界面（保留定位） | OK | [O01.png](../../_shots/android/O01.png)<br>断言全部通过 |
| O02 | 设置页按返回 | 回到主界面 | OK | [O02.png](../../_shots/android/O02.png)<br>断言全部通过 |
| O03 | 手册按返回 / 点空白 | 关闭手册 | OK | [O03.png](../../_shots/android/O03.png)<br>断言全部通过 |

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

