# EchoHymn Android 安装指南（v1.9.2 · 主体 APK + 数据包）

## 一、安装包结构（`installer/output/android/`）

```
EchoHymn-v1.9.2.apk          主体程序（含数据库，无素材）  ≈56 MB
scores-0-237.zip             扫描图（简谱+五线谱 PNG）前半  ≈238 MB
scores-238-474.zip           扫描图 后半                    ≈250 MB
vocal-0-237.zip              人声（含 3/389 四部合唱、9 首鋼琴替代）前半 ≈230 MB
vocal-238-474.zip            人声 后半                      ≈685 MB
piano-0-237.zip              钢琴（含 249 人聲替代）前半    ≈545 MB
piano-238-474.zip            钢琴 后半                      ≈601 MB
SHA256SUMS.txt / BUILD-INFO.txt
```

每个包都 **< 2 GB**，按诗歌序号前半（1–237）/ 后半（238–474）拆分。

## 二、安装与导入步骤

1. 安装 `EchoHymn-v1.9.13.apk`（需允许「未知来源」）。
   > 安装页若提示 **「开发者未验证」**（Android 16 起系统行为，不是病毒/签名异常）：
   > 点 **「仍然安装」**；「增强防护」开启时先按提示点右上角 **⋮ → 单次安装授权**。
   > 想彻底消除该提示需登记「包名 + 签名证书指纹」，见 [DEVELOPER_VERIFICATION.md](DEVELOPER_VERIFICATION.md)。
2. 打开应用 → 直接进入主界面（读谱形态）；素材在 设置 →「数据导入」里补。
3. 把需要的 zip 传到手机（Download 等任意位置），设置 →「数据导入」→ 选中压缩包即可
   （**只有一个按钮，类别自动识别**：扫描图 / 人声 / 钢琴都走同一个入口）→ 等待进度完成。
4. **界面自动更新**（导入完成即刷新形态）；若仍看到旧形态，重启应用：程序会按前十首检测实际素材，切换界面：
   - 钢琴 + 人声都有 → 全量版（可切换版本）
   - 只有钢琴 → 钢琴版（无版本按钮）
   - 只有人声 → 人声版（无版本按钮）
   - 都没有（只有扫描图）→ 读谱形态（无播放条）

> 导入规则：**只接受** `Hymn_Downloads/<目录>/<编号>_<类型>.<ext>` 且属于所选类别的文件；
> 同名文件直接覆盖；**规则外一律丢弃、不写入存储**（可放心选择整包）。
>
> **完整性校验**：每个 zip 内嵌 `ECHOHYMN-MANIFEST.json`（逐文件 SHA-256）。导入时逐文件校验，
> 哈希不符的文件会被**丢弃且不写入存储**，结果提示「校验失败 N 个」。
> 随时可在「设置 → 素材自检」核对已导入文件（正常 / 缺失 / 损坏）。
> 目录（`Hymn_Downloads/<目录>/`）在导入时**自动创建**，无需手动建文件夹。

## 三、可选组合

| 需求 | 导入包 | 占用 |
|---|---|---|
| 只看谱/背词 | `scores-0-237` + `scores-238-474` | ≈488 MB |
| 只听钢琴 | `scores` ×2 + `piano` ×2 | ≈1.63 GB |
| 只听人声 | `scores` ×2 + `vocal` ×2 | ≈1.40 GB |
| 全量（钢琴+人声+谱） | 全部 6 个包 | ≈2.55 GB |

## 四、已知问题

| 问题 | 说明 |
| --- | --- |
| 导入后需重启 | 能力检测在启动时执行（后续版本可改为动态刷新） |
| 只导入前半包 | 前十首检测会判定为「有该素材」，但 238+ 首对应文件缺失（播放/看谱会失败）——建议整类导入 |
| 首启日志两条「HomeScreen 初始化」 | 双引擎并发（已知），DB 已做并发兜底，无功能影响 |
| 通知卡片内容 | 未目视；`importance=DEFAULT` 与 MediaSession 已验 |
| 30 分钟后台播放 | 未做长时实测 |

## 五、本地验证 piano / vocal / full（模拟器即可，免换 APK）

> **结论（2026-11-28 实测）**：UI 形态由**运行时能力检测**决定 —— 启动时抽样**前十首**，看
> `files/Hymn_Downloads/...` 下是否存在「鋼琴 / 人聲 / 扫描图」文件 → `full` / `piano` / `vocal` / `lite`。
> **Gradle flavor 只决定 applicationId 与包内内置样本，不裁剪 UI 代码**，所以任意一个包
> （含 `lite`）导入素材后重启就会变成对应形态，**不需要重建 APK，也不需要真机**。

### 5.1 通道 A：走应用内导入（贴近真实用户，验证 SAF / 解压 / 校验链路）

```powershell
# 1) 把数据包推到手机的 Download 目录（1~6 个包按需）
adb push installer\output\android\piano-0-237.zip /sdcard/Download/
adb push installer\output\android\scores-0-237.zip /sdcard/Download/
# 2) 手机：设置 → 数据导入（压缩包）→ 选择 zip → 等待进度完成
# 3) 重启应用（能力检测在启动时执行）
adb shell am force-stop com.echohymn.app      # 换成实际包名，如 com.echohymn.app.lite
```

### 5.2 通道 B：root 快通道（跳过 SAF，仅测试用）

> 中文目录名经 `adb push` 会损坏（Windows 侧编码），**必须在设备端解压**。

```powershell
# 1) 主机端只挑需要的条目打成小包（示例：钢琴前 10 首）
python -c "import zipfile,os;z=zipfile.ZipFile(r'installer\output\android\piano-0-237.zip');names=[n for n in z.namelist() if n.startswith('Hymn_Downloads/')][:10];dst=os.path.join(os.environ['TEMP'],'media_pack');[z.extract(n,dst) for n in names]"
# 2) 打成 zip 推到 /data/local/tmp（adbd 需 root：adb root）
adb push $env:TEMP\media_pack\pack.zip /data/local/tmp/pack.zip
# 3) 设备端解压到应用私有目录（包名 / uid 按实际替换）
adb shell 'cd /data/data/com.echohymn.app.lite/files && unzip -o -q /data/local/tmp/pack.zip && chown -R u0_a228:u0_a228 Hymn_Downloads'
# 4) 冷启动后看形态判定日志
adb shell 'grep "素材能力检测完成" /data/data/com.echohymn.app.lite/files/logs/app_*.log | tail -2'
```

期望日志：

```text
[LIB] 素材能力检测完成
    | 抽样 10 首：钢琴=true / 人声=false / 扫描图=false → piano
```

### 5.3 形态与素材对应表

| 想测的形态 | 需要的素材 | UI 差异 |
| --- | --- | --- |
| `lite` | 无 | 无播放条、无模式行、28dp 浏览条 |
| `piano` | 钢琴（+ 可选扫描图） | 出现播放条；无版本按钮 |
| `vocal` | 人声（+2 首四部合唱，+ 可选扫描图） | 出现播放条；无版本按钮 |
| `full` | 钢琴 + 人声 | 播放条 + 版本切换（鋼琴版 / 人聲版）+ `👥` |
| 扫描图相关（E02/E03） | `scores-*` | 模式行出现「歌词 / 简谱 / 五线谱」 |

### 5.4 复原成 lite（回归前必做）

```powershell
adb shell 'rm -rf /data/data/com.echohymn.app.lite/files/Hymn_Downloads'
adb shell am force-stop com.echohymn.app.lite
# 冷启动后应为：钢琴=false / 人声=false / 扫描图=false → lite
# 或直接卸载重装：adb uninstall com.echohymn.app.lite（测试脚本 -Fresh 也会做）
```

> ⚠️ 只导入「前半包」时，前十首会被判定为「有该素材」，但 238 首以后文件缺失（播放/看谱会失败）——
> 测整轮时请**整类导入**（两个分卷都导）。


## 六、中文输入（自动化测试用无界面 IME）

> **为什么需要**：`adb shell input text` 只支持 ASCII（中文会抛 `NullPointerException`），
> 而 H02/H03（中文标题 / 歌词搜索）必须有中文输入通道。
> **ADBKeyboard 2.0 预编译包不可用**：它 targetSdk 33 且未带 `RECEIVER_EXPORTED`，
> 在 Android 14+（本项目模拟器为 API 36）上广播收不到（实测输入框始终为空）。
> 因此本项目自建一个**仅供测试**的最小 IME（不参与应用依赖、不打包进 APK）。

- 包名 / 组件：`com.echohymn.adbime` / `com.echohymn.adbime/.TestIme`
- **源码已入库**：`tools/test_ime/`（极小 Android 工程）；**构建输出**：`_shots/adbime_build/`（gitignored，不入库）
- 协议与 ADBKeyboard 兼容：
  - `adb shell am broadcast -a ADB_INPUT_B64 --es msg <UTF-8 文本的 base64>`（推荐，中文安全）
  - `adb shell am broadcast -a ADB_INPUT_TEXT --es msg <ASCII 文本>`
  - `adb shell am broadcast -a ADB_ACTION_SEARCH` / `ADB_CLEAR_TEXT`

首次准备 / 换机 / 清空 `_shots/` 后（**一键**：构建 → 安装 → 启用 → 中文广播自检）：

```powershell
pwsh -NoProfile -File tools\build_test_ime.ps1 -SelfCheck
# 从零验证可重建（清空构建目录；约 40~90 s）：
pwsh -NoProfile -File tools\build_test_ime.ps1 -Clean -SelfCheck
# 只构建不安装：-NoInstall
```

手工验证（可选）：

```powershell
adb shell input tap 880 137                     # 打开被测应用搜索页
adb shell am broadcast -a ADB_INPUT_B64 --es msg 5oGp5YW4   # base64("恩典")
```

- 测试脚本会自动切换 / 还原输入法：`-Cases H02,H03`（`Use-UnicodeIme` → 广播输入 → `Restore-Ime`）；
  未安装该 IME 时 H02/H03 记 **N/A** 并写明原因。
- 注意：测试结束请把输入法还原成系统键盘（脚本已自动做；手工测试时
  `adb shell ime set com.google.android.inputmethod.latin/com.android.inputmethod.latin.LatinIME`），
  否则后续 `adb shell input text <ASCII>` 仍可用但键盘外观会变。


## 七、怎么反馈

按 **P0（崩溃/装不上/数据错乱）/ P1（功能不可用）/ P2（样式文案）** 记录，附机型 + 步骤 + 截图。

日志：`adb shell run-as com.echohymn.app cat files/logs/app_*.log`（release 包需 `adb root`）。


