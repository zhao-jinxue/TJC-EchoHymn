# Android UI 动作测试报告（2026-12-04）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**vocal** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411.4x914.3dp
> 被测包：`com.echohymn.app.lite` v1.9.12 ｜ 截图目录：`_shots/android/`（19 张）
> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。

## 一、结论

- 共 **19** 条：**OK 18** ／ **NG 1** ／ N/A 0
- NG 清单（按严重度）：

| 编号 | 严重度 | 现象 | 截图 |
| --- | --- | --- | --- |
| A04 | P1 | 手册含「👥 多人声版本」说明（可见章节 10） | [A04.png](../../_shots/android/A04.png) |

## 二、OK / NG 明细

### A. 启动与首启（lite 无素材）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| A02 | 导入 vocal(+scores) 后重启 | **本版期望**：模式行（「歌词」+可选「简谱/五线谱」）+ 歌词区 + **播放条**；**无浏览条**；版本栏**左组为空** | OK | [A02.png](../../_shots/android/A02.png)<br>断言全部通过 |
| A04 | 手册自动弹出 | 9 节；含「👥 多人声版本」说明（`user_manual_dialog` 有该条） | NG | [A04.png](../../_shots/android/A04.png)<br>**NG**：手册含「👥 多人声版本」说明（可见章节 10） |
| A05 | 杀进程重启 | 恢复曲目/配色/字号/`lyricScale`/抽屉 + **`audioVersion` = `人聲版`** | OK | [A05.png](../../_shots/android/A05.png)<br>断言全部通过（picker=True） |

### B. 顶栏

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| B01 | 点击左上 ≡ | 左抽屉展开（84% 屏宽），三 Tab | OK | [B01.png](../../_shots/android/B01.png)<br>断言全部通过 |
| B02 | 观察标题 | 仅「第 N 首《名称》」，无「浏览 ·」等前缀 | OK | [B02.png](../../_shots/android/B02.png)<br>断言全部通过 |
| B03 | 点击 🔍 | 打开搜索页（全屏） | OK | [B03.png](../../_shots/android/B03.png)<br>断言全部通过 |
| B04 | 点击 ⋮ | 菜单 = 诗歌源考 / 设置 / 关于（三项） | OK | [B04.png](../../_shots/android/B04.png)<br>断言全部通过 |
| B05 | 超长标题 | 单行省略号，不换行/不溢出 | OK | [B05.png](../../_shots/android/B05.png)<br>断言全部通过（目标 296_b / 实见 第 3 首《亚伯拉罕的神》（替代音频） / 原视口 1080x2400） |

### F. 歌词页

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| F07 | 长句（>30 字） | 自动折行、无横向溢出、字号按高度填满 | OK | [F07.png](../../_shots/android/F07.png)<br>断言全部通过（歌词块 4 节点 / 填充 84.6%） |

### J. 数据导入与完整性校验（形态轮）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| J04 | 导入后免重启 | 模式行/播放条/标题语义即时刷新 | OK | [J04.png](../../_shots/android/J04.png)<br>断言全部通过（刷新日志 2 行；能力=vocal） |
| J05 | 素材自检 | 与导入数一致 | OK | [J05.png](../../_shots/android/J05.png)<br>断言全部通过（已校验 478 / 正常 478 / 缺失 0 / 损坏 0 / 设备文件 478） |
| J07 | 导入 `vocal-*` 后重启 | **形态=`vocal`**：播放条出现、版本按钮不出现；日志 `钢琴=false / 人声=true → vocal` | OK | [J07.png](../../_shots/android/J07.png)<br>断言全部通过（| 抽样 10 首：钢琴=false / 人声=true / 扫描图=false → vocal） |

### L. 形态差异（形态轮）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| L02 | vocal 形态总览 | 有播放条、**无版本切换按钮**、音频为人声/合唱；`👥` 仅多版本曲目出现 | OK | [L02.png](../../_shots/android/L02.png)<br>断言全部通过（形态=vocal） |

### M. 持久化与容错

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| M01 | 改主题/字号/歌词字号/模式/锚点后重启 | 全部恢复 | OK | [M01.png](../../_shots/android/M01.png)<br>断言全部通过 |
| M02 | 写坏 `state.json` | 回退默认、不崩溃（形态仍按素材判定） | OK | [M02.png](../../_shots/android/M02.png)<br>断言全部通过 |

### N. 尺寸与横竖屏

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| N01 | 320×640（640x1280/320） | 顶栏/播放条/翻页条不重叠；播放条三键不被裁切 | OK | [N01.png](../../_shots/android/N01.png)<br>断言全部通过（320×640） |
| N02 | 360×800（720x1600/320） | 无 overflow | OK | [N02.png](../../_shots/android/N02.png)<br>断言全部通过（360×800） |
| N03 | 480×1067（1440x3200/480） | 无 overflow | OK | [N03.png](../../_shots/android/N03.png)<br>断言全部通过（480×1067） |

### O. 返回栈与系统交互

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| O01 | 搜索页按返回 | 一次返回即回主界面（保留定位）；**播放不中断** | OK | [O01.png](../../_shots/android/O01.png)<br>断言全部通过 |

## 三、NG 现象详情

### A04［P1］手册自动弹出

- 预期：9 节；含「👥 多人声版本」说明（`user_manual_dialog` 有该条）
- 实测：手册含「👥 多人声版本」说明（可见章节 10）
- 截图：[A04.png](../../_shots/android/A04.png)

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

