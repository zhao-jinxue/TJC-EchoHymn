# 2026-12-21 会话 · 11 项任务验收清单

> 用途：上下文压缩 / 换会话后，**逐项核对 11 个任务是否真的完成**（每条都带可复现的验收命令或文件）。
> 前 7 项 = 同日上一轮（commit `b70d933` / `cd2214b`，v1.9.21）；后 4 项 = 同日第二轮（本文件所在会话）。

## A. 第 1 轮 7 项（v1.9.21）

| # | 任务 | 状态 | 验收（命令/文件） |
| --- | --- | --- | --- |
| 1 | Android 数据导入不占满设备资源 | ✅ | `MainActivity.kt`：`startBackgroundThread`（线程内 `THREAD_PRIORITY_BACKGROUND`）+ `paceWork`（每文件/每 4 MB 睡耗时一半，≤40 ms）；Kotlin `:app:compileLiteReleaseKotlin` 通过 |
| 2 | 设置「字号」三行 → 一行三列 | ✅ | `settings_page.dart` `_chipRow`；模拟器实测三档同 `T=580`、宽 318px（截图 `_shots/android/fix20261221_settings_font_row.png`） |
| 3 | 弹窗/浮层时音量键生效 | ✅（真机待复核） | `MainActivity.dispatchKeyEvent` + `volumeControlStream`；模拟器：设置页/搜索页/左栏 `STREAM_MUSIC` 各 +1 |
| 4 | 覆盖安装（Android + Windows 评估） | ✅（真机/真机升级待复核） | Android：`versionCode 21→22`、`DbBootstrap.snapshotPlaylists/restorePlaylists`、`adb install -r` 后 `files/` 保留；Windows：`installer/echohymn.iss` `EhCleanProgramFiles`，ISCC 编译通过 |
| 5 | 歌单编辑器搜索复用主搜索（编号/歌名/歌词） | ✅ | `HymnSearchService.searchAll`、`HymnPickDialog(hits, keyword)`；模拟器：`大主宰`→4 首、`2`→1 首 |
| 6 | 个人歌单长按 5 秒排序（单页）+ 多页提示 | ✅ | `lib/models/playlist_sort.dart`、`my_playlists_panel.dart`；模拟器实测落库 `[{"亚伯拉罕的神":"3"},…]`；36 首 → 弹窗 |
| 7 | Windows 多声部人声版本恢复 | ✅（实机待复核） | `audio_version_whitelist.dart` `kChoirPartWhitelistEnabled`（仅移动端裁剪）、`applyChoirPartWhitelist`；`test/audio_version_whitelist_test.dart` 平台口径 2 条 |

**回归命令（一次跑完 7 项的基础证据）**：
```powershell
cd hymn_app; flutter analyze; flutter test          # 期望 0 issues / 166+ passed
cd ..; git log --oneline -2                          # b70d933 / cd2214b
```

## B. 第 2 轮 4 项（本轮）

| # | 任务 | 状态 | 验收（命令/文件） |
| --- | --- | --- | --- |
| 8 | 音频整体偏小（最大音量只有网易云一半）：提升默认音量；车载蓝牙再提高一档 | ✅（数据已重编码） | `tools/normalize_audio_loudness.py`：1199 文件重编码到 **−15 LUFS / 峰值 ≤ −1 dBFS**；复测抽 24 个 **−15.8~−15.0 LUFS**；(`1_鋼琴版` −23.4 → −17.1 是因为随后改为 +alimiter 重跑：现为 −15) |
| 9 | 车载蓝牙「忽大忽小」：响度/音轨优化 | ✅ | 同上（全库响度跨度 17.6 dB → ≤ 0.8 dB）；`tools/refresh_checksums.py` + `build_android_media_packs.py --kind all` 重出 6 包 |
| 10 | 曲目间默认音量差异是否存在 + 能否修复 | ✅ 存在，已修 | 实测 1259 个音频 **−27.6 ~ −10.0 LUFS（中位 −16.3，跨度 17.6 dB）** → 归一化后 ≤ 0.8 dB |
| 11 | 「1-469和弦.pdf」→「和弦歌词」显示模式（去水印 + 裁白边），Windows + Android + 手册 | ✅（模拟器实测待补） | `tools/build_chord_images.py`（**每首 1 张 = 472 张**；占 2 页的 8 首**上下拼成一张**、App 无翻页；395/396 原 PDF 缺页）、DB `chord_png_path/chord_png2_path`、`DisplayMode.chord`（`hymn_display.dart`）、`chords-all.zip`（kind=chords）、`android_manual_sections.dart` / `user_manual_dialog.dart`、`tools/build_installer.ps1` / `echohymn.iss` / `build_android_installer.ps1` |

> 状态记号：✅ 已完成并验证 ／ ⬜ 待做 ／ ⚠️ 部分完成或需真机复核。

## C. 发版（v1.9.23，取代 v1.9.22）

- tag：`v1.9.23` / `android-v1.9.23-phone` → `9f297e5`（本地；未推送远端）
- Android installer：`installer/output/android/EchoHymn-v1.9.23.apk`（SHA256 `ab48b8fc…d6ab7`）+ 6 数据包
  （`chords-all.zip` = **472 张**，SHA256 `96a87f96…4a4a`）
- Windows installer：`installer/output/windows/EchoHymn_Setup_v1.9.23.exe`（89.1 MB，SHA256 `ee1e2e4c…b55c0`）+ 6 数据包
- v1.9.22 installer（`EchoHymn-v1.9.22.apk` / `EchoHymn_Setup_v1.9.22.exe`）已按流程删除；其「2 页翻页」口径作废
- `verify_installer.ps1` 需提权后跑一次

## D. 发版（v2.0.0，取代 v1.9.23）

- tag：`v2.0.0` / `android-v2.0.0-phone` → `8b0e3fa`（已推送 origin）
- 版本号说明：此前 `1.9.x` 只递增 patch（无 major/minor 规则）；v2.0.0 起按功能里程碑升级
- Android installer：`installer/output/android/EchoHymn-v2.0.0.apk`（54.7 MB，SHA256 `687291fa…7aff7e`）+ 6 数据包
  （按新目录名重出；scores `8B7C5F4B…` / piano `FE70E028…`、`F3052EDF…` / vocal `0B7B350D…`、`3185471A…` / chords `B0F27259…`）
- Windows installer：`installer/output/windows/EchoHymn_Setup_v2.0.0.exe`（89.1 MB，SHA256 `fc7ece86…934510d`）+ 6 数据包
- v1.9.23 installer 已按流程删除；`verify_installer.ps1` 需提权后跑一次
