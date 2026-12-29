package com.echohymn.app

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.util.Log
import android.view.KeyEvent
import android.view.WindowManager
// NG-8（2026-12-01）：audio_service 要求宿主 Activity 共享 FlutterEngine 给 AudioService，
// 否则 AudioService.init 抛 PlatformException（"The Activity class ... is wrong or has not
// provided the correct FlutterEngine"）→ 媒体会话/前台服务/通知卡片全部不成立。
// 官方做法：自定义 Activity 继承 AudioServiceActivity（它只覆写 provideFlutterEngine）。
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.BufferedInputStream
import java.io.File
import java.security.MessageDigest
import java.util.zip.ZipInputStream
import org.json.JSONObject

/**
 * EchoHymn 主 Activity。
 *
 * **继承 `AudioServiceActivity`（NG-8 修复，2026-12-01）**：audio_service 需要 Activity 提供
 * 与 `AudioService` 共享的 `FlutterEngine`；直接继承 `FlutterActivity` 会让
 * `AudioService.init()` 抛 `PlatformException(The Activity class ... is wrong or has not provided
 * the correct FlutterEngine)`，导致媒体会话/前台服务/通知卡片整体不可用。
 *
 * 额外交付 **D-2 通知权限**通道（`echohymn/permission`）：
 * Android 13+ 需运行时授予 POST_NOTIFICATIONS，否则媒体通知 importance=NONE 不显示。
 * 不引入 permission_handler —— 其 Windows 实现依赖废弃的实验性 coroutine，会破坏桌面构建。
 *
 * **2026-12-06（用户要求）**：删除「素材 → 选择目录」（SAF 目录递归复制）通道，
 * 只保留「数据导入（压缩包）」；类别由包内清单 `kind` **自动识别**
 * （`kind == "auto"`），不再需要三个分类按钮。
 */
class MainActivity : AudioServiceActivity() {
    private val permissionChannel = "echohymn/permission"
    private val packChannelName = "echohymn/pack"

    private var packChannelRef: MethodChannel? = null

    // 蓝牙输出设备断开 → 自动暂停（2026-12-25）：通道名（监听实现见 AudioRouteMonitor.kt）
    private val audioRouteChannelName = "echo_hymn/audio_route"

    // 屏幕常亮（2026-12-29）：歌词模式自动翻页播放时保持常亮（FLAG_KEEP_SCREEN_ON）。
    // Dart 侧：platform/screen_awake.dart
    private val screenAwakeChannelName = "echo_hymn/screen_awake"

    // 数据包（zip）导入
    private var packPickResult: MethodChannel.Result? = null

    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // 音量键默认只控「媒体音量」（2026-12-21）
        volumeControlStream = AudioManager.STREAM_MUSIC
    }

    /**
     * 硬件音量键兜底（2026-12-21 用户反馈）
     *
     * 现象：有弹窗 / 浮层盖在主界面之上时（搜索弹窗、左侧栏目），按音量键音量不变化。
     *
     * 常规情况下音量键由系统在窗口派发之前就消费掉（不会走到这里）；但**只要按键被派发到
     * 本 Activity**（部分机型 / 有输入框焦点时的派发路径），此前会被 Flutter 的焦点系统
     * 吞掉 → 表现就是「界面焦点一变，音量键失效」。这里在 `super.dispatchKeyEvent`
     * （即引擎 / Flutter 视图）之前接管，直接调 **媒体音量** 并消费事件：
     * - 音量键始终作用于 `STREAM_MUSIC`（与被系统消费时的行为一致，带系统音量面板）；
     * - 与界面焦点无关 —— 弹窗 / 抽屉 / 搜索页打开时同样生效。
     *
     * 注意：若系统已提前消费（正常路径），本方法收不到事件 → 不会重复调整。
     */
    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        if (handleVolumeKey(event)) return true
        return super.dispatchKeyEvent(event)
    }

    /** 是否为音量键；是则按 [AudioManager.STREAM_MUSIC] 调整并返回 true（已消费） */
    private fun handleVolumeKey(event: KeyEvent): Boolean {
        val code = event.keyCode
        if (code != KeyEvent.KEYCODE_VOLUME_UP && code != KeyEvent.KEYCODE_VOLUME_DOWN) {
            return false
        }
        if (event.action == KeyEvent.ACTION_DOWN) {
            val dir = if (code == KeyEvent.KEYCODE_VOLUME_UP) {
                AudioManager.ADJUST_RAISE
            } else {
                AudioManager.ADJUST_LOWER
            }
            try {
                val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                am.adjustStreamVolume(
                    AudioManager.STREAM_MUSIC,
                    dir,
                    AudioManager.FLAG_SHOW_UI or AudioManager.FLAG_PLAY_SOUND
                )
                // logcat 可见：说明这条机型/场景下音量键确实被派发进了 Activity（兜底路径生效）
                Log.i(TAG, "volume key handled in-app: keyCode=$code dir=$dir")
            } catch (e: Exception) {
                Log.w(TAG, "volume key adjust failed: $e")
            }
        }
        return true
    }

    /**
     * 向 Flutter 派发通道消息（**必须在主线程**）。
     *
     * 2026-11-29 P0：导入跑在 `Thread { importZip(...) }` 后台线程上，直接
     * `MethodChannel.invokeMethod` 会触发
     * `java.lang.RuntimeException: Methods marked with @UiThread must be executed on the main thread`
     * （`FlutterJNI.dispatchPlatformMessage`）→ 进程被杀。实测「导入钢琴包」到第 50 个文件
     * （`processed % 50 == 0` 的进度回调点）必崩；「导入完整素材」每 20 个文件同理。
     */
    private fun postToFlutter(block: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) block() else mainHandler.post(block)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, permissionChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestNotifications" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                            result.success(true)
                        } else {
                            val granted =
                                checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                                    PackageManager.PERMISSION_GRANTED
                            if (granted) {
                                result.success(true)
                            } else {
                                requestPermissions(
                                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                    1001
                                )
                                result.success(false)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        // ---- 数据包（zip）导入（2026-11-13 主体 APK 方案）----
        // 用户选择数据包 → 流式解压到 files/Hymn_Downloads，
        // **只接受**符合现有目录/文件名规则且属于该类别的文件，其余一律丢弃（不落盘）。
        // 2026-12-06：类别可传 "auto" → 按包内清单 `kind` 自动识别（三按钮合并为一个入口）。
        val pc = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, packChannelName)
        packChannelRef = pc
        pc.setMethodCallHandler { call, result ->
            when (call.method) {
                "pickZip" -> {
                    packPickResult = result
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "application/zip"
                        // 2026-12-10（用户要求）：数据导入支持**多选**（一次选多个包）
                        putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }
                    startActivityForResult(intent, REQ_ZIP)
                }
                "importZips" -> {
                    val uris = call.argument<List<String>>("uris") ?: emptyList()
                    val kind = call.argument<String>("kind") ?: KIND_AUTO
                    val targetRoot = call.argument<String>("targetRoot")
                    if (uris.isEmpty() || targetRoot.isNullOrEmpty()) {
                        result.error("ARG", "缺少 uris / targetRoot", null)
                    } else {
                        result.success(null) // 进度走 packProgress 回调
                        startBackgroundThread("pack-import") {
                            importZips(uris.mapNotNull { runCatching { Uri.parse(it) }.getOrNull() },
                                kind, File(targetRoot))
                        }
                    }
                }
                "verifyInstalled" -> {
                    val targetRoot = call.argument<String>("targetRoot")
                    if (targetRoot.isNullOrEmpty()) {
                        result.error("ARG", "缺少 targetRoot", null)
                    } else {
                        startBackgroundThread("pack-verify") {
                            val report = verifyInstalled(File(targetRoot))
                            runOnUiThread { result.success(report) }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }

        // ---- 蓝牙输出设备断开 → 自动暂停（2026-12-25）----
        // Dart 侧：platform/audio_route_monitor.dart（start / stop + onAudioOutputLost 回调）
        // 监听实现见 AudioRouteMonitor.kt（应用级、挂 applicationContext）。
        val arc = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, audioRouteChannelName)
        arc.setMethodCallHandler { call, result ->
            when (call.method) {
                "startAudioRouteMonitor" -> {
                    AudioRouteMonitor.start(applicationContext, arc)
                    result.success(true)
                }
                "stopAudioRouteMonitor" -> {
                    AudioRouteMonitor.stop(applicationContext)
                    result.success(true)
                }
                "setPlaybackActive" -> {
                    // 播放中才启用轮询兜底（省电）：Dart 侧 PlayerState.playing 变化时调用
                    AudioRouteMonitor.setPlaybackActive(call.argument<Boolean>("active") == true)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        // ---- 屏幕常亮（2026-12-29）----
        // 仅「歌词模式 + 翻页=自动 + 正在播放」时由 Dart 侧打开；其余场景关闭。
        // 与 AudioContextAndroid.stayAwake 的区别：那个只保证息屏后音频不中断，
        // 并不会阻止系统按「息屏时间」关屏 —— 用户反馈的「歌词自动播放时照样息屏」。
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, screenAwakeChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setKeepScreenOn" -> {
                        val on = call.argument<Boolean>("on") == true
                        val reason = call.argument<String>("reason") ?: ""
                        runOnUiThread {
                            try {
                                if (on) {
                                    window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                                } else {
                                    window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                                }
                                Log.i(TAG, "keepScreenOn=$on reason=$reason")
                            } catch (e: Exception) {
                                Log.w(TAG, "keepScreenOn failed: $e")
                            }
                        }
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_ZIP) {
            // 2026-12-10：多选 —— clipData 里可能有多个 URI；单选仍走 data.data
            val picks = ArrayList<String>()
            if (resultCode == Activity.RESULT_OK) {
                val clip = data?.clipData
                if (clip != null && clip.itemCount > 0) {
                    for (i in 0 until clip.itemCount) {
                        clip.getItemAt(i)?.uri?.let { picks.add(it.toString()) }
                    }
                } else {
                    data?.data?.let { picks.add(it.toString()) }
                }
            }
            packPickResult?.success(picks)
            packPickResult = null
        }
    }

    // ================= 后台线程 / 节流（2026-12-21） =================

    /**
     * 启动一个**低优先级**后台线程（数据导入 / 素材自检共用）。
     *
     * 2026-12-21（用户反馈「数据导入不要使用设备的最大资源，防止系统任务切换等内部操作
     * 时因为设备性能不够而卡死」）：
     * 1. 线程优先级降到 `Process.THREAD_PRIORITY_BACKGROUND`（与普通后台任务同级），
     *    系统 / 前台界面可以随时抢占，不会出现「导入把整机 CPU/IO 吃满 → App 卡死」；
     * 2. 处理循环里再按耗时节流（见 [paceWork]），把占空比压到约 2/3。
     */
    private fun startBackgroundThread(name: String, block: () -> Unit) {
        val thread = Thread({
            // 注意：setThreadPriority 作用于「当前线程」——必须在后台线程内部设置，
            // 绝不能写在 start() 之后（那会把调用方 = 主线程/界面线程降成后台优先级）。
            try {
                Process.setThreadPriority(Process.THREAD_PRIORITY_BACKGROUND)
            } catch (_: Exception) {
            }
            block()
        }, name)
        thread.priority = Thread.MIN_PRIORITY
        thread.start()
    }

    /**
     * 按耗时节流：睡掉「刚刚耗时的约一半」→ 占空比 ≈ 2/3（留出 CPU / IO 给系统任务）。
     *
     * 单次最多睡 [PACE_MAX_SLEEP_MS]，避免小文件被无谓拖慢；`elapsed <= 0` 不睡。
     */
    private fun paceWork(elapsedMs: Long) {
        val sleep = (elapsedMs / 2).coerceAtMost(PACE_MAX_SLEEP_MS)
        if (sleep <= 0) return
        try {
            Thread.sleep(sleep)
        } catch (_: InterruptedException) {
        }
    }

    // ================= 数据包（zip）导入 =================

    /** 单个包的导入计数（多选时由 [importZips] 汇总） */
    private data class PackTally(
        val accepted: Int,
        val rejected: Int,
        val corrupt: Int,
        val failed: Int,
        val verified: Boolean,
        val kind: String,
        val error: String?,
    )

    /**
     * 多选导入：**按顺序逐个包**导入，全部完成后合并计数一次性 `packDone`。
     *
     * 2026-12-10（用户要求）：文件选择器支持多选；进度回调带 `packIndex/packCount`，
     * 界面显示「第 i / n 个包」。某个包读不出来只记 `error`，不影响其它包继续导入。
     */
    private fun importZips(uris: List<Uri>, kind: String, root: File) {
        var accepted = 0
        var rejected = 0
        var corrupt = 0
        var failed = 0
        var verifiedPacks = 0
        var firstError: String? = null
        val kinds = LinkedHashSet<String>()
        uris.forEachIndexed { index, uri ->
            val tally = importOne(uri, kind, root, index, uris.size)
            accepted += tally.accepted
            rejected += tally.rejected
            corrupt += tally.corrupt
            failed += tally.failed
            if (tally.verified) verifiedPacks++
            if (tally.kind.isNotEmpty()) kinds.add(tally.kind)
            if (tally.error != null && firstError == null) firstError = tally.error
        }
        packChannelRef?.let { ch ->
            postToFlutter {
                ch.invokeMethod(
                    "packDone",
                    mapOf("accepted" to accepted, "rejected" to rejected, "corrupt" to corrupt,
                        "failed" to failed,
                        // 只有每个包都带清单才算「已逐文件校验」
                        "verified" to (uris.isNotEmpty() && verifiedPacks == uris.size),
                        "kinds" to kinds.joinToString(","),
                        "error" to firstError)
                )
            }
        }
    }

    /** 单个包：返回本包计数（**不**在此处发 `packDone`） */
    private fun importOne(
        uri: Uri,
        kind: String,
        root: File,
        packIndex: Int,
        packCount: Int,
    ): PackTally {
        var accepted = 0
        var rejected = 0
        var corrupt = 0
        var failed = 0
        var processed = 0
        var manifest: Map<String, String>? = null
        var verified = false
        // 2026-12-06：单一入口 → 类别自动识别。
        // 清单是 zip 的第一个条目（打包脚本保证），读到 `kind` 后即成为有效类别；
        // 无清单的第三方包保持 "auto"（按文件名规则取并集），不因此整包丢弃。
        var effectiveKind = if (kind.isEmpty()) KIND_AUTO else kind
        try {
            val input = contentResolver.openInputStream(uri)
            if (input == null) {
                return PackTally(0, 0, 0, 0, false, "", "无法读取压缩包")
            }
            ZipInputStream(BufferedInputStream(input)).use { zip ->
                var entry = zip.nextEntry
                while (entry != null) {
                    if (!entry.isDirectory) {
                        val raw = entry.name.replace('\\', '/').removePrefix("./")
                        if (raw == MANIFEST_NAME) {
                            // 清单是 zip 第一个条目（打包脚本保证）→ 读完即可用于后续逐文件校验
                            val text = zip.readBytes().toString(Charsets.UTF_8)
                            manifest = parseManifest(text)
                            verified = manifest != null
                            if (effectiveKind == KIND_AUTO) {
                                val detected = manifestKind(text)
                                if (detected.isNotEmpty()) effectiveKind = detected
                            }
                            saveManifest(root, text)
                        } else {
                            processed++
                            if (packAllowed(raw, effectiveKind)) {
                                val rel = raw.removePrefix("Hymn_Downloads/")
                                val target = File(root, "Hymn_Downloads/$rel")
                                val base = File(root, "Hymn_Downloads").canonicalPath
                                if (target.canonicalPath.startsWith(base + File.separator)) {
                                    val fileStart = System.currentTimeMillis()
                                    when (writeWithCheck(zip, target, manifest?.get(raw))) {
                                        "ok" -> accepted++
                                        "corrupt" -> corrupt++
                                        else -> failed++
                                    }
                                    // 节流：让出资源给系统任务（见 startBackgroundThread 注释）
                                    paceWork(System.currentTimeMillis() - fileStart)
                                } else {
                                    rejected++
                                }
                            } else {
                                rejected++
                            }
                            if (processed % 50 == 0) {
                                packChannelRef?.let { ch ->
                                    postToFlutter {
                                        ch.invokeMethod(
                                            "packProgress",
                                            mapOf("processed" to processed, "accepted" to accepted,
                                                "rejected" to rejected, "corrupt" to corrupt,
                                                "packIndex" to packIndex, "packCount" to packCount)
                                        )
                                    }
                                }
                            }
                        }
                    }
                    zip.closeEntry()
                    entry = zip.nextEntry
                }
            }
        } catch (_: Exception) {
            failed++
        }
        return PackTally(
            accepted,
            rejected,
            corrupt,
            failed,
            verified,
            if (effectiveKind == KIND_AUTO) "" else effectiveKind,
            null,
        )
    }

    /**
     * 路径 + 文件名白名单（2026-11-13 用户规则）：
     * 只接受 `Hymn_Downloads/<目录>/<编号>_<类型>.<ext>`，且类型与本包类别匹配；
     * 规则外（`..`、绝对路径、不认识的命名/扩展名）一律**拒绝且不落盘**。
     *
     * **2026-12-01（NG-4）**：类别白名单与**打包白名单对齐**（`ANDROID_PLAN §1.4`）——
     * 单音频版的包里含「缺口互补」替代音源（人声版 7 首 `*_鋼琴版`；钢琴版 2026-12-27 起无互补），
     * 旧规则只按「必须含本版字样」判定 → 替代音源被当规则外丢弃 → 该曲永远播不出。
     *
     * **2026-12-06**：新增 `auto` —— 三类规则的**并集**（无清单的第三方包走这里；
     * 有清单的包已由 `kind` 明确类别，不会进 `auto`）。
     */
    private fun packAllowed(path: String, kind: String): Boolean {
        if (path.isEmpty() || path.contains("..") || path.startsWith("/") || path.contains(":")) {
            return false
        }
        val normalized =
            if (path.startsWith("Hymn_Downloads/")) path else "Hymn_Downloads/$path"
        val name = normalized.substringAfterLast('/')
        if (name.isEmpty()) return false
        val ext = name.substringAfterLast('.', "").lowercase()
        if (ext !in setOf("m4a", "mp3", "png")) return false
        // 编号取第 1 组（`274_b` 的 `_b` 不能丢：它是 DB 里独立的曲目编号）
        val number = Regex("^([0-9]+(_b)?)_").find(name)?.groupValues?.get(1) ?: return false
        return when (kind) {
            "scores" -> ext == "png" && (name.contains("简谱") || name.contains("五线谱"))
            // 2026-12-21：和弦谱（`<编号>_和弦.png`，少数诗歌第 2 页 `_和弦_2.png`）
            "chords" -> ext == "png" && name.contains("和弦")
            // 钢琴版 = 鋼琴版 ∪ png（不含其它；2026-12-27 起 249 已补原版鋼琴版，无互补音源）
            "piano" -> ext != "png" && name.contains("鋼琴版")
            // 人声版 = 人聲版 ∪ 合唱（`3`/`389` 四部合唱）∪ 7 首鋼琴版替代 ∪ png
            "vocal" -> ext != "png" &&
                (name.contains("人聲版") || name.contains("合唱") ||
                    (name.contains("鋼琴版") && number in VOCAL_PIANO_FALLBACK))
            // auto = scores ∪ piano ∪ vocal（并集；替代音源已被各自的规则覆盖）
            KIND_AUTO -> if (ext == "png") {
                name.contains("简谱") || name.contains("五线谱") || name.contains("和弦")
            } else {
                name.contains("鋼琴版") || name.contains("人聲版") || name.contains("合唱")
            }
            else -> false
        }
    }

    /** 从清单文本取 `kind`（`scores` / `piano` / `vocal`；无则空串） */
    private fun manifestKind(text: String): String {
        return try {
            val k = JSONObject(text).optString("kind")
            if (k in setOf("scores", "piano", "vocal", "chords")) k else ""
        } catch (_: Exception) {
            ""
        }
    }

    /** 解析 `ECHOHYMN-MANIFEST.json` → `{zip内路径: sha256}` */
    private fun parseManifest(text: String): Map<String, String>? {
        val array = try {
            JSONObject(text).optJSONArray("files")
        } catch (_: Exception) {
            null
        } ?: return null
        val map = HashMap<String, String>()
        for (i in 0 until array.length()) {
            try {
                val item = array.getJSONObject(i)
                val path = item.optString("path")
                val sha = item.optString("sha256")
                if (path.isNotEmpty() && sha.isNotEmpty()) map[path] = sha
            } catch (_: Exception) {
            }
        }
        return if (map.isNotEmpty()) map else null
    }

    /** 保存清单副本，供「素材自检」使用（`files/pack_manifests/<name>.json`） */
    private fun saveManifest(root: File, text: String) {
        try {
            val dir = File(root, "pack_manifests")
            dir.mkdirs()
            val name = try {
                JSONObject(text).optString("name")
            } catch (_: Exception) {
                ""
            }
            val safe = name.ifEmpty { "pack-${System.currentTimeMillis()}" }
                .replace(Regex("[^A-Za-z0-9._-]"), "_")
            File(dir, "$safe.json").writeText(text)
        } catch (_: Exception) {
        }
    }

    /**
     * 写临时文件 → 边写边算 SHA-256 → 与清单比对 → 通过才 rename（覆盖同名）。
     * 返回 `ok` / `corrupt`（哈希不符）/ `error`（IO 失败）。
     */
    private fun writeWithCheck(zip: ZipInputStream, target: File, expectSha: String?): String {
        val tmp = File(target.parentFile, target.name + ".tmp")
        return try {
            target.parentFile?.mkdirs()
            val digest = MessageDigest.getInstance("SHA-256")
            tmp.outputStream().use { out ->
                val buffer = ByteArray(1 shl 16)
                while (true) {
                    val read = zip.read(buffer)
                    if (read <= 0) break
                    digest.update(buffer, 0, read)
                    out.write(buffer, 0, read)
                }
            }
            if (expectSha != null) {
                val actual = digest.digest().joinToString("") { "%02x".format(it) }
                if (!actual.equals(expectSha, ignoreCase = true)) {
                    tmp.delete()
                    return "corrupt"
                }
            }
            if (target.exists()) target.delete()
            if (tmp.renameTo(target)) "ok" else "error"
        } catch (_: Exception) {
            tmp.delete()
            "error"
        }
    }

    /**
     * 全量素材自检：按已保存清单核对存在性与 SHA-256，并按类型（扫描图 / 钢琴音频 /
     * 人声音频）分别汇总。
     *
     * **2026-12-06（用户要求）**：
     * 1. **按 `path` 去重**——多个包的清单会登记同一文件（同名覆盖），逐条累加会让
     *    「已校验 / 正常」大于实体文件数（旧 NG-13 的计数虚高）；去重后计数与实体一致。
     * 2. 新增 `categories`：`expected`（完整版应有，数据集口径常量）+
     *    `present`（设备上**实体文件**数，直接扫 `Hymn_Downloads`，不依赖清单）+
     *    `missing` / `corrupt`（清单登记但缺 / 哈希不符）。
     */
    private fun verifyInstalled(root: File): Map<String, Any> {
        var checked = 0
        var ok = 0
        var missing = 0
        var corrupt = 0
        val details = ArrayList<String>()
        val missByCat = HashMap<String, Int>()
        val badByCat = HashMap<String, Int>()

        // 1) 读清单：**保留所属包的 kind**（2026-12-12）
        //
        // 不能按文件名归类：缺口互补的替代音源会让口径错位——7 首 `鋼琴版` 打进人声包；
        // 按文件名算会虚报「钢琴缺 1、人声缺 9」，
        // 而实际一个文件都不缺（用户实机截图：已校验 2070 / 正常 2070 / 缺失 0）。
        val entries = ArrayList<ManifestEntry>()
        val kindsByPath = HashMap<String, MutableSet<String>>()
        val dir = File(root, "pack_manifests")
        dir.listFiles()?.forEach { file ->
            try {
                val obj = JSONObject(file.readText())
                val array = obj.optJSONArray("files") ?: return@forEach
                val packKind = obj.optString("kind")
                for (i in 0 until array.length()) {
                    val item = array.getJSONObject(i)
                    val rel = item.optString("path")
                    val sha = item.optString("sha256")
                    if (rel.isEmpty() || sha.isEmpty()) continue
                    // 包类别优先；老清单没有 kind 时退回文件名规则
                    val kind = if (CATEGORY_META.containsKey(packKind)) packKind
                    else (categoryOf(rel) ?: continue)
                    entries.add(ManifestEntry(rel, sha, kind))
                    kindsByPath.getOrPut(rel.lowercase()) { HashSet() }.add(kind)
                }
            } catch (_: Exception) {
            }
        }

        // 2) 逐条核对：同一路径只核一次（互补音源被两个包登记）；
        //    缺失/损坏按「该路径属于哪几个类别」各记一次。
        val seenPaths = HashSet<String>()
        entries.forEach { e ->
            val key = e.rel.lowercase()
            if (!seenPaths.add(key)) return@forEach
            val kinds = kindsByPath[key] ?: setOf(e.kind)
            checked++
            val target = File(root, e.rel)
            if (!target.exists()) {
                missing++
                kinds.forEach { c -> missByCat[c] = (missByCat[c] ?: 0) + 1 }
                if (details.size < 20) details.add("缺失：${e.rel}")
                return@forEach
            }
            if (sha256File(target).equals(e.sha, ignoreCase = true)) {
                ok++
            } else {
                corrupt++
                kinds.forEach { c -> badByCat[c] = (badByCat[c] ?: 0) + 1 }
                if (details.size < 20) details.add("损坏：${e.rel}")
            }
        }

        // 3) 实体文件计数：先按**清单 kind** 归属，不在任何清单里的才退回文件名规则；
        //    「类别|相对路径」去重 → 互补音源在两个类别里各算一次（与「完整版应有」同口径）。
        val counted = HashSet<String>()
        val mediaRoot = File(root, "Hymn_Downloads")
        mediaRoot.walkTopDown().forEach { f ->
            if (!f.isFile) return@forEach
            if (f.name.endsWith(".tmp")) return@forEach
            // 注意：清单里的 path 带 `Hymn_Downloads/` 前缀，而 walking 起点是 mediaRoot
            // → 必须补回前缀，否则 kindsByPath 永远命中不到（会静默退回文件名归类）。
            val rel = "Hymn_Downloads/" + f.relativeTo(mediaRoot).invariantSeparatorsPath
            val kinds = kindsByPath[rel.lowercase()] ?: setOfNotNull(categoryOf(f.name))
            kinds.forEach { k -> counted.add("$k|${rel.lowercase()}") }
        }
        val presentByCat = HashMap<String, Int>()
        counted.forEach { key ->
            val cat = key.substringBefore('|')
            presentByCat[cat] = (presentByCat[cat] ?: 0) + 1
        }

        val categories = CATEGORY_META.map { (cat, meta) ->
            mapOf(
                "id" to cat,
                "label" to meta.second,
                "expected" to meta.first,
                "present" to (presentByCat[cat] ?: 0),
                "missing" to (missByCat[cat] ?: 0),
                "corrupt" to (badByCat[cat] ?: 0)
            )
        }

        return mapOf(
            "checked" to checked,
            "ok" to ok,
            "missing" to missing,
            "corrupt" to corrupt,
            "details" to details,
            "categories" to categories
        )
    }

    /** 清单条目：相对路径 + 期望 SHA-256 + 所属数据包类别 */
    private data class ManifestEntry(val rel: String, val sha: String, val kind: String)

    /**
     * 文件 → 类别（`scores` / `piano` / `vocal`；不认识返回 null）
     *
     * 判据与 [packAllowed] 一致，但只看文件名（自检时清单路径与实体文件都可能来自
     * 不同入口，用同一条规则才能把「现有 / 缺失 / 损坏」对到同一类别上）。
     */
    private fun categoryOf(pathOrName: String): String? {
        val name = pathOrName.substringAfterLast('/')
        if (name.isEmpty()) return null
        val ext = name.substringAfterLast('.', "").lowercase()
        return when {
            ext == "png" -> when {
                // 2026-12-21：和弦谱（`<编号>_和弦.png` / `_和弦_2.png`）
                name.contains("和弦") -> "chords"
                name.contains("简谱") || name.contains("五线谱") -> "scores"
                else -> null
            }
            ext in setOf("m4a", "mp3") -> when {
                name.contains("鋼琴版") -> "piano"
                name.contains("人聲版") || name.contains("合唱") -> "vocal"
                else -> null
            }
            else -> null
        }
    }

    private fun sha256File(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().use { input ->
            val buffer = ByteArray(1 shl 16)
            var inWindow = 0
            var windowStart = System.currentTimeMillis()
            while (true) {
                val read = input.read(buffer)
                if (read <= 0) break
                digest.update(buffer, 0, read)
                inWindow += read
                // 自检同样节流（大文件读盘 + 哈希会占满 CPU/IO）
                if (inWindow >= PACE_WINDOW_BYTES) {
                    inWindow = 0
                    val now = System.currentTimeMillis()
                    paceWork(now - windowStart)
                    windowStart = System.currentTimeMillis()
                }
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }

    companion object {
        private const val TAG = "EchoHymn"
        private const val REQ_ZIP = 2002
        private const val MANIFEST_NAME = "ECHOHYMN-MANIFEST.json"

        /** 导入 / 自检节流：单次最多休眠毫秒数（见 [paceWork]） */
        private const val PACE_MAX_SLEEP_MS = 40L

        /** 导入 / 自检节流：自检按「每读满 4 MB」为一个节流窗口 */
        private const val PACE_WINDOW_BYTES = 4 shl 20

        /** 单一入口：类别由包内清单 `kind` 自动识别 */
        private const val KIND_AUTO = "auto"

        /**
         * 自检分类口径：`类别 → (完整版应有文件数, 中文名)`
         *
         * 数值来自数据包清单（`installer/output/android` 下各包的 `files` 字段合计）：
         * - 扫描图 = 474 首 × （简谱 + 五线谱）= **948**（单包 `scores-all`）
         * - 钢琴音频 = 237 + 237 = **474**（`piano-0-237` / `piano-238-474`）
         * - 人声音频 = **769**（`vocal-part1` 486 + `vocal-part2` 283，**全量**口径：
         *   人聲版 + 四部合唱版 + 四部合唱-1~4部版 + 7 首鋼琴音源替代，同曲内容去重后；
         *   2026-12-27 官网新增 22 首四部合唱类 5 条音频 → 659 → 769）
         *   其中**可播**只有 474 条（`allowedAudioVersions` 白名单：合唱分部版不呈现）
         *
         * 重建数据包（`tools/build_android_media_packs.py`）后若条目数变化，需同步这里。
         */
        private val CATEGORY_META = linkedMapOf(
            "scores" to (948 to "扫描图"),
            "piano" to (474 to "钢琴音频"),
            "vocal" to (769 to "人声音频"),
            // 2026-12-21：和弦谱（每首 **1 张**：8 首占 2 页的已上下拼成一张 → 472 张）
            "chords" to (472 to "和弦谱"),
        )

        /** 人声版 7 首「云端无原版 → 用鋼琴版替代」的曲目编号（同上） */
        private val VOCAL_PIANO_FALLBACK = setOf(
            "178", "255", "268", "274_b", "308", "386", "387",
        )
    }
}
