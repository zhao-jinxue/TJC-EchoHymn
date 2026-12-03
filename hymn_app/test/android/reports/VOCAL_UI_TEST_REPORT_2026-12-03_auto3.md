# Android UI 动作测试报告（2026-12-03）

> 自动生成：`tools/android_ui_action_test.ps1`（adb dump → tap → screencap → 视觉复核）。
> 轮次：**vocal** ｜ 用例来源：`hymn_app/test/android/ui_action_test_cases.md`
> 设备：`sdk_gphone64_x86_64` / Android 16 / 1080x2400 / 420dpi ≈ 411.4x914.3dp
> 被测包：`com.echohymn.app.lite` v1.9.12 ｜ 截图目录：`_shots/android/`（1 张）
> 判定：确定性证据（语义树文本 / bounds / logcat）为主，视觉模型只作描述性复核，不改判。

## 一、结论

- 共 **5** 条：**OK 1** ／ **NG 0** ／ N/A 4
- **本轮无 NG。**

## 二、OK / NG 明细

### B. 顶栏

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| B02 | 观察标题 | 仅「第 N 首《名称》」，无「浏览 ·」等前缀 | OK | [B02.png](../../_shots/android/B02.png)<br>断言全部通过 |

### F. 歌词页

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| F07 | 长句（>30 字） | 自动折行、无横向溢出、字号按高度填满 | N/A | 播放中语义树不可读（uiautomator dump 连续失败）→ 先暂停播放再重跑 |

### J. 数据导入与完整性校验（形态轮）

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| J04 | 导入后免重启 | 模式行/播放条/标题语义即时刷新 | N/A | 播放中语义树不可读（uiautomator dump 连续失败）→ 先暂停播放再重跑 |
| J05 | 素材自检 | 与导入数一致 | N/A | 播放中语义树不可读（uiautomator dump 连续失败）→ 先暂停播放再重跑 |

### M. 持久化与容错

| 编号 | 动作组合 | 预测结果 | 结果 | 证据 / 说明 |
| --- | --- | --- | --- | --- |
| M01 | 改主题/字号/歌词字号/模式/锚点后重启 | 全部恢复 | N/A | 播放中语义树不可读（uiautomator dump 连续失败）→ 先暂停播放再重跑 |

## 三、NG 现象详情

（无）
## 四、N/A 说明（当轮不适用）

| 编号 | 动作组合 | 原因 |
| --- | --- | --- |
| F07 | 长句（>30 字） | 播放中语义树不可读（uiautomator dump 连续失败）→ 先暂停播放再重跑 |
| J04 | 导入后免重启 | 播放中语义树不可读（uiautomator dump 连续失败）→ 先暂停播放再重跑 |
| J05 | 素材自检 | 播放中语义树不可读（uiautomator dump 连续失败）→ 先暂停播放再重跑 |
| M01 | 改主题/字号/歌词字号/模式/锚点后重启 | 播放中语义树不可读（uiautomator dump 连续失败）→ 先暂停播放再重跑 |

## 五、附录

### 5.1 环境与命令

```powershell
adb devices
pwsh -NoProfile -File tools\android_ui_action_test.ps1 -Round vocal
```

### 5.2 logcat 异常（overflow / FATAL）

```text
--------- beginning of main
12-03 15:08:32.858   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(2)
12-03 15:08:32.967   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(7)
12-03 15:08:33.000  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:08:33.017  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:08:33.035  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:08:33.121   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(26)
--------- beginning of system
12-03 15:08:33.392   703  2105 I ActivityManager: Force stopping com.echohymn.app.lite appid=10234 user=0: from pid 17876
12-03 15:08:33.397   703  2105 I ActivityManager: Killing 17389:com.echohymn.app.lite/u0a234 (adj 0): stop com.echohymn.app.lite due to from pid 17876
12-03 15:08:33.398   636   636 I ResourceManagerMetrics: pushConcurrentUsageReport: No Video Codec Entry for Application[pid(17389): uid(10234)]
12-03 15:08:33.398   636   636 I ResourceManagerMetrics: pushConcurrentUsageReport: Concurrent Codec Usage Report for the Process[pid(17389): uid(10234)] is Peak { AudioDec[ SW: 1 ] } Peak Pixels: 0
12-03 15:08:33.398   703  2902 E AppOps  : attributionTag  not declared in manifest of com.echohymn.app.lite
12-03 15:08:33.398   703  2902 E AppOps  : Operation not started: uid=10234 pkg=com.echohymn.app.lite(null) op=CONTROL_AUDIO
12-03 15:08:33.398   703  2902 E AppOps  : attributionTag  not declared in manifest of com.echohymn.app.lite
12-03 15:08:33.398   703  2902 E AppOps  : Operation not started: uid=10234 pkg=com.echohymn.app.lite(null) op=CONTROL_AUDIO_PARTIAL
12-03 15:08:33.404   703  2105 E AppOps  : Operation not started: uid=10234 pkg=com.echohymn.app.lite(null) op=START_FOREGROUND
12-03 15:08:33.405   703  2105 W ActivityTaskManager: Force removing ActivityRecord{44481228 u0 com.echohymn.app.lite/com.echohymn.app.MainActivity t644 f}}: app died, no saved state
12-03 15:08:33.408   562   615 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.408   968  1034 V WindowManagerShell: Transition requested (#276): android.os.BinderProxy@21f234c TransitionRequestInfo { type = CLOSE, triggerTask = TaskInfo{userId=0 taskId=644 effectiveUid=10234 displayId=0 isRunning=false baseIntent=Intent { flg=0x10000000 cmp=com.echohymn.app.lite/com.echohymn.app.MainActivity } baseActivity=null topActivity=null origActivity=null realActivity=ComponentInfo{com.echohymn.app.lite/com.echohymn.app.MainActivity} numActivities=0 lastActiveTime=178287141 supportsMultiWindow=true resizeMode=1 isResizeable=true minWidth=-1 minHeight=-1 defaultMinSize=220 token=WCT{android.window.IWindowContainerToken$Stub$Proxy@ccb5f95} topActivityType=1 pictureInPictureParams=null shouldDockBigOverlays=false launchIntoPipHostTaskId=-1 lastParentTaskIdBeforePip=-1 displayCutoutSafeInsets=Rect(0, 0 - 0, 0) topActivityInfo=null launchCookies=[] positionInParent=Point(0, 0) parentTaskId=-1 isFocused=true isVisible=true isVisibleRequested=true isTopActivityNoDisplay=false isSleeping=false locusId=null displayAreaFeatureId=1 isTopActivityTransparent=false isActivityStackTransparent=true lastNonFullscreenBounds=Rect(284, 660 - 796, 1740) capturedLink=null capturedLinkTimestamp=0 requestedVisibleTypes=-9 topActivityRequestOpenInBrowserEducationTimestamp=0 appCompatTaskInfo=AppCompatTaskInfo { topActivityInSizeCompat=false eligibleForLetterboxEducation= false isLetterboxEducationEnabled= false isLetterboxDoubleTapEnabled= false eligibleForUserAspectRatioButton= false topActivityBoundsLetterboxed= false isFromLetterboxDoubleTap= false topActivityLetterboxVerticalPosition= -1 topActivityLetterboxHorizontalPosition= -1 topActivityLetterboxWidth=-1 topActivityLetterboxHeight=-1 topActivityAppBounds=Rect(0, 0 - 0, 0) isUserFullscreenOverrideEnabled=false isSystemFullscreenOverrideEnabled=false hasMinAspectRatioOverride=false topActivityLetterboxBounds=null cameraCompatTaskInfo=CameraCompatTaskInfo { freeformCameraCompatMode=undefined}} topActivityMainWindowFrame=null}, pipChange = null, remoteTransition = null, displayChange = null, flags = 0, debugId = 276 }
12-03 15:08:33.409   703   923 D BackgroundInstallControlService: Package event received: 0
12-03 15:08:33.409   703   923 D BackgroundInstallControlService: Package event received: 0
12-03 15:08:33.415   562  1204 I BpBinder: onLastStrongRef automatically unlinking death recipients: 
12-03 15:08:33.416   703  7035 I AS.AudioService: AudioHardening background playback would be muted for com.echohymn.app.lite (10234), level: partial
12-03 15:08:33.419  1093  1093 D ViewRootImpl: Skipping stats log for color mode
12-03 15:08:33.420   703  7035 I AppWidgetServiceImpl: startListening() 0
12-03 15:08:33.420   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.420   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.420   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.420   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.420   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.420   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.420   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.421  1093  1093 D StatsLog: LAUNCHER_ONRESUME
12-03 15:08:33.421   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.420   486   550 I netd    : tetherGetStats() -> {[]} <0.29ms>
12-03 15:08:33.426   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.427   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.427   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.427   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.427   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.427   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.427   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.427   968  1034 D WindowManagerShell: setLauncherKeepClearAreaHeight: visible=true, height=527
12-03 15:08:33.428   703   923 D BackgroundInstallControlService: Package event received: 0
12-03 15:08:33.429   703   923 D BackgroundInstallControlService: Package event received: 0
12-03 15:08:33.429   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
--------- beginning of kernel
12-03 15:08:33.372     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3164 buffers allocated for a total size of 428192
12-03 15:08:33.430   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.430   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.430   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.430   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.430   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.430   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.431   703  2105 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:33.432   703   825 W InputDispatcher: channel '5ddfbe1 com.echohymn.app.lite/com.echohymn.app.MainActivity' ~ Consumer closed input channel or an error occurred.  events=0x9
12-03 15:08:33.432   703   825 E InputDispatcher: channel '5ddfbe1 com.echohymn.app.lite/com.echohymn.app.MainActivity' ~ Channel is unrecoverably broken and will be disposed!
12-03 15:08:33.433   703   825 I WindowManager: WINDOW DIED Window{5ddfbe1 u0 com.echohymn.app.lite/com.echohymn.app.MainActivity}
12-03 15:08:33.433  1093  1156 D QuickstepModelDelegate: notifyAppTargetEvent action=1 launchLocation=workspace/0/[-1,-1]/[1,1]
12-03 15:08:33.434   703  2105 W ProcessStats: Tracking association SourceState{d315a5c com.google.android.googlequicksearchbox:search/10147 Service #21059} whose proc state 8 is better than process ProcessState{53968ce com.google.android.webview:sandboxed_process0:org.chromium.content.app.SandboxedProcessService0:0/10147 pkg=com.google.android.googlequicksearchbox} proc state 15 (5 skipped)
12-03 15:08:33.436   703  2105 I AppsFilter: interaction: PackageSetting{43a6109 com.android.microdroid.empty_payload/10202} -> PackageSetting{6dde448 com.echohymn.app.lite/10234} BLOCKED
12-03 15:08:33.436   703  2105 I AppsFilter: interaction: PackageSetting{7df4d2f com.echohymn.adbime/10231} -> PackageSetting{6dde448 com.echohymn.app.lite/10234} BLOCKED
12-03 15:08:33.436   562   562 I BpBinder: onLastStrongRef automatically unlinking death recipients: 
12-03 15:08:33.436  1093  1093 D NexusLauncherModelDelegate: notifySmartspaceEvent: SmartspaceTargetEvent{mSmartspaceTarget=null, mSmartspaceActionId='null', mEventType=6}
12-03 15:08:33.446   489   489 I Zygote  : Process 17389 exited due to signal 9 (Killed)
12-03 15:08:33.447   703  2427 I MediaSessionStack: removeSession | record: com.echohymn.app.lite/media-session/89 (userId=0)
12-03 15:08:33.447   703  2427 D MediaSessionService: destroySessionLocked: record=com.echohymn.app.lite/media-session/89 (userId=0)
12-03 15:08:33.447   703  1763 I MediaFocusControl: AudioFocus  removeFocusStackEntryOnDeath(): removing entry for android.os.BinderProxy@cb36ec7
12-03 15:08:33.447   703   912 W ActivityManager: pid 703 system sent binder code 2 with flags 1 to frozen apps and got error -32
12-03 15:08:33.447   636   636 D NuPlayerDriver: reset(0x74cd48e290d0) at state 5
12-03 15:08:33.447   703   912 V MediaSessionRecord: Exception while executing: pushSessionDestroyed, this=com.echohymn.app.lite/media-session/89 (userId=0), callback package=com.echohymn.app.lite, exception=android.os.DeadObjectException
12-03 15:08:33.391     0     0 I binder  : undelivered transaction 15354364, process died.
12-03 15:08:33.458   968  1168 D MediaDataManager: session destroyed for 0|com.echohymn.app.lite|1124|null|10234
12-03 15:08:33.458   968  1168 D MediaDataManager: Removing still-active player 0|com.echohymn.app.lite|1124|null|10234
12-03 15:08:33.463   703   752 I libprocessgroup: Removed cgroup /sys/fs/cgroup/apps/uid_10234/pid_17389
12-03 15:08:33.469   703   735 I WindowManager: WIN DEATH: Window{5ddfbe1 u0 com.echohymn.app.lite/com.echohymn.app.MainActivity EXITING}
12-03 15:08:33.477   703   743 V WindowManager: Unknown focus tokens, dropping reportFocusChanged
12-03 15:08:33.483   703   703 E AppOps  : Operation not started: uid=10234 pkg=com.echohymn.app.lite(null) op=WAKE_LOCK
12-03 15:08:33.483  1048  1048 I PlayerSettingsManager: getPlayerRepeatMode: no active player
12-03 15:08:33.483  1048  1048 I PlayerSettingsManager: getPlayerShuffleMode: no active player
12-03 15:08:33.483  1048  1048 I PlayerSettingsManager: updateRemoteDevice: STATE_REPEAT_OFF, STATE_SHUFFLE_OFF
12-03 15:08:33.483  1048  1048 I bluetooth: system/btif/avrcp/avrcp_service.cc:582 SendPlayerSettingsChanged: {attribute=PlayerAttribute::REPEAT : value=PlayerRepeatValue::OFF}, {attribute=PlayerAttribute::SHUFFLE : value=PlayerShuffleValue::OFF}
12-03 15:08:33.485   703   744 W ActivityTaskManager: Unable to send transaction to client proc com.echohymn.app.lite: no app thread
12-03 15:08:33.485   703  7035 V ActivityManager: Got obituary of 17389:com.echohymn.app.lite
12-03 15:08:33.486   703   923 D BackgroundInstallControlService: Package event received: 0
12-03 15:08:33.497  1093  1093 D BaseDepthController: setSurface:
12-03 15:08:33.497  1093  1093 D BaseDepthController: 	mWaitingOnSurfaceValidity: false
12-03 15:08:33.497  1093  1093 D BaseDepthController: 	mBaseSurface: Surface(name=com.google.android.apps.nexuslauncher/com.google.android.apps.nexuslauncher.NexusLauncherActivity)/@0xf921164
12-03 15:08:33.497  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:33.498  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:33.498  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:33.498  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:33.498  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:33.504  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:08:33.514   703  5917 I ImeTracker: com.echohymn.app.lite:6a30b211: onRequestHide at ORIGIN_SERVER reason HIDE_REMOVE_CLIENT fromUser false
12-03 15:08:33.515  1083  1083 D CarrierSvcBindHelper: onHandleForceStop: [com.echohymn.app.lite]
12-03 15:08:33.521   703  5917 I ImeTracker: com.echohymn.app.lite:6a30b211: onCancelled at PHASE_SERVER_SHOULD_HIDE
12-03 15:08:33.523   703  7035 W AS.PlaybackActivityMon: No piid assigned for invalid/internal port id 59
12-03 15:08:33.523  1083  1083 D CarrierSvcBindHelper: No carrier app for: 0
12-03 15:08:33.533  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:08:33.533  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:33.533  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:33.533  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:33.533  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:08:33.534  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:08:33.538   968  1888 V WindowManagerShell: onTransitionReady(transaction=3019362036552)
12-03 15:08:33.539   968  1034 V WindowManagerShell: onTransitionReady (#276) android.os.BinderProxy@21f234c: {id=276 t=CLOSE f=0x0 trk=0 r=[0@Point(0, 0)] c=[
12-03 15:08:33.539   968  1034 V WindowManagerShell:         {m=TO_FRONT f=SHOW_WALLPAPER|MOVE_TO_TOP leash=Surface(name=Task=1)/@0x10fec9b sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0 taskParent=-1},
12-03 15:08:33.539   968  1034 V WindowManagerShell:         {m=CLOSE f=NONE leash=Surface(name=Task=644)/@0x8c12838 sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0 taskParent=-1},
12-03 15:08:33.539   968  1034 V WindowManagerShell:         {m=TO_FRONT f=IS_WALLPAPER leash=Surface(name=WallpaperWindowToken{9127e showWhenLocked=false})/@0x7cf6011 sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0}
12-03 15:08:33.539   968  1034 V WindowManagerShell:     ]}
12-03 15:08:33.540   636 17576 I hw-BpHwBinder: onLastStrongRef automatically unlinking death recipients
12-03 15:08:33.540   642 29462 I hw-BpHwBinder: onLastStrongRef automatically unlinking death recipients
12-03 15:08:33.543   703   835 I system_server: AssetManager2(0x7dd513ff63d8) locale list changing from [] to [en-US]
12-03 15:08:33.543   968  1034 V WindowManagerShell: Playing animation for (#276) android.os.BinderProxy@21f234c@0
12-03 15:08:33.544   968  1034 V ShellRecents: RecentsTransitionHandler.startAnimation: no controller found
12-03 15:08:33.544   968  1034 V WindowManagerShell: Transition doesn't have explicit remote, search filters for match for {id=276 t=CLOSE f=0x0 trk=0 r=[0@Point(0, 0)] c=[{m=TO_FRONT f=SHOW_WALLPAPER|MOVE_TO_TOP leash=Surface(name=Task=1)/@0x10fec9b sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0 taskParent=-1},{m=CLOSE f=NONE leash=Surface(name=Task=644)/@0x8c12838 sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0 taskParent=-1},{m=TO_FRONT f=IS_WALLPAPER leash=Surface(name=WallpaperWindowToken{9127e showWhenLocked=false})/@0x7cf6011 sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0}]}
12-03 15:08:33.544   968  1034 V WindowManagerShell:  Checking filter Pair{{types=[] flags=0x0] notFlags=0x0 checks=[{atype=undefined independent=true modes=[CLOSE,TO_BACK] flags=IN_TASK_WITH_EMBEDDED_ACTIVITY mustBeTask=false order=ANY topActivity=null launchCookie=null taskFragmentToken=android.os.BinderProxy@b9b67c7 windowingMode=undefined}]} RemoteTransition { remoteTransition = android.window.IRemoteTransition$Stub$Proxy@5b401f4, appThread = android.app.IApplicationThread$Stub$Proxy@cf55d1d, debugName = overlayBackTransition }}
12-03 15:08:33.544   968  1034 V WindowManagerShell:  Checking filter Pair{{types=[] flags=0x0] notFlags=0x0 checks=[{atype=dream independent=true modes=[OPEN,TO_FRONT] flags=NONE mustBeTask=false order=ANY topActivity=null launchCookie=null windowingMode=undefined},{atype=home independent=true modes=[CLOSE,TO_BACK] flags=NONE mustBeTask=false order=ANY topActivity=null launchCookie=null windowingMode=undefined}]} RemoteTransition { remoteTransition = android.window.IRemoteTransition$Stub$Proxy@845ab92, appThread = android.app.IApplicationThread$Stub$Proxy@4dcb963, debugName = LauncherToDream }}
12-03 15:08:33.544   968  1034 V WindowManagerShell:  Checking filter Pair{{types=[] flags=0x0] notFlags=0x100 checks=[{atype=home independent=true modes=[OPEN,TO_FRONT] flags=NONE mustBeTask=false order=TOP topActivity=ComponentInfo{com.google.android.apps.nexuslauncher/com.google.android.apps.nexuslauncher.NexusLauncherActivity} launchCookie=null windowingMode=undefined},{atype=standard independent=true modes=[CLOSE,TO_BACK] flags=NONE mustBeTask=false order=ANY topActivity=null launchCookie=null windowingMode=undefined},{NOT atype=undefined independent=true modes=[] flags=NONE mustBeTask=true order=ANY topActivity=null launchCookie=null customAnim=true windowingMode=undefined}]} RemoteTransition { remoteTransition = android.window.IRemoteTransition$Stub$Proxy@8094960, appThread = android.app.IApplicationThread$Stub$Proxy@8fae19, debugName = QuickstepLaunchHome }}
12-03 15:08:33.544   968  1034 D RemoteTransitionHandler: Found filterPair{{types=[] flags=0x0] notFlags=0x100 checks=[{atype=home independent=true modes=[OPEN,TO_FRONT] flags=NONE mustBeTask=false order=TOP topActivity=ComponentInfo{com.google.android.apps.nexuslauncher/com.google.android.apps.nexuslauncher.NexusLauncherActivity} launchCookie=null windowingMode=undefined},{atype=standard independent=true modes=[CLOSE,TO_BACK] flags=NONE mustBeTask=false order=ANY topActivity=null launchCookie=null windowingMode=undefined},{NOT atype=undefined independent=true modes=[] flags=NONE mustBeTask=true order=ANY topActivity=null launchCookie=null customAnim=true windowingMode=undefined}]} RemoteTransition { remoteTransition = android.window.IRemoteTransition$Stub$Proxy@8094960, appThread = android.app.IApplicationThread$Stub$Proxy@8fae19, debugName = QuickstepLaunchHome }}
12-03 15:08:33.544   968  1034 V WindowManagerShell:  Delegate animation for (#276) to RemoteTransition { remoteTransition = android.window.IRemoteTransition$Stub$Proxy@8094960, appThread = android.app.IApplicationThread$Stub$Proxy@8fae19, debugName = QuickstepLaunchHome }
12-03 15:08:33.544   636 17570 D NuPlayerDriver: notifyResetComplete(0x74cd48e290d0)
12-03 15:08:33.544   636   636 D AudioTrack: stop(59): called with 0 frames delivered
12-03 15:08:33.544   642 29462 I hw-BpHwBinder: onLastStrongRef automatically unlinking death recipients
12-03 15:08:33.545   642 29462 D BufferPoolAccessor2.0: bufferpool2 0x7c1b3e018508 : 0(0 size) total buffers - 0(0 size) used buffers - 0/0 (recycle/alloc) - 0/0 (fetch/transfer)
12-03 15:08:33.545   642 29462 D BufferPoolAccessor2.0: Destruction - bufferpool2 0x7c1b3e018508 cached: 0/0M, 0/0% in use; allocs: 0, 0% recycled; transfers: 0, 0% unfetched
12-03 15:08:33.544   703   903 I AppWidgetServiceImpl: Received broadcast: android.intent.action.PACKAGE_RESTARTED on user 0
12-03 15:08:33.559  1093  1093 D StateManager: createAtomicAnimation - fromState: Background, toState: Normal, partial trace:
12-03 15:08:33.559  1093  1093 D StateManager: 	at com.android.quickstep.util.WorkspaceRevealAnim.prepareToAnimate(go/retraceme 43e00d9cd0eb17b3d9dd30fc1741b1c71445c4c0f7c8c9b81300265c86c5b873:22)
12-03 15:08:33.559  1093  1093 D StateManager: 	at com.android.quickstep.util.WorkspaceRevealAnim.<init>(go/retraceme 43e00d9cd0eb17b3d9dd30fc1741b1c71445c4c0f7c8c9b81300265c86c5b873:11)
12-03 15:08:33.559  1093  1093 D StateManager: 	at com.android.launcher3.QuickstepTransitionManager.createWallpaperOpenAnimations(go/retraceme 43e00d9cd0eb17b3d9dd30fc1741b1c71445c4c0f7c8c9b81300265c86c5b873:339)
12-03 15:08:33.560  1093  1093 D b/311077782: LauncherAnimationRunner.setAnimation
12-03 15:08:33.560   558   593 W AudioFlinger: session id 481 not found for pid 17389
12-03 15:08:33.561   703   903 I AppWidgetServiceImpl: Updating package stopped masked state for uid 10234 package com.echohymn.app.lite isStopped true
12-03 15:08:33.562   968   968 D NotificationMediaManager: Not dismissing 0|com.echohymn.app.lite|1124|null|10234 because it was removed by the system
12-03 15:08:33.562   703   740 V WindowManager: Sent Transition (#276) createdAt=12-03 15:08:33.405 via request=TransitionRequestInfo { type = CLOSE, triggerTask = TaskInfo{userId=0 taskId=644 effectiveUid=10234 displayId=0 isRunning=false baseIntent=Intent { flg=0x10000000 cmp=com.echohymn.app.lite/com.echohymn.app.MainActivity } baseActivity=null topActivity=null origActivity=null realActivity=ComponentInfo{com.echohymn.app.lite/com.echohymn.app.MainActivity} numActivities=0 lastActiveTime=178287141 supportsMultiWindow=true resizeMode=1 isResizeable=true minWidth=-1 minHeight=-1 defaultMinSize=220 token=WCT{RemoteToken{be6b3a6 Task{3afe115 #644 type=standard I=com.echohymn.app.lite/com.echohymn.app.MainActivity}}} topActivityType=1 pictureInPictureParams=null shouldDockBigOverlays=false launchIntoPipHostTaskId=-1 lastParentTaskIdBeforePip=-1 displayCutoutSafeInsets=Rect(0, 0 - 0, 0) topActivityInfo=null launchCookies=[] positionInParent=Point(0, 0) parentTaskId=-1 isFocused=true isVisible=true isVisibleRequested=true isTopActivityNoDisplay=false isSleeping=false locusId=null displayAreaFeatureId=1 isTopActivityTransparent=false isActivityStackTransparent=true lastNonFullscreenBounds=Rect(284, 660 - 796, 1740) capturedLink=null capturedLinkTimestamp=0 requestedVisibleTypes=-9 topActivityRequestOpenInBrowserEducationTimestamp=0 appCompatTaskInfo=AppCompatTaskInfo { topActivityInSizeCompat=false eligibleForLetterboxEducation= false isLetterboxEducationEnabled= false isLetterboxDoubleTapEnabled= false eligibleForUserAspectRatioButton= false topActivityBoundsLetterboxed= false isFromLetterboxDoubleTap= false topActivityLetterboxVerticalPosition= -1 topActivityLetterboxHorizontalPosition= -1 topActivityLetterboxWidth=-1 topActivityLetterboxHeight=-1 topActivityAppBounds=Rect(0, 0 - 0, 0) isUserFullscreenOverrideEnabled=false isSystemFullscreenOverrideEnabled=false hasMinAspectRatioOverride=false topActivityLetterboxBounds=null cameraCompatTaskInfo=CameraCompatTaskInfo { freeformCameraCompatMode=undefined}} topActivityMainWindowFrame=null}, pipChange = null, remoteTransition = null, displayChange = null, flags = 0, debugId = 276 }
12-03 15:08:33.562   703   740 V WindowManager:     startWCT=WindowContainerTransaction { changes= {} hops= [] errorCallbackToken=null taskFragmentOrganizer=null }
12-03 15:08:33.562   703   740 V WindowManager:     info={id=276 t=CLOSE f=0x0 trk=0 r=[0@Point(0, 0)] c=[
12-03 15:08:33.562   703   740 V WindowManager:         {WCT{RemoteToken{1acd625 Task{a0c893c #1 type=home}}} m=TO_FRONT f=SHOW_WALLPAPER|MOVE_TO_TOP leash=Surface(name=Task=1)/@0x6e562a2 sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0 taskParent=-1},
12-03 15:08:33.562   703   740 V WindowManager:         {WCT{RemoteToken{be6b3a6 Task{3afe115 #644 type=standard I=com.echohymn.app.lite/com.echohymn.app.MainActivity}}} m=CLOSE f=NONE leash=Surface(name=Task=644)/@0xb577ee8 sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0 taskParent=-1},
12-03 15:08:33.562   703   740 V WindowManager:         {m=TO_FRONT f=IS_WALLPAPER leash=Surface(name=WallpaperWindowToken{9127e showWhenLocked=false})/@0x994466d sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0}
12-03 15:08:33.562   703   740 V WindowManager:     ]}
12-03 15:08:33.562   703   835 I system_server: AssetManager2(0x7dd513f34af8) locale list changing from [] to [en-US]
12-03 15:08:33.567   703   743 W ActivityManager: setHasOverlayUi called on unknown pid: 17389
12-03 15:08:33.569   703   835 I system_server: AssetManager2(0x7dd513ff4ad8) locale list changing from [] to [en-US]
12-03 15:08:33.576   968  1034 V WindowManagerShell:  animated by com.android.wm.shell.transition.RemoteTransitionHandler@26ff0b6
12-03 15:08:33.576   968  1034 W Looper  : Slow dispatch took 36ms wmshell.main app=com.android.systemui main=false group=FOREGROUND h=android.os.Handler c=com.android.wm.shell.transition.Transitions$TransitionPlayerImpl$$ExternalSyntheticLambda0@64c650 m=0
12-03 15:08:33.593   703   834 I ImeTracker: com.google.android.apps.nexuslauncher:44d19290: onRequestHide at ORIGIN_SERVER reason HIDE_UNSPECIFIED_WINDOW fromUser false
12-03 15:08:33.609  1429  1429 I GoogleInputMethodService: GoogleInputMethodService.onFinishInput():2043 
12-03 15:08:33.612  1429  1429 I Module  : DeviceLockedStatusModuleProvider$Module.updateDeviceLockedStatus():100 repeatCheckTimes = 0, locked = false
12-03 15:08:33.613  1429  1429 I GoogleInputMethodService: GoogleInputMethodService.onStartInput():1293 onStartInput(EditorInfo{EditorInfo{packageName=com.google.android.apps.nexuslauncher, inputType=0, inputTypeString=NULL, enableLearning=false, autoCorrection=false, autoComplete=false, imeOptions=0, privateImeOptions=null, actionName=UNSPECIFIED, actionLabel=null, initialSelStart=-1, initialSelEnd=-1, initialCapsMode=0, label=null, fieldId=0, fieldName=null, extras=null, hintText=null, hintLocales=[]}}, false)
12-03 15:08:33.613  1093  1093 D InsetsController: hide(ime(), fromIme=false)
12-03 15:08:33.613  1093  1093 I ImeTracker: com.google.android.apps.nexuslauncher:44d19290: onCancelled at PHASE_CLIENT_ALREADY_HIDDEN
12-03 15:08:33.613  1429  1429 I Module  : DeviceLockedStatusModuleProvider$Module.updateDeviceLockedStatus():100 repeatCheckTimes = 1, locked = false
12-03 15:08:33.613   703  2105 W PackageConfigPersister: App-specific configuration not found for packageName: com.google.android.apps.nexuslauncher and userId: 0
12-03 15:08:33.620   703  8377 I ImeTracker: system_server:198057ec: onRequestHide at ORIGIN_SERVER reason IME_REQUESTED_CHANGED_LISTENER fromUser false
12-03 15:08:33.628   703   743 I ImeTracker: system_server:198057ec: onCancelled at PHASE_SERVER_SHOULD_HIDE
12-03 15:08:33.653   703   744 W ActivityTaskManager: Unable to send transaction to client proc com.echohymn.app.lite: no app thread
12-03 15:08:33.945  1093  1093 D WorkspaceRevealAnim: onAnimationEnd: workspace alpha = 1.0
12-03 15:08:33.952   968  1034 V WindowManagerShell: Transition animation finished (aborted=false), notifying core (#276) android.os.BinderProxy@21f234c@0
12-03 15:08:33.953   703   740 V WindowManager: Finish Transition (#276): created at 12-03 15:08:33.405 collect-started=0.018ms request-sent=0.077ms started=15.25ms ready=128.387ms sent=130.167ms commit=39.338ms finished=548.217ms
12-03 15:08:33.964   703  8377 E IPCThreadState: Binder transaction failure. id: 15355202, BR_*: 29189, error: -22 (Invalid argument)
12-03 15:08:33.964   703  8377 W ActivityManager: pid 703 system sent binder code 7 with flags 1 to frozen apps and got error -32
12-03 15:08:33.964   703  8377 D ActivityManager: Too many transaction errors, throttling freezer binder callback.
12-03 15:08:33.965   703  8377 W WindowManager: Exception thrown during dispatchAppVisibility Window{5ddfbe1 u0 com.echohymn.app.lite/com.echohymn.app.MainActivity EXITING}
12-03 15:08:33.965   703  8377 W WindowManager: android.os.DeadObjectException
12-03 15:08:33.965   703  8377 W WindowManager: 	at android.os.BinderProxy.transactNative(Native Method)
12-03 15:08:33.965   703  8377 W WindowManager: 	at android.os.BinderProxy.transact(BinderProxy.java:592)
12-03 15:08:33.965   703  8377 W WindowManager: 	at android.view.IWindow$Stub$Proxy.dispatchAppVisibility(IWindow.java:557)
12-03 15:08:33.965   703  8377 W WindowManager: 	at com.android.server.wm.WindowState.sendAppVisibilityToClients(WindowState.java:3151)
12-03 15:08:33.965   703  8377 W WindowManager: 	at com.android.server.wm.WindowContainer.sendAppVisibilityToClients(WindowContainer.java:1311)
12-03 15:08:33.965   703  8377 W WindowManager: 	at com.android.server.wm.WindowToken.setClientVisible(WindowToken.java:389)
12-03 15:08:33.965   703  8377 W WindowManager: 	at com.android.server.wm.ActivityRecord.setClientVisible(ActivityRecord.java:6650)
12-03 15:08:33.965   703  8377 W WindowManager: 	at com.android.server.wm.ActivityRecord.commitVisibility(ActivityRecord.java:5561)
12-03 15:08:33.965   703  8377 W WindowManager: 	at com.android.server.wm.Transition.finishTransition(Transition.java:1391)
12-03 15:08:33.965   703  8377 W WindowManager: 	at com.android.server.wm.TransitionController.finishTransition(TransitionController.java:1029)
12-03 15:08:33.965   703  8377 W WindowManager: 	at com.android.server.wm.WindowOrganizerController.finishTransition(WindowOrganizerController.java:496)
12-03 15:08:33.965   703  8377 W WindowManager: 	at android.window.IWindowOrganizerController$Stub.onTransact(IWindowOrganizerController.java:261)
12-03 15:08:33.965   703  8377 W WindowManager: 	at com.android.server.wm.WindowOrganizerController.onTransact(WindowOrganizerController.java:223)
12-03 15:08:33.965   703  8377 W WindowManager: 	at android.os.Binder.execTransactInternal(Binder.java:1426)
12-03 15:08:33.965   703  8377 W WindowManager: 	at android.os.Binder.execTransact(Binder.java:1365)
12-03 15:08:33.902     0     0 I binder  : 8377:703 cannot find target node
12-03 15:08:33.906     0     0 I binder  : 703:8377 transaction async to 0:0 failed 15355202/29189/-22, size 64-0 line 3348
12-03 15:08:33.971   703  8377 W Process : Unable to open /proc/17389/status
12-03 15:08:33.996   968  1034 V WindowManagerShell: Track 0 became idle
12-03 15:08:33.996   968  1034 V WindowManagerShell: All active transition animations finished
12-03 15:08:33.996   968  1034 W Looper  : Slow dispatch took 43ms wmshell.main app=com.android.systemui main=false group=FOREGROUND h=android.os.Handler c=com.android.wm.shell.transition.RemoteTransitionHandler$1$$ExternalSyntheticLambda0@157f77c m=0
12-03 15:08:34.004  1093  1093 D RecentsView: onTaskRemoved: 644, not handling task stack changes
12-03 15:08:34.004  1093  1093 D RecentsView: onTaskRemoved: 644, not handling task stack changes
12-03 15:08:34.020  1093  1093 W FrameTracker: Missed App frame:UNKNOWN: 3, 944084, 41666233, CUJ=J<LAUNCHER_APP_CLOSE_TO_HOME_FALLBACK>
12-03 15:08:34.020  1093  1093 W FrameTracker: Missed SF frame:UNKNOWN: 3, 944084, 41666233, CUJ=J<LAUNCHER_APP_CLOSE_TO_HOME_FALLBACK>
12-03 15:08:34.020  1093  1093 W FrameTracker: Missed App frame:JANK_APPLICATION, 944106, 36809218, CUJ=J<LAUNCHER_APP_CLOSE_TO_HOME_FALLBACK>
12-03 15:08:34.020  1093  1093 W FrameTracker: Missed SF frame:JANK_COMPOSER, 944143, 35404170, CUJ=J<LAUNCHER_APP_CLOSE_TO_HOME_FALLBACK>
12-03 15:08:34.020  1093  1093 W FrameTracker: Missed App frame:JANK_APPLICATION, 944165, 40608482, CUJ=J<LAUNCHER_APP_CLOSE_TO_HOME_FALLBACK>
12-03 15:08:34.020  1093  1093 W FrameTracker: Missed SF frame:JANK_COMPOSER, 944188, 36397433, CUJ=J<LAUNCHER_APP_CLOSE_TO_HOME_FALLBACK>
12-03 15:08:34.020  1093  1093 W FrameTracker: Missed SF frame:JANK_COMPOSER, 944203, 33626406, CUJ=J<LAUNCHER_APP_CLOSE_TO_HOME_FALLBACK>
12-03 15:08:34.020  1093  1093 W FrameTracker: Missed App frame:UNKNOWN: 3, 944218, 45902595, CUJ=J<LAUNCHER_APP_CLOSE_TO_HOME_FALLBACK>
12-03 15:08:34.020  1093  1093 W FrameTracker: Missed SF frame:UNKNOWN: 3, 944218, 45902595, CUJ=J<LAUNCHER_APP_CLOSE_TO_HOME_FALLBACK>
12-03 15:08:34.020  1093  1093 W FrameTracker: Missed SF frame:JANK_COMPOSER, 944226, 29241093, CUJ=J<LAUNCHER_APP_CLOSE_TO_HOME_FALLBACK>
12-03 15:08:34.020  1093  1093 W FrameTracker: Missed App frame:UNKNOWN: 3, 944234, 52160541, CUJ=J<LAUNCHER_APP_CLOSE_TO_HOME_FALLBACK>
12-03 15:08:34.020  1093  1093 W FrameTracker: Missed SF frame:UNKNOWN: 3, 944234, 52160541, CUJ=J<LAUNCHER_APP_CLOSE_TO_HOME_FALLBACK>
12-03 15:08:34.020  1093  1093 W FrameTracker: Missed SF frame:JANK_COMPOSER, 944249, 35901309, CUJ=J<LAUNCHER_APP_CLOSE_TO_HOME_FALLBACK>
12-03 15:08:34.020  1093  1093 W FrameTracker: Missed App frame:UNKNOWN: 3, 944257, 77559131, CUJ=J<LAUNCHER_APP_CLOSE_TO_HOME_FALLBACK>
12-03 15:08:34.020  1093  1093 W FrameTracker: Missed SF frame:UNKNOWN: 3, 944257, 77559131, CUJ=J<LAUNCHER_APP_CLOSE_TO_HOME_FALLBACK>
12-03 15:08:34.020  1093  1093 W FrameTracker: Missed App frame:UNKNOWN: 3, 944267, 61426231, CUJ=J<LAUNCHER_APP_CLOSE_TO_HOME_FALLBACK>
12-03 15:08:34.020  1093  1093 W FrameTracker: Missed SF frame:UNKNOWN: 3, 944267, 61426231, CUJ=J<LAUNCHER_APP_CLOSE_TO_HOME_FALLBACK>
12-03 15:08:34.020  1093  1093 W FrameTracker: Missed App frame:JANK_APPLICATION, 944276, 53825710, CUJ=J<LAUNCHER_APP_CLOSE_TO_HOME_FALLBACK>
12-03 15:08:34.020  1093  1093 W FrameTracker: Missed App frame:JANK_APPLICATION, 944284, 72326632, CUJ=J<LAUNCHER_APP_CLOSE_TO_HOME_FALLBACK>
12-03 15:08:34.025  1093  1144 V PerfettoTrigger: Triggering /system/bin/trigger_perfetto com.android.telemetry.interaction-jank-monitor-78
12-03 15:08:34.048   562   562 E BpTransactionCompletedListener: Failed to transact (-32)
12-03 15:08:34.052   562   562 E BpTransactionCompletedListener: Failed to transact (-32)
12-03 15:08:34.135   703  1033 W ActivityTaskManager: callingPackage for (uid=0, pid=17885) has no WPC
12-03 15:08:34.143   703  1033 V GrammaticalInflectionUtils: AttributionSource: AttributionSource { uid = 10234, packageName = null, attributionTag = null, token = android.os.Binder@8339745, deviceId = 0, next = null } does not have READ_SYSTEM_GRAMMATICAL_GENDER permission.
12-03 15:08:34.145   703  1033 W OptProp : Cannot read opt property android.window.PROPERTY_COMPAT_ALLOW_USER_ASPECT_RATIO_OVERRIDE
12-03 15:08:34.146   703  1033 W OptProp : Cannot read opt property android.window.PROPERTY_COMPAT_ALLOW_USER_ASPECT_RATIO_FULLSCREEN_OVERRIDE
12-03 15:08:34.146   703  1033 W OptProp : Cannot read opt property android.window.PROPERTY_COMPAT_ALLOW_RESIZEABLE_ACTIVITY_OVERRIDES
12-03 15:08:34.146   703  1033 W OptProp : Cannot read opt property android.window.PROPERTY_COMPAT_ALLOW_MIN_ASPECT_RATIO_OVERRIDE
12-03 15:08:34.155   703  1033 W OptProp : Cannot read opt property android.window.PROPERTY_COMPAT_ALLOW_ORIENTATION_OVERRIDE
12-03 15:08:34.165   703  1033 I ActivityTaskManager: START u0 {flg=0x10000000 xflg=0x4 cmp=com.echohymn.app.lite/com.echohymn.app.MainActivity} with LAUNCH_SINGLE_TOP from uid 0 (BAL_ALLOW_ALLOWLISTED_UID) result code=0
12-03 15:08:34.166  1093  1093 W SplitSelectStateCtor: Missing session instanceIds
12-03 15:08:34.166  1093  1093 D StatsLog: LAUNCHER_SPLIT_SELECTION_EXIT_INTERRUPTED
12-03 15:08:34.166   968  1034 V WindowManagerShell: Transition requested (#277): android.os.BinderProxy@5c45805 TransitionRequestInfo { type = OPEN, triggerTask = TaskInfo{userId=0 taskId=645 effectiveUid=10234 displayId=0 isRunning=true baseIntent=Intent { flg=0x10000000 cmp=com.echohymn.app.lite/com.echohymn.app.MainActivity } baseActivity=ComponentInfo{com.echohymn.app.lite/com.echohymn.app.MainActivity} topActivity=ComponentInfo{com.echohymn.app.lite/com.echohymn.app.MainActivity} origActivity=null realActivity=ComponentInfo{com.echohymn.app.lite/com.echohymn.app.MainActivity} numActivities=1 lastActiveTime=178423294 supportsMultiWindow=true resizeMode=1 isResizeable=true minWidth=-1 minHeight=-1 defaultMinSize=220 token=WCT{android.window.IWindowContainerToken$Stub$Proxy@49305a} topActivityType=1 pictureInPictureParams=null shouldDockBigOverlays=false launchIntoPipHostTaskId=-1 lastParentTaskIdBeforePip=-1 displayCutoutSafeInsets=Rect(0, 0 - 0, 0) topActivityInfo=ActivityInfo{b81328b com.echohymn.app.MainActivity} launchCookies=[] positionInParent=Point(0, 0) parentTaskId=-1 isFocused=false isVisible=false isVisibleRequested=false isTopActivityNoDisplay=false isSleeping=false locusId=null displayAreaFeatureId=1 isTopActivityTransparent=false isActivityStackTransparent=false lastNonFullscreenBounds=Rect(284, 660 - 796, 1740) capturedLink=null capturedLinkTimestamp=0 requestedVisibleTypes=-9 topActivityRequestOpenInBrowserEducationTimestamp=0 appCompatTaskInfo=AppCompatTaskInfo { topActivityInSizeCompat=false eligibleForLetterboxEducation= false isLetterboxEducationEnabled= true isLetterboxDoubleTapEnabled= false eligibleForUserAspectRatioButton= false topActivityBoundsLetterboxed= false isFromLetterboxDoubleTap= false topActivityLetterboxVerticalPosition= -1 topActivityLetterboxHorizontalPosition= -1 topActivityLetterboxWidth=-1 topActivityLetterboxHeight=-1 topActivityAppBounds=Rect(0, 0 - 1080, 2400) isUserFullscreenOverrideEnabled=false isSystemFullscreenOverrideEnabled=false hasMinAspectRatioOverride=false topActivityLetterboxBounds=null cameraCompatTaskInfo=CameraCompatTaskInfo { freeformCameraCompatMode=inactive}} topActivityMainWindowFrame=null}, pipChange = null, remoteTransition = null, displayChange = null, flags = 0, debugId = 277 }
12-03 15:08:34.166   968  1034 D ShellSplitScreen: logExit: no-op, mLoggerSessionId is null
12-03 15:08:34.167   703  3940 I AppsFilter: interaction: PackageSetting{43a6109 com.android.microdroid.empty_payload/10202} -> PackageSetting{9f61329 com.echohymn.app.lite/10234} BLOCKED
12-03 15:08:34.167   703  3940 I AppsFilter: interaction: PackageSetting{7df4d2f com.echohymn.adbime/10231} -> PackageSetting{9f61329 com.echohymn.app.lite/10234} BLOCKED
12-03 15:08:34.169   968  1142 I ndroid.systemui: AssetManager2(0x7dd513f4e458) locale list changing from [] to [en-US]
12-03 15:08:34.173   703  5917 D CompatChangeReporter: Compat change id reported: 377864165; UID 10234; state: ENABLED
12-03 15:08:34.174   968  1145 W HWUI    : Image decoding logging dropped!
12-03 15:08:34.176   562  1204 I BpBinder: onLastStrongRef automatically unlinking death recipients: 
12-03 15:08:34.176   703   743 V GrammaticalInflectionUtils: AttributionSource: AttributionSource { uid = 10234, packageName = null, attributionTag = null, token = android.os.Binder@8339745, deviceId = 0, next = null } does not have READ_SYSTEM_GRAMMATICAL_GENDER permission.
12-03 15:08:34.191   562   562 I BpBinder: onLastStrongRef automatically unlinking death recipients: 
12-03 15:08:34.208   968  1145 D SplashScreenView: Build android.window.SplashScreenView{c331dda V.E...... ......ID 0,0-0,0}
12-03 15:08:34.208   968  1145 D SplashScreenView: Icon: view: android.widget.ImageView{578520b V.ED..... ......I. 0,0-0,0 #1020542 android:id/splashscreen_icon_view} drawable: com.android.wm.shell.startingsurface.SplashscreenIconDrawableFactory$ImmobileIconDrawable@cbc78e8 size: 420
12-03 15:08:34.208   968  1145 D SplashScreenView: Branding: view: android.view.View{4865b01 G.ED..... ......I. 0,0-0,0 #1020541 android:id/splashscreen_branding_view} drawable: null size w: 0 h: 0
12-03 15:08:34.209   703   923 D BackgroundInstallControlService: Package event received: 0
12-03 15:08:34.212   968  1034 D WindowManagerShell: setLauncherKeepClearAreaHeight: visible=false, height=527
12-03 15:08:34.221   489   489 D Zygote  : Forked child process 17888
12-03 15:08:34.229   703   903 I AppWidgetServiceImpl: Received broadcast: android.intent.action.PACKAGE_UNSTOPPED on user 0
12-03 15:08:34.229   703   903 I AppWidgetServiceImpl: Updating package stopped masked state for uid 10234 package com.echohymn.app.lite isStopped false
12-03 15:08:34.234   703   751 W ActivityManager: Slow operation: 58ms so far, now at startProcess: returned from zygote!
12-03 15:08:34.235   703   751 W ActivityManager: Slow operation: 59ms so far, now at startProcess: done updating battery stats
12-03 15:08:34.235   703   751 W ActivityManager: Slow operation: 59ms so far, now at startProcess: building log message
12-03 15:08:34.235   703   751 I ActivityManager: Start proc 17888:com.echohymn.app.lite/u0a234 for next-top-activity {com.echohymn.app.lite/com.echohymn.app.MainActivity}
12-03 15:08:34.235   703   751 W ActivityManager: Slow operation: 59ms so far, now at startProcess: starting to update pids map
12-03 15:08:34.235   703   751 I ActivityManager: ProcessObserver broadcast disabled
12-03 15:08:34.235   703   751 W ActivityManager: Slow operation: 59ms so far, now at startProcess: done updating pids map
12-03 15:08:34.246   624 10901 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:34.246   624 10901 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:34.246   624 10901 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:34.258 17888 17888 I hohymn.app.lite: Using CollectorTypeCMC GC.
12-03 15:08:34.258 17888 17888 W hohymn.app.lite: Unexpected CPU variant for x86: x86_64.
12-03 15:08:34.258 17888 17888 W hohymn.app.lite: Known variants: atom, sandybridge, silvermont, goldmont, goldmont-plus, goldmont-without-sha-xsaves, tremont, kabylake, alderlake, default
12-03 15:08:34.260 17888 17888 E hohymn.app.lite: Not starting debugger since process cannot load the jdwp agent.
12-03 15:08:34.266 17888 17888 D nativeloader: Load libframework-connectivity-tiramisu-jni.so using APEX ns com_android_tethering for caller /apex/com.android.tethering/javalib/framework-connectivity-t.jar: ok
12-03 15:08:34.289   703   923 D BackgroundInstallControlService: Package event received: 0
12-03 15:08:34.310   703   740 V WindowManager: Sent Transition (#277) createdAt=12-03 15:08:34.146 via request=TransitionRequestInfo { type = OPEN, triggerTask = TaskInfo{userId=0 taskId=645 effectiveUid=10234 displayId=0 isRunning=true baseIntent=Intent { flg=0x10000000 cmp=com.echohymn.app.lite/com.echohymn.app.MainActivity } baseActivity=ComponentInfo{com.echohymn.app.lite/com.echohymn.app.MainActivity} topActivity=ComponentInfo{com.echohymn.app.lite/com.echohymn.app.MainActivity} origActivity=null realActivity=ComponentInfo{com.echohymn.app.lite/com.echohymn.app.MainActivity} numActivities=1 lastActiveTime=178423294 supportsMultiWindow=true resizeMode=1 isResizeable=true minWidth=-1 minHeight=-1 defaultMinSize=220 token=WCT{RemoteToken{77d7b6a Task{36bb662 #645 type=standard I=com.echohymn.app.lite/com.echohymn.app.MainActivity}}} topActivityType=1 pictureInPictureParams=null shouldDockBigOverlays=false launchIntoPipHostTaskId=-1 lastParentTaskIdBeforePip=-1 displayCutoutSafeInsets=Rect(0, 0 - 0, 0) topActivityInfo=ActivityInfo{a04085b com.echohymn.app.MainActivity} launchCookies=[] positionInParent=Point(0, 0) parentTaskId=-1 isFocused=false isVisible=false isVisibleRequested=false isTopActivityNoDisplay=false isSleeping=false locusId=null displayAreaFeatureId=1 isTopActivityTransparent=false isActivityStackTransparent=false lastNonFullscreenBounds=Rect(284, 660 - 796, 1740) capturedLink=null capturedLinkTimestamp=0 requestedVisibleTypes=-9 topActivityRequestOpenInBrowserEducationTimestamp=0 appCompatTaskInfo=AppCompatTaskInfo { topActivityInSizeCompat=false eligibleForLetterboxEducation= false isLetterboxEducationEnabled= true isLetterboxDoubleTapEnabled= false eligibleForUserAspectRatioButton= false topActivityBoundsLetterboxed= false isFromLetterboxDoubleTap= false topActivityLetterboxVerticalPosition= -1 topActivityLetterboxHorizontalPosition= -1 topActivityLetterboxWidth=-1 topActivityLetterboxHeight=-1 topActivityAppBounds=Rect(0, 0 - 1080, 2400) isUserFullscreenOverrideEnabled=false isSystemFullscreenOverrideEnabled=false hasMinAspectRatioOverride=false topActivityLetterboxBounds=null cameraCompatTaskInfo=CameraCompatTaskInfo { freeformCameraCompatMode=inactive}} topActivityMainWindowFrame=null}, pipChange = null, remoteTransition = null, displayChange = null, flags = 0, debugId = 277 }
12-03 15:08:34.312   703   740 V WindowManager:     startWCT=WindowContainerTransaction { changes= {} hops= [] errorCallbackToken=null taskFragmentOrganizer=null }
12-03 15:08:34.312   703   740 V WindowManager:     info={id=277 t=OPEN f=0x0 trk=0 r=[0@Point(0, 0)] c=[
12-03 15:08:34.312   703   740 V WindowManager:         {WCT{RemoteToken{77d7b6a Task{36bb662 #645 type=standard I=com.echohymn.app.lite/com.echohymn.app.MainActivity}}} m=OPEN f=NONE leash=Surface(name=Task=645)/@0x71be80c sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0 taskParent=-1},
12-03 15:08:34.312   703   740 V WindowManager:         {WCT{RemoteToken{1acd625 Task{a0c893c #1 type=home}}} m=TO_BACK f=SHOW_WALLPAPER leash=Surface(name=Task=1)/@0x6e562a2 sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0 taskParent=-1},
12-03 15:08:34.312   703   740 V WindowManager:         {m=TO_BACK f=IS_WALLPAPER leash=Surface(name=WallpaperWindowToken{9127e showWhenLocked=false})/@0x994466d sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0}
12-03 15:08:34.312   703   740 V WindowManager:     ]}
12-03 15:08:34.313   968  3722 V WindowManagerShell: onTransitionReady(transaction=3019362036571)
12-03 15:08:34.318 17888 17888 D ApplicationLoaders: Returning zygote-cached class loader: /system_ext/framework/androidx.window.extensions.jar
12-03 15:08:34.318 17888 17888 D ApplicationLoaders: Returning zygote-cached class loader: /system_ext/framework/androidx.window.sidecar.jar
12-03 15:08:34.325 17888 17888 D nativeloader: Configuring clns-9 for other apk /data/app/~~p2BpQou-fskXXiBxU8wgQA==/com.echohymn.app.lite-8nc9GGj27VGeV2iMSwSf1Q==/base.apk. target_sdk_version=36, uses_libraries=, library_path=/data/app/~~p2BpQou-fskXXiBxU8wgQA==/com.echohymn.app.lite-8nc9GGj27VGeV2iMSwSf1Q==/lib/x86_64:/data/app/~~p2BpQou-fskXXiBxU8wgQA==/com.echohymn.app.lite-8nc9GGj27VGeV2iMSwSf1Q==/base.apk!/lib/x86_64, permitted_path=/data:/mnt/expand:/data/user/0/com.echohymn.app.lite
12-03 15:08:34.330 17888 17888 I hohymn.app.lite: AssetManager2(0x7dd513f11238) locale list changing from [] to [en-US]
12-03 15:08:34.333   968  1034 W Looper  : Slow dispatch took 34ms wmshell.main app=com.android.systemui main=false group=TOP_APP h=android.os.Handler c=com.android.wm.shell.common.ShellExecutor$$ExternalSyntheticLambda1@db0671 m=0
12-03 15:08:34.333   968  1034 V WindowManagerShell: onTransitionReady (#277) android.os.BinderProxy@5c45805: {id=277 t=OPEN f=0x0 trk=0 r=[0@Point(0, 0)] c=[
12-03 15:08:34.333   968  1034 V WindowManagerShell:         {m=OPEN f=NONE leash=Surface(name=Task=645)/@0x6a3692c sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0 taskParent=-1},
12-03 15:08:34.333   968  1034 V WindowManagerShell:         {m=TO_BACK f=SHOW_WALLPAPER leash=Surface(name=Task=1)/@0x1a75ff5 sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0 taskParent=-1},
12-03 15:08:34.333   968  1034 V WindowManagerShell:         {m=TO_BACK f=IS_WALLPAPER leash=Surface(name=WallpaperWindowToken{9127e showWhenLocked=false})/@0xffeb18a sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0}
12-03 15:08:34.333   968  1034 V WindowManagerShell:     ]}
12-03 15:08:34.333   968  1034 V WindowManagerShell: Playing animation for (#277) android.os.BinderProxy@5c45805@0
12-03 15:08:34.333   968  1034 V ShellRecents: RecentsTransitionHandler.startAnimation: no controller found
12-03 15:08:34.333   968  1034 V WindowManagerShell: Transition doesn't have explicit remote, search filters for match for {id=277 t=OPEN f=0x0 trk=0 r=[0@Point(0, 0)] c=[{m=OPEN f=NONE leash=Surface(name=Task=645)/@0x6a3692c sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0 taskParent=-1},{m=TO_BACK f=SHOW_WALLPAPER leash=Surface(name=Task=1)/@0x1a75ff5 sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0 taskParent=-1},{m=TO_BACK f=IS_WALLPAPER leash=Surface(name=WallpaperWindowToken{9127e showWhenLocked=false})/@0xffeb18a sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0}]}
12-03 15:08:34.339   968  1034 V WindowManagerShell:  Checking filter Pair{{types=[] flags=0x0] notFlags=0x0 checks=[{atype=undefined independent=true modes=[CLOSE,TO_BACK] flags=IN_TASK_WITH_EMBEDDED_ACTIVITY mustBeTask=false order=ANY topActivity=null launchCookie=null taskFragmentToken=android.os.BinderProxy@b9b67c7 windowingMode=undefined}]} RemoteTransition { remoteTransition = android.window.IRemoteTransition$Stub$Proxy@5b401f4, appThread = android.app.IApplicationThread$Stub$Proxy@cf55d1d, debugName = overlayBackTransition }}
12-03 15:08:34.341   968  1034 V WindowManagerShell:  Checking filter Pair{{types=[] flags=0x0] notFlags=0x0 checks=[{atype=dream independent=true modes=[OPEN,TO_FRONT] flags=NONE mustBeTask=false order=ANY topActivity=null launchCookie=null windowingMode=undefined},{atype=home independent=true modes=[CLOSE,TO_BACK] flags=NONE mustBeTask=false order=ANY topActivity=null launchCookie=null windowingMode=undefined}]} RemoteTransition { remoteTransition = android.window.IRemoteTransition$Stub$Proxy@845ab92, appThread = android.app.IApplicationThread$Stub$Proxy@4dcb963, debugName = LauncherToDream }}
12-03 15:08:34.341   968  1034 V WindowManagerShell:  Checking filter Pair{{types=[] flags=0x0] notFlags=0x100 checks=[{atype=home independent=true modes=[OPEN,TO_FRONT] flags=NONE mustBeTask=false order=TOP topActivity=ComponentInfo{com.google.android.apps.nexuslauncher/com.google.android.apps.nexuslauncher.NexusLauncherActivity} launchCookie=null windowingMode=undefined},{atype=standard independent=true modes=[CLOSE,TO_BACK] flags=NONE mustBeTask=false order=ANY topActivity=null launchCookie=null windowingMode=undefined},{NOT atype=undefined independent=true modes=[] flags=NONE mustBeTask=true order=ANY topActivity=null launchCookie=null customAnim=true windowingMode=undefined}]} RemoteTransition { remoteTransition = android.window.IRemoteTransition$Stub$Proxy@8094960, appThread = android.app.IApplicationThread$Stub$Proxy@8fae19, debugName = QuickstepLaunchHome }}
12-03 15:08:34.341   968  1034 V WindowManagerShell:  Delegate animation for (#277) to null
12-03 15:08:34.341   968  1034 V WindowManagerShell: start default transition animation, info = {id=277 t=OPEN f=0x0 trk=0 r=[0@Point(0, 0)] c=[{m=OPEN f=NONE leash=Surface(name=Task=645)/@0x6a3692c sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0 taskParent=-1},{m=TO_BACK f=SHOW_WALLPAPER leash=Surface(name=Task=1)/@0x1a75ff5 sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0 taskParent=-1},{m=TO_BACK f=IS_WALLPAPER leash=Surface(name=WallpaperWindowToken{9127e showWhenLocked=false})/@0xffeb18a sb=Rect(0, 0 - 1080, 2400) eb=Rect(0, 0 - 1080, 2400) epz=Point(1080, 2400) d=0}]}
12-03 15:08:34.343   968  1034 V WindowManagerShell: loadAnimation: anim=android.view.animation.AnimationSet@3bbe7e2 animAttr=0x13 type=OPEN isEntrance=false
12-03 15:08:34.346   968  1034 V WindowManagerShell: loadAnimation: anim=android.view.animation.AnimationSet@934a02e animAttr=0x12 type=OPEN isEntrance=true
12-03 15:08:34.347   968  1034 V WindowManagerShell:  animated by com.android.wm.shell.transition.DefaultTransitionHandler@a867c9e
12-03 15:08:34.367 17888 17888 V GraphicsEnvironment: Currently set values for:
12-03 15:08:34.371 17888 17888 V GraphicsEnvironment:   angle_gl_driver_selection_pkgs=[]
12-03 15:08:34.371 17888 17888 V GraphicsEnvironment:   angle_gl_driver_selection_values=[]
12-03 15:08:34.371 17888 17888 V GraphicsEnvironment: com.echohymn.app.lite is not listed in per-application setting
12-03 15:08:34.371 17888 17888 V GraphicsEnvironment: ANGLE allowlist from config: com.dreamgames.royalmatch com.dts.freefiremax com.dxx.firenow com.gramgames.mergedragons com.ludo.king com.mojang.minecraftpe com.my.defense com.nintendo.zaka com.os.airforce com.playrix.fishdomdd.gplay io.teslatech.callbreak jp.konami.prospia net.peakgames.toonblast
12-03 15:08:34.371 17888 17888 V GraphicsEnvironment: com.echohymn.app.lite is not listed in ANGLE allowlist or settings, returning default
12-03 15:08:34.371 17888 17888 V GraphicsEnvironment: Neither updatable production driver nor prerelease driver is supported.
12-03 15:08:34.391   703  2105 W OptProp : Cannot read opt property android.window.PROPERTY_COMPAT_ENABLE_FAKE_FOCUS
12-03 15:08:34.397   703   923 D BackgroundInstallControlService: Package event received: 0
12-03 15:08:34.397   703   923 D BackgroundInstallControlService: Package event received: 0
12-03 15:08:34.414 17888 17902 I DisplayManager: Choreographer implicitly registered for the refresh rate.
12-03 15:08:34.425 17888 17888 I hohymn.app.lite: AssetManager2(0x7dd513f12b38) locale list changing from [] to [en-US]
12-03 15:08:34.437 17888 17888 E ashmem  : Pinning is deprecated since Android Q. Please use trim or other methods.
12-03 15:08:34.464 17888 17904 D nativeloader: Load /data/app/~~p2BpQou-fskXXiBxU8wgQA==/com.echohymn.app.lite-8nc9GGj27VGeV2iMSwSf1Q==/base.apk!/lib/x86_64/libflutter.so using class loader ns clns-9 (caller=/data/app/~~p2BpQou-fskXXiBxU8wgQA==/com.echohymn.app.lite-8nc9GGj27VGeV2iMSwSf1Q==/base.apk): ok
12-03 15:08:34.484   703  2105 D FileUtils: Rounded bytes from 4110147584 to 8000000000
12-03 15:08:34.512 17888 17905 D skia    : [SkFontMgr Android Parser] '/product/etc/fonts_customization.xml' could not be opened
12-03 15:08:34.526 17888 17902 I EGL_emulation: Opening libGLESv1_CM_emulation.so
12-03 15:08:34.525 17888 17888 W hohymn.app.lite: type=1400 audit(0.0:86): avc:  denied  { read } for  name="max_map_count" dev="proc" ino=14632 scontext=u:r:untrusted_app:s0:c234,c256,c512,c768 tcontext=u:object_r:proc_max_map_count:s0 tclass=file permissive=0 app=com.echohymn.app.lite
12-03 15:08:34.538 17888 17902 I EGL_emulation: Opening libGLESv2_emulation.so
12-03 15:08:34.589   968  1074 W Looper  : Slow delivery took 40ms wmshell.anim app=com.android.systemui main=false group=TOP_APP h=android.view.Choreographer$FrameHandler c=android.view.Choreographer$FrameDisplayEventReceiver@f79fe70 m=0
12-03 15:08:34.590 17888 17888 D MediaBrowserCompat: Connecting to a MediaBrowserService.
12-03 15:08:34.592 17888 17902 W HWUI    : Failed to choose config with EGL_SWAP_BEHAVIOR_PRESERVED, retrying without...
12-03 15:08:34.592 17888 17902 W HWUI    : Failed to initialize 101010-2 format, error = EGL_SUCCESS
12-03 15:08:34.595 17888 17888 D AudioSystem: onNewService: media.audio_policy service obtained 0x7dd3d3fa58a0
12-03 15:08:34.598 17888 17888 D AudioSystem: getService: checking for service media.audio_policy: 0x7dd3d3fa58a0
12-03 15:08:34.600   558  8255 D NativePermissionController: checkPermission: missing 13 for 10234
12-03 15:08:34.600   558   796 D NativePermissionController: checkPermission: missing 13 for 10234
12-03 15:08:34.602   968  1074 W Looper  : Drained
12-03 15:08:34.608   558   593 D NativePermissionController: checkPermission: missing 13 for 10234
12-03 15:08:34.608   558   593 D NativePermissionController: checkPermission: missing 13 for 10234
12-03 15:08:34.613 17888 17888 D nativeloader: Load /data/app/~~p2BpQou-fskXXiBxU8wgQA==/com.echohymn.app.lite-8nc9GGj27VGeV2iMSwSf1Q==/base.apk!/lib/x86_64/libdartjni.so using class loader ns clns-9 (caller=/data/app/~~p2BpQou-fskXXiBxU8wgQA==/com.echohymn.app.lite-8nc9GGj27VGeV2iMSwSf1Q==/base.apk): ok
12-03 15:08:34.644 17888 17906 I flutter : [IMPORTANT:flutter/shell/platform/android/android_context_gl_impeller.cc(104)] Using the Impeller rendering backend (OpenGLES).
12-03 15:08:34.660   968  1034 V WindowManagerShell: Transition animation finished (aborted=false), notifying core (#277) android.os.BinderProxy@5c45805@0
12-03 15:08:34.664   703   740 V WindowManager: Finish Transition (#277): created at 12-03 15:08:34.146 collect-started=0.086ms request-sent=17.651ms started=20.46ms ready=156.309ms sent=157.705ms commit=61.351ms finished=515.104ms
12-03 15:08:34.666  1093  1093 D VRI[NexusLauncherActivity]: visibilityChanged oldVisibility=true newVisibility=false
12-03 15:08:34.675   968  1034 V WindowManagerShell: Track 0 became idle
12-03 15:08:34.677   968  1034 V WindowManagerShell: All active transition animations finished
12-03 15:08:34.677  1093  1093 D NexusLauncherModelDelegate: notifySmartspaceEvent: SmartspaceTargetEvent{mSmartspaceTarget=null, mSmartspaceActionId='null', mEventType=7}
12-03 15:08:34.706 17888 17888 D CompatChangeReporter: Compat change id reported: 377864165; UID 10234; state: ENABLED
12-03 15:08:34.707 17888 17888 D DesktopModeFlags: Toggle override initialized to: OVERRIDE_UNSET
12-03 15:08:34.718 17888 17888 W HWUI    : Unknown dataspace 0
12-03 15:08:34.658     0     0 I servicemanager: Caller(pid=17888,uid=10234,sid=u:r:untrusted_app:s0:c234,c256,c512,c768) Found android.hardware.graphics.allocator.IAllocator/default in device VINTF manifest.
12-03 15:08:34.669     0     0 I servicemanager: Caller(pid=17888,uid=10234,sid=u:r:untrusted_app:s0:c234,c256,c512,c768) Found android.hardware.graphics.allocator.IAllocator/default in device VINTF manifest.
12-03 15:08:34.678     0     0 I servicemanager: Caller(pid=17888,uid=10234,sid=u:r:untrusted_app:s0:c234,c256,c512,c768) Found mapper/ranchu in device VINTF manifest.
12-03 15:08:34.750   703  1033 D CoreBackPreview: Window{8beccbe u0 com.echohymn.app.lite/com.echohymn.app.MainActivity}: Setting back callback OnBackInvokedCallbackInfo{mCallback=android.window.IOnBackInvokedCallback$Stub$Proxy@d845c6c, mPriority=-1, mIsAnimationCallback=false, mOverrideBehavior=0}
12-03 15:08:34.750 17888 17888 I WindowExtensionsImpl: Initializing Window Extensions, vendor API level=9, activity embedding enabled=true
12-03 15:08:35.519 17888 17888 I Choreographer: Skipped 43 frames!  The application may be doing too much work on its main thread.
12-03 15:08:35.537   703  3940 I MediaSessionStack: addSession to bottom of stack | record: com.echohymn.app.lite/media-session/90 (userId=0)
12-03 15:08:35.538  1048  1048 I PlayerSettingsManager: getPlayerRepeatMode: no active player
12-03 15:08:35.540  1048  1048 I PlayerSettingsManager: getPlayerShuffleMode: no active player
12-03 15:08:35.542  1048  1048 I PlayerSettingsManager: updateRemoteDevice: STATE_REPEAT_OFF, STATE_SHUFFLE_OFF
12-03 15:08:35.542  1048  1048 I bluetooth: system/btif/avrcp/avrcp_service.cc:582 SendPlayerSettingsChanged: {attribute=PlayerAttribute::REPEAT : value=PlayerRepeatValue::OFF}, {attribute=PlayerAttribute::SHUFFLE : value=PlayerShuffleValue::OFF}
12-03 15:08:35.553   703  3940 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=NONE(0), position=0, buffered position=0, speed=0.0, updated=0, actions=3669711, custom actions=[], active item id=-1, error=null}
12-03 15:08:35.553 17888 17888 I System.out: flutterEngine warmed up
12-03 15:08:35.568 17888 17888 D WindowLayoutComponentImpl: Register WindowLayoutInfoListener on Context=com.echohymn.app.MainActivity@3bcf4f6, of which baseContext=android.app.ContextImpl@f489d85
12-03 15:08:35.619   703  1033 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=NONE(0), position=0, buffered position=0, speed=1.0, updated=178424748, actions=3669711, custom actions=[], active item id=-1, error=null}
12-03 15:08:35.888   703  1033 D CoreBackPreview: Window{8beccbe u0 com.echohymn.app.lite/com.echohymn.app.MainActivity}: Setting back callback OnBackInvokedCallbackInfo{mCallback=android.window.IOnBackInvokedCallback$Stub$Proxy@70790e9, mPriority=0, mIsAnimationCallback=true, mOverrideBehavior=0}
12-03 15:08:35.891   703  2105 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PAUSED(2), position=0, buffered position=0, speed=1.0, updated=178424976, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:08:35.981   703   740 I ActivityTaskManager: Displayed com.echohymn.app.lite/com.echohymn.app.MainActivity for user 0: +1s841ms
12-03 15:08:35.984   703  2105 W AS.AudioService: Audio Settings Permission Denial: setMode() from pid=17888, uid=10234
12-03 15:08:35.988   703  2105 W AS.AudioService: Audio Settings Permission Denial: setSpeakerphoneOn() from pid=17888, uid=10234
12-03 15:08:35.989   703   740 I ActivityTaskManager: Fully drawn com.echohymn.app.lite/com.echohymn.app.MainActivity: +1s841ms
12-03 15:08:35.997  1083  1298 D SatelliteController: iisInCarrierRoamingNbIotNtn: satellite is disabled
12-03 15:08:36.016   703  8377 I MediaFocusControl: abandonAudioFocus() from uid/pid 10234/17888 clientId=android.media.AudioManager@d942618h2.f@a3fb871 callingPack=com.echohymn.app.lite
12-03 15:08:36.026  1093  1093 D BaseDepthController: setSurface:
12-03 15:08:36.026  1093  1093 D BaseDepthController: 	mWaitingOnSurfaceValidity: false
12-03 15:08:36.026  1093  1093 D BaseDepthController: 	mBaseSurface: null
12-03 15:08:36.028  1093  1093 D BaseDepthController: mSurface is null and mCurrentBlur is: 0
12-03 15:08:36.029  1093  1093 D StateManager: goToState - fromState: Normal, toState: Normal, partial trace:
12-03 15:08:36.029  1093  1093 D StateManager: 	at com.android.launcher3.statemanager.StateManager.moveToRestState(go/retraceme 43e00d9cd0eb17b3d9dd30fc1741b1c71445c4c0f7c8c9b81300265c86c5b873:4)
12-03 15:08:36.029  1093  1093 D StateManager: 	at com.android.launcher3.statemanager.StateManager.moveToRestState(go/retraceme 43e00d9cd0eb17b3d9dd30fc1741b1c71445c4c0f7c8c9b81300265c86c5b873:1)
12-03 15:08:36.029  1093  1093 D StateManager: 	at com.android.launcher3.statemanager.StatefulActivity.onStop(go/retraceme 43e00d9cd0eb17b3d9dd30fc1741b1c71445c4c0f7c8c9b81300265c86c5b873:34)
12-03 15:08:36.029  1093  1093 D StatsLog: LAUNCHER_ONSTOP
12-03 15:08:36.051  1093  1093 D StatsLog: LAUNCHER_GOOGLE_SEARCH_RESTORE_LIST_SIZE_AFTER_ACTIVITY_RESTART
12-03 15:08:36.058   703  8522 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PAUSED(2), position=0, buffered position=0, speed=1.0, updated=178425151, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:08:36.070   703  3940 I AppWidgetServiceImpl: setAppWidgetHidden() 0
12-03 15:08:36.080   703   834 I ImeTracker: com.echohymn.app.lite:c94e0692: onRequestHide at ORIGIN_SERVER reason HIDE_UNSPECIFIED_WINDOW fromUser false
12-03 15:08:36.103   703   735 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PAUSED(2), position=0, buffered position=0, speed=1.0, updated=178425205, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:08:36.165   486   550 I netd    : tetherGetStats() -> {[]} <11.73ms>
12-03 15:08:36.166 17888 17888 D InsetsController: hide(ime(), fromIme=false)
12-03 15:08:36.166 17888 17888 I ImeTracker: com.echohymn.app.lite:c94e0692: onCancelled at PHASE_CLIENT_ALREADY_HIDDEN
12-03 15:08:36.188   703   923 D BackgroundInstallControlService: Package event received: 0
12-03 15:08:36.206  1429  1429 I GoogleInputMethodService: GoogleInputMethodService.onFinishInput():2043 
12-03 15:08:36.213   703  8522 I ImeTracker: system_server:50d87c57: onRequestHide at ORIGIN_SERVER reason IME_REQUESTED_CHANGED_LISTENER fromUser false
12-03 15:08:36.219   703   743 I ImeTracker: system_server:50d87c57: onCancelled at PHASE_SERVER_SHOULD_HIDE
12-03 15:08:36.219  1429  1429 I Module  : DeviceLockedStatusModuleProvider$Module.updateDeviceLockedStatus():100 repeatCheckTimes = 0, locked = false
12-03 15:08:36.224  1429  1429 I GoogleInputMethodService: GoogleInputMethodService.onStartInput():1293 onStartInput(EditorInfo{EditorInfo{packageName=com.echohymn.app.lite, inputType=0, inputTypeString=NULL, enableLearning=false, autoCorrection=false, autoComplete=false, imeOptions=0, privateImeOptions=null, actionName=UNSPECIFIED, actionLabel=null, initialSelStart=-1, initialSelEnd=-1, initialCapsMode=0, label=null, fieldId=0, fieldName=null, extras=null, hintText=null, hintLocales=[]}}, false)
12-03 15:08:36.224  1429  1429 I Module  : DeviceLockedStatusModuleProvider$Module.updateDeviceLockedStatus():100 repeatCheckTimes = 1, locked = false
12-03 15:08:36.225   703  8522 W PackageConfigPersister: App-specific configuration not found for packageName: com.echohymn.app.lite and userId: 0
12-03 15:08:36.357   624 10901 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:36.357   624 10901 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:36.357   624 10901 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:36.516   497  3847 D android.hardware.audio@7.1-impl.ranchu: threadLoop: entering standby, frames: 198019264
12-03 15:08:36.523   497  3847 D android.hardware.audio@7.1-impl.ranchu: ~TinyalsaSink: joining consumeThread
12-03 15:08:36.535   497 17567 D android.hardware.audio@7.1-impl.ranchu: consumeThread: exiting
12-03 15:08:36.535   497  3847 D android.hardware.audio@7.1-impl.ranchu: ~TinyalsaSink: stopping PCM stream
12-03 15:08:37.661   642   671 D BufferPoolAccessor2.0: bufferpool2 0x7c1b3e021da8 : 0(0 size) total buffers - 0(0 size) used buffers - 4292/4296 (recycle/alloc) - 9/4296 (fetch/transfer)
12-03 15:08:37.661   642   671 D BufferPoolAccessor2.0: evictor expired: 1, evicted: 1
12-03 15:08:38.624   636  4099 D BufferPoolAccessor2.0: bufferpool2 0x74cd58e28878 : 0(0 size) total buffers - 0(0 size) used buffers - 4293/4301 (recycle/alloc) - 8/8592 (fetch/transfer)
12-03 15:08:38.624   636  4099 D BufferPoolAccessor2.0: evictor expired: 1, evicted: 1
12-03 15:08:38.663   642   671 D BufferPoolAccessor2.0: evictor expired: 1, evicted: 0
12-03 15:08:39.780 17888 17928 D ProfileInstaller: Installing profile for com.echohymn.app.lite
12-03 15:08:40.445 17933 17933 D AndroidRuntime: >>>>>> START com.android.internal.os.RuntimeInit uid 0 <<<<<<
12-03 15:08:40.450 17933 17933 I AndroidRuntime: Using default boot image
12-03 15:08:40.450 17933 17933 I AndroidRuntime: Leaving lock profiling enabled
12-03 15:08:40.452 17933 17933 I app_process: Core platform API reporting enabled, enforcing=false
12-03 15:08:40.452 17933 17933 I app_process: Using CollectorTypeCMC GC.
12-03 15:08:40.522 17933 17933 D nativeloader: InitDefaultPublicLibraries for_preload=1: libandroid.so:libaaudio.so:libamidi.so:libbinder_ndk.so:libc.so:libcamera2ndk.so:libdl.so:libEGL.so:libGLESv1_CM.so:libGLESv2.so:libGLESv3.so:libicu.so:libicui18n.so:libicuuc.so:libjnigraphics.so:liblog.so:libmediandk.so:libm.so:libnativehelper.so:libnativewindow.so:libOpenMAXAL.so:libOpenSLES.so:libRS.so:libstdc++.so:libsync.so:libvulkan.so:libwebviewchromium_plat_support.so:libz.so
12-03 15:08:40.531 17933 17933 D nativeloader: Load libicu_jni.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:08:40.533 17933 17933 D app_process: u_setTimeZoneFilesDirectory("/apex/com.android.tzdata/etc/tz/versioned/9/icu") succeeded. 
12-03 15:08:40.533 17933 17933 D app_process: I18n APEX ICU file found: /apex/com.android.i18n/etc/icu/icudt76l.dat
12-03 15:08:40.533 17933 17933 D nativeloader: Load libjavacore.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:08:40.534 17933 17933 D nativeloader: Load libopenjdk.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:08:40.535 17933 17933 W app_process: Unexpected CPU variant for x86: x86_64.
12-03 15:08:40.535 17933 17933 W app_process: Known variants: atom, sandybridge, silvermont, goldmont, goldmont-plus, goldmont-without-sha-xsaves, tremont, kabylake, alderlake, default
12-03 15:08:40.539 17933 17933 W app_process: ClassLoaderContext shared library size mismatch. Expected=2, found=0 (PCL[]{PCL[/system/framework/android.test.base.jar*2789897741]#PCL[/system/framework/android.test.mock.jar*3361312393]} | PCL[])
12-03 15:08:40.540 17933 17933 W app_process: ClassLoaderContext classpath size mismatch. expected=0, found=1 (PCL[]{PCL[/system/framework/android.test.runner.jar*895143020]#PCL[/system/framework/android.test.base.jar*2789897741]} | PCL[/system/framework/android.test.runner.jar*895143020])
12-03 15:08:40.556 17933 17933 D nativeloader: Load libframework-connectivity-tiramisu-jni.so using APEX ns com_android_tethering for caller /apex/com.android.tethering/javalib/framework-connectivity-t.jar: ok
12-03 15:08:40.556 17933 17933 D AndroidRuntime: Calling main entry com.android.commands.uiautomator.Launcher
12-03 15:08:40.562 17933 17933 I AconfigPackage: android.media.swcodec.flags is mapped to com.android.media.swcodec
12-03 15:08:40.562 17933 17933 I AconfigPackage: com.google.android.settings.simplemode.flags is mapped to system_ext
12-03 15:08:40.562 17933 17933 I AconfigPackage: com.google.android.systemui is mapped to system_ext
12-03 15:08:40.562 17933 17933 I AconfigPackage: com.google.android.apps.nexuslauncher is mapped to system_ext
12-03 15:08:40.562 17933 17933 I AconfigPackage: com.android.settings.accessibility is mapped to system_ext
12-03 15:08:40.562 17933 17933 I AconfigPackage: com.android.settings.flags is mapped to system_ext
12-03 15:08:40.562 17933 17933 I AconfigPackage: com.google.android.apps.miphone.aiai.matchmaker.overview.ui is mapped to system_ext
12-03 15:08:40.562 17933 17933 I AconfigPackage: com.google.android.settings.flags is mapped to system_ext
12-03 15:08:40.562 17933 17933 I AconfigPackage: com.android.launcher3 is mapped to system_ext
12-03 15:08:40.562 17933 17933 I AconfigPackage: com.android.wallpaper is mapped to system_ext
12-03 15:08:40.562 17933 17933 I AconfigPackage: com.android.settings.media_drm is mapped to system_ext
12-03 15:08:40.562 17933 17933 I AconfigPackage: com.android.systemui.accessibility.accessibilitymenu is mapped to system_ext
12-03 15:08:40.562 17933 17933 I AconfigPackage: com.android.settings.keyboard is mapped to system_ext
12-03 15:08:40.562 17933 17933 I AconfigPackage: com.android.server.policy.feature.flags is mapped to system_ext
12-03 15:08:40.562 17933 17933 I AconfigPackage: com.android.settings.factory_reset is mapped to system_ext
12-03 15:08:40.562 17933 17933 I AconfigPackage: com.google.android.haptics.flags is mapped to system_ext
12-03 15:08:40.562 17933 17933 I AconfigPackage: com.android.permission.flags is mapped to com.android.permission
12-03 15:08:40.562 17933 17933 I AconfigPackage: com.android.icu is mapped to com.android.i18n
12-03 15:08:40.562 17933 17933 I AconfigPackage: com.android.appsearch.flags is mapped to com.android.appsearch
12-03 15:08:40.562 17933 17933 I AconfigPackage: android.uprobestats.mainline.flags is mapped to com.android.uprobestats
12-03 15:08:40.562 17933 17933 I AconfigPackage: android.provider.flags is mapped to com.android.configinfrastructure
12-03 15:08:40.562 17933 17933 I AconfigPackage: com.android.server.deviceconfig is mapped to com.android.configinfrastructure
12-03 15:08:40.564 17933 17933 I AconfigPackage: com.android.nfc.flags is mapped to system
12-03 15:08:40.564 17933 17933 I AconfigPackage: android.app.admin.flags is mapped to system
12-03 15:08:40.564 17933 17933 I AconfigPackage: android.database.sqlite is mapped to system
12-03 15:08:40.564 17933 17933 I AconfigPackage: com.android.providers.calendar is mapped to system
12-03 15:08:40.564 17933 17933 I AconfigPackage: com.android.server.power.feature.flags is mapped to system
12-03 15:08:40.564 17933 17933 I AconfigPackage: com.android.media.performance.flags is mapped to system
12-03 15:08:40.564 17933 17933 I AconfigPackage: android.app.contextualsearch.flags is mapped to system
12-03 15:08:40.564 17933 17933 I AconfigPackage: android.app.ondeviceintelligence.flags is mapped to system
12-03 15:08:40.564 17933 17933 I AconfigPackage: com.android.media.projection.flags is mapped to system
12-03 15:08:40.564 17933 17933 I AconfigPackage: android.companion is mapped to system
12-03 15:08:40.564 17933 17933 I AconfigPackage: android.service.controls.flags is mapped to system
12-03 15:08:40.564 17933 17933 I AconfigPackage: com.android.text.flags is mapped to system
12-03 15:08:40.564 17933 17933 I AconfigPackage: com.android.providers.contactkeys.flags is mapped to system
12-03 15:08:40.564 17933 17933 I AconfigPackage: com.android.intentresolver is mapped to system
12-03 15:08:40.564 17933 17933 I AconfigPackage: android.companion.virtualdevice.flags is mapped to system
12-03 15:08:40.564 17933 17933 I AconfigPackage: android.uprobestats.flags is mapped to system
12-03 15:08:40.564 17933 17933 I AconfigPackage: com.android.net.thread.platform.flags is mapped to system
12-03 15:08:40.564 17933 17933 I AconfigPackage: android.view.contentprotection.flags is mapped to system
12-03 15:08:40.564 17933 17933 I AconfigPackage: com.android.server.dreams is mapped to system
12-03 15:08:40.564 17933 17933 I AconfigPackage: com.android.graphics.surfaceflinger.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.hardware.input is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.sdk is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.input.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.tracing is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.biometrics is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.view.contentcapture.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.app.job is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.content.res is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.net.platform.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.aconfig.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.graphics.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.server.app is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.speech.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.stats is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.hardware.biometrics is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.car.feature is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.adpf is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.location.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.settingslib.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.managedprovisioning.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.app.assist.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.net is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.settingslib.widget.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.internal.camera.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.hardware.libsensor.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.internal.jank is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.providers.settings is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.multiuser is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.power.optimization is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.calllogbackup is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.media.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.graphics.libvulkan.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.app.appfunctions.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.app.smartspace.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.providers.contacts.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.shell.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.media.aaudio is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.hardware.radio is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.google.wear.services.infra.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: suspend_service.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.media.midi is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.libcore.readonly is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.settingslib.widget.selectorwithwidgetpreference.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.service.notification is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.systemui.shared is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.app.jank is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.app.wearable is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.media.audio is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.service.chooser is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.compat is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.alarm is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.apex.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.service.quickaccesswallet is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.app.usage is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.accessibility is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.app.supervision.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.utils is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.chre.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.content.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.media.codec is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.internal.os is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.nfc.nci.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.app is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.security.keystore2 is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.crashrecovery.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.tradeinmode.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.hardware.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.telecom.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.settingslib.media.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.policy is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.media.audiopolicy is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.egg.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.internal.compat.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.security is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.service.autofill is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.example.android.aconfig.demo.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.view.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.companion.virtual.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.aconfig_new_storage is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.feature.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.systemui is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.power.batterysaver is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.widget.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.media.editing.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.media.codec.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.powerstats is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.graphics.egl.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.media.audioserver is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.deviceidle is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.nfc is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.permission.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.service.voice.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.content.pm is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.power.hint is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.os is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.service.dreams is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.graphics.libgui.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.hardware.usb.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.provider is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.job is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.internal.foldables.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.internal.telephony.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.webkit is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.credentials.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.display.feature.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.notification is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.appwidget.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.frameworks.sensorservice.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.printspooler.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.window.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.adaptiveauth is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.net.wifi.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.media.tv.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.usb.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.os.vibrator is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.hardware.devicestate.feature.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.usage is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.server is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.wm.shell is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.view.inputmethod is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.graphics.hwui.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.backup is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.internal.pm.pkg.component.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.view.accessibility is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.google.wear.sdk is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: android.media.audio is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.server.am is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.media.playback.flags is mapped to system
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.art.flags is mapped to com.android.art
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.libcore is mapped to com.android.art
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.media.extractor.flags is mapped to com.android.media
12-03 15:08:40.565 17933 17933 I AconfigPackage: com.android.media.mainline.flags is mapped to com.android.media
12-03 15:08:40.566 17933 17933 I AconfigPackage: com.android.wifi.flags is mapped to com.android.wifi
12-03 15:08:40.566 17933 17933 I AconfigPackage: com.android.org.conscrypt.flags is mapped to com.android.conscrypt
12-03 15:08:40.566 17933 17933 I AconfigPackage: com.android.healthfitness.flags is mapped to com.android.healthfitness
12-03 15:08:40.568 17933 17933 I AconfigPackage: com.google.android.input.twoshay.flags is mapped to vendor
12-03 15:08:40.568 17933 17933 I AconfigPackage: libgooglecamerahal.flags is mapped to vendor
12-03 15:08:40.568 17933 17933 I AconfigPackage: com.android.ipsec.flags is mapped to com.android.ipsec
12-03 15:08:40.568 17933 17933 I AconfigPackage: com.android.nfc.module.flags is mapped to com.android.nfcservices
12-03 15:08:40.568 17933 17933 I AconfigPackage: com.android.adservices.ondevicepersonalization.flags is mapped to com.android.ondevicepersonalization
12-03 15:08:40.569 17933 17933 I AconfigPackage: com.android.bluetooth.flags is mapped to com.android.bt
12-03 15:08:40.569 17933 17933 I AconfigPackage: com.android.devicelock.flags is mapped to com.android.devicelock
12-03 15:08:40.569 17933 17933 I AconfigPackage: android.os.profiling is mapped to com.android.profiling
12-03 15:08:40.569 17933 17933 I AconfigPackage: com.android.os.statsd.flags is mapped to com.android.os.statsd
12-03 15:08:40.569 17933 17933 I AconfigPackage: com.android.cellbroadcastreceiver.flags is mapped to com.android.cellbroadcast
12-03 15:08:40.569 17933 17933 I AconfigPackage: com.android.adservices.flags is mapped to com.android.adservices
12-03 15:08:40.569 17933 17933 I AconfigPackage: com.android.sdksandbox.flags is mapped to com.android.adservices
12-03 15:08:40.569 17933 17933 I AconfigPackage: com.android.uwb.flags is mapped to com.android.uwb
12-03 15:08:40.569 17933 17933 I AconfigPackage: com.android.ranging.flags is mapped to com.android.uwb
12-03 15:08:40.569 17933 17933 I AconfigPackage: android.graphics.pdf.flags is mapped to com.android.mediaprovider
12-03 15:08:40.569 17933 17933 I AconfigPackage: com.android.providers.media.flags is mapped to com.android.mediaprovider
12-03 15:08:40.569 17933 17933 I AconfigPackage: android.graphics.pdf.flags.readonly is mapped to com.android.mediaprovider
12-03 15:08:40.570 17933 17933 I AconfigPackage: com.android.net.ct.flags is mapped to com.android.tethering
12-03 15:08:40.570 17933 17933 I AconfigPackage: com.android.net.flags is mapped to com.android.tethering
12-03 15:08:40.570 17933 17933 I AconfigPackage: android.net.vcn is mapped to com.android.tethering
12-03 15:08:40.570 17933 17933 I AconfigPackage: com.android.nearby.flags is mapped to com.android.tethering
12-03 15:08:40.570 17933 17933 I AconfigPackage: android.net.http is mapped to com.android.tethering
12-03 15:08:40.570 17933 17933 I AconfigPackage: com.android.net.thread.flags is mapped to com.android.tethering
12-03 15:08:40.570 17933 17933 I AconfigPackage: com.android.system.virtualmachine.flags is mapped to com.android.virt
12-03 15:08:40.571 17933 17933 E FeatureFlagsImplExport: android.os.flagging.AconfigStorageReadException: ERROR_PACKAGE_NOT_FOUND: package android.xr cannot be found on the device
12-03 15:08:40.572 17933 17933 D UiAutomationConnection: Created on user UserHandle{0}
12-03 15:08:40.572 17933 17933 I UiAutomation: Initialized for user 0 on display 0
12-03 15:08:40.572 17933 17933 W UiAutomation: Created with deprecatead constructor, assumes DEFAULT_DISPLAY
12-03 15:08:40.573   703  7035 D AccessibilityManagerService: changeCurrentUserForTestAutomationIfNeededLocked(0): ignoring because device doesn't support visible background users
12-03 15:08:40.573   703  7035 I UiAutomationManager: Registering UiTestAutomationService (id=com.android.server.accessibility/UiAutomation, flags=0x0) when called by user 0
12-03 15:08:40.573   703  7035 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:08:40.574   703  7035 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:08:40.576   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.581 17933 17945 V UiAutomation: Init UiAutomation@356a1c[id=733, displayId=0, flags=0]
12-03 15:08:40.582  1494  1524 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:08:40.587   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.521     0     0 W debug_low_async_space_locked: 2 callbacks suppressed
12-03 15:08:40.521     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3755 buffers allocated for a total size of 507464
12-03 15:08:40.535     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3439 buffers allocated for a total size of 467032
12-03 15:08:40.591  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:40.591  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:40.591  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:40.591  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:40.591  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:40.591  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:40.591  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:40.591  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:40.591  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:40.591  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:40.592  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:08:40.592  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:08:40.592   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.592   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.594   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.594   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:08:40.594   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.594   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.596  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:08:40.597  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:40.597  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:40.597  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:40.597  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:08:40.597   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.600   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.601   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.542     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3165 buffers allocated for a total size of 428280
12-03 15:08:40.548     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3756 buffers allocated for a total size of 507600
12-03 15:08:40.601   703  7035 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:08:40.603   703  7035 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:08:40.603  1494  1524 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:08:40.603  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:40.603  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:40.603  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:40.603  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:40.604  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:40.604  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:40.604  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:40.604  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:40.604  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:40.604  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:40.604  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:08:40.604  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:08:40.610  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:08:40.610  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:40.610  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:40.610  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:40.610  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:08:40.610   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:08:40.611   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.618   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.618   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.618   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.618   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.618   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.619   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.626   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.556     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3440 buffers allocated for a total size of 467168
12-03 15:08:40.565     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3166 buffers allocated for a total size of 428416
12-03 15:08:40.626   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.634   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.571     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3757 buffers allocated for a total size of 507736
12-03 15:08:40.636   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.579     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3441 buffers allocated for a total size of 467304
12-03 15:08:40.639   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.639   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.639   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.639   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.639   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.642   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.642   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.584     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3167 buffers allocated for a total size of 428552
12-03 15:08:40.647   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.587     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3758 buffers allocated for a total size of 507872
12-03 15:08:40.647   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.648   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.648   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.648   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.648   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.648   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.649   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.649   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.653   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.653   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.658   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.658   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.659   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.659   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.659   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.660   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:40.665   703   703 D BatterySaverPolicy: accessibility changed to true, updating policy.
12-03 15:08:41.704 17933 17933 W AccessibilityNodeInfoDumper: Fetch time: 10ms
12-03 15:08:41.708   703  8522 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:08:41.712  1494  1524 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:08:41.713  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:41.713   703  8522 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:08:41.713  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:41.713  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:41.713  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:41.717  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:41.718   703  8522 D AccessibilityManagerService: restoreCurrentUserForTestAutomationIfNeededLocked(): ignoring because device doesn't support visible background users
12-03 15:08:41.719  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:41.719  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:41.719  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:41.719  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:41.719  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:41.719   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.720  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:08:41.720  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:08:41.720   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:08:41.720   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.720  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:08:41.720  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:41.720  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:41.720  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:41.720  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:08:41.720   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.720   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.720   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.721   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.721   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.721   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.721   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.721   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.726   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.726   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.727   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.727   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.727   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.727   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.727   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.728   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.733 17933 17933 D AndroidRuntime: Shutting down VM
12-03 15:08:41.741 17933 17946 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:08:41.741 17933 17943 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:08:41.742 17933 17942 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:08:41.749   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.750   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.751   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.754   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.754   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.754   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.754   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.755   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.755   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.756   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:41.756   703   703 D BatterySaverPolicy: accessibility changed to false, updating policy.
12-03 15:08:42.848 17950 17950 D AndroidRuntime: >>>>>> START com.android.internal.os.RuntimeInit uid 0 <<<<<<
12-03 15:08:42.853 17950 17950 I AndroidRuntime: Using default boot image
12-03 15:08:42.854 17950 17950 I AndroidRuntime: Leaving lock profiling enabled
12-03 15:08:42.856 17950 17950 I app_process: Core platform API reporting enabled, enforcing=false
12-03 15:08:42.856 17950 17950 I app_process: Using CollectorTypeCMC GC.
12-03 15:08:42.940 17950 17950 D nativeloader: InitDefaultPublicLibraries for_preload=1: libandroid.so:libaaudio.so:libamidi.so:libbinder_ndk.so:libc.so:libcamera2ndk.so:libdl.so:libEGL.so:libGLESv1_CM.so:libGLESv2.so:libGLESv3.so:libicu.so:libicui18n.so:libicuuc.so:libjnigraphics.so:liblog.so:libmediandk.so:libm.so:libnativehelper.so:libnativewindow.so:libOpenMAXAL.so:libOpenSLES.so:libRS.so:libstdc++.so:libsync.so:libvulkan.so:libwebviewchromium_plat_support.so:libz.so
12-03 15:08:42.952 17950 17950 D nativeloader: Load libicu_jni.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:08:42.953 17950 17950 D app_process: u_setTimeZoneFilesDirectory("/apex/com.android.tzdata/etc/tz/versioned/9/icu") succeeded. 
12-03 15:08:42.953 17950 17950 D app_process: I18n APEX ICU file found: /apex/com.android.i18n/etc/icu/icudt76l.dat
12-03 15:08:42.953 17950 17950 D nativeloader: Load libjavacore.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:08:42.955 17950 17950 D nativeloader: Load libopenjdk.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:08:42.956 17950 17950 W app_process: Unexpected CPU variant for x86: x86_64.
12-03 15:08:42.956 17950 17950 W app_process: Known variants: atom, sandybridge, silvermont, goldmont, goldmont-plus, goldmont-without-sha-xsaves, tremont, kabylake, alderlake, default
12-03 15:08:42.958 17950 17950 W app_process: ClassLoaderContext shared library size mismatch. Expected=2, found=0 (PCL[]{PCL[/system/framework/android.test.base.jar*2789897741]#PCL[/system/framework/android.test.mock.jar*3361312393]} | PCL[])
12-03 15:08:42.959 17950 17950 W app_process: ClassLoaderContext classpath size mismatch. expected=0, found=1 (PCL[]{PCL[/system/framework/android.test.runner.jar*895143020]#PCL[/system/framework/android.test.base.jar*2789897741]} | PCL[/system/framework/android.test.runner.jar*895143020])
12-03 15:08:42.977 17950 17950 D nativeloader: Load libframework-connectivity-tiramisu-jni.so using APEX ns com_android_tethering for caller /apex/com.android.tethering/javalib/framework-connectivity-t.jar: ok
12-03 15:08:42.978 17950 17950 D AndroidRuntime: Calling main entry com.android.commands.uiautomator.Launcher
12-03 15:08:42.986 17950 17950 I AconfigPackage: android.media.swcodec.flags is mapped to com.android.media.swcodec
12-03 15:08:42.986 17950 17950 I AconfigPackage: com.google.android.settings.simplemode.flags is mapped to system_ext
12-03 15:08:42.986 17950 17950 I AconfigPackage: com.google.android.systemui is mapped to system_ext
12-03 15:08:42.986 17950 17950 I AconfigPackage: com.google.android.apps.nexuslauncher is mapped to system_ext
12-03 15:08:42.986 17950 17950 I AconfigPackage: com.android.settings.accessibility is mapped to system_ext
12-03 15:08:42.986 17950 17950 I AconfigPackage: com.android.settings.flags is mapped to system_ext
12-03 15:08:42.986 17950 17950 I AconfigPackage: com.google.android.apps.miphone.aiai.matchmaker.overview.ui is mapped to system_ext
12-03 15:08:42.986 17950 17950 I AconfigPackage: com.google.android.settings.flags is mapped to system_ext
12-03 15:08:42.986 17950 17950 I AconfigPackage: com.android.launcher3 is mapped to system_ext
12-03 15:08:42.986 17950 17950 I AconfigPackage: com.android.wallpaper is mapped to system_ext
12-03 15:08:42.986 17950 17950 I AconfigPackage: com.android.settings.media_drm is mapped to system_ext
12-03 15:08:42.986 17950 17950 I AconfigPackage: com.android.systemui.accessibility.accessibilitymenu is mapped to system_ext
12-03 15:08:42.986 17950 17950 I AconfigPackage: com.android.settings.keyboard is mapped to system_ext
12-03 15:08:42.986 17950 17950 I AconfigPackage: com.android.server.policy.feature.flags is mapped to system_ext
12-03 15:08:42.986 17950 17950 I AconfigPackage: com.android.settings.factory_reset is mapped to system_ext
12-03 15:08:42.986 17950 17950 I AconfigPackage: com.google.android.haptics.flags is mapped to system_ext
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.permission.flags is mapped to com.android.permission
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.icu is mapped to com.android.i18n
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.appsearch.flags is mapped to com.android.appsearch
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.uprobestats.mainline.flags is mapped to com.android.uprobestats
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.provider.flags is mapped to com.android.configinfrastructure
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.server.deviceconfig is mapped to com.android.configinfrastructure
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.nfc.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.app.admin.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.database.sqlite is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.providers.calendar is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.server.power.feature.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.media.performance.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.app.contextualsearch.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.app.ondeviceintelligence.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.media.projection.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.companion is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.service.controls.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.text.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.providers.contactkeys.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.intentresolver is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.companion.virtualdevice.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.uprobestats.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.net.thread.platform.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.view.contentprotection.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.server.dreams is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.graphics.surfaceflinger.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.hardware.input is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.sdk is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.input.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.tracing is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.server.biometrics is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.view.contentcapture.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.app.job is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.content.res is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.net.platform.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.aconfig.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.graphics.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.server.app is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.speech.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.server.stats is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.hardware.biometrics is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.car.feature is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.adpf is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.location.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.settingslib.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.managedprovisioning.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.app.assist.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.server.net is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.settingslib.widget.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.internal.camera.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.hardware.libsensor.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.internal.jank is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.providers.settings is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.multiuser is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.server.power.optimization is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.calllogbackup is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.media.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.server.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.graphics.libvulkan.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.app.appfunctions.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: android.app.smartspace.flags is mapped to system
12-03 15:08:42.987 17950 17950 I AconfigPackage: com.android.providers.contacts.flags is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: com.android.shell.flags is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: com.android.media.aaudio is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: android.hardware.radio is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: com.google.wear.services.infra.flags is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: suspend_service.flags is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: android.media.midi is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: com.android.libcore.readonly is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: com.android.settingslib.widget.selectorwithwidgetpreference.flags is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: android.service.notification is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: com.android.systemui.shared is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: android.app.jank is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: android.app.wearable is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: com.android.media.audio is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: android.service.chooser is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: com.android.server.compat is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: com.android.server.alarm is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: com.android.apex.flags is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: android.service.quickaccesswallet is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: android.app.usage is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: com.android.server.accessibility is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: android.app.supervision.flags is mapped to system
12-03 15:08:42.992 17950 17950 I AconfigPackage: com.android.server.utils is mapped to system
12-03 15:08:42.994 17950 17950 I AconfigPackage: android.chre.flags is mapped to system
12-03 15:08:42.994 17950 17950 I AconfigPackage: android.content.flags is mapped to system
12-03 15:08:42.996 17950 17950 I AconfigPackage: android.media.codec is mapped to system
12-03 15:08:42.996 17950 17950 I AconfigPackage: com.android.internal.os is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.nfc.nci.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.app is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.security.keystore2 is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.crashrecovery.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.tradeinmode.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.hardware.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.server.telecom.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.settingslib.media.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.server.policy is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.media.audiopolicy is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.egg.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.internal.compat.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.security is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.service.autofill is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.example.android.aconfig.demo.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.view.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.companion.virtual.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.aconfig_new_storage is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.server.feature.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.systemui is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.server.power.batterysaver is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.widget.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.media.editing.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.media.codec.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.server.powerstats is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.graphics.egl.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.media.audioserver is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.server.deviceidle is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.nfc is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.permission.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.service.voice.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.content.pm is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.server.power.hint is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.os is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.service.dreams is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.graphics.libgui.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.hardware.usb.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.provider is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.server.job is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.internal.foldables.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.internal.telephony.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.webkit is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.credentials.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.server.display.feature.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.server.notification is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.appwidget.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.frameworks.sensorservice.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.printspooler.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.window.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.adaptiveauth is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.net.wifi.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.media.tv.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.server.usb.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.os.vibrator is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.hardware.devicestate.feature.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.server.usage is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.server is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.wm.shell is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.view.inputmethod is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.graphics.hwui.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.server.backup is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.internal.pm.pkg.component.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.view.accessibility is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.google.wear.sdk is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: android.media.audio is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.server.am is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.media.playback.flags is mapped to system
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.art.flags is mapped to com.android.art
12-03 15:08:42.997 17950 17950 I AconfigPackage: com.android.libcore is mapped to com.android.art
12-03 15:08:42.999 17950 17950 I AconfigPackage: com.android.media.extractor.flags is mapped to com.android.media
12-03 15:08:42.999 17950 17950 I AconfigPackage: com.android.media.mainline.flags is mapped to com.android.media
12-03 15:08:42.999 17950 17950 I AconfigPackage: com.android.wifi.flags is mapped to com.android.wifi
12-03 15:08:43.001 17950 17950 I AconfigPackage: com.android.org.conscrypt.flags is mapped to com.android.conscrypt
12-03 15:08:43.001 17950 17950 I AconfigPackage: com.android.healthfitness.flags is mapped to com.android.healthfitness
12-03 15:08:43.002 17950 17950 I AconfigPackage: com.google.android.input.twoshay.flags is mapped to vendor
12-03 15:08:43.002 17950 17950 I AconfigPackage: libgooglecamerahal.flags is mapped to vendor
12-03 15:08:43.002 17950 17950 I AconfigPackage: com.android.ipsec.flags is mapped to com.android.ipsec
12-03 15:08:43.002 17950 17950 I AconfigPackage: com.android.nfc.module.flags is mapped to com.android.nfcservices
12-03 15:08:43.002 17950 17950 I AconfigPackage: com.android.adservices.ondevicepersonalization.flags is mapped to com.android.ondevicepersonalization
12-03 15:08:43.002 17950 17950 I AconfigPackage: com.android.bluetooth.flags is mapped to com.android.bt
12-03 15:08:43.002 17950 17950 I AconfigPackage: com.android.devicelock.flags is mapped to com.android.devicelock
12-03 15:08:43.002 17950 17950 I AconfigPackage: android.os.profiling is mapped to com.android.profiling
12-03 15:08:43.002 17950 17950 I AconfigPackage: com.android.os.statsd.flags is mapped to com.android.os.statsd
12-03 15:08:43.002 17950 17950 I AconfigPackage: com.android.cellbroadcastreceiver.flags is mapped to com.android.cellbroadcast
12-03 15:08:43.002 17950 17950 I AconfigPackage: com.android.adservices.flags is mapped to com.android.adservices
12-03 15:08:43.002 17950 17950 I AconfigPackage: com.android.sdksandbox.flags is mapped to com.android.adservices
12-03 15:08:43.002 17950 17950 I AconfigPackage: com.android.uwb.flags is mapped to com.android.uwb
12-03 15:08:43.002 17950 17950 I AconfigPackage: com.android.ranging.flags is mapped to com.android.uwb
12-03 15:08:43.002 17950 17950 I AconfigPackage: android.graphics.pdf.flags is mapped to com.android.mediaprovider
12-03 15:08:43.002 17950 17950 I AconfigPackage: com.android.providers.media.flags is mapped to com.android.mediaprovider
12-03 15:08:43.002 17950 17950 I AconfigPackage: android.graphics.pdf.flags.readonly is mapped to com.android.mediaprovider
12-03 15:08:43.002 17950 17950 I AconfigPackage: com.android.net.ct.flags is mapped to com.android.tethering
12-03 15:08:43.002 17950 17950 I AconfigPackage: com.android.net.flags is mapped to com.android.tethering
12-03 15:08:43.002 17950 17950 I AconfigPackage: android.net.vcn is mapped to com.android.tethering
12-03 15:08:43.002 17950 17950 I AconfigPackage: com.android.nearby.flags is mapped to com.android.tethering
12-03 15:08:43.002 17950 17950 I AconfigPackage: android.net.http is mapped to com.android.tethering
12-03 15:08:43.002 17950 17950 I AconfigPackage: com.android.net.thread.flags is mapped to com.android.tethering
12-03 15:08:43.002 17950 17950 I AconfigPackage: com.android.system.virtualmachine.flags is mapped to com.android.virt
12-03 15:08:43.002 17950 17950 E FeatureFlagsImplExport: android.os.flagging.AconfigStorageReadException: ERROR_PACKAGE_NOT_FOUND: package android.xr cannot be found on the device
12-03 15:08:43.008 17950 17950 D UiAutomationConnection: Created on user UserHandle{0}
12-03 15:08:43.009 17950 17950 I UiAutomation: Initialized for user 0 on display 0
12-03 15:08:43.009 17950 17950 W UiAutomation: Created with deprecatead constructor, assumes DEFAULT_DISPLAY
12-03 15:08:43.011   703   735 D AccessibilityManagerService: changeCurrentUserForTestAutomationIfNeededLocked(0): ignoring because device doesn't support visible background users
12-03 15:08:43.011   703   735 I UiAutomationManager: Registering UiTestAutomationService (id=com.android.server.accessibility/UiAutomation, flags=0x0) when called by user 0
12-03 15:08:43.011   703   735 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:08:43.012   703   735 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:08:43.013  1494  1524 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:08:43.013  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:43.013  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:43.013  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:43.013  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:43.013  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:43.013  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:43.013  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:43.013  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:43.013  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:43.013  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:43.013  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:08:43.017   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.018  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:08:43.018   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:08:43.018  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:08:43.018  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:43.018  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:43.018  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:43.018  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:08:43.019 17950 17962 V UiAutomation: Init UiAutomation@1fd5d86[id=734, displayId=0, flags=0]
12-03 15:08:43.019   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.020   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.020   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.020   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.020   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.020   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.020   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.021   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.023   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.023   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.028   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.028   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.032   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.037   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.038   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.039   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.040   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.041   703  8522 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:08:43.041   703  8522 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:08:43.046  1494  1524 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:08:43.047  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:43.047  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:43.047  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:43.047  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:43.047  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:43.047  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:08:43.047  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:43.047  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:43.047  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:43.047  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:43.047  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:43.047  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:08:43.051   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.053   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.054   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.054   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.054   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.054   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.054   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.054   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.056   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.056   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.056   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.057   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.061   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.062   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.062   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.062   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.062   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.063   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.067   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:08:43.067  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:08:43.067  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:43.067  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:43.067  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:43.067  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:08:43.069   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.070   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.072   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.074   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.074   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.074   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.074   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.074   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.075   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:43.077   703   703 D BatterySaverPolicy: accessibility changed to true, updating policy.
12-03 15:08:44.118 17950 17950 W AccessibilityNodeInfoDumper: Fetch time: 14ms
12-03 15:08:44.121   703  3940 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:08:44.122   703  3940 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:08:44.122  1494  1524 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:08:44.125   703  3940 D AccessibilityManagerService: restoreCurrentUserForTestAutomationIfNeededLocked(): ignoring because device doesn't support visible background users
12-03 15:08:44.125  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:44.125   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.125  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:44.125  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:44.125  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:44.125  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:44.125  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:44.125  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:44.125  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:44.125  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:44.125  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:44.125  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:08:44.126 17950 17950 D AndroidRuntime: Shutting down VM
12-03 15:08:44.126   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.126   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:08:44.126   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.127   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.127   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.127  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:08:44.127   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.127   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.127 17950 17960 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:08:44.127   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.127 17950 17959 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:08:44.127 17950 17963 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:08:44.127  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:08:44.127  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:44.127  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:44.127  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:44.127  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:08:44.128   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.128   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.128   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.146   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.146   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.146   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.146   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.146   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.146   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.146   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.151   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.152   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.152   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.156   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.156   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.156   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.156   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.156   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.156   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:44.157   703   703 D BatterySaverPolicy: accessibility changed to false, updating policy.
12-03 15:08:45.229 17967 17967 D AndroidRuntime: >>>>>> START com.android.internal.os.RuntimeInit uid 0 <<<<<<
12-03 15:08:45.233 17967 17967 I AndroidRuntime: Using default boot image
12-03 15:08:45.233 17967 17967 I AndroidRuntime: Leaving lock profiling enabled
12-03 15:08:45.237 17967 17967 I app_process: Core platform API reporting enabled, enforcing=false
12-03 15:08:45.237 17967 17967 I app_process: Using CollectorTypeCMC GC.
12-03 15:08:45.304 17967 17967 D nativeloader: InitDefaultPublicLibraries for_preload=1: libandroid.so:libaaudio.so:libamidi.so:libbinder_ndk.so:libc.so:libcamera2ndk.so:libdl.so:libEGL.so:libGLESv1_CM.so:libGLESv2.so:libGLESv3.so:libicu.so:libicui18n.so:libicuuc.so:libjnigraphics.so:liblog.so:libmediandk.so:libm.so:libnativehelper.so:libnativewindow.so:libOpenMAXAL.so:libOpenSLES.so:libRS.so:libstdc++.so:libsync.so:libvulkan.so:libwebviewchromium_plat_support.so:libz.so
12-03 15:08:45.313 17967 17967 D nativeloader: Load libicu_jni.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:08:45.313 17967 17967 D app_process: u_setTimeZoneFilesDirectory("/apex/com.android.tzdata/etc/tz/versioned/9/icu") succeeded. 
12-03 15:08:45.313 17967 17967 D app_process: I18n APEX ICU file found: /apex/com.android.i18n/etc/icu/icudt76l.dat
12-03 15:08:45.314 17967 17967 D nativeloader: Load libjavacore.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:08:45.314 17967 17967 D nativeloader: Load libopenjdk.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:08:45.316 17967 17967 W app_process: Unexpected CPU variant for x86: x86_64.
12-03 15:08:45.316 17967 17967 W app_process: Known variants: atom, sandybridge, silvermont, goldmont, goldmont-plus, goldmont-without-sha-xsaves, tremont, kabylake, alderlake, default
12-03 15:08:45.317 17967 17967 W app_process: ClassLoaderContext shared library size mismatch. Expected=2, found=0 (PCL[]{PCL[/system/framework/android.test.base.jar*2789897741]#PCL[/system/framework/android.test.mock.jar*3361312393]} | PCL[])
12-03 15:08:45.320 17967 17967 W app_process: ClassLoaderContext classpath size mismatch. expected=0, found=1 (PCL[]{PCL[/system/framework/android.test.runner.jar*895143020]#PCL[/system/framework/android.test.base.jar*2789897741]} | PCL[/system/framework/android.test.runner.jar*895143020])
12-03 15:08:45.342 17967 17967 D nativeloader: Load libframework-connectivity-tiramisu-jni.so using APEX ns com_android_tethering for caller /apex/com.android.tethering/javalib/framework-connectivity-t.jar: ok
12-03 15:08:45.343 17967 17967 D AndroidRuntime: Calling main entry com.android.commands.uiautomator.Launcher
12-03 15:08:45.345 17967 17967 I AconfigPackage: android.media.swcodec.flags is mapped to com.android.media.swcodec
12-03 15:08:45.345 17967 17967 I AconfigPackage: com.google.android.settings.simplemode.flags is mapped to system_ext
12-03 15:08:45.346 17967 17967 I AconfigPackage: com.google.android.systemui is mapped to system_ext
12-03 15:08:45.346 17967 17967 I AconfigPackage: com.google.android.apps.nexuslauncher is mapped to system_ext
12-03 15:08:45.346 17967 17967 I AconfigPackage: com.android.settings.accessibility is mapped to system_ext
12-03 15:08:45.346 17967 17967 I AconfigPackage: com.android.settings.flags is mapped to system_ext
12-03 15:08:45.346 17967 17967 I AconfigPackage: com.google.android.apps.miphone.aiai.matchmaker.overview.ui is mapped to system_ext
12-03 15:08:45.346 17967 17967 I AconfigPackage: com.google.android.settings.flags is mapped to system_ext
12-03 15:08:45.346 17967 17967 I AconfigPackage: com.android.launcher3 is mapped to system_ext
12-03 15:08:45.346 17967 17967 I AconfigPackage: com.android.wallpaper is mapped to system_ext
12-03 15:08:45.346 17967 17967 I AconfigPackage: com.android.settings.media_drm is mapped to system_ext
12-03 15:08:45.346 17967 17967 I AconfigPackage: com.android.systemui.accessibility.accessibilitymenu is mapped to system_ext
12-03 15:08:45.346 17967 17967 I AconfigPackage: com.android.settings.keyboard is mapped to system_ext
12-03 15:08:45.346 17967 17967 I AconfigPackage: com.android.server.policy.feature.flags is mapped to system_ext
12-03 15:08:45.346 17967 17967 I AconfigPackage: com.android.settings.factory_reset is mapped to system_ext
12-03 15:08:45.346 17967 17967 I AconfigPackage: com.google.android.haptics.flags is mapped to system_ext
12-03 15:08:45.346 17967 17967 I AconfigPackage: com.android.permission.flags is mapped to com.android.permission
12-03 15:08:45.346 17967 17967 I AconfigPackage: com.android.icu is mapped to com.android.i18n
12-03 15:08:45.347 17967 17967 I AconfigPackage: com.android.appsearch.flags is mapped to com.android.appsearch
12-03 15:08:45.347 17967 17967 I AconfigPackage: android.uprobestats.mainline.flags is mapped to com.android.uprobestats
12-03 15:08:45.349 17967 17967 I AconfigPackage: android.provider.flags is mapped to com.android.configinfrastructure
12-03 15:08:45.349 17967 17967 I AconfigPackage: com.android.server.deviceconfig is mapped to com.android.configinfrastructure
12-03 15:08:45.349 17967 17967 I AconfigPackage: com.android.nfc.flags is mapped to system
12-03 15:08:45.349 17967 17967 I AconfigPackage: android.app.admin.flags is mapped to system
12-03 15:08:45.349 17967 17967 I AconfigPackage: android.database.sqlite is mapped to system
12-03 15:08:45.349 17967 17967 I AconfigPackage: com.android.providers.calendar is mapped to system
12-03 15:08:45.349 17967 17967 I AconfigPackage: com.android.server.power.feature.flags is mapped to system
12-03 15:08:45.350 17967 17967 I AconfigPackage: com.android.media.performance.flags is mapped to system
12-03 15:08:45.350 17967 17967 I AconfigPackage: android.app.contextualsearch.flags is mapped to system
12-03 15:08:45.350 17967 17967 I AconfigPackage: android.app.ondeviceintelligence.flags is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: com.android.media.projection.flags is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: android.companion is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: android.service.controls.flags is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: com.android.text.flags is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: com.android.providers.contactkeys.flags is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: com.android.intentresolver is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: android.companion.virtualdevice.flags is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: android.uprobestats.flags is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: com.android.net.thread.platform.flags is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: android.view.contentprotection.flags is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: com.android.server.dreams is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: com.android.graphics.surfaceflinger.flags is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: com.android.hardware.input is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: android.sdk is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: com.android.input.flags is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: android.tracing is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: com.android.server.biometrics is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: android.view.contentcapture.flags is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: android.app.job is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: android.content.res is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: android.net.platform.flags is mapped to system
12-03 15:08:45.351 17967 17967 I AconfigPackage: com.android.aconfig.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.graphics.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.server.app is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.speech.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.stats is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.hardware.biometrics is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.car.feature is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.adpf is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.location.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.settingslib.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.managedprovisioning.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.app.assist.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.net is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.settingslib.widget.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.internal.camera.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.hardware.libsensor.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.internal.jank is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.providers.settings is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.multiuser is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.power.optimization is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.calllogbackup is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.media.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.graphics.libvulkan.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.app.appfunctions.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.app.smartspace.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.providers.contacts.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.shell.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.media.aaudio is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.hardware.radio is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.google.wear.services.infra.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: suspend_service.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.media.midi is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.libcore.readonly is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.settingslib.widget.selectorwithwidgetpreference.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.service.notification is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.systemui.shared is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.app.jank is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.app.wearable is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.media.audio is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.service.chooser is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.compat is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.alarm is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.apex.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.service.quickaccesswallet is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.app.usage is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.accessibility is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.app.supervision.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.utils is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.chre.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.content.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.media.codec is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.internal.os is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.nfc.nci.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.app is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.security.keystore2 is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.crashrecovery.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.tradeinmode.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.hardware.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.telecom.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.settingslib.media.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.policy is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.media.audiopolicy is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.egg.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.internal.compat.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.security is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.service.autofill is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.example.android.aconfig.demo.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.view.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.companion.virtual.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.aconfig_new_storage is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.feature.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.systemui is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.power.batterysaver is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.widget.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.media.editing.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.media.codec.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.powerstats is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.graphics.egl.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.media.audioserver is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.deviceidle is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.nfc is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.permission.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.service.voice.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.content.pm is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.power.hint is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.os is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.service.dreams is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.graphics.libgui.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.hardware.usb.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.provider is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.job is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.internal.foldables.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.internal.telephony.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.webkit is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.credentials.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.display.feature.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.notification is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.appwidget.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.frameworks.sensorservice.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.printspooler.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.window.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.adaptiveauth is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.net.wifi.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.media.tv.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.usb.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.os.vibrator is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.hardware.devicestate.feature.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.usage is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.server is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.wm.shell is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.view.inputmethod is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.graphics.hwui.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.backup is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.internal.pm.pkg.component.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.view.accessibility is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.google.wear.sdk is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: android.media.audio is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.server.am is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.media.playback.flags is mapped to system
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.art.flags is mapped to com.android.art
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.libcore is mapped to com.android.art
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.media.extractor.flags is mapped to com.android.media
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.media.mainline.flags is mapped to com.android.media
12-03 15:08:45.352 17967 17967 I AconfigPackage: com.android.wifi.flags is mapped to com.android.wifi
12-03 15:08:45.361 17967 17967 I AconfigPackage: com.android.org.conscrypt.flags is mapped to com.android.conscrypt
12-03 15:08:45.361 17967 17967 I AconfigPackage: com.android.healthfitness.flags is mapped to com.android.healthfitness
12-03 15:08:45.361 17967 17967 I AconfigPackage: com.google.android.input.twoshay.flags is mapped to vendor
12-03 15:08:45.361 17967 17967 I AconfigPackage: libgooglecamerahal.flags is mapped to vendor
12-03 15:08:45.361 17967 17967 I AconfigPackage: com.android.ipsec.flags is mapped to com.android.ipsec
12-03 15:08:45.361 17967 17967 I AconfigPackage: com.android.nfc.module.flags is mapped to com.android.nfcservices
12-03 15:08:45.364 17967 17967 I AconfigPackage: com.android.adservices.ondevicepersonalization.flags is mapped to com.android.ondevicepersonalization
12-03 15:08:45.364 17967 17967 I AconfigPackage: com.android.bluetooth.flags is mapped to com.android.bt
12-03 15:08:45.364 17967 17967 I AconfigPackage: com.android.devicelock.flags is mapped to com.android.devicelock
12-03 15:08:45.364 17967 17967 I AconfigPackage: android.os.profiling is mapped to com.android.profiling
12-03 15:08:45.365 17967 17967 I AconfigPackage: com.android.os.statsd.flags is mapped to com.android.os.statsd
12-03 15:08:45.365 17967 17967 I AconfigPackage: com.android.cellbroadcastreceiver.flags is mapped to com.android.cellbroadcast
12-03 15:08:45.366 17967 17967 I AconfigPackage: com.android.adservices.flags is mapped to com.android.adservices
12-03 15:08:45.366 17967 17967 I AconfigPackage: com.android.sdksandbox.flags is mapped to com.android.adservices
12-03 15:08:45.367 17967 17967 I AconfigPackage: com.android.uwb.flags is mapped to com.android.uwb
12-03 15:08:45.367 17967 17967 I AconfigPackage: com.android.ranging.flags is mapped to com.android.uwb
12-03 15:08:45.367 17967 17967 I AconfigPackage: android.graphics.pdf.flags is mapped to com.android.mediaprovider
12-03 15:08:45.367 17967 17967 I AconfigPackage: com.android.providers.media.flags is mapped to com.android.mediaprovider
12-03 15:08:45.367 17967 17967 I AconfigPackage: android.graphics.pdf.flags.readonly is mapped to com.android.mediaprovider
12-03 15:08:45.367 17967 17967 I AconfigPackage: com.android.net.ct.flags is mapped to com.android.tethering
12-03 15:08:45.367 17967 17967 I AconfigPackage: com.android.net.flags is mapped to com.android.tethering
12-03 15:08:45.367 17967 17967 I AconfigPackage: android.net.vcn is mapped to com.android.tethering
12-03 15:08:45.367 17967 17967 I AconfigPackage: com.android.nearby.flags is mapped to com.android.tethering
12-03 15:08:45.367 17967 17967 I AconfigPackage: android.net.http is mapped to com.android.tethering
12-03 15:08:45.367 17967 17967 I AconfigPackage: com.android.net.thread.flags is mapped to com.android.tethering
12-03 15:08:45.367 17967 17967 I AconfigPackage: com.android.system.virtualmachine.flags is mapped to com.android.virt
12-03 15:08:45.367 17967 17967 E FeatureFlagsImplExport: android.os.flagging.AconfigStorageReadException: ERROR_PACKAGE_NOT_FOUND: package android.xr cannot be found on the device
12-03 15:08:45.371 17967 17967 D UiAutomationConnection: Created on user UserHandle{0}
12-03 15:08:45.371 17967 17967 I UiAutomation: Initialized for user 0 on display 0
12-03 15:08:45.371 17967 17967 W UiAutomation: Created with deprecatead constructor, assumes DEFAULT_DISPLAY
12-03 15:08:45.372   703  2105 D AccessibilityManagerService: changeCurrentUserForTestAutomationIfNeededLocked(0): ignoring because device doesn't support visible background users
12-03 15:08:45.372   703  2105 I UiAutomationManager: Registering UiTestAutomationService (id=com.android.server.accessibility/UiAutomation, flags=0x0) when called by user 0
12-03 15:08:45.372   703  2105 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:08:45.373   703  2105 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:08:45.373  1494  1524 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:08:45.377   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.378  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:45.378  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:45.378  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:45.378  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:45.378 17967 17981 V UiAutomation: Init UiAutomation@4a94aa5[id=735, displayId=0, flags=0]
12-03 15:08:45.378  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:45.378  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:45.378  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:45.378  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:45.378  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:45.378  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:45.378  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:08:45.378  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:08:45.379   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.379  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:08:45.379  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:45.379  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:45.379  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:45.379  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:08:45.379   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.379   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.379   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.379   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.380   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.380   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.380   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.380   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.380   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.381   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:08:45.381   703  2105 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:08:45.382   703  2105 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:08:45.382   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.382   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.382   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.382   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.382   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.382  1494  1524 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:08:45.382   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.384   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.384  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:45.384   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.384  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:45.384  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:45.384  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:45.384  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:45.384  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:45.384  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:45.384  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:45.384  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:45.384  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:45.384  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:08:45.384   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.384  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:08:45.385   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.385   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.385   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.385   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.385   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.394   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.395   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.406   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.411   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.411   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:08:45.411  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:08:45.411  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:45.411  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:45.411  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:45.411  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:08:45.412   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.412   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.412   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.412   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.413   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.416   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.418   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.418   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.421   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.422   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.422   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.422   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.422   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.422   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.423   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.424   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:45.424   703   703 D BatterySaverPolicy: accessibility changed to true, updating policy.
12-03 15:08:45.986  1083  1298 D SatelliteController: iisInCarrierRoamingNbIotNtn: satellite is disabled
12-03 15:08:46.438 17967 17967 W AccessibilityNodeInfoDumper: Fetch time: 7ms
12-03 15:08:46.440   703  3940 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:08:46.441   703  3940 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:08:46.441   703  3940 D AccessibilityManagerService: restoreCurrentUserForTestAutomationIfNeededLocked(): ignoring because device doesn't support visible background users
12-03 15:08:46.441   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.442  1494 25712 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:08:46.442  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:46.442  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:46.442  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:46.442  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:46.442  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:46.442  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:46.442  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:46.442  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:46.442  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:46.442  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:46.442  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:08:46.442  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:08:46.444   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:08:46.444 17967 17967 D AndroidRuntime: Shutting down VM
12-03 15:08:46.444 17967 17979 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:08:46.450 17967 17978 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:08:46.386     0     0 W debug_low_async_space_locked: 53 callbacks suppressed
12-03 15:08:46.386     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3776 buffers allocated for a total size of 510320
12-03 15:08:46.453   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.453  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:08:46.453  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:46.453  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:46.453  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:46.453  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:08:46.461   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.398     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3460 buffers allocated for a total size of 469888
12-03 15:08:46.469   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.469   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.469   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.469   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.469   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.479   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.480   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.415     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3186 buffers allocated for a total size of 431136
12-03 15:08:46.425     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3777 buffers allocated for a total size of 510456
12-03 15:08:46.484   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.492   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.493   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.493   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.493   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.493   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.495   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.429     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3461 buffers allocated for a total size of 470024
12-03 15:08:46.440     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3187 buffers allocated for a total size of 431272
12-03 15:08:46.497   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.499   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.444     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3778 buffers allocated for a total size of 510592
12-03 15:08:46.509   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.515   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.516   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.516   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.517   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.454     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3462 buffers allocated for a total size of 470160
12-03 15:08:46.517   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.528   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.532   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:46.532   703   703 D BatterySaverPolicy: accessibility changed to false, updating policy.
12-03 15:08:46.473     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3188 buffers allocated for a total size of 431408
12-03 15:08:46.643   968  1142 E FrameTracker: force finish cuj, time out: J<SPLASHSCREEN_EXIT_ANIM>
12-03 15:08:46.643   968  1142 W FrameTracker: Missed App frame:JANK_APPLICATION, 944957, 69016920, CUJ=J<SPLASHSCREEN_EXIT_ANIM>
12-03 15:08:46.643   968  1142 W FrameTracker: Missed App frame:JANK_APPLICATION, 944972, 105693588, CUJ=J<SPLASHSCREEN_EXIT_ANIM>
12-03 15:08:46.643   968  1142 W FrameTracker: Missed App frame:JANK_APPLICATION, 945034, 53702697, CUJ=J<SPLASHSCREEN_EXIT_ANIM>
12-03 15:08:46.643   968  1142 W FrameTracker: Missed App frame:JANK_APPLICATION, 945049, 68656487, CUJ=J<SPLASHSCREEN_EXIT_ANIM>
12-03 15:08:46.643   968  1142 W FrameTracker: Missed App frame:UNKNOWN: 3, 945058, 72976189, CUJ=J<SPLASHSCREEN_EXIT_ANIM>
12-03 15:08:46.643   968  1142 W FrameTracker: Missed SF frame:UNKNOWN: 3, 945058, 72976189, CUJ=J<SPLASHSCREEN_EXIT_ANIM>
12-03 15:08:46.643   968  1142 W FrameTracker: Missed App frame:UNKNOWN: 3, 945065, 90233612, CUJ=J<SPLASHSCREEN_EXIT_ANIM>
12-03 15:08:46.643   968  1142 W FrameTracker: Missed SF frame:UNKNOWN: 3, 945065, 90233612, CUJ=J<SPLASHSCREEN_EXIT_ANIM>
12-03 15:08:46.643   968  1142 W FrameTracker: Missed App frame:JANK_APPLICATION, 945073, 104461499, CUJ=J<SPLASHSCREEN_EXIT_ANIM>
12-03 15:08:46.643   968  1142 W FrameTracker: Missed App frame:UNKNOWN: 3, 945103, 85461596, CUJ=J<SPLASHSCREEN_EXIT_ANIM>
12-03 15:08:46.643   968  1142 W FrameTracker: Missed SF frame:UNKNOWN: 3, 945103, 85461596, CUJ=J<SPLASHSCREEN_EXIT_ANIM>
12-03 15:08:46.643   968  1050 V PerfettoTrigger: Triggering /system/bin/trigger_perfetto com.android.telemetry.interaction-jank-monitor-39
12-03 15:08:47.452   968  1034 D ShellBackPreview: Finishing gesture with event action: 1
12-03 15:08:47.452   968  1034 D ShellBackPreview: onGestureFinished called while no gesture is started
12-03 15:08:47.475   703  8377 W AS.PlaybackActivityMon: No piid assigned for invalid/internal port id 15
12-03 15:08:47.633 17888 17888 I hohymn.app.lite: AssetManager2(0x7dd513f51018) locale list changing from [] to [en-US]
12-03 15:08:48.376 17999 17999 D AndroidRuntime: >>>>>> START com.android.internal.os.RuntimeInit uid 0 <<<<<<
12-03 15:08:48.384 17999 17999 I AndroidRuntime: Using default boot image
12-03 15:08:48.384 17999 17999 I AndroidRuntime: Leaving lock profiling enabled
12-03 15:08:48.385 17999 17999 I app_process: Core platform API reporting enabled, enforcing=false
12-03 15:08:48.389 17999 17999 I app_process: Using CollectorTypeCMC GC.
12-03 15:08:48.464 17999 17999 D nativeloader: InitDefaultPublicLibraries for_preload=1: libandroid.so:libaaudio.so:libamidi.so:libbinder_ndk.so:libc.so:libcamera2ndk.so:libdl.so:libEGL.so:libGLESv1_CM.so:libGLESv2.so:libGLESv3.so:libicu.so:libicui18n.so:libicuuc.so:libjnigraphics.so:liblog.so:libmediandk.so:libm.so:libnativehelper.so:libnativewindow.so:libOpenMAXAL.so:libOpenSLES.so:libRS.so:libstdc++.so:libsync.so:libvulkan.so:libwebviewchromium_plat_support.so:libz.so
12-03 15:08:48.476 17999 17999 D nativeloader: Load libicu_jni.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:08:48.476 17999 17999 D app_process: u_setTimeZoneFilesDirectory("/apex/com.android.tzdata/etc/tz/versioned/9/icu") succeeded. 
12-03 15:08:48.476 17999 17999 D app_process: I18n APEX ICU file found: /apex/com.android.i18n/etc/icu/icudt76l.dat
12-03 15:08:48.476 17999 17999 D nativeloader: Load libjavacore.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:08:48.477 17999 17999 D nativeloader: Load libopenjdk.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:08:48.479 17999 17999 W app_process: Unexpected CPU variant for x86: x86_64.
12-03 15:08:48.479 17999 17999 W app_process: Known variants: atom, sandybridge, silvermont, goldmont, goldmont-plus, goldmont-without-sha-xsaves, tremont, kabylake, alderlake, default
12-03 15:08:48.480 17999 17999 W app_process: ClassLoaderContext shared library size mismatch. Expected=2, found=0 (PCL[]{PCL[/system/framework/android.test.base.jar*2789897741]#PCL[/system/framework/android.test.mock.jar*3361312393]} | PCL[])
12-03 15:08:48.481 17999 17999 W app_process: ClassLoaderContext classpath size mismatch. expected=0, found=1 (PCL[]{PCL[/system/framework/android.test.runner.jar*895143020]#PCL[/system/framework/android.test.base.jar*2789897741]} | PCL[/system/framework/android.test.runner.jar*895143020])
12-03 15:08:48.500 17999 17999 D nativeloader: Load libframework-connectivity-tiramisu-jni.so using APEX ns com_android_tethering for caller /apex/com.android.tethering/javalib/framework-connectivity-t.jar: ok
12-03 15:08:48.501 17999 17999 D AndroidRuntime: Calling main entry com.android.commands.uiautomator.Launcher
12-03 15:08:48.505 17999 17999 I AconfigPackage: android.media.swcodec.flags is mapped to com.android.media.swcodec
12-03 15:08:48.505 17999 17999 I AconfigPackage: com.google.android.settings.simplemode.flags is mapped to system_ext
12-03 15:08:48.505 17999 17999 I AconfigPackage: com.google.android.systemui is mapped to system_ext
12-03 15:08:48.505 17999 17999 I AconfigPackage: com.google.android.apps.nexuslauncher is mapped to system_ext
12-03 15:08:48.505 17999 17999 I AconfigPackage: com.android.settings.accessibility is mapped to system_ext
12-03 15:08:48.505 17999 17999 I AconfigPackage: com.android.settings.flags is mapped to system_ext
12-03 15:08:48.505 17999 17999 I AconfigPackage: com.google.android.apps.miphone.aiai.matchmaker.overview.ui is mapped to system_ext
12-03 15:08:48.505 17999 17999 I AconfigPackage: com.google.android.settings.flags is mapped to system_ext
12-03 15:08:48.505 17999 17999 I AconfigPackage: com.android.launcher3 is mapped to system_ext
12-03 15:08:48.505 17999 17999 I AconfigPackage: com.android.wallpaper is mapped to system_ext
12-03 15:08:48.505 17999 17999 I AconfigPackage: com.android.settings.media_drm is mapped to system_ext
12-03 15:08:48.505 17999 17999 I AconfigPackage: com.android.systemui.accessibility.accessibilitymenu is mapped to system_ext
12-03 15:08:48.505 17999 17999 I AconfigPackage: com.android.settings.keyboard is mapped to system_ext
12-03 15:08:48.505 17999 17999 I AconfigPackage: com.android.server.policy.feature.flags is mapped to system_ext
12-03 15:08:48.505 17999 17999 I AconfigPackage: com.android.settings.factory_reset is mapped to system_ext
12-03 15:08:48.505 17999 17999 I AconfigPackage: com.google.android.haptics.flags is mapped to system_ext
12-03 15:08:48.505 17999 17999 I AconfigPackage: com.android.permission.flags is mapped to com.android.permission
12-03 15:08:48.505 17999 17999 I AconfigPackage: com.android.icu is mapped to com.android.i18n
12-03 15:08:48.505 17999 17999 I AconfigPackage: com.android.appsearch.flags is mapped to com.android.appsearch
12-03 15:08:48.505 17999 17999 I AconfigPackage: android.uprobestats.mainline.flags is mapped to com.android.uprobestats
12-03 15:08:48.505 17999 17999 I AconfigPackage: android.provider.flags is mapped to com.android.configinfrastructure
12-03 15:08:48.505 17999 17999 I AconfigPackage: com.android.server.deviceconfig is mapped to com.android.configinfrastructure
12-03 15:08:48.506 17999 17999 I AconfigPackage: com.android.nfc.flags is mapped to system
12-03 15:08:48.506 17999 17999 I AconfigPackage: android.app.admin.flags is mapped to system
12-03 15:08:48.506 17999 17999 I AconfigPackage: android.database.sqlite is mapped to system
12-03 15:08:48.506 17999 17999 I AconfigPackage: com.android.providers.calendar is mapped to system
12-03 15:08:48.506 17999 17999 I AconfigPackage: com.android.server.power.feature.flags is mapped to system
12-03 15:08:48.506 17999 17999 I AconfigPackage: com.android.media.performance.flags is mapped to system
12-03 15:08:48.506 17999 17999 I AconfigPackage: android.app.contextualsearch.flags is mapped to system
12-03 15:08:48.506 17999 17999 I AconfigPackage: android.app.ondeviceintelligence.flags is mapped to system
12-03 15:08:48.506 17999 17999 I AconfigPackage: com.android.media.projection.flags is mapped to system
12-03 15:08:48.506 17999 17999 I AconfigPackage: android.companion is mapped to system
12-03 15:08:48.506 17999 17999 I AconfigPackage: android.service.controls.flags is mapped to system
12-03 15:08:48.506 17999 17999 I AconfigPackage: com.android.text.flags is mapped to system
12-03 15:08:48.506 17999 17999 I AconfigPackage: com.android.providers.contactkeys.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.intentresolver is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.companion.virtualdevice.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.uprobestats.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.net.thread.platform.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.view.contentprotection.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.dreams is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.graphics.surfaceflinger.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.hardware.input is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.sdk is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.input.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.tracing is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.biometrics is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.view.contentcapture.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.app.job is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.content.res is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.net.platform.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.aconfig.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.graphics.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.server.app is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.speech.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.stats is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.hardware.biometrics is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.car.feature is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.adpf is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.location.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.settingslib.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.managedprovisioning.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.app.assist.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.net is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.settingslib.widget.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.internal.camera.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.hardware.libsensor.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.internal.jank is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.providers.settings is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.multiuser is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.power.optimization is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.calllogbackup is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.media.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.graphics.libvulkan.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.app.appfunctions.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.app.smartspace.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.providers.contacts.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.shell.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.media.aaudio is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.hardware.radio is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.google.wear.services.infra.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: suspend_service.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.media.midi is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.libcore.readonly is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.settingslib.widget.selectorwithwidgetpreference.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.service.notification is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.systemui.shared is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.app.jank is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.app.wearable is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.media.audio is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.service.chooser is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.compat is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.alarm is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.apex.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.service.quickaccesswallet is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.app.usage is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.accessibility is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.app.supervision.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.utils is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.chre.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.content.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.media.codec is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.internal.os is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.nfc.nci.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.app is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.security.keystore2 is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.crashrecovery.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.tradeinmode.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.hardware.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.telecom.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.settingslib.media.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.policy is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.media.audiopolicy is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.egg.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.internal.compat.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.security is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.service.autofill is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.example.android.aconfig.demo.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.view.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.companion.virtual.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.aconfig_new_storage is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.feature.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.systemui is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.power.batterysaver is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.widget.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.media.editing.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.media.codec.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.powerstats is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.graphics.egl.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.media.audioserver is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.deviceidle is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.nfc is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.permission.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.service.voice.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.content.pm is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.power.hint is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.os is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.service.dreams is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.graphics.libgui.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.hardware.usb.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.provider is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.job is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.internal.foldables.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.internal.telephony.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.webkit is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.credentials.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.display.feature.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.notification is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.appwidget.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.frameworks.sensorservice.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.printspooler.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.window.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.adaptiveauth is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.net.wifi.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.media.tv.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.usb.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.os.vibrator is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.hardware.devicestate.feature.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.usage is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.server is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.wm.shell is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.view.inputmethod is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.graphics.hwui.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.backup is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.internal.pm.pkg.component.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.view.accessibility is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.google.wear.sdk is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: android.media.audio is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.server.am is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.media.playback.flags is mapped to system
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.art.flags is mapped to com.android.art
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.libcore is mapped to com.android.art
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.media.extractor.flags is mapped to com.android.media
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.media.mainline.flags is mapped to com.android.media
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.wifi.flags is mapped to com.android.wifi
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.org.conscrypt.flags is mapped to com.android.conscrypt
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.android.healthfitness.flags is mapped to com.android.healthfitness
12-03 15:08:48.507 17999 17999 I AconfigPackage: com.google.android.input.twoshay.flags is mapped to vendor
12-03 15:08:48.508 17999 17999 I AconfigPackage: libgooglecamerahal.flags is mapped to vendor
12-03 15:08:48.508 17999 17999 I AconfigPackage: com.android.ipsec.flags is mapped to com.android.ipsec
12-03 15:08:48.508 17999 17999 I AconfigPackage: com.android.nfc.module.flags is mapped to com.android.nfcservices
12-03 15:08:48.508 17999 17999 I AconfigPackage: com.android.adservices.ondevicepersonalization.flags is mapped to com.android.ondevicepersonalization
12-03 15:08:48.508 17999 17999 I AconfigPackage: com.android.bluetooth.flags is mapped to com.android.bt
12-03 15:08:48.508 17999 17999 I AconfigPackage: com.android.devicelock.flags is mapped to com.android.devicelock
12-03 15:08:48.508 17999 17999 I AconfigPackage: android.os.profiling is mapped to com.android.profiling
12-03 15:08:48.508 17999 17999 I AconfigPackage: com.android.os.statsd.flags is mapped to com.android.os.statsd
12-03 15:08:48.508 17999 17999 I AconfigPackage: com.android.cellbroadcastreceiver.flags is mapped to com.android.cellbroadcast
12-03 15:08:48.508 17999 17999 I AconfigPackage: com.android.adservices.flags is mapped to com.android.adservices
12-03 15:08:48.508 17999 17999 I AconfigPackage: com.android.sdksandbox.flags is mapped to com.android.adservices
12-03 15:08:48.508 17999 17999 I AconfigPackage: com.android.uwb.flags is mapped to com.android.uwb
12-03 15:08:48.509 17999 17999 I AconfigPackage: com.android.ranging.flags is mapped to com.android.uwb
12-03 15:08:48.509 17999 17999 I AconfigPackage: android.graphics.pdf.flags is mapped to com.android.mediaprovider
12-03 15:08:48.509 17999 17999 I AconfigPackage: com.android.providers.media.flags is mapped to com.android.mediaprovider
12-03 15:08:48.509 17999 17999 I AconfigPackage: android.graphics.pdf.flags.readonly is mapped to com.android.mediaprovider
12-03 15:08:48.509 17999 17999 I AconfigPackage: com.android.net.ct.flags is mapped to com.android.tethering
12-03 15:08:48.509 17999 17999 I AconfigPackage: com.android.net.flags is mapped to com.android.tethering
12-03 15:08:48.509 17999 17999 I AconfigPackage: android.net.vcn is mapped to com.android.tethering
12-03 15:08:48.509 17999 17999 I AconfigPackage: com.android.nearby.flags is mapped to com.android.tethering
12-03 15:08:48.509 17999 17999 I AconfigPackage: android.net.http is mapped to com.android.tethering
12-03 15:08:48.509 17999 17999 I AconfigPackage: com.android.net.thread.flags is mapped to com.android.tethering
12-03 15:08:48.509 17999 17999 I AconfigPackage: com.android.system.virtualmachine.flags is mapped to com.android.virt
12-03 15:08:48.509 17999 17999 E FeatureFlagsImplExport: android.os.flagging.AconfigStorageReadException: ERROR_PACKAGE_NOT_FOUND: package android.xr cannot be found on the device
12-03 15:08:48.513 17999 17999 D UiAutomationConnection: Created on user UserHandle{0}
12-03 15:08:48.513 17999 17999 I UiAutomation: Initialized for user 0 on display 0
12-03 15:08:48.513 17999 17999 W UiAutomation: Created with deprecatead constructor, assumes DEFAULT_DISPLAY
12-03 15:08:48.516   703   735 D AccessibilityManagerService: changeCurrentUserForTestAutomationIfNeededLocked(0): ignoring because device doesn't support visible background users
12-03 15:08:48.516   703   735 I UiAutomationManager: Registering UiTestAutomationService (id=com.android.server.accessibility/UiAutomation, flags=0x0) when called by user 0
12-03 15:08:48.516   703   735 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:08:48.530   703   735 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:08:48.531  1494 25712 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:08:48.531   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.532  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:48.532  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:48.532  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:48.532  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:48.533 17999 18011 V UiAutomation: Init UiAutomation@75537c4[id=736, displayId=0, flags=0]
12-03 15:08:48.476     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3779 buffers allocated for a total size of 510728
12-03 15:08:48.533   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.534   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.536   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.536   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.536   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.536   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.536   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.536   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.537   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.538   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.538   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.538   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.538   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.538   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.538   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.538   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.540  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:48.540  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:48.540  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:48.540  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:48.540  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:48.540  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:48.540  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:08:48.540  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:08:48.541   703  5917 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:08:48.545   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.556  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:08:48.558  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:48.558  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:48.558  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:48.558  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:08:48.559   703  5917 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:08:48.560   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.560   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.562   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.563  1494 25712 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:08:48.563  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:48.563  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:48.563  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:48.563  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:48.563   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.563  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:48.564  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:48.564   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.564  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:48.564  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:48.564  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:48.564   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.564  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:48.564   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.564   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.564  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:08:48.564  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:08:48.567   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.569   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.571   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.571   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.572   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.572   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.572   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.572   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.572   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.572   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.573   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.580   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.582   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.582   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.582   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.583   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.583   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.583   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.583   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:48.591   703   703 D BatterySaverPolicy: accessibility changed to true, updating policy.
12-03 15:08:48.595   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:08:48.595   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:08:48.596  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:08:48.600  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:48.600  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:48.600  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:48.600  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:08:49.683 17999 17999 W AccessibilityNodeInfoDumper: Fetch time: 61ms
12-03 15:08:49.685   703  1033 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:08:49.685   703  1033 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:08:49.685   703  1033 D AccessibilityManagerService: restoreCurrentUserForTestAutomationIfNeededLocked(): ignoring because device doesn't support visible background users
12-03 15:08:49.685   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.686   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.686 17999 17999 D AndroidRuntime: Shutting down VM
12-03 15:08:49.686 17999 18008 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:08:49.686   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.686   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.686   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.686   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.686   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.686   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.687 17999 18009 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:08:49.693 17999 18012 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:08:49.694  1494 25712 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:08:49.696  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:49.696  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:49.696  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:49.696  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:49.696  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:49.696   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.696   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.696  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:08:49.697  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:49.697  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:49.697  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:49.697  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:49.697  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:49.697   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.697  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:08:49.697   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:08:49.697   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.699   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.699   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.699   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.699   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.699   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.701   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.701   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.703   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.703   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.703   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.703   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.703   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.703   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.703   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.704   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:49.704   703   703 D BatterySaverPolicy: accessibility changed to false, updating policy.
12-03 15:08:49.705  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:08:49.705  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:49.705  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:49.705  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:49.705  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:08:50.544   497  3847 D android.hardware.audio@7.1-impl.ranchu: threadLoop: entering standby, frames: 198168320
12-03 15:08:50.544   497  3847 D android.hardware.audio@7.1-impl.ranchu: ~TinyalsaSink: joining consumeThread
12-03 15:08:50.563   497 17994 D android.hardware.audio@7.1-impl.ranchu: consumeThread: exiting
12-03 15:08:50.563   497  3847 D android.hardware.audio@7.1-impl.ranchu: ~TinyalsaSink: stopping PCM stream
12-03 15:08:50.617   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:50.618   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:50.708   703   735 W AS.PlaybackActivityMon: No piid assigned for invalid/internal port id 15
12-03 15:08:50.715   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(30)
12-03 15:08:51.718   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.244 18023 18023 D AndroidRuntime: >>>>>> START com.android.internal.os.RuntimeInit uid 0 <<<<<<
12-03 15:08:52.248 18023 18023 I AndroidRuntime: Using default boot image
12-03 15:08:52.248 18023 18023 I AndroidRuntime: Leaving lock profiling enabled
12-03 15:08:52.249 18023 18023 I app_process: Core platform API reporting enabled, enforcing=false
12-03 15:08:52.249 18023 18023 I app_process: Using CollectorTypeCMC GC.
12-03 15:08:52.325 18023 18023 D nativeloader: InitDefaultPublicLibraries for_preload=1: libandroid.so:libaaudio.so:libamidi.so:libbinder_ndk.so:libc.so:libcamera2ndk.so:libdl.so:libEGL.so:libGLESv1_CM.so:libGLESv2.so:libGLESv3.so:libicu.so:libicui18n.so:libicuuc.so:libjnigraphics.so:liblog.so:libmediandk.so:libm.so:libnativehelper.so:libnativewindow.so:libOpenMAXAL.so:libOpenSLES.so:libRS.so:libstdc++.so:libsync.so:libvulkan.so:libwebviewchromium_plat_support.so:libz.so
12-03 15:08:52.337 18023 18023 D nativeloader: Load libicu_jni.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:08:52.337 18023 18023 D app_process: u_setTimeZoneFilesDirectory("/apex/com.android.tzdata/etc/tz/versioned/9/icu") succeeded. 
12-03 15:08:52.338 18023 18023 D app_process: I18n APEX ICU file found: /apex/com.android.i18n/etc/icu/icudt76l.dat
12-03 15:08:52.338 18023 18023 D nativeloader: Load libjavacore.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:08:52.339 18023 18023 D nativeloader: Load libopenjdk.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:08:52.340 18023 18023 W app_process: Unexpected CPU variant for x86: x86_64.
12-03 15:08:52.340 18023 18023 W app_process: Known variants: atom, sandybridge, silvermont, goldmont, goldmont-plus, goldmont-without-sha-xsaves, tremont, kabylake, alderlake, default
12-03 15:08:52.341 18023 18023 W app_process: ClassLoaderContext shared library size mismatch. Expected=2, found=0 (PCL[]{PCL[/system/framework/android.test.base.jar*2789897741]#PCL[/system/framework/android.test.mock.jar*3361312393]} | PCL[])
12-03 15:08:52.341 18023 18023 W app_process: ClassLoaderContext classpath size mismatch. expected=0, found=1 (PCL[]{PCL[/system/framework/android.test.runner.jar*895143020]#PCL[/system/framework/android.test.base.jar*2789897741]} | PCL[/system/framework/android.test.runner.jar*895143020])
12-03 15:08:52.366 18023 18023 D nativeloader: Load libframework-connectivity-tiramisu-jni.so using APEX ns com_android_tethering for caller /apex/com.android.tethering/javalib/framework-connectivity-t.jar: ok
12-03 15:08:52.369 18023 18023 D AndroidRuntime: Calling main entry com.android.commands.uiautomator.Launcher
12-03 15:08:52.374 18023 18023 I AconfigPackage: android.media.swcodec.flags is mapped to com.android.media.swcodec
12-03 15:08:52.374 18023 18023 I AconfigPackage: com.google.android.settings.simplemode.flags is mapped to system_ext
12-03 15:08:52.374 18023 18023 I AconfigPackage: com.google.android.systemui is mapped to system_ext
12-03 15:08:52.374 18023 18023 I AconfigPackage: com.google.android.apps.nexuslauncher is mapped to system_ext
12-03 15:08:52.374 18023 18023 I AconfigPackage: com.android.settings.accessibility is mapped to system_ext
12-03 15:08:52.374 18023 18023 I AconfigPackage: com.android.settings.flags is mapped to system_ext
12-03 15:08:52.374 18023 18023 I AconfigPackage: com.google.android.apps.miphone.aiai.matchmaker.overview.ui is mapped to system_ext
12-03 15:08:52.374 18023 18023 I AconfigPackage: com.google.android.settings.flags is mapped to system_ext
12-03 15:08:52.374 18023 18023 I AconfigPackage: com.android.launcher3 is mapped to system_ext
12-03 15:08:52.374 18023 18023 I AconfigPackage: com.android.wallpaper is mapped to system_ext
12-03 15:08:52.374 18023 18023 I AconfigPackage: com.android.settings.media_drm is mapped to system_ext
12-03 15:08:52.374 18023 18023 I AconfigPackage: com.android.systemui.accessibility.accessibilitymenu is mapped to system_ext
12-03 15:08:52.374 18023 18023 I AconfigPackage: com.android.settings.keyboard is mapped to system_ext
12-03 15:08:52.374 18023 18023 I AconfigPackage: com.android.server.policy.feature.flags is mapped to system_ext
12-03 15:08:52.374 18023 18023 I AconfigPackage: com.android.settings.factory_reset is mapped to system_ext
12-03 15:08:52.374 18023 18023 I AconfigPackage: com.google.android.haptics.flags is mapped to system_ext
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.permission.flags is mapped to com.android.permission
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.icu is mapped to com.android.i18n
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.appsearch.flags is mapped to com.android.appsearch
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.uprobestats.mainline.flags is mapped to com.android.uprobestats
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.provider.flags is mapped to com.android.configinfrastructure
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.server.deviceconfig is mapped to com.android.configinfrastructure
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.nfc.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.app.admin.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.database.sqlite is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.providers.calendar is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.server.power.feature.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.media.performance.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.app.contextualsearch.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.app.ondeviceintelligence.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.media.projection.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.companion is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.service.controls.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.text.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.providers.contactkeys.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.intentresolver is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.companion.virtualdevice.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.uprobestats.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.net.thread.platform.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.view.contentprotection.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.server.dreams is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.graphics.surfaceflinger.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.hardware.input is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.sdk is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.input.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.tracing is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.server.biometrics is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.view.contentcapture.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.app.job is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.content.res is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.net.platform.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.aconfig.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.graphics.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.server.app is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.speech.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.server.stats is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.hardware.biometrics is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.car.feature is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.adpf is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.location.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.settingslib.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.managedprovisioning.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.app.assist.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.server.net is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.settingslib.widget.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.internal.camera.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.hardware.libsensor.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.internal.jank is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.providers.settings is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.multiuser is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.server.power.optimization is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.calllogbackup is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.media.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.server.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.graphics.libvulkan.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.app.appfunctions.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.app.smartspace.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.providers.contacts.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.shell.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.android.media.aaudio is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: android.hardware.radio is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: com.google.wear.services.infra.flags is mapped to system
12-03 15:08:52.375 18023 18023 I AconfigPackage: suspend_service.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.media.midi is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.libcore.readonly is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.settingslib.widget.selectorwithwidgetpreference.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.service.notification is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.systemui.shared is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.app.jank is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.app.wearable is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.media.audio is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.service.chooser is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.server.compat is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.server.alarm is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.apex.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.service.quickaccesswallet is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.app.usage is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.server.accessibility is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.app.supervision.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.server.utils is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.chre.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.content.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.media.codec is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.internal.os is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.nfc.nci.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.app is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.security.keystore2 is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.crashrecovery.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.tradeinmode.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.hardware.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.server.telecom.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.settingslib.media.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.server.policy is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.media.audiopolicy is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.egg.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.internal.compat.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.security is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.service.autofill is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.example.android.aconfig.demo.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.view.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.companion.virtual.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.aconfig_new_storage is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.server.feature.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.systemui is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.server.power.batterysaver is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.widget.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.media.editing.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.media.codec.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.server.powerstats is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.graphics.egl.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.media.audioserver is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.server.deviceidle is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.nfc is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.permission.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.service.voice.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.content.pm is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.server.power.hint is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.os is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.service.dreams is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.graphics.libgui.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.hardware.usb.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.provider is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.server.job is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.internal.foldables.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.internal.telephony.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.webkit is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.credentials.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.server.display.feature.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.server.notification is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.appwidget.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.frameworks.sensorservice.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.printspooler.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.window.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.adaptiveauth is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.net.wifi.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.media.tv.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.server.usb.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.os.vibrator is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.hardware.devicestate.feature.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.server.usage is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.server is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.wm.shell is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.view.inputmethod is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.graphics.hwui.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.server.backup is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.internal.pm.pkg.component.flags is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.view.accessibility is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.google.wear.sdk is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: android.media.audio is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.server.am is mapped to system
12-03 15:08:52.376 18023 18023 I AconfigPackage: com.android.media.playback.flags is mapped to system
12-03 15:08:52.377 18023 18023 I AconfigPackage: com.android.art.flags is mapped to com.android.art
12-03 15:08:52.377 18023 18023 I AconfigPackage: com.android.libcore is mapped to com.android.art
12-03 15:08:52.377 18023 18023 I AconfigPackage: com.android.media.extractor.flags is mapped to com.android.media
12-03 15:08:52.379 18023 18023 I AconfigPackage: com.android.media.mainline.flags is mapped to com.android.media
12-03 15:08:52.379 18023 18023 I AconfigPackage: com.android.wifi.flags is mapped to com.android.wifi
12-03 15:08:52.379 18023 18023 I AconfigPackage: com.android.org.conscrypt.flags is mapped to com.android.conscrypt
12-03 15:08:52.379 18023 18023 I AconfigPackage: com.android.healthfitness.flags is mapped to com.android.healthfitness
12-03 15:08:52.379 18023 18023 I AconfigPackage: com.google.android.input.twoshay.flags is mapped to vendor
12-03 15:08:52.379 18023 18023 I AconfigPackage: libgooglecamerahal.flags is mapped to vendor
12-03 15:08:52.380 18023 18023 I AconfigPackage: com.android.ipsec.flags is mapped to com.android.ipsec
12-03 15:08:52.380 18023 18023 I AconfigPackage: com.android.nfc.module.flags is mapped to com.android.nfcservices
12-03 15:08:52.380 18023 18023 I AconfigPackage: com.android.adservices.ondevicepersonalization.flags is mapped to com.android.ondevicepersonalization
12-03 15:08:52.380 18023 18023 I AconfigPackage: com.android.bluetooth.flags is mapped to com.android.bt
12-03 15:08:52.380 18023 18023 I AconfigPackage: com.android.devicelock.flags is mapped to com.android.devicelock
12-03 15:08:52.381 18023 18023 I AconfigPackage: android.os.profiling is mapped to com.android.profiling
12-03 15:08:52.381 18023 18023 I AconfigPackage: com.android.os.statsd.flags is mapped to com.android.os.statsd
12-03 15:08:52.381 18023 18023 I AconfigPackage: com.android.cellbroadcastreceiver.flags is mapped to com.android.cellbroadcast
12-03 15:08:52.381 18023 18023 I AconfigPackage: com.android.adservices.flags is mapped to com.android.adservices
12-03 15:08:52.381 18023 18023 I AconfigPackage: com.android.sdksandbox.flags is mapped to com.android.adservices
12-03 15:08:52.381 18023 18023 I AconfigPackage: com.android.uwb.flags is mapped to com.android.uwb
12-03 15:08:52.381 18023 18023 I AconfigPackage: com.android.ranging.flags is mapped to com.android.uwb
12-03 15:08:52.381 18023 18023 I AconfigPackage: android.graphics.pdf.flags is mapped to com.android.mediaprovider
12-03 15:08:52.381 18023 18023 I AconfigPackage: com.android.providers.media.flags is mapped to com.android.mediaprovider
12-03 15:08:52.381 18023 18023 I AconfigPackage: android.graphics.pdf.flags.readonly is mapped to com.android.mediaprovider
12-03 15:08:52.381 18023 18023 I AconfigPackage: com.android.net.ct.flags is mapped to com.android.tethering
12-03 15:08:52.381 18023 18023 I AconfigPackage: com.android.net.flags is mapped to com.android.tethering
12-03 15:08:52.381 18023 18023 I AconfigPackage: android.net.vcn is mapped to com.android.tethering
12-03 15:08:52.381 18023 18023 I AconfigPackage: com.android.nearby.flags is mapped to com.android.tethering
12-03 15:08:52.381 18023 18023 I AconfigPackage: android.net.http is mapped to com.android.tethering
12-03 15:08:52.381 18023 18023 I AconfigPackage: com.android.net.thread.flags is mapped to com.android.tethering
12-03 15:08:52.381 18023 18023 I AconfigPackage: com.android.system.virtualmachine.flags is mapped to com.android.virt
12-03 15:08:52.382 18023 18023 E FeatureFlagsImplExport: android.os.flagging.AconfigStorageReadException: ERROR_PACKAGE_NOT_FOUND: package android.xr cannot be found on the device
12-03 15:08:52.383 18023 18023 D UiAutomationConnection: Created on user UserHandle{0}
12-03 15:08:52.383 18023 18023 I UiAutomation: Initialized for user 0 on display 0
12-03 15:08:52.383 18023 18023 W UiAutomation: Created with deprecatead constructor, assumes DEFAULT_DISPLAY
12-03 15:08:52.392   703  1033 D AccessibilityManagerService: changeCurrentUserForTestAutomationIfNeededLocked(0): ignoring because device doesn't support visible background users
12-03 15:08:52.392   703  1033 I UiAutomationManager: Registering UiTestAutomationService (id=com.android.server.accessibility/UiAutomation, flags=0x0) when called by user 0
12-03 15:08:52.392   703  1033 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:08:52.393   703  1033 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:08:52.395  1494 25712 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:08:52.396  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:52.396  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:52.396  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:52.396  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:52.396  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:52.396  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:52.396  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:52.396  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:52.396  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:52.396  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:52.396   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.396  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:08:52.397  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:08:52.397  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:08:52.397  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:52.397  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:52.397  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:52.397  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:08:52.397   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:08:52.342     0     0 W debug_low_async_space_locked: 23 callbacks suppressed
12-03 15:08:52.342     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3787 buffers allocated for a total size of 511816
12-03 15:08:52.404   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.408 18023 18038 V UiAutomation: Init UiAutomation@ae51e98[id=737, displayId=0, flags=0]
12-03 15:08:52.409   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.412   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.350     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3471 buffers allocated for a total size of 471384
12-03 15:08:52.413   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.413   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.413   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.415   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.417   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.418   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.361     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3197 buffers allocated for a total size of 432632
12-03 15:08:52.363     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3788 buffers allocated for a total size of 511952
12-03 15:08:52.419   703  2105 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:08:52.419   703  2105 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:08:52.420   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.365     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3472 buffers allocated for a total size of 471520
12-03 15:08:52.423   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.423  1494 25712 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:08:52.424   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.424   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.424   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.424   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.424   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.424  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:52.424  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:52.424  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:52.424  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:52.424  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:52.424  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:52.424  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:52.424  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:52.424  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:52.424  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:52.425  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:08:52.425   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.426   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.428  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:08:52.369     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3198 buffers allocated for a total size of 432768
12-03 15:08:52.371     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3789 buffers allocated for a total size of 512088
12-03 15:08:52.430   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:08:52.431   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.431  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:08:52.431  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:52.431  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:52.431  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:52.431  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:08:52.376     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3473 buffers allocated for a total size of 471656
12-03 15:08:52.440   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.445   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.445   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.459   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.459   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.459   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.466   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.468   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.404     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3199 buffers allocated for a total size of 432904
12-03 15:08:52.413     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3790 buffers allocated for a total size of 512224
12-03 15:08:52.472   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.473   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.473   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.473   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.473   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.473   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.473   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.474   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.476   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.477   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.478   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.478   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.478   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.478   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.479   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.479   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.479   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:52.480   703   703 D BatterySaverPolicy: accessibility changed to true, updating policy.
12-03 15:08:53.024   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.046   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.519 18023 18023 W AccessibilityNodeInfoDumper: Fetch time: 60ms
12-03 15:08:53.520   703  8522 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:08:53.520   703  8522 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:08:53.520   703  8522 D AccessibilityManagerService: restoreCurrentUserForTestAutomationIfNeededLocked(): ignoring because device doesn't support visible background users
12-03 15:08:53.521  1494 25712 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:08:53.521   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.521  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:53.521  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:53.521  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:53.521  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:53.521  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:53.521  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:53.521  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:53.521  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:53.521  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:53.521  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:53.521  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:08:53.521  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:08:53.522   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.523   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.524   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.524   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.524   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.524   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.524  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:08:53.524   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:08:53.524  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:53.524  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:53.524  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:53.524  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:08:53.524 18023 18023 D AndroidRuntime: Shutting down VM
12-03 15:08:53.533 18023 18036 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:08:53.533 18023 18032 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:08:53.535 18023 18039 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:08:53.536   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.537   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.540   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.542   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.542   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.542   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.542   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.542   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.542   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.542   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.543   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.543   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.546   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.546   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.551   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.551   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.551   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.551   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.553   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.554   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:53.554   703   703 D BatterySaverPolicy: accessibility changed to false, updating policy.
12-03 15:08:53.771   497  3847 D android.hardware.audio@7.1-impl.ranchu: threadLoop: entering standby, frames: 198317376
12-03 15:08:53.771   497  3847 D android.hardware.audio@7.1-impl.ranchu: ~TinyalsaSink: joining consumeThread
12-03 15:08:53.786   497 18019 D android.hardware.audio@7.1-impl.ranchu: consumeThread: exiting
12-03 15:08:53.787   497  3847 D android.hardware.audio@7.1-impl.ranchu: ~TinyalsaSink: stopping PCM stream
12-03 15:08:54.133   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.653 18043 18043 D AndroidRuntime: >>>>>> START com.android.internal.os.RuntimeInit uid 0 <<<<<<
12-03 15:08:54.657 18043 18043 I AndroidRuntime: Using default boot image
12-03 15:08:54.657 18043 18043 I AndroidRuntime: Leaving lock profiling enabled
12-03 15:08:54.659 18043 18043 I app_process: Core platform API reporting enabled, enforcing=false
12-03 15:08:54.661 18043 18043 I app_process: Using CollectorTypeCMC GC.
12-03 15:08:54.731 18043 18043 D nativeloader: InitDefaultPublicLibraries for_preload=1: libandroid.so:libaaudio.so:libamidi.so:libbinder_ndk.so:libc.so:libcamera2ndk.so:libdl.so:libEGL.so:libGLESv1_CM.so:libGLESv2.so:libGLESv3.so:libicu.so:libicui18n.so:libicuuc.so:libjnigraphics.so:liblog.so:libmediandk.so:libm.so:libnativehelper.so:libnativewindow.so:libOpenMAXAL.so:libOpenSLES.so:libRS.so:libstdc++.so:libsync.so:libvulkan.so:libwebviewchromium_plat_support.so:libz.so
12-03 15:08:54.739 18043 18043 D nativeloader: Load libicu_jni.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:08:54.739 18043 18043 D app_process: u_setTimeZoneFilesDirectory("/apex/com.android.tzdata/etc/tz/versioned/9/icu") succeeded. 
12-03 15:08:54.740 18043 18043 D app_process: I18n APEX ICU file found: /apex/com.android.i18n/etc/icu/icudt76l.dat
12-03 15:08:54.740 18043 18043 D nativeloader: Load libjavacore.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:08:54.741 18043 18043 D nativeloader: Load libopenjdk.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:08:54.743 18043 18043 W app_process: Unexpected CPU variant for x86: x86_64.
12-03 15:08:54.743 18043 18043 W app_process: Known variants: atom, sandybridge, silvermont, goldmont, goldmont-plus, goldmont-without-sha-xsaves, tremont, kabylake, alderlake, default
12-03 15:08:54.744 18043 18043 W app_process: ClassLoaderContext shared library size mismatch. Expected=2, found=0 (PCL[]{PCL[/system/framework/android.test.base.jar*2789897741]#PCL[/system/framework/android.test.mock.jar*3361312393]} | PCL[])
12-03 15:08:54.745 18043 18043 W app_process: ClassLoaderContext classpath size mismatch. expected=0, found=1 (PCL[]{PCL[/system/framework/android.test.runner.jar*895143020]#PCL[/system/framework/android.test.base.jar*2789897741]} | PCL[/system/framework/android.test.runner.jar*895143020])
12-03 15:08:54.766 18043 18043 D nativeloader: Load libframework-connectivity-tiramisu-jni.so using APEX ns com_android_tethering for caller /apex/com.android.tethering/javalib/framework-connectivity-t.jar: ok
12-03 15:08:54.767 18043 18043 D AndroidRuntime: Calling main entry com.android.commands.uiautomator.Launcher
12-03 15:08:54.772 18043 18043 I AconfigPackage: android.media.swcodec.flags is mapped to com.android.media.swcodec
12-03 15:08:54.772 18043 18043 I AconfigPackage: com.google.android.settings.simplemode.flags is mapped to system_ext
12-03 15:08:54.772 18043 18043 I AconfigPackage: com.google.android.systemui is mapped to system_ext
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.google.android.apps.nexuslauncher is mapped to system_ext
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.settings.accessibility is mapped to system_ext
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.settings.flags is mapped to system_ext
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.google.android.apps.miphone.aiai.matchmaker.overview.ui is mapped to system_ext
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.google.android.settings.flags is mapped to system_ext
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.launcher3 is mapped to system_ext
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.wallpaper is mapped to system_ext
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.settings.media_drm is mapped to system_ext
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.systemui.accessibility.accessibilitymenu is mapped to system_ext
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.settings.keyboard is mapped to system_ext
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.server.policy.feature.flags is mapped to system_ext
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.settings.factory_reset is mapped to system_ext
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.google.android.haptics.flags is mapped to system_ext
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.permission.flags is mapped to com.android.permission
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.icu is mapped to com.android.i18n
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.appsearch.flags is mapped to com.android.appsearch
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.uprobestats.mainline.flags is mapped to com.android.uprobestats
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.provider.flags is mapped to com.android.configinfrastructure
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.server.deviceconfig is mapped to com.android.configinfrastructure
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.nfc.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.app.admin.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.database.sqlite is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.providers.calendar is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.server.power.feature.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.media.performance.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.app.contextualsearch.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.app.ondeviceintelligence.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.media.projection.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.companion is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.service.controls.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.text.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.providers.contactkeys.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.intentresolver is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.companion.virtualdevice.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.uprobestats.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.net.thread.platform.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.view.contentprotection.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.server.dreams is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.graphics.surfaceflinger.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.hardware.input is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.sdk is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.input.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.tracing is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.server.biometrics is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.view.contentcapture.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.app.job is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.content.res is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.net.platform.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.aconfig.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.graphics.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.server.app is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.speech.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.server.stats is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.hardware.biometrics is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.car.feature is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.adpf is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.location.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.settingslib.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.managedprovisioning.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.app.assist.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.server.net is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.settingslib.widget.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.internal.camera.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.hardware.libsensor.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.internal.jank is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.providers.settings is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.multiuser is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.server.power.optimization is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.calllogbackup is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.media.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.server.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.graphics.libvulkan.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.app.appfunctions.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.app.smartspace.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.providers.contacts.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.shell.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.media.aaudio is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.hardware.radio is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.google.wear.services.infra.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: suspend_service.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.media.midi is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.libcore.readonly is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.settingslib.widget.selectorwithwidgetpreference.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.service.notification is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.systemui.shared is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.app.jank is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.app.wearable is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.media.audio is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.service.chooser is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.server.compat is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.server.alarm is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.apex.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.service.quickaccesswallet is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.app.usage is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.server.accessibility is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.app.supervision.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.server.utils is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.chre.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.content.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.media.codec is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.internal.os is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.nfc.nci.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.app is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.security.keystore2 is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.crashrecovery.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.tradeinmode.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.hardware.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.server.telecom.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.settingslib.media.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.server.policy is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.media.audiopolicy is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.egg.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.internal.compat.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.security is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.service.autofill is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.example.android.aconfig.demo.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.view.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.companion.virtual.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.aconfig_new_storage is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.server.feature.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.systemui is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.server.power.batterysaver is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: android.widget.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.media.editing.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.media.codec.flags is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.server.powerstats is mapped to system
12-03 15:08:54.773 18043 18043 I AconfigPackage: com.android.graphics.egl.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.media.audioserver is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.server.deviceidle is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.nfc is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.permission.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.service.voice.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.content.pm is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.server.power.hint is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.os is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.service.dreams is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.graphics.libgui.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.hardware.usb.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.provider is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.server.job is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.internal.foldables.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.internal.telephony.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.webkit is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.credentials.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.server.display.feature.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.server.notification is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.appwidget.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.frameworks.sensorservice.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.printspooler.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.window.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.adaptiveauth is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.net.wifi.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.media.tv.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.server.usb.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.os.vibrator is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.hardware.devicestate.feature.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.server.usage is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.server is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.wm.shell is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.view.inputmethod is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.graphics.hwui.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.server.backup is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.internal.pm.pkg.component.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.view.accessibility is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.google.wear.sdk is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: android.media.audio is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.server.am is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.media.playback.flags is mapped to system
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.art.flags is mapped to com.android.art
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.libcore is mapped to com.android.art
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.media.extractor.flags is mapped to com.android.media
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.media.mainline.flags is mapped to com.android.media
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.wifi.flags is mapped to com.android.wifi
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.org.conscrypt.flags is mapped to com.android.conscrypt
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.healthfitness.flags is mapped to com.android.healthfitness
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.google.android.input.twoshay.flags is mapped to vendor
12-03 15:08:54.774 18043 18043 I AconfigPackage: libgooglecamerahal.flags is mapped to vendor
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.ipsec.flags is mapped to com.android.ipsec
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.nfc.module.flags is mapped to com.android.nfcservices
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.adservices.ondevicepersonalization.flags is mapped to com.android.ondevicepersonalization
12-03 15:08:54.774 18043 18043 I AconfigPackage: com.android.bluetooth.flags is mapped to com.android.bt
12-03 15:08:54.777 18043 18043 I AconfigPackage: com.android.devicelock.flags is mapped to com.android.devicelock
12-03 15:08:54.777 18043 18043 I AconfigPackage: android.os.profiling is mapped to com.android.profiling
12-03 15:08:54.777 18043 18043 I AconfigPackage: com.android.os.statsd.flags is mapped to com.android.os.statsd
12-03 15:08:54.777 18043 18043 I AconfigPackage: com.android.cellbroadcastreceiver.flags is mapped to com.android.cellbroadcast
12-03 15:08:54.777 18043 18043 I AconfigPackage: com.android.adservices.flags is mapped to com.android.adservices
12-03 15:08:54.777 18043 18043 I AconfigPackage: com.android.sdksandbox.flags is mapped to com.android.adservices
12-03 15:08:54.777 18043 18043 I AconfigPackage: com.android.uwb.flags is mapped to com.android.uwb
12-03 15:08:54.777 18043 18043 I AconfigPackage: com.android.ranging.flags is mapped to com.android.uwb
12-03 15:08:54.778 18043 18043 I AconfigPackage: android.graphics.pdf.flags is mapped to com.android.mediaprovider
12-03 15:08:54.778 18043 18043 I AconfigPackage: com.android.providers.media.flags is mapped to com.android.mediaprovider
12-03 15:08:54.778 18043 18043 I AconfigPackage: android.graphics.pdf.flags.readonly is mapped to com.android.mediaprovider
12-03 15:08:54.778 18043 18043 I AconfigPackage: com.android.net.ct.flags is mapped to com.android.tethering
12-03 15:08:54.778 18043 18043 I AconfigPackage: com.android.net.flags is mapped to com.android.tethering
12-03 15:08:54.778 18043 18043 I AconfigPackage: android.net.vcn is mapped to com.android.tethering
12-03 15:08:54.778 18043 18043 I AconfigPackage: com.android.nearby.flags is mapped to com.android.tethering
12-03 15:08:54.778 18043 18043 I AconfigPackage: android.net.http is mapped to com.android.tethering
12-03 15:08:54.778 18043 18043 I AconfigPackage: com.android.net.thread.flags is mapped to com.android.tethering
12-03 15:08:54.778 18043 18043 I AconfigPackage: com.android.system.virtualmachine.flags is mapped to com.android.virt
12-03 15:08:54.778 18043 18043 E FeatureFlagsImplExport: android.os.flagging.AconfigStorageReadException: ERROR_PACKAGE_NOT_FOUND: package android.xr cannot be found on the device
12-03 15:08:54.781 18043 18043 D UiAutomationConnection: Created on user UserHandle{0}
12-03 15:08:54.781 18043 18043 I UiAutomation: Initialized for user 0 on display 0
12-03 15:08:54.781 18043 18043 W UiAutomation: Created with deprecatead constructor, assumes DEFAULT_DISPLAY
12-03 15:08:54.786   703   735 D AccessibilityManagerService: changeCurrentUserForTestAutomationIfNeededLocked(0): ignoring because device doesn't support visible background users
12-03 15:08:54.791   703   735 I UiAutomationManager: Registering UiTestAutomationService (id=com.android.server.accessibility/UiAutomation, flags=0x0) when called by user 0
12-03 15:08:54.791   703   735 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:08:54.792   703   735 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:08:54.793  1494 25712 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:08:54.797  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:54.797  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:54.797  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:54.797  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:54.799  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:54.799  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:54.799  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:54.799  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:54.799  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:54.799  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:54.799  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:08:54.800   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.801   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.802   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:08:54.805  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:08:54.806   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.807  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:08:54.808  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:54.808  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:54.808  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:54.808  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:08:54.808   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.808   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.808   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.808   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.808   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.809   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.809   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.809   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.810 18043 18055 V UiAutomation: Init UiAutomation@cad1202[id=738, displayId=0, flags=0]
12-03 15:08:54.810   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.810   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.810   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.810   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.810   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.811   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.812   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.814   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.815   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.815   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.815   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.815   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.815   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.815   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.817   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.829   703  3940 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:08:54.829   703  3940 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:08:54.835   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.836  1494 25712 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:08:54.836   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.836   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.837   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.837   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.837   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.837   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.837   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.837   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.837  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:54.837   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.837  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:54.837  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:54.837  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:54.838  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:54.838  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:54.838  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:54.838  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:54.838  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:54.838  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:54.838  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:08:54.838   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.839  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:08:54.839   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.839   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.839   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.839   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.839   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.839   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.839   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.840  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:08:54.840  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:54.840  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:54.840  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:54.840  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:08:54.840   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:54.840   703   703 D BatterySaverPolicy: accessibility changed to true, updating policy.
12-03 15:08:54.841   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:08:55.382   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.383   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.937 18043 18043 W AccessibilityNodeInfoDumper: Fetch time: 65ms
12-03 15:08:55.947   703  8522 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:08:55.948   703  8522 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:08:55.948   703  8522 D AccessibilityManagerService: restoreCurrentUserForTestAutomationIfNeededLocked(): ignoring because device doesn't support visible background users
12-03 15:08:55.949  1494 25712 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:08:55.949   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.951  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:55.951  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:55.951  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:55.951  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:55.951   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.951  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:55.951  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:08:55.951  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:08:55.951  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:08:55.951  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:08:55.951  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:08:55.952  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:08:55.952  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:08:55.952   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:08:55.952  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:08:55.952  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:55.952  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:55.952  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:08:55.952  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:08:55.952   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.953   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.953   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.953   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.953   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.953   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.953   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.953   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.954   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.954   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.955   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.955   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.955   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.955   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.955   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.955   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.955   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.955   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.955   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.955   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.955   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.955   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.955   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.955   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.956   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:55.956   703   703 D BatterySaverPolicy: accessibility changed to false, updating policy.
12-03 15:08:55.976 18043 18043 D AndroidRuntime: Shutting down VM
12-03 15:08:55.977 18043 18056 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:08:55.979 18043 18053 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:08:55.979 18043 18052 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:08:55.997  1083  1298 D SatelliteController: iisInCarrierRoamingNbIotNtn: satellite is disabled
12-03 15:08:56.449   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:57.258   703  8377 W AS.PlaybackActivityMon: No piid assigned for invalid/internal port id 15
12-03 15:08:57.270   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(42)
12-03 15:08:57.279   703  8377 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PAUSED(2), position=0, buffered position=0, speed=1.0, updated=178446357, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:08:57.280   703  8377 I MediaFocusControl: abandonAudioFocus() from uid/pid 10234/17888 clientId=android.media.AudioManager@d942618h2.f@a3fb871 callingPack=com.echohymn.app.lite
12-03 15:08:57.309   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(15)
12-03 15:08:57.323   703   735 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PAUSED(2), position=0, buffered position=0, speed=1.0, updated=178446431, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:08:57.333 17888 17888 D AudioSystem: onNewServiceWithAdapter: media.audio_flinger service obtained 0x7dd433f636f0
12-03 15:08:57.338 17888 17888 D AudioSystem: getService: checking for service media.audio_flinger: 0x7dd3d3f610b0
12-03 15:08:57.345 17888 17888 V MediaPlayer: resetDrmState:  mDrmInfo=null mDrmProvisioningThread=null mPrepareDrmInProgress=false mActiveDrmScheme=false
12-03 15:08:57.352 17888 17888 V MediaPlayer: cleanDrmObj: mDrmObj=null mDrmSessionId=null
12-03 15:08:57.370   636   636 D NuPlayerDriver: NuPlayerDriver(0x74cd48e290d0) created, clientPid(17888)
12-03 15:08:57.372   239   239 I hwservicemanager: getTransport: Cannot find entry android.hardware.media.omx@1.0::IOmx/default in either framework or device VINTF manifest.
12-03 15:08:57.372   636   636 D MediaPlayerService: OMX service is not available
12-03 15:08:57.377   636 18080 D GenericSource: FileSource remote
12-03 15:08:57.427   703  8377 I MediaFocusControl: requestAudioFocus() from uid/pid 10234/17888 AA=USAGE_MEDIA/CONTENT_TYPE_MUSIC clientId=android.media.AudioManager@d942618h2.f@58c6416 callingPack=com.echohymn.app.lite req=1 flags=0x0 sdk=36
12-03 15:08:57.427   703  8377 I AS.FadeOutManager: unfadeOutUid() uid:10234
12-03 15:08:57.439   636 18079 I GenericSource: start
12-03 15:08:57.448   636 18085 D CCodec  : allocate(c2.android.mp3.decoder)
12-03 15:08:57.467   636 18085 I CCodec  : setting up 'default' as default (vendor) store
12-03 15:08:57.474   703  1033 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PAUSED(2), position=0, buffered position=0, speed=1.0, updated=178446553, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:08:57.493   636 28198 D BufferPoolAccessor2.0: bufferpool2 0x74cd58e28878 : 0(0 size) total buffers - 0(0 size) used buffers - 4293/4301 (recycle/alloc) - 8/8592 (fetch/transfer)
12-03 15:08:57.493   636 28198 D BufferPoolAccessor2.0: Destruction - bufferpool2 0x74cd58e28878 cached: 0/0M, 0/0% in use; allocs: 4301, 100% recycled; transfers: 8592, 100% unfetched
12-03 15:08:57.495   636 18085 I CCodec  : Created component [c2.android.mp3.decoder] for [c2.android.mp3.decoder]
12-03 15:08:57.496   636 18085 D CCodecConfig: read media type: audio/mpeg
12-03 15:08:57.496   636 18085 D ReflectedParamUpdater: extent() != 1 for single value type: algo.buffers.max-count.values
12-03 15:08:57.496   636 18085 D ReflectedParamUpdater: extent() != 1 for single value type: output.subscribed-indices.values
12-03 15:08:57.496   636 18085 D ReflectedParamUpdater: extent() != 1 for single value type: input.buffers.allocator-ids.values
12-03 15:08:57.496   636 18085 D ReflectedParamUpdater: extent() != 1 for single value type: output.buffers.allocator-ids.values
12-03 15:08:57.497   636 18085 D ReflectedParamUpdater: extent() != 1 for single value type: algo.buffers.allocator-ids.values
12-03 15:08:57.497   636 18085 D ReflectedParamUpdater: extent() != 1 for single value type: output.buffers.pool-ids.values
12-03 15:08:57.497   636 18085 D ReflectedParamUpdater: extent() != 1 for single value type: algo.buffers.pool-ids.values
12-03 15:08:57.497   636 18085 I CCodecConfig: query failed after returning 8 values (BAD_INDEX)
12-03 15:08:57.497   636 18085 D CCodecConfig: c2 config diff is Dict {
12-03 15:08:57.497   636 18085 D CCodecConfig:   c2::u32 coded.bitrate.value = 64000
12-03 15:08:57.497   636 18085 D CCodecConfig:   c2::u32 input.buffers.max-size.value = 8192
12-03 15:08:57.497   636 18085 D CCodecConfig:   c2::u32 input.delay.value = 0
12-03 15:08:57.497   636 18085 D CCodecConfig:   string input.media-type.value = "audio/mpeg"
12-03 15:08:57.497   636 18085 D CCodecConfig:   c2::u32 output.large-frame.max-size = 0
12-03 15:08:57.497   636 18085 D CCodecConfig:   c2::u32 output.large-frame.threshold-size = 0
12-03 15:08:57.497   636 18085 D CCodecConfig:   string output.media-type.value = "audio/raw"
12-03 15:08:57.497   636 18085 D CCodecConfig:   c2::u32 raw.channel-count.value = 2
12-03 15:08:57.497   636 18085 D CCodecConfig:   c2::u32 raw.sample-rate.value = 44100
12-03 15:08:57.497   636 18085 D CCodecConfig: }
12-03 15:08:57.501   703  1033 I MediaSessionStack: onPlaybackStateChanged - Pushing session to top | record: com.echohymn.app.lite/media-session/90 (userId=0)
12-03 15:08:57.501   703  1033 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=0, buffered position=0, speed=1.0, updated=178446575, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:08:57.503   703   735 I ActivityManager: Background started FGS: Allowed [callingPackage: com.echohymn.app.lite; callingUid: 10234; uidState: TOP ; uidBFSL: [BFSL]; intent: Intent { xflg=0x4 cmp=com.echohymn.app.lite/com.ryanheise.audioservice.AudioService }; code:PROC_STATE_TOP; tempAllowListReason:<null>; allowWiu:12; targetSdkVersion:36; callerTargetSdkVersion:36; startForegroundCount:0; bindFromPackage:null: isBindService:false]
12-03 15:08:57.509   703   735 D MediaSessionService: onSessionActiveStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=0, buffered position=0, speed=1.0, updated=178446575, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:08:57.511   636 18084 W ServiceManagerCppClient: Failed to get isDeclared for media_quality: Status(-1, EX_SECURITY): 'SELinux denied for service.'
12-03 15:08:57.511   703   923 D BackgroundInstallControlService: Package event received: 0
12-03 15:08:57.511   636 18084 E MediaCodec: Media Quality Service not found.
12-03 15:08:57.512   636 18085 D CCodec  : [c2.android.mp3.decoder] buffers are bound to CCodec for this session
12-03 15:08:57.513   636 18085 D CCodecConfig: no c2 equivalents for durationUs
12-03 15:08:57.448     0     0 E SELinux : avc:  denied  { find } for pid=636 uid=1013 name=media_quality scontext=u:r:mediaserver:s0 tcontext=u:object_r:media_quality_service:s0 tclass=service_manager permissive=0
12-03 15:08:57.515   636 18085 D CCodecConfig: no c2 equivalents for flags
12-03 15:08:57.515   636 18085 D CCodecConfig: c2 config diff is   c2::u32 coded.bitrate.value = 32000
12-03 15:08:57.515   636 18085 D CCodecConfig:   c2::u32 raw.channel-count.value = 1
12-03 15:08:57.515   636 18085 D CCodecConfig:   c2::u32 raw.sample-rate.value = 11025
12-03 15:08:57.515   636 18085 W Codec2Client: query -- param skipped: index = 1107298332.
12-03 15:08:57.515   636 18085 D CCodec  : encoding statistics level = 0
12-03 15:08:57.515   636 18085 D CCodec  : setup formats input: AMessage(what = 0x00000000) = {
12-03 15:08:57.515   636 18085 D CCodec  :   int32_t bitrate = 32000
12-03 15:08:57.515   636 18085 D CCodec  :   int32_t channel-count = 1
12-03 15:08:57.515   636 18085 D CCodec  :   int32_t max-input-size = 8192
12-03 15:08:57.515   636 18085 D CCodec  :   string mime = "audio/mpeg"
12-03 15:08:57.515   636 18085 D CCodec  :   int32_t sample-rate = 11025
12-03 15:08:57.515   636 18085 D CCodec  : }
12-03 15:08:57.515   636 18085 D CCodec  : setup formats output: AMessage(what = 0x00000000) = {
12-03 15:08:57.515   636 18085 D CCodec  :   int32_t buffer-batch-max-output-size = 0
12-03 15:08:57.515   636 18085 D CCodec  :   int32_t buffer-batch-threshold-output-size = 0
12-03 15:08:57.515   636 18085 D CCodec  :   int32_t channel-count = 1
12-03 15:08:57.515   636 18085 D CCodec  :   string mime = "audio/raw"
12-03 15:08:57.515   636 18085 D CCodec  :   int32_t sample-rate = 11025
12-03 15:08:57.515   636 18085 D CCodec  :   int32_t android._config-pcm-encoding = 2
12-03 15:08:57.515   636 18085 D CCodec  : }
12-03 15:08:57.515   636 18085 I CCodecConfig: query failed after returning 8 values (BAD_INDEX)
12-03 15:08:57.515   636 18085 E mediaserver: Failed to query component interface for required system resources: 6
12-03 15:08:57.515   636 18085 I MediaCodec: MediaCodec will operate in async mode
12-03 15:08:57.516   636 18084 D MediaCodec: keep callback message for reclaim
12-03 15:08:57.516   703   735 I ActivityManager: Background started FGS: Allowed [callingPackage: com.echohymn.app.lite; callingUid: 10234; uidState: TOP ; uidBFSL: [BFSL]; intent: Intent { act=android.media.browse.MediaBrowserService cmp=com.echohymn.app.lite/com.ryanheise.audioservice.AudioService }; code:PROC_STATE_TOP; tempAllowListReason:<null>; allowWiu:12; targetSdkVersion:36; callerTargetSdkVersion:36; startForegroundCount:0; bindFromPackage:null: isBindService:false]; startForegroundDelayMs:22004
12-03 15:08:57.516   636 18085 W Codec2Client: query -- param skipped: index = 1342179345.
12-03 15:08:57.516   636 18085 W Codec2Client: query -- param skipped: index = 2415921170.
12-03 15:08:57.518   703   923 D BackgroundInstallControlService: Package event received: 0
12-03 15:08:57.520   636 18085 D CCodecBufferChannel: [c2.android.mp3.decoder#217] Created input block pool with allocatorID 16 => poolID 61 - OK (0)
12-03 15:08:57.530   642   664 D BufferPoolAccessor2.0: bufferpool2 0x7c1b3e021da8 : 0(0 size) total buffers - 0(0 size) used buffers - 4292/4296 (recycle/alloc) - 9/4296 (fetch/transfer)
12-03 15:08:57.530   642   664 D BufferPoolAccessor2.0: Destruction - bufferpool2 0x7c1b3e021da8 cached: 0/0M, 0/0% in use; allocs: 4296, 100% recycled; transfers: 4296, 100% unfetched
12-03 15:08:57.530   636 18085 I CCodecBufferChannel: [c2.android.mp3.decoder#217] Created output block pool with allocatorID 16 => poolID 124 - OK
12-03 15:08:57.538   636 18085 D CCodecBufferChannel: [c2.android.mp3.decoder#217] Configured output block pool ids 124 => OK
12-03 15:08:57.538   642   686 E Codec2-ComponentInterface: We have a failed config
12-03 15:08:57.546   642 18086 D SimpleC2Component: Using output block pool with poolID 124 => got 124 - 0
12-03 15:08:57.567   642 18086 I C2SoftMp3Dec: Reconfiguring decoder: 0->11025 Hz, 0->1 channels
12-03 15:08:57.569   703  7035 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=0, buffered position=0, speed=1.0, updated=178446575, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:08:57.576   558   593 D NativePermissionController: checkPermission: missing 1 for 10234
12-03 15:08:57.576   558   593 D NativePermissionController: checkPermission: missing 3 for 10234
12-03 15:08:57.576   558   593 D NativePermissionController: checkPermission: missing 5 for 10234
12-03 15:08:57.576   558   593 W AudioFlinger: createTrack_l(): mismatch between requested flags (00000008) and output flags (00000002)
12-03 15:08:57.577   558   593 D AudioFlinger: Client defaulted notificationFrames to 2863 for frameCount 5727
12-03 15:08:57.577   558   593 I AF::PthrPatchRecord: creating track with enforcement level 0
12-03 15:08:57.595   703  8377 E AppOps  : attributionTag  not declared in manifest of com.echohymn.app.lite
12-03 15:08:57.608   703   735 E AppOps  : attributionTag  not declared in manifest of com.echohymn.app.lite
12-03 15:08:57.620   636 18082 D AudioTrack: getTimestamp_l(60): device stall time corrected using current time 178446751110766
12-03 15:08:57.668   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(8)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: Sync failed [CONTEXT service_id=51 ]
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: eebn: 29504: Network error
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at eegt.M(:com.google.android.gms@252635038@25.26.35 (260800-783060121):201)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at eegt.q(:com.google.android.gms@252635038@25.26.35 (260800-783060121):138)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at eegt.A(:com.google.android.gms@252635038@25.26.35 (260800-783060121):10)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at eegt.p(:com.google.android.gms@252635038@25.26.35 (260800-783060121):11)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at com.google.android.gms.phenotype.sync.HeterodyneSyncTaskChimeraService.d(:com.google.android.gms@252635038@25.26.35 (260800-783060121):280)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at com.google.android.gms.phenotype.sync.HeterodyneSyncTaskChimeraService.a(:com.google.android.gms@252635038@25.26.35 (260800-783060121):124)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at cits.call(:com.google.android.gms@252635038@25.26.35 (260800-783060121):30)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at java.util.concurrent.FutureTask.run(FutureTask.java:317)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at azpj.c(:com.google.android.gms@252635038@25.26.35 (260800-783060121):50)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at azpj.run(:com.google.android.gms@252635038@25.26.35 (260800-783060121):70)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at java.util.concurrent.ThreadPoolExecutor.runWorker(ThreadPoolExecutor.java:1156)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at java.util.concurrent.ThreadPoolExecutor$Worker.run(ThreadPoolExecutor.java:651)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at azva.run(:com.google.android.gms@252635038@25.26.35 (260800-783060121):8)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at java.lang.Thread.run(Thread.java:1119)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: Caused by: java.io.IOException: request causes GmsNetworkException without UrlResponseInfo at execution
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at eeha.b(:com.google.android.gms@252635038@25.26.35 (260800-783060121):438)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at eegt.M(:com.google.android.gms@252635038@25.26.35 (260800-783060121):17)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	... 13 more
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: Caused by: cilq: Failed to process request
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at cilw.a(:com.google.android.gms@252635038@25.26.35 (260800-783060121):23)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at cipp.b(:com.google.android.gms@252635038@25.26.35 (260800-783060121):15)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at ciqg.onFailed(:com.google.android.gms@252635038@25.26.35 (260800-783060121):15)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at m1.ng.onFailed(:com.google.android.gms.dynamite_cronetdynamite@252635038@25.26.35 (260800-0):3)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at m1.mg.run(:com.google.android.gms.dynamite_cronetdynamite@252635038@25.26.35 (260800-0):16)
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	... 6 more
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: Caused by: m1.mq: Exception in CronetUrlRequest: net::ERR_TIMED_OUT, ErrorCode=4, InternalErrorCode=-7, Retryable=true
12-03 15:08:57.705 30009 13467 W HeterodyneSyncer: 	at org.chromium.net.impl.CronetUrlRequest.onError(:com.google.android.gms.dynamite_cronetdynamite@252635038@25.26.35 (260800-0):3)
12-03 15:08:57.732   703   703 I system_server: AssetManager2(0x7dd513f8a098) locale list changing from [] to [en-US]
12-03 15:08:57.737   703   923 D BackgroundInstallControlService: Package event received: 0
12-03 15:08:57.739   703   703 W NotificationHistory: Attempted to add notif for locked/gone/disabled user 0
12-03 15:08:57.749  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:08:57.752 30009 13467 I HeterodyneSyncer: Sync completed. fetchReason: NEW_APP_PROPERTIES, fetchPackageName: com.google.android.inputmethod.latin#com.google.android.inputmethod.latin, syncErrorType: A_SYNC_FAILED, individual sync errors: NETWORK. [CONTEXT service_id=51 ]
12-03 15:08:57.761 30009 13467 I HeterodyneSyncer: Finished notifying packages after sync. syncLatency: 240161 [CONTEXT service_id=51 ]
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: Sync task failure [CONTEXT service_id=51 ]
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: eebn: 29504: Network error
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at eegt.M(:com.google.android.gms@252635038@25.26.35 (260800-783060121):201)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at eegt.q(:com.google.android.gms@252635038@25.26.35 (260800-783060121):138)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at eegt.A(:com.google.android.gms@252635038@25.26.35 (260800-783060121):10)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at eegt.p(:com.google.android.gms@252635038@25.26.35 (260800-783060121):11)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at com.google.android.gms.phenotype.sync.HeterodyneSyncTaskChimeraService.d(:com.google.android.gms@252635038@25.26.35 (260800-783060121):280)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at com.google.android.gms.phenotype.sync.HeterodyneSyncTaskChimeraService.a(:com.google.android.gms@252635038@25.26.35 (260800-783060121):124)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at cits.call(:com.google.android.gms@252635038@25.26.35 (260800-783060121):30)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at java.util.concurrent.FutureTask.run(FutureTask.java:317)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at azpj.c(:com.google.android.gms@252635038@25.26.35 (260800-783060121):50)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at azpj.run(:com.google.android.gms@252635038@25.26.35 (260800-783060121):70)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at java.util.concurrent.ThreadPoolExecutor.runWorker(ThreadPoolExecutor.java:1156)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at java.util.concurrent.ThreadPoolExecutor$Worker.run(ThreadPoolExecutor.java:651)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at azva.run(:com.google.android.gms@252635038@25.26.35 (260800-783060121):8)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at java.lang.Thread.run(Thread.java:1119)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: Caused by: java.io.IOException: request causes GmsNetworkException without UrlResponseInfo at execution
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at eeha.b(:com.google.android.gms@252635038@25.26.35 (260800-783060121):438)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at eegt.M(:com.google.android.gms@252635038@25.26.35 (260800-783060121):17)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	... 13 more
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: Caused by: cilq: Failed to process request
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at cilw.a(:com.google.android.gms@252635038@25.26.35 (260800-783060121):23)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at cipp.b(:com.google.android.gms@252635038@25.26.35 (260800-783060121):15)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at ciqg.onFailed(:com.google.android.gms@252635038@25.26.35 (260800-783060121):15)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at m1.ng.onFailed(:com.google.android.gms.dynamite_cronetdynamite@252635038@25.26.35 (260800-0):3)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at m1.mg.run(:com.google.android.gms.dynamite_cronetdynamite@252635038@25.26.35 (260800-0):16)
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	... 6 more
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: Caused by: m1.mq: Exception in CronetUrlRequest: net::ERR_TIMED_OUT, ErrorCode=4, InternalErrorCode=-7, Retryable=true
12-03 15:08:57.761 30009 13467 E HetSyncTaskChimeraSvc: 	at org.chromium.net.impl.CronetUrlRequest.onError(:com.google.android.gms.dynamite_cronetdynamite@252635038@25.26.35 (260800-0):3)
12-03 15:08:57.787  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:08:57.807  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:08:57.807  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:08:57.820  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:08:57.822  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:08:57.822  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:08:57.823  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:08:57.824  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:08:57.829 30009 30070 E NetworkScheduler.ATC: Trying to release unacquired lock: com.google.android.gms/.phenotype.service.sync.PhenotypeConfigurator [CONTEXT service_id=218 ]
12-03 15:08:57.831   968   968 W HWUI    : Image decoding logging dropped!
12-03 15:08:57.846 30009 17824 I NetworkScheduler.Stats: Task com.google.android.gms/com.google.android.gms.phenotype.service.sync.PhenotypeConfigurator finished executing. cause:4 result: 2 elapsed_millis: 244878 uptime_millis: 244878 exec_start_elapsed_seconds: 178202 [CONTEXT service_id=218 ]
12-03 15:08:58.079   968  1168 D MediaResumeListener: Checking for service component for com.echohymn.app.lite
12-03 15:08:58.083   968  1168 D MediaResumeListener: Testing if we can connect to ComponentInfo{com.echohymn.app.lite/com.ryanheise.audioservice.AudioService}
12-03 15:08:58.150   968  1168 W HWUI    : Image decoding logging dropped!
12-03 15:08:58.150   968  1168 W HWUI    : Image decoding logging dropped!
12-03 15:08:58.150   968  1168 W HWUI    : Image decoding logging dropped!
12-03 15:08:58.156   968  1168 D ResumeMediaBrowser: Service connected for ComponentInfo{com.echohymn.app.lite/com.ryanheise.audioservice.AudioService}
12-03 15:08:58.156   968   968 W ConstraintSet: id unknown center_vertical_guideline
12-03 15:08:58.156   968   968 W ConstraintSet: id unknown action_button_guideline
12-03 15:08:58.156   968   968 W ConstraintSet: id unknown icon
12-03 15:08:58.156   968   968 W ConstraintSet: id unknown media_seamless
12-03 15:08:58.156   968   968 W ConstraintSet: id unknown media_action_barrier_start
12-03 15:08:58.156   968   968 W ConstraintSet: id unknown media_action_barrier_end
12-03 15:08:58.156   968   968 W ConstraintSet: id unknown media_action_barrier_top
12-03 15:08:58.156   968   968 W ConstraintSet: id unknown remove_text
12-03 15:08:58.156   968   968 W ConstraintSet: id unknown settings
12-03 15:08:58.156   968   968 W ConstraintSet: id unknown dismiss
12-03 15:08:58.156   968   968 W ConstraintSet: id unknown cancel
12-03 15:08:58.159   968   968 W ConstraintSet: id unknown center_vertical_guideline
12-03 15:08:58.159   968   968 W ConstraintSet: id unknown action_button_guideline
12-03 15:08:58.159   968   968 W ConstraintSet: id unknown icon
12-03 15:08:58.159   968   968 W ConstraintSet: id unknown media_seamless
12-03 15:08:58.159   968   968 W ConstraintSet: id unknown media_action_barrier_start
12-03 15:08:58.159   968   968 W ConstraintSet: id unknown media_action_barrier_end
12-03 15:08:58.159   968   968 W ConstraintSet: id unknown media_action_barrier_top
12-03 15:08:58.159   968   968 W ConstraintSet: id unknown remove_text
12-03 15:08:58.159   968   968 W ConstraintSet: id unknown settings
12-03 15:08:58.159   968   968 W ConstraintSet: id unknown dismiss
12-03 15:08:58.159   968   968 W ConstraintSet: id unknown cancel
12-03 15:08:58.169   968   968 W ConstraintSet: id unknown center_vertical_guideline
12-03 15:08:58.171   968   968 W ConstraintSet: id unknown action_button_guideline
12-03 15:08:58.171   968   968 W ConstraintSet: id unknown icon
12-03 15:08:58.171   968   968 W ConstraintSet: id unknown media_seamless
12-03 15:08:58.171   968   968 W ConstraintSet: id unknown media_action_barrier_start
12-03 15:08:58.171   968   968 W ConstraintSet: id unknown media_action_barrier_end
12-03 15:08:58.172   968   968 W ConstraintSet: id unknown media_action_barrier_top
12-03 15:08:58.172   968   968 W ConstraintSet: id unknown remove_text
12-03 15:08:58.172   968   968 W ConstraintSet: id unknown settings
12-03 15:08:58.172   968   968 W ConstraintSet: id unknown dismiss
12-03 15:08:58.172   968   968 W ConstraintSet: id unknown cancel
12-03 15:08:58.219   968  1168 D ResumeMediaBrowser: No children found for ComponentInfo{com.echohymn.app.lite/com.ryanheise.audioservice.AudioService}
12-03 15:08:58.219   968  1168 E MediaResumeListener: Cannot resume with ComponentInfo{com.echohymn.app.lite/com.ryanheise.audioservice.AudioService}
12-03 15:08:58.254   968 26534 W HWUI    : Failed to choose config with EGL_SWAP_BEHAVIOR_PRESERVED, retrying without...
12-03 15:08:58.255   968 26534 W HWUI    : Failed to initialize 101010-2 format, error = EGL_SUCCESS
12-03 15:08:58.284   968   968 W HWUI    : Image decoding logging dropped!
12-03 15:08:58.311   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(1)
12-03 15:08:58.337   968   968 W ConstraintSet: id unknown center_vertical_guideline
12-03 15:08:58.339   968   968 W ConstraintSet: id unknown action_button_guideline
12-03 15:08:58.339   968   968 W ConstraintSet: id unknown icon
12-03 15:08:58.339   968   968 W ConstraintSet: id unknown media_seamless
12-03 15:08:58.339   968   968 W ConstraintSet: id unknown media_action_barrier_start
12-03 15:08:58.339   968   968 W ConstraintSet: id unknown media_action_barrier_end
12-03 15:08:58.339   968   968 W ConstraintSet: id unknown media_action_barrier_top
12-03 15:08:58.339   968   968 W ConstraintSet: id unknown remove_text
12-03 15:08:58.339   968   968 W ConstraintSet: id unknown settings
12-03 15:08:58.339   968   968 W ConstraintSet: id unknown dismiss
12-03 15:08:58.339   968   968 W ConstraintSet: id unknown cancel
12-03 15:08:58.436   703  7035 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=724, buffered position=0, speed=1.0, updated=178447559, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:08:58.543   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:58.564   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:08:58.677  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:08:58.677  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:08:58.680  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:08:58.954   968   968 W ConstraintSet: id unknown center_vertical_guideline
12-03 15:08:58.955   968   968 W ConstraintSet: id unknown action_button_guideline
12-03 15:08:58.955   968   968 W ConstraintSet: id unknown icon
12-03 15:08:58.955   968   968 W ConstraintSet: id unknown media_seamless
12-03 15:08:58.955   968   968 W ConstraintSet: id unknown media_action_barrier_start
12-03 15:08:58.955   968   968 W ConstraintSet: id unknown media_action_barrier_end
12-03 15:08:58.955   968   968 W ConstraintSet: id unknown media_action_barrier_top
12-03 15:08:58.955   968   968 W ConstraintSet: id unknown remove_text
12-03 15:08:58.955   968   968 W ConstraintSet: id unknown settings
12-03 15:08:58.955   968   968 W ConstraintSet: id unknown dismiss
12-03 15:08:58.955   968   968 W ConstraintSet: id unknown cancel
12-03 15:08:59.438   703  7035 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=1728, buffered position=0, speed=1.0, updated=178448562, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:08:59.673  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:08:59.673  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:08:59.674  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:08:59.701   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.128 18095 18095 D AndroidRuntime: >>>>>> START com.android.internal.os.RuntimeInit uid 0 <<<<<<
12-03 15:09:00.133 18095 18095 I AndroidRuntime: Using default boot image
12-03 15:09:00.135 18095 18095 I AndroidRuntime: Leaving lock profiling enabled
12-03 15:09:00.136 18095 18095 I app_process: Core platform API reporting enabled, enforcing=false
12-03 15:09:00.137 18095 18095 I app_process: Using CollectorTypeCMC GC.
12-03 15:09:00.289 18095 18095 D nativeloader: InitDefaultPublicLibraries for_preload=1: libandroid.so:libaaudio.so:libamidi.so:libbinder_ndk.so:libc.so:libcamera2ndk.so:libdl.so:libEGL.so:libGLESv1_CM.so:libGLESv2.so:libGLESv3.so:libicu.so:libicui18n.so:libicuuc.so:libjnigraphics.so:liblog.so:libmediandk.so:libm.so:libnativehelper.so:libnativewindow.so:libOpenMAXAL.so:libOpenSLES.so:libRS.so:libstdc++.so:libsync.so:libvulkan.so:libwebviewchromium_plat_support.so:libz.so
12-03 15:09:00.307 18095 18095 D nativeloader: Load libicu_jni.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:09:00.308 18095 18095 D app_process: u_setTimeZoneFilesDirectory("/apex/com.android.tzdata/etc/tz/versioned/9/icu") succeeded. 
12-03 15:09:00.308 18095 18095 D app_process: I18n APEX ICU file found: /apex/com.android.i18n/etc/icu/icudt76l.dat
12-03 15:09:00.308 18095 18095 D nativeloader: Load libjavacore.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:09:00.309 18095 18095 D nativeloader: Load libopenjdk.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:09:00.311 18095 18095 W app_process: Unexpected CPU variant for x86: x86_64.
12-03 15:09:00.311 18095 18095 W app_process: Known variants: atom, sandybridge, silvermont, goldmont, goldmont-plus, goldmont-without-sha-xsaves, tremont, kabylake, alderlake, default
12-03 15:09:00.313 18095 18095 W app_process: ClassLoaderContext shared library size mismatch. Expected=2, found=0 (PCL[]{PCL[/system/framework/android.test.base.jar*2789897741]#PCL[/system/framework/android.test.mock.jar*3361312393]} | PCL[])
12-03 15:09:00.313 18095 18095 W app_process: ClassLoaderContext classpath size mismatch. expected=0, found=1 (PCL[]{PCL[/system/framework/android.test.runner.jar*895143020]#PCL[/system/framework/android.test.base.jar*2789897741]} | PCL[/system/framework/android.test.runner.jar*895143020])
12-03 15:09:00.363 18095 18095 D nativeloader: Load libframework-connectivity-tiramisu-jni.so using APEX ns com_android_tethering for caller /apex/com.android.tethering/javalib/framework-connectivity-t.jar: ok
12-03 15:09:00.364 18095 18095 D AndroidRuntime: Calling main entry com.android.commands.uiautomator.Launcher
12-03 15:09:00.387 18095 18095 I AconfigPackage: android.media.swcodec.flags is mapped to com.android.media.swcodec
12-03 15:09:00.387 18095 18095 I AconfigPackage: com.google.android.settings.simplemode.flags is mapped to system_ext
12-03 15:09:00.387 18095 18095 I AconfigPackage: com.google.android.systemui is mapped to system_ext
12-03 15:09:00.387 18095 18095 I AconfigPackage: com.google.android.apps.nexuslauncher is mapped to system_ext
12-03 15:09:00.387 18095 18095 I AconfigPackage: com.android.settings.accessibility is mapped to system_ext
12-03 15:09:00.387 18095 18095 I AconfigPackage: com.android.settings.flags is mapped to system_ext
12-03 15:09:00.387 18095 18095 I AconfigPackage: com.google.android.apps.miphone.aiai.matchmaker.overview.ui is mapped to system_ext
12-03 15:09:00.387 18095 18095 I AconfigPackage: com.google.android.settings.flags is mapped to system_ext
12-03 15:09:00.387 18095 18095 I AconfigPackage: com.android.launcher3 is mapped to system_ext
12-03 15:09:00.387 18095 18095 I AconfigPackage: com.android.wallpaper is mapped to system_ext
12-03 15:09:00.387 18095 18095 I AconfigPackage: com.android.settings.media_drm is mapped to system_ext
12-03 15:09:00.387 18095 18095 I AconfigPackage: com.android.systemui.accessibility.accessibilitymenu is mapped to system_ext
12-03 15:09:00.387 18095 18095 I AconfigPackage: com.android.settings.keyboard is mapped to system_ext
12-03 15:09:00.387 18095 18095 I AconfigPackage: com.android.server.policy.feature.flags is mapped to system_ext
12-03 15:09:00.387 18095 18095 I AconfigPackage: com.android.settings.factory_reset is mapped to system_ext
12-03 15:09:00.387 18095 18095 I AconfigPackage: com.google.android.haptics.flags is mapped to system_ext
12-03 15:09:00.387 18095 18095 I AconfigPackage: com.android.permission.flags is mapped to com.android.permission
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.icu is mapped to com.android.i18n
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.appsearch.flags is mapped to com.android.appsearch
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.uprobestats.mainline.flags is mapped to com.android.uprobestats
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.provider.flags is mapped to com.android.configinfrastructure
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.deviceconfig is mapped to com.android.configinfrastructure
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.nfc.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.app.admin.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.database.sqlite is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.providers.calendar is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.power.feature.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.media.performance.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.app.contextualsearch.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.app.ondeviceintelligence.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.media.projection.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.companion is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.service.controls.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.text.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.providers.contactkeys.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.intentresolver is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.companion.virtualdevice.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.uprobestats.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.net.thread.platform.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.view.contentprotection.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.dreams is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.graphics.surfaceflinger.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.hardware.input is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.sdk is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.input.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.tracing is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.biometrics is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.view.contentcapture.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.app.job is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.content.res is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.net.platform.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.aconfig.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.graphics.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.server.app is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.speech.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.stats is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.hardware.biometrics is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.car.feature is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.adpf is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.location.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.settingslib.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.managedprovisioning.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.app.assist.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.net is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.settingslib.widget.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.internal.camera.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.hardware.libsensor.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.internal.jank is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.providers.settings is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.multiuser is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.power.optimization is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.calllogbackup is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.media.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.graphics.libvulkan.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.app.appfunctions.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.app.smartspace.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.providers.contacts.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.shell.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.media.aaudio is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.hardware.radio is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.google.wear.services.infra.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: suspend_service.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.media.midi is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.libcore.readonly is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.settingslib.widget.selectorwithwidgetpreference.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.service.notification is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.systemui.shared is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.app.jank is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.app.wearable is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.media.audio is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.service.chooser is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.compat is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.alarm is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.apex.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.service.quickaccesswallet is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.app.usage is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.accessibility is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.app.supervision.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.utils is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.chre.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.content.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.media.codec is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.internal.os is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.nfc.nci.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.app is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.security.keystore2 is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.crashrecovery.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.tradeinmode.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.hardware.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.telecom.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.settingslib.media.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.policy is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.media.audiopolicy is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.egg.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.internal.compat.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.security is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.service.autofill is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.example.android.aconfig.demo.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.view.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.companion.virtual.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.aconfig_new_storage is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.feature.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.systemui is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.power.batterysaver is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.widget.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.media.editing.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.media.codec.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.powerstats is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.graphics.egl.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.media.audioserver is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.deviceidle is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.nfc is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.permission.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.service.voice.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.content.pm is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.power.hint is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.os is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.service.dreams is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.graphics.libgui.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.hardware.usb.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: android.provider is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.server.job is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.internal.foldables.flags is mapped to system
12-03 15:09:00.388 18095 18095 I AconfigPackage: com.android.internal.telephony.flags is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: android.webkit is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: android.credentials.flags is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.server.display.feature.flags is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.server.notification is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: android.appwidget.flags is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.frameworks.sensorservice.flags is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.printspooler.flags is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.window.flags is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: android.adaptiveauth is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: android.net.wifi.flags is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: android.media.tv.flags is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.server.usb.flags is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: android.os.vibrator is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: android.hardware.devicestate.feature.flags is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.server.usage is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: android.server is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.wm.shell is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: android.view.inputmethod is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.graphics.hwui.flags is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.server.backup is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.internal.pm.pkg.component.flags is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: android.view.accessibility is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.google.wear.sdk is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: android.media.audio is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.server.am is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.media.playback.flags is mapped to system
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.art.flags is mapped to com.android.art
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.libcore is mapped to com.android.art
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.media.extractor.flags is mapped to com.android.media
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.media.mainline.flags is mapped to com.android.media
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.wifi.flags is mapped to com.android.wifi
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.org.conscrypt.flags is mapped to com.android.conscrypt
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.healthfitness.flags is mapped to com.android.healthfitness
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.google.android.input.twoshay.flags is mapped to vendor
12-03 15:09:00.389 18095 18095 I AconfigPackage: libgooglecamerahal.flags is mapped to vendor
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.ipsec.flags is mapped to com.android.ipsec
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.nfc.module.flags is mapped to com.android.nfcservices
12-03 15:09:00.389 18095 18095 I AconfigPackage: com.android.adservices.ondevicepersonalization.flags is mapped to com.android.ondevicepersonalization
12-03 15:09:00.390 18095 18095 I AconfigPackage: com.android.bluetooth.flags is mapped to com.android.bt
12-03 15:09:00.390 18095 18095 I AconfigPackage: com.android.devicelock.flags is mapped to com.android.devicelock
12-03 15:09:00.390 18095 18095 I AconfigPackage: android.os.profiling is mapped to com.android.profiling
12-03 15:09:00.390 18095 18095 I AconfigPackage: com.android.os.statsd.flags is mapped to com.android.os.statsd
12-03 15:09:00.392 18095 18095 I AconfigPackage: com.android.cellbroadcastreceiver.flags is mapped to com.android.cellbroadcast
12-03 15:09:00.392 18095 18095 I AconfigPackage: com.android.adservices.flags is mapped to com.android.adservices
12-03 15:09:00.392 18095 18095 I AconfigPackage: com.android.sdksandbox.flags is mapped to com.android.adservices
12-03 15:09:00.392 18095 18095 I AconfigPackage: com.android.uwb.flags is mapped to com.android.uwb
12-03 15:09:00.392 18095 18095 I AconfigPackage: com.android.ranging.flags is mapped to com.android.uwb
12-03 15:09:00.392 18095 18095 I AconfigPackage: android.graphics.pdf.flags is mapped to com.android.mediaprovider
12-03 15:09:00.392 18095 18095 I AconfigPackage: com.android.providers.media.flags is mapped to com.android.mediaprovider
12-03 15:09:00.392 18095 18095 I AconfigPackage: android.graphics.pdf.flags.readonly is mapped to com.android.mediaprovider
12-03 15:09:00.392 18095 18095 I AconfigPackage: com.android.net.ct.flags is mapped to com.android.tethering
12-03 15:09:00.392 18095 18095 I AconfigPackage: com.android.net.flags is mapped to com.android.tethering
12-03 15:09:00.392 18095 18095 I AconfigPackage: android.net.vcn is mapped to com.android.tethering
12-03 15:09:00.392 18095 18095 I AconfigPackage: com.android.nearby.flags is mapped to com.android.tethering
12-03 15:09:00.392 18095 18095 I AconfigPackage: android.net.http is mapped to com.android.tethering
12-03 15:09:00.392 18095 18095 I AconfigPackage: com.android.net.thread.flags is mapped to com.android.tethering
12-03 15:09:00.392 18095 18095 I AconfigPackage: com.android.system.virtualmachine.flags is mapped to com.android.virt
12-03 15:09:00.393 18095 18095 E FeatureFlagsImplExport: android.os.flagging.AconfigStorageReadException: ERROR_PACKAGE_NOT_FOUND: package android.xr cannot be found on the device
12-03 15:09:00.404 18095 18095 D UiAutomationConnection: Created on user UserHandle{0}
12-03 15:09:00.404 18095 18095 I UiAutomation: Initialized for user 0 on display 0
12-03 15:09:00.404 18095 18095 W UiAutomation: Created with deprecatead constructor, assumes DEFAULT_DISPLAY
12-03 15:09:00.410   703  8522 D AccessibilityManagerService: changeCurrentUserForTestAutomationIfNeededLocked(0): ignoring because device doesn't support visible background users
12-03 15:09:00.411   703  8522 I UiAutomationManager: Registering UiTestAutomationService (id=com.android.server.accessibility/UiAutomation, flags=0x0) when called by user 0
12-03 15:09:00.411   703  8522 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:09:00.413   703  8522 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:09:00.416  1494  2881 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:09:00.416   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.416  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:00.418  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:00.418  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:00.418  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:00.418  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:00.418  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:00.418  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:00.418  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:00.418  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:00.418  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:00.419  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:09:00.422 18095 18107 V UiAutomation: Init UiAutomation@204ec40[id=739, displayId=0, flags=0]
12-03 15:09:00.422  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:09:00.423   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:09:00.427  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:09:00.427  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:00.427  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:00.427  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:00.427  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:09:00.369     0     0 W debug_low_async_space_locked: 38 callbacks suppressed
12-03 15:09:00.369     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3803 buffers allocated for a total size of 513992
12-03 15:09:00.428   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.435   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.435   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.436   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.436   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.436   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.436   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.373     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3487 buffers allocated for a total size of 473560
12-03 15:09:00.381     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3213 buffers allocated for a total size of 434808
12-03 15:09:00.453   703  7035 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=2744, buffered position=0, speed=1.0, updated=178449578, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:00.453   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.454   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.465   703  7035 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:09:00.469   703  7035 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:09:00.404     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3804 buffers allocated for a total size of 514128
12-03 15:09:00.474  1494  2881 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:09:00.474   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.481  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:00.482  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:00.482  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:00.482  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:00.482  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:00.482  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:00.482  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:00.482  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:00.482  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:00.485  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:00.485  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:09:00.486   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:09:00.486  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:09:00.486   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.486   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.486   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.486   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.486   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.421     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3488 buffers allocated for a total size of 473696
12-03 15:09:00.490   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.497   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.497   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.497  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:09:00.436     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3214 buffers allocated for a total size of 434944
12-03 15:09:00.498  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:00.498  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:00.498  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:00.498  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:09:00.443     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3805 buffers allocated for a total size of 514264
12-03 15:09:00.502   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.507   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.509   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.509   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.447     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3489 buffers allocated for a total size of 473832
12-03 15:09:00.511   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.511   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.516   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.463     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3215 buffers allocated for a total size of 435080
12-03 15:09:00.525   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.529   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.476     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3806 buffers allocated for a total size of 514400
12-03 15:09:00.535   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.536   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.541   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.541   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.541   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.541   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.542   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.543   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.548   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.552   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.553   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.554   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.554   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.554   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.554   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.554   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.555   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:00.556   703   703 D BatterySaverPolicy: accessibility changed to true, updating policy.
12-03 15:09:00.749  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:00.749  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:00.756  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:01.010   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(1)
12-03 15:09:01.480   703  7035 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=3759, buffered position=0, speed=1.0, updated=178450590, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:01.704  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:01.706  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:01.713  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:02.028   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(1)
12-03 15:09:02.395   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:02.425   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:02.486   703   735 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=4777, buffered position=0, speed=1.0, updated=178451613, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:02.497   642   671 D BufferPoolAccessor2.0: bufferpool2 0x7c1b3e020688 : 0(0 size) total buffers - 0(0 size) used buffers - 0/0 (recycle/alloc) - 0/0 (fetch/transfer)
12-03 15:09:02.498   642   671 D BufferPoolAccessor2.0: evictor expired: 1, evicted: 1
12-03 15:09:02.508   636  4099 D BufferPoolAccessor2.0: evictor expired: 1, evicted: 0
12-03 15:09:02.644   636 18085 D BufferPoolAccessor2.0: bufferpool2 0x74cd58e2e4f8 : 8(65536 size) total buffers - 5(40960 size) used buffers - 102/110 (recycle/alloc) - 8/216 (fetch/transfer)
12-03 15:09:02.649   642 18086 D BufferPoolAccessor2.0: bufferpool2 0x7c1b3e021da8 : 4(4608 size) total buffers - 1(1152 size) used buffers - 105/109 (recycle/alloc) - 6/108 (fetch/transfer)
12-03 15:09:02.748  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:02.766  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:02.766  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:03.500   642   671 D BufferPoolAccessor2.0: evictor expired: 1, evicted: 0
12-03 15:09:03.508   703  1033 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=5801, buffered position=0, speed=1.0, updated=178452636, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:03.524   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:03.748  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:03.748  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:03.759  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:04.211   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(6)
12-03 15:09:04.364   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(5)
12-03 15:09:04.522   703  1033 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=6818, buffered position=0, speed=1.0, updated=178453648, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:04.757  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:04.757  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:04.765  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:04.777   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(3)
12-03 15:09:04.804   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:04.842   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:05.204   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(2)
12-03 15:09:05.435   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(2)
12-03 15:09:05.560   703  1033 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=7832, buffered position=0, speed=1.0, updated=178454668, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:05.778  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:05.778  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:05.779  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:05.956   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:05.989  1083  1298 D SatelliteController: iisInCarrierRoamingNbIotNtn: satellite is disabled
12-03 15:09:06.552   703  3940 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=8845, buffered position=0, speed=1.0, updated=178455678, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:06.796  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:06.796  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:06.800  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:07.064   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(2)
12-03 15:09:07.578   703  3940 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=9863, buffered position=0, speed=1.0, updated=178456699, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:07.806  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:07.807  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:07.807  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:08.160   636 18085 D BufferPoolAccessor2.0: bufferpool2 0x74cd58e2e4f8 : 8(65536 size) total buffers - 5(40960 size) used buffers - 207/215 (recycle/alloc) - 8/426 (fetch/transfer)
12-03 15:09:08.161   642 18086 D BufferPoolAccessor2.0: bufferpool2 0x7c1b3e021da8 : 4(4608 size) total buffers - 1(1152 size) used buffers - 210/214 (recycle/alloc) - 7/213 (fetch/transfer)
12-03 15:09:08.245   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(9)
12-03 15:09:08.407   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(11)
12-03 15:09:08.589   703  3940 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=10882, buffered position=0, speed=1.0, updated=178457714, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:08.810  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:08.811  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:08.814  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:09.608   703   735 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=11896, buffered position=0, speed=1.0, updated=178458729, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:09.825  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:09.837  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:09.837  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:10.439   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.475   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.485   703  3940 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:09:10.489   703  3940 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:09:10.489   703  3940 D AccessibilityManagerService: restoreCurrentUserForTestAutomationIfNeededLocked(): ignoring because device doesn't support visible background users
12-03 15:09:10.491 18095 18095 D AndroidRuntime: Shutting down VM
12-03 15:09:10.493 18095 18109 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:09:10.493 18095 18105 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:09:10.493 18095 18104 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:09:10.502   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.502  1494  1524 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:09:10.505  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:10.505  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:10.505  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:10.505  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:10.505  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:10.505  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:10.505  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:10.505  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:10.505  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:10.505  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:10.505  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:09:10.505  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:09:10.506  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:09:10.509  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:10.509  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:10.509  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:10.509  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:09:10.453     0     0 W debug_low_async_space_locked: 5 callbacks suppressed
12-03 15:09:10.453     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3808 buffers allocated for a total size of 514672
12-03 15:09:10.522   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:09:10.522   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.529   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.529   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.529   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.529   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.529   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.530   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.467     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3492 buffers allocated for a total size of 474240
12-03 15:09:10.475     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3218 buffers allocated for a total size of 435488
12-03 15:09:10.531   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.538   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.550   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.486     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3809 buffers allocated for a total size of 514808
12-03 15:09:10.495     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3493 buffers allocated for a total size of 474376
12-03 15:09:10.570   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.570   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.570   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.570   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.570   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.571   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.516     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3219 buffers allocated for a total size of 435624
12-03 15:09:10.590   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.610   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(1)
12-03 15:09:10.623   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.632   703  8377 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=12928, buffered position=0, speed=1.0, updated=178459760, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:10.571     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3810 buffers allocated for a total size of 514944
12-03 15:09:10.636   968  1034 W Looper  : Slow dispatch took 44ms wmshell.main app=com.android.systemui main=false group=FOREGROUND h=android.view.ViewRootImpl$ViewRootHandler c=android.view.accessibility.AccessibilityManager$$ExternalSyntheticLambda0@fe490e7 m=0
12-03 15:09:10.639   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.643   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.643   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.645   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.584     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3494 buffers allocated for a total size of 474512
12-03 15:09:10.648   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.648   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.649   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.665   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:10.608     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3220 buffers allocated for a total size of 435760
12-03 15:09:10.672   703   703 D BatterySaverPolicy: accessibility changed to false, updating policy.
12-03 15:09:10.884  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:10.884  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:10.884  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:11.103   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(6)
12-03 15:09:11.647   703  8522 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=13926, buffered position=0, speed=1.0, updated=178460765, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:11.886  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:11.888  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:11.902  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:12.456 18125 18125 D AndroidRuntime: >>>>>> START com.android.internal.os.RuntimeInit uid 0 <<<<<<
12-03 15:09:12.471 18125 18125 I AndroidRuntime: Using default boot image
12-03 15:09:12.471 18125 18125 I AndroidRuntime: Leaving lock profiling enabled
12-03 15:09:12.472 18125 18125 I app_process: Core platform API reporting enabled, enforcing=false
12-03 15:09:12.475 18125 18125 I app_process: Using CollectorTypeCMC GC.
12-03 15:09:12.652 18125 18125 D nativeloader: InitDefaultPublicLibraries for_preload=1: libandroid.so:libaaudio.so:libamidi.so:libbinder_ndk.so:libc.so:libcamera2ndk.so:libdl.so:libEGL.so:libGLESv1_CM.so:libGLESv2.so:libGLESv3.so:libicu.so:libicui18n.so:libicuuc.so:libjnigraphics.so:liblog.so:libmediandk.so:libm.so:libnativehelper.so:libnativewindow.so:libOpenMAXAL.so:libOpenSLES.so:libRS.so:libstdc++.so:libsync.so:libvulkan.so:libwebviewchromium_plat_support.so:libz.so
12-03 15:09:12.656   703  8377 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=14933, buffered position=0, speed=1.0, updated=178461782, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:12.665 18125 18125 D nativeloader: Load libicu_jni.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:09:12.667 18125 18125 D app_process: u_setTimeZoneFilesDirectory("/apex/com.android.tzdata/etc/tz/versioned/9/icu") succeeded. 
12-03 15:09:12.667 18125 18125 D app_process: I18n APEX ICU file found: /apex/com.android.i18n/etc/icu/icudt76l.dat
12-03 15:09:12.668 18125 18125 D nativeloader: Load libjavacore.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:09:12.668 18125 18125 D nativeloader: Load libopenjdk.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:09:12.688 18125 18125 W app_process: Unexpected CPU variant for x86: x86_64.
12-03 15:09:12.688 18125 18125 W app_process: Known variants: atom, sandybridge, silvermont, goldmont, goldmont-plus, goldmont-without-sha-xsaves, tremont, kabylake, alderlake, default
12-03 15:09:12.692 18125 18125 W app_process: ClassLoaderContext shared library size mismatch. Expected=2, found=0 (PCL[]{PCL[/system/framework/android.test.base.jar*2789897741]#PCL[/system/framework/android.test.mock.jar*3361312393]} | PCL[])
12-03 15:09:12.692 18125 18125 W app_process: ClassLoaderContext classpath size mismatch. expected=0, found=1 (PCL[]{PCL[/system/framework/android.test.runner.jar*895143020]#PCL[/system/framework/android.test.base.jar*2789897741]} | PCL[/system/framework/android.test.runner.jar*895143020])
12-03 15:09:12.735 18125 18125 D nativeloader: Load libframework-connectivity-tiramisu-jni.so using APEX ns com_android_tethering for caller /apex/com.android.tethering/javalib/framework-connectivity-t.jar: ok
12-03 15:09:12.739 18125 18125 D AndroidRuntime: Calling main entry com.android.commands.uiautomator.Launcher
12-03 15:09:12.759 18125 18125 I AconfigPackage: android.media.swcodec.flags is mapped to com.android.media.swcodec
12-03 15:09:12.760 18125 18125 I AconfigPackage: com.google.android.settings.simplemode.flags is mapped to system_ext
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.google.android.systemui is mapped to system_ext
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.google.android.apps.nexuslauncher is mapped to system_ext
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.settings.accessibility is mapped to system_ext
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.settings.flags is mapped to system_ext
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.google.android.apps.miphone.aiai.matchmaker.overview.ui is mapped to system_ext
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.google.android.settings.flags is mapped to system_ext
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.launcher3 is mapped to system_ext
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.wallpaper is mapped to system_ext
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.settings.media_drm is mapped to system_ext
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.systemui.accessibility.accessibilitymenu is mapped to system_ext
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.settings.keyboard is mapped to system_ext
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.server.policy.feature.flags is mapped to system_ext
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.settings.factory_reset is mapped to system_ext
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.google.android.haptics.flags is mapped to system_ext
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.permission.flags is mapped to com.android.permission
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.icu is mapped to com.android.i18n
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.appsearch.flags is mapped to com.android.appsearch
12-03 15:09:12.767 18125 18125 I AconfigPackage: android.uprobestats.mainline.flags is mapped to com.android.uprobestats
12-03 15:09:12.767 18125 18125 I AconfigPackage: android.provider.flags is mapped to com.android.configinfrastructure
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.server.deviceconfig is mapped to com.android.configinfrastructure
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.nfc.flags is mapped to system
12-03 15:09:12.767 18125 18125 I AconfigPackage: android.app.admin.flags is mapped to system
12-03 15:09:12.767 18125 18125 I AconfigPackage: android.database.sqlite is mapped to system
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.providers.calendar is mapped to system
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.server.power.feature.flags is mapped to system
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.media.performance.flags is mapped to system
12-03 15:09:12.767 18125 18125 I AconfigPackage: android.app.contextualsearch.flags is mapped to system
12-03 15:09:12.767 18125 18125 I AconfigPackage: android.app.ondeviceintelligence.flags is mapped to system
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.media.projection.flags is mapped to system
12-03 15:09:12.767 18125 18125 I AconfigPackage: android.companion is mapped to system
12-03 15:09:12.767 18125 18125 I AconfigPackage: android.service.controls.flags is mapped to system
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.text.flags is mapped to system
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.providers.contactkeys.flags is mapped to system
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.intentresolver is mapped to system
12-03 15:09:12.767 18125 18125 I AconfigPackage: android.companion.virtualdevice.flags is mapped to system
12-03 15:09:12.767 18125 18125 I AconfigPackage: android.uprobestats.flags is mapped to system
12-03 15:09:12.767 18125 18125 I AconfigPackage: com.android.net.thread.platform.flags is mapped to system
12-03 15:09:12.767 18125 18125 I AconfigPackage: android.view.contentprotection.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.dreams is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.graphics.surfaceflinger.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.hardware.input is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.sdk is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.input.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.tracing is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.biometrics is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.view.contentcapture.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.app.job is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.content.res is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.net.platform.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.aconfig.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.graphics.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.server.app is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.speech.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.stats is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.hardware.biometrics is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.car.feature is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.adpf is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.location.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.settingslib.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.managedprovisioning.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.app.assist.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.net is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.settingslib.widget.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.internal.camera.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.hardware.libsensor.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.internal.jank is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.providers.settings is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.multiuser is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.power.optimization is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.calllogbackup is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.media.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.graphics.libvulkan.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.app.appfunctions.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.app.smartspace.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.providers.contacts.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.shell.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.media.aaudio is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.hardware.radio is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.google.wear.services.infra.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: suspend_service.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.media.midi is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.libcore.readonly is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.settingslib.widget.selectorwithwidgetpreference.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.service.notification is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.systemui.shared is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.app.jank is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.app.wearable is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.media.audio is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.service.chooser is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.compat is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.alarm is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.apex.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.service.quickaccesswallet is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.app.usage is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.accessibility is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.app.supervision.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.utils is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.chre.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.content.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.media.codec is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.internal.os is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.nfc.nci.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.app is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.security.keystore2 is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.crashrecovery.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.tradeinmode.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.hardware.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.telecom.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.settingslib.media.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.policy is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.media.audiopolicy is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.egg.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.internal.compat.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.security is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.service.autofill is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.example.android.aconfig.demo.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.view.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.companion.virtual.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.aconfig_new_storage is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.feature.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.systemui is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.power.batterysaver is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.widget.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.media.editing.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.media.codec.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.powerstats is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.graphics.egl.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.media.audioserver is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.deviceidle is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.nfc is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.permission.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.service.voice.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.content.pm is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.power.hint is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.os is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.service.dreams is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.graphics.libgui.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.hardware.usb.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.provider is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.job is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.internal.foldables.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.internal.telephony.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.webkit is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.credentials.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.display.feature.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.notification is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.appwidget.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.frameworks.sensorservice.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.printspooler.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.window.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.adaptiveauth is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.net.wifi.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.media.tv.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.usb.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.os.vibrator is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.hardware.devicestate.feature.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.usage is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.server is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.wm.shell is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.view.inputmethod is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.graphics.hwui.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.backup is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.internal.pm.pkg.component.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.view.accessibility is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.google.wear.sdk is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: android.media.audio is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.server.am is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.media.playback.flags is mapped to system
12-03 15:09:12.768 18125 18125 I AconfigPackage: com.android.art.flags is mapped to com.android.art
12-03 15:09:12.770 18125 18125 I AconfigPackage: com.android.libcore is mapped to com.android.art
12-03 15:09:12.770 18125 18125 I AconfigPackage: com.android.media.extractor.flags is mapped to com.android.media
12-03 15:09:12.770 18125 18125 I AconfigPackage: com.android.media.mainline.flags is mapped to com.android.media
12-03 15:09:12.770 18125 18125 I AconfigPackage: com.android.wifi.flags is mapped to com.android.wifi
12-03 15:09:12.770 18125 18125 I AconfigPackage: com.android.org.conscrypt.flags is mapped to com.android.conscrypt
12-03 15:09:12.770 18125 18125 I AconfigPackage: com.android.healthfitness.flags is mapped to com.android.healthfitness
12-03 15:09:12.770 18125 18125 I AconfigPackage: com.google.android.input.twoshay.flags is mapped to vendor
12-03 15:09:12.770 18125 18125 I AconfigPackage: libgooglecamerahal.flags is mapped to vendor
12-03 15:09:12.770 18125 18125 I AconfigPackage: com.android.ipsec.flags is mapped to com.android.ipsec
12-03 15:09:12.771 18125 18125 I AconfigPackage: com.android.nfc.module.flags is mapped to com.android.nfcservices
12-03 15:09:12.771 18125 18125 I AconfigPackage: com.android.adservices.ondevicepersonalization.flags is mapped to com.android.ondevicepersonalization
12-03 15:09:12.771 18125 18125 I AconfigPackage: com.android.bluetooth.flags is mapped to com.android.bt
12-03 15:09:12.771 18125 18125 I AconfigPackage: com.android.devicelock.flags is mapped to com.android.devicelock
12-03 15:09:12.771 18125 18125 I AconfigPackage: android.os.profiling is mapped to com.android.profiling
12-03 15:09:12.771 18125 18125 I AconfigPackage: com.android.os.statsd.flags is mapped to com.android.os.statsd
12-03 15:09:12.771 18125 18125 I AconfigPackage: com.android.cellbroadcastreceiver.flags is mapped to com.android.cellbroadcast
12-03 15:09:12.772 18125 18125 I AconfigPackage: com.android.adservices.flags is mapped to com.android.adservices
12-03 15:09:12.772 18125 18125 I AconfigPackage: com.android.sdksandbox.flags is mapped to com.android.adservices
12-03 15:09:12.772 18125 18125 I AconfigPackage: com.android.uwb.flags is mapped to com.android.uwb
12-03 15:09:12.772 18125 18125 I AconfigPackage: com.android.ranging.flags is mapped to com.android.uwb
12-03 15:09:12.772 18125 18125 I AconfigPackage: android.graphics.pdf.flags is mapped to com.android.mediaprovider
12-03 15:09:12.772 18125 18125 I AconfigPackage: com.android.providers.media.flags is mapped to com.android.mediaprovider
12-03 15:09:12.772 18125 18125 I AconfigPackage: android.graphics.pdf.flags.readonly is mapped to com.android.mediaprovider
12-03 15:09:12.772 18125 18125 I AconfigPackage: com.android.net.ct.flags is mapped to com.android.tethering
12-03 15:09:12.772 18125 18125 I AconfigPackage: com.android.net.flags is mapped to com.android.tethering
12-03 15:09:12.772 18125 18125 I AconfigPackage: android.net.vcn is mapped to com.android.tethering
12-03 15:09:12.772 18125 18125 I AconfigPackage: com.android.nearby.flags is mapped to com.android.tethering
12-03 15:09:12.772 18125 18125 I AconfigPackage: android.net.http is mapped to com.android.tethering
12-03 15:09:12.772 18125 18125 I AconfigPackage: com.android.net.thread.flags is mapped to com.android.tethering
12-03 15:09:12.772 18125 18125 I AconfigPackage: com.android.system.virtualmachine.flags is mapped to com.android.virt
12-03 15:09:12.772 18125 18125 E FeatureFlagsImplExport: android.os.flagging.AconfigStorageReadException: ERROR_PACKAGE_NOT_FOUND: package android.xr cannot be found on the device
12-03 15:09:12.789 18125 18125 D UiAutomationConnection: Created on user UserHandle{0}
12-03 15:09:12.789 18125 18125 I UiAutomation: Initialized for user 0 on display 0
12-03 15:09:12.789 18125 18125 W UiAutomation: Created with deprecatead constructor, assumes DEFAULT_DISPLAY
12-03 15:09:12.794   703   735 D AccessibilityManagerService: changeCurrentUserForTestAutomationIfNeededLocked(0): ignoring because device doesn't support visible background users
12-03 15:09:12.809   703   735 I UiAutomationManager: Registering UiTestAutomationService (id=com.android.server.accessibility/UiAutomation, flags=0x0) when called by user 0
12-03 15:09:12.810   703   735 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:09:12.812   703   735 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:09:12.825   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.835 18125 18138 V UiAutomation: Init UiAutomation@cb4a0bc[id=740, displayId=0, flags=0]
12-03 15:09:12.778     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3811 buffers allocated for a total size of 515080
12-03 15:09:12.844  1494  1524 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:09:12.846  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:12.847  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:12.847  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:12.847  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:12.847  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:12.847  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:12.847  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:12.847  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:12.847  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:12.847  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:12.848  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:09:12.848  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:09:12.852   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.856   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:09:12.857   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.857   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.857   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.857   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.857   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.857   703   735 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:09:12.858   703   735 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:09:12.858   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.861  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:09:12.868  1494  1524 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:09:12.870   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.872  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:12.873  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:12.873  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:12.873  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:09:12.883   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.884   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.884   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.892  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:12.892  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:12.892  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:12.892  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:12.892  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:12.892  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:12.892  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:12.892  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:12.892  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:12.892  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:12.893  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:09:12.893  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:09:12.893  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:09:12.895  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:12.895  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:12.895  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:12.895  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:09:12.895   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.895   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.895   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.895   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.896   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.896   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.897   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.897   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.898   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.898   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.898   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.898   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.898   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.898   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.898   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.898   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.898   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.898   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.898   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.898   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.898   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.898   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.898   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.899   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.899   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.899   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.899   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.899   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.899   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.899   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.899   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.899   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.899   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:12.903   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:09:12.905   703   703 D BatterySaverPolicy: accessibility changed to true, updating policy.
12-03 15:09:12.905  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:12.906  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:12.934   968  1034 W Looper  : Slow dispatch took 31ms wmshell.main app=com.android.systemui main=false group=FOREGROUND h=android.view.ViewRootImpl$ViewRootHandler c=android.view.accessibility.AccessibilityManager$$ExternalSyntheticLambda0@ed33f32 m=0
12-03 15:09:12.954  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:13.146   703   869 E WifiScoringParams: Invalid frequency(-1), using 5G as default rssi array
12-03 15:09:13.147   703   869 V WifiConnectivityManager: schedulePeriodicScanTimer intervalMs 160000
12-03 15:09:13.149   703   875 I WifiScanningService: Registering listener= com.android.server.wifi.scanner.WifiScannerInternal$ScanListener@d0d1cd8 uid=1000 packageName=null workSource=WorkSource{1000}
12-03 15:09:13.149   703   875 I WifiScanningService: start scan: ClientInfo[uid=1000, package=null, attributionTag=null, com.android.server.wifi.scanner.WifiScannerInternal$ScanListener@d0d1cd8] package null AttributionTag null
12-03 15:09:13.149   703   875 I WifiScanningService: addSingleScanRequest: ClientInfo[uid=1000, package=null, attributionTag=null, com.android.server.wifi.scanner.WifiScannerInternal$ScanListener@d0d1cd8],WorkSource{1010}, ScanSettings {  type:HIGH ACCURACY band:24Ghz & 5Ghz (DFS incl) & 6Ghz ignoreLocationSettings:false period:0 reportEvents:3 numBssidsPerScan:0 maxScansToCache:0 rnrSetting:1 6GhzPscOnlyEnabled:true channels:[  ]  } 
12-03 15:09:13.151   703   875 D WifiScanningService: replySucceeded onSuccess
12-03 15:09:13.181   954   954 D wpa_supplicant: nl80211: Drv Event 33 (NL80211_CMD_TRIGGER_SCAN) received for wlan0
12-03 15:09:13.181   954   954 D wpa_supplicant: wlan0: nl80211: Scan trigger
12-03 15:09:13.181   954   954 D wpa_supplicant: wlan0: Event SCAN_STARTED (47) received
12-03 15:09:13.181   954   954 D wpa_supplicant: wlan0: External program started a scan
12-03 15:09:13.259   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(28)
12-03 15:09:13.431   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(1)
12-03 15:09:13.662   636 18085 D BufferPoolAccessor2.0: bufferpool2 0x74cd58e2e4f8 : 8(65536 size) total buffers - 5(40960 size) used buffers - 312/320 (recycle/alloc) - 8/636 (fetch/transfer)
12-03 15:09:13.665   703  8522 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=15945, buffered position=0, speed=1.0, updated=178462785, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:13.669   642 18086 D BufferPoolAccessor2.0: bufferpool2 0x7c1b3e021da8 : 4(4608 size) total buffers - 1(1152 size) used buffers - 315/319 (recycle/alloc) - 8/318 (fetch/transfer)
12-03 15:09:13.861   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(12)
12-03 15:09:13.902  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:13.902  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:13.910  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:14.660   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(15)
12-03 15:09:14.680   703  8522 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=16966, buffered position=0, speed=1.0, updated=178463801, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:14.920  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:14.924  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:14.924  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:15.705 17888 17893 I hohymn.app.lite: Background concurrent mark compact GC freed 1871KB AllocSpace bytes, 0(0B) LOS objects, 49% free, 1983KB/3966KB, paused 76us,7.426ms total 20.153ms
12-03 15:09:15.705   703  5917 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=17976, buffered position=0, speed=1.0, updated=178464812, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:15.944  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:15.944  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:15.944  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:15.994  1083  1298 D SatelliteController: iisInCarrierRoamingNbIotNtn: satellite is disabled
12-03 15:09:16.244   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(4)
12-03 15:09:16.690   703  9885 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=18978, buffered position=0, speed=1.0, updated=178465817, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:16.973  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:16.973  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:16.973  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:17.066   954   954 D wpa_supplicant: nl80211: Drv Event 34 (NL80211_CMD_NEW_SCAN_RESULTS) received for wlan0
12-03 15:09:17.066   954   954 D wpa_supplicant: wlan0: nl80211: New scan results available
12-03 15:09:17.066   954   954 D wpa_supplicant: nl80211: Scan probed for SSID ''
12-03 15:09:17.066   954   954 D wpa_supplicant: nl80211: Scan included frequencies: 2412 2417 2422 2427 2432 2437 2442 2447 2452 2457 2462 2467 2472 2484 5180 5200 5220 5240 5260 5280 5300 5320 5500 5520 5540 5560 5580 5600 5620 5640 5660 5680 5700 5745 5765 5785 5805 5825
12-03 15:09:17.068   703  9885 D WifiNl80211Manager: Scan result ready event
12-03 15:09:17.068   703  9885 D WifiNative: Scan result ready event
12-03 15:09:17.069   954   954 D wpa_supplicant: wlan0: Event SCAN_RESULTS (3) received
12-03 15:09:17.069   954   954 D wpa_supplicant: nl80211: Received scan results (1 BSSes)
12-03 15:09:17.069   954   954 D wpa_supplicant: wlan0: BSS: Start scan result update 1108
12-03 15:09:17.069   954   954 D wpa_supplicant: BSS: last_scan_res_used=1/32
12-03 15:09:17.069   954   954 D wpa_supplicant: wlan0: New scan results available (own=0 ext=1)
12-03 15:09:17.069   954   954 D wpa_supplicant: wlan0: Do not use results from externally requested scan operation for network selection
12-03 15:09:17.069   954   954 D wpa_supplicant: p2p-dev-wlan0: Updating scan results from sibling
12-03 15:09:17.069   954   954 D wpa_supplicant: nl80211: Received scan results (1 BSSes)
12-03 15:09:17.069   954   954 D wpa_supplicant: p2p-dev-wlan0: BSS: Start scan result update 1108
12-03 15:09:17.069   954   954 D wpa_supplicant: BSS: last_scan_res_used=1/32
12-03 15:09:17.069   954   954 D wpa_supplicant: p2p-dev-wlan0: New scan results available (own=0 ext=1)
12-03 15:09:17.069   954   954 D wpa_supplicant: p2p-dev-wlan0: Do not use results from externally requested scan operation for network selection
12-03 15:09:17.069   703   875 D WifiNl80211Manager: get 1 scan results from wificond
12-03 15:09:17.069   703   875 D WifiNative: get 1 scan results from wificond
12-03 15:09:17.070 30009 30018 I WifiScanner: onFullResults
12-03 15:09:17.070   703   875 I WifiScanningService: singleScanResults: ClientInfo[uid=1000, package=null, attributionTag=null, com.android.server.wifi.scanner.WifiScannerInternal$ScanListener@d0d1cd8],results=1
12-03 15:09:17.091   703   875 I WifiScanningService: singleScanResults listener: ClientInfo[uid=1000, package=android, attributionTag=null, com.android.server.wifi.scanner.WifiScannerInternal$ScanListener@fff05b8],results=1
12-03 15:09:17.091   703   875 I WifiScanningService: singleScanResults listener: ClientInfo[uid=1000, package=android, attributionTag=null, com.android.server.wifi.scanner.WifiScannerInternal$ScanListener@11e418e],results=1
12-03 15:09:17.091   703   869 D WifiScanRequestProxy: Scan results received
12-03 15:09:17.093   703   875 I WifiScanningService: singleScanResults listener: ClientInfo[uid=1000, package=android, attributionTag=null, com.android.server.wifi.scanner.WifiScannerInternal$ScanListener@c047619],results=1
12-03 15:09:17.093   703   875 I WifiScanningService: singleScanResults listener: ClientInfo[uid=10146, package=com.google.android.gms, attributionTag=network_location_provider, android.net.wifi.IWifiScannerListener$Stub$Proxy@3536305],results=1
12-03 15:09:17.093   703   875 I WifiScanningService: Unregistering listener= com.android.server.wifi.scanner.WifiScannerInternal$ScanListener@d0d1cd8 uid=1000 packageName=null workSource=WorkSource{1000}
12-03 15:09:17.094   703   869 D WifiScanRequestProxy: Received 1 scan results
12-03 15:09:17.097   703   869 D WifiHealthMonitor:  2G scanResult count: 1, Above2g scanResult count: 0
12-03 15:09:17.097   703   869 V WifiConfigManager: getSavedNetworkFromScanResult Found "AndroidWifi"NONE for AndroidWifi[[ESS]]
12-03 15:09:17.098   703   869 I HalDevMgr: bestIfaceCreationProposal is null, requestIface=STA, existingIface=[name=wlan0 type=STA]
12-03 15:09:17.098   703   869 V WifiConnectivityManager: Clearing blocklist for REASON_FRAMEWORK_DISCONNECT_FAST_RECONNECT
12-03 15:09:17.098   703   869 V WifiConnectivityManager: AllSingleScanListener onResults: start network selection
12-03 15:09:17.098   703   869 V WifiConfigManager: getSavedNetworkFromScanResult Found "AndroidWifi"NONE for AndroidWifi[[ESS]]
12-03 15:09:17.106   703  9885 I WifiService: getScanResults uid=10186
12-03 15:09:17.107   703   869 V WifiConfigManager: Clear network candidate scan result for 0
12-03 15:09:17.108   703   869 D WifiNetworkSelector: Disabled configured networks:
12-03 15:09:17.108   703   869 D WifiNetworkSelector:   "AndroidWifi":0 reason=NETWORK_SELECTION_DISABLED_NO_INTERNET_PERMANENT, count=1; 
12-03 15:09:17.108   703   869 D WifiNetworkSelector: 
12-03 15:09:17.108   703   869 D WifiNetworkSelector: About to run SavedNetworkNominator :
12-03 15:09:17.108   703   869 V WifiConfigManager: getSavedNetworkFromScanResult Found "AndroidWifi"NONE for AndroidWifi[[ESS]]
12-03 15:09:17.108   703   869 D WifiNetworkSelector: About to run NetworkSuggestionNominator :
12-03 15:09:17.109   703  8522 I WifiService: getScanResults uid=10186
12-03 15:09:17.109   703   869 V WifiLastResortWatchdog: updateAvailableNetworks: size = 0
12-03 15:09:17.109   703   869 V WifiLastResortWatchdog: mWatchdogFeatureEnabled: true
12-03 15:09:17.109   703   869 V WifiLastResortWatchdog: mWatchdogAllowedToTrigger: true
12-03 15:09:17.109   703   869 V WifiLastResortWatchdog: mRecentAvailableNetworks: 0
12-03 15:09:17.109   703   869 V WifiLastResortWatchdog: mSsidFailureCount:
12-03 15:09:17.109   703   869 V WifiConnectivityManager: AllSingleScanListener:  No candidates
12-03 15:09:17.109   703   869 V WifiConfigManager: getSavedNetworkFromScanResult Found "AndroidWifi"NONE for AndroidWifi[[ESS]]
12-03 15:09:17.181   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(4)
12-03 15:09:17.756   703  5917 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=20003, buffered position=0, speed=1.0, updated=178466844, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:17.921   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(1)
12-03 15:09:18.001  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:18.003  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:18.003 18145 18145 W dumpsys : Thread Pool max thread count is 0. Cannot cache binder as linkToDeath cannot be implemented. serviceName: media_session
12-03 15:09:18.003  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:18.107 18148 18148 W dumpsys : Thread Pool max thread count is 0. Cannot cache binder as linkToDeath cannot be implemented. serviceName: media.audio_flinger
12-03 15:09:18.352 18151 18151 D AndroidRuntime: >>>>>> START com.android.internal.os.RuntimeInit uid 0 <<<<<<
12-03 15:09:18.361 18151 18151 I AndroidRuntime: Using default boot image
12-03 15:09:18.361 18151 18151 I AndroidRuntime: Leaving lock profiling enabled
12-03 15:09:18.369 18151 18151 I app_process: Core platform API reporting enabled, enforcing=false
12-03 15:09:18.369 18151 18151 I app_process: Using CollectorTypeCMC GC.
12-03 15:09:18.480 18151 18151 D nativeloader: InitDefaultPublicLibraries for_preload=1: libandroid.so:libaaudio.so:libamidi.so:libbinder_ndk.so:libc.so:libcamera2ndk.so:libdl.so:libEGL.so:libGLESv1_CM.so:libGLESv2.so:libGLESv3.so:libicu.so:libicui18n.so:libicuuc.so:libjnigraphics.so:liblog.so:libmediandk.so:libm.so:libnativehelper.so:libnativewindow.so:libOpenMAXAL.so:libOpenSLES.so:libRS.so:libstdc++.so:libsync.so:libvulkan.so:libwebviewchromium_plat_support.so:libz.so
12-03 15:09:18.511 18151 18151 D nativeloader: Load libicu_jni.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:09:18.513 18151 18151 D app_process: u_setTimeZoneFilesDirectory("/apex/com.android.tzdata/etc/tz/versioned/9/icu") succeeded. 
12-03 15:09:18.513 18151 18151 D app_process: I18n APEX ICU file found: /apex/com.android.i18n/etc/icu/icudt76l.dat
12-03 15:09:18.513 18151 18151 D nativeloader: Load libjavacore.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:09:18.514 18151 18151 D nativeloader: Load libopenjdk.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:09:18.516 18151 18151 W app_process: Unexpected CPU variant for x86: x86_64.
12-03 15:09:18.516 18151 18151 W app_process: Known variants: atom, sandybridge, silvermont, goldmont, goldmont-plus, goldmont-without-sha-xsaves, tremont, kabylake, alderlake, default
12-03 15:09:18.520 18151 18151 W app_process: ClassLoaderContext shared library size mismatch. Expected=2, found=0 (PCL[]{PCL[/system/framework/android.test.base.jar*2789897741]#PCL[/system/framework/android.test.mock.jar*3361312393]} | PCL[])
12-03 15:09:18.523 18151 18151 W app_process: ClassLoaderContext classpath size mismatch. expected=0, found=1 (PCL[]{PCL[/system/framework/android.test.runner.jar*895143020]#PCL[/system/framework/android.test.base.jar*2789897741]} | PCL[/system/framework/android.test.runner.jar*895143020])
12-03 15:09:18.563 18151 18151 D nativeloader: Load libframework-connectivity-tiramisu-jni.so using APEX ns com_android_tethering for caller /apex/com.android.tethering/javalib/framework-connectivity-t.jar: ok
12-03 15:09:18.565 18151 18151 D AndroidRuntime: Calling main entry com.android.commands.uiautomator.Launcher
12-03 15:09:18.569 18151 18151 I AconfigPackage: android.media.swcodec.flags is mapped to com.android.media.swcodec
12-03 15:09:18.570 18151 18151 I AconfigPackage: com.google.android.settings.simplemode.flags is mapped to system_ext
12-03 15:09:18.570 18151 18151 I AconfigPackage: com.google.android.systemui is mapped to system_ext
12-03 15:09:18.570 18151 18151 I AconfigPackage: com.google.android.apps.nexuslauncher is mapped to system_ext
12-03 15:09:18.570 18151 18151 I AconfigPackage: com.android.settings.accessibility is mapped to system_ext
12-03 15:09:18.570 18151 18151 I AconfigPackage: com.android.settings.flags is mapped to system_ext
12-03 15:09:18.570 18151 18151 I AconfigPackage: com.google.android.apps.miphone.aiai.matchmaker.overview.ui is mapped to system_ext
12-03 15:09:18.570 18151 18151 I AconfigPackage: com.google.android.settings.flags is mapped to system_ext
12-03 15:09:18.570 18151 18151 I AconfigPackage: com.android.launcher3 is mapped to system_ext
12-03 15:09:18.570 18151 18151 I AconfigPackage: com.android.wallpaper is mapped to system_ext
12-03 15:09:18.570 18151 18151 I AconfigPackage: com.android.settings.media_drm is mapped to system_ext
12-03 15:09:18.570 18151 18151 I AconfigPackage: com.android.systemui.accessibility.accessibilitymenu is mapped to system_ext
12-03 15:09:18.570 18151 18151 I AconfigPackage: com.android.settings.keyboard is mapped to system_ext
12-03 15:09:18.570 18151 18151 I AconfigPackage: com.android.server.policy.feature.flags is mapped to system_ext
12-03 15:09:18.570 18151 18151 I AconfigPackage: com.android.settings.factory_reset is mapped to system_ext
12-03 15:09:18.570 18151 18151 I AconfigPackage: com.google.android.haptics.flags is mapped to system_ext
12-03 15:09:18.570 18151 18151 I AconfigPackage: com.android.permission.flags is mapped to com.android.permission
12-03 15:09:18.570 18151 18151 I AconfigPackage: com.android.icu is mapped to com.android.i18n
12-03 15:09:18.570 18151 18151 I AconfigPackage: com.android.appsearch.flags is mapped to com.android.appsearch
12-03 15:09:18.570 18151 18151 I AconfigPackage: android.uprobestats.mainline.flags is mapped to com.android.uprobestats
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.provider.flags is mapped to com.android.configinfrastructure
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.deviceconfig is mapped to com.android.configinfrastructure
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.nfc.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.app.admin.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.database.sqlite is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.providers.calendar is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.power.feature.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.media.performance.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.app.contextualsearch.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.app.ondeviceintelligence.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.media.projection.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.companion is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.service.controls.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.text.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.providers.contactkeys.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.intentresolver is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.companion.virtualdevice.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.uprobestats.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.net.thread.platform.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.view.contentprotection.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.dreams is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.graphics.surfaceflinger.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.hardware.input is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.sdk is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.input.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.tracing is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.biometrics is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.view.contentcapture.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.app.job is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.content.res is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.net.platform.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.aconfig.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.graphics.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.server.app is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.speech.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.stats is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.hardware.biometrics is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.car.feature is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.adpf is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.location.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.settingslib.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.managedprovisioning.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.app.assist.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.net is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.settingslib.widget.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.internal.camera.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.hardware.libsensor.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.internal.jank is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.providers.settings is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.multiuser is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.power.optimization is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.calllogbackup is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.media.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.graphics.libvulkan.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.app.appfunctions.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.app.smartspace.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.providers.contacts.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.shell.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.media.aaudio is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.hardware.radio is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.google.wear.services.infra.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: suspend_service.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.media.midi is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.libcore.readonly is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.settingslib.widget.selectorwithwidgetpreference.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.service.notification is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.systemui.shared is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.app.jank is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.app.wearable is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.media.audio is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.service.chooser is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.compat is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.alarm is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.apex.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.service.quickaccesswallet is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.app.usage is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.accessibility is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.app.supervision.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.utils is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.chre.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.content.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.media.codec is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.internal.os is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.nfc.nci.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.app is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.security.keystore2 is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.crashrecovery.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.tradeinmode.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.hardware.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.telecom.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.settingslib.media.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.policy is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.media.audiopolicy is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.egg.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.internal.compat.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.security is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.service.autofill is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.example.android.aconfig.demo.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.view.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.companion.virtual.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.aconfig_new_storage is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.feature.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.systemui is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.power.batterysaver is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.widget.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.media.editing.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.media.codec.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.powerstats is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.graphics.egl.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.media.audioserver is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.deviceidle is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.nfc is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.permission.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.service.voice.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.content.pm is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.power.hint is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.os is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.service.dreams is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.graphics.libgui.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.hardware.usb.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.provider is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.job is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.internal.foldables.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.internal.telephony.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.webkit is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.credentials.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.display.feature.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.notification is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.appwidget.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.frameworks.sensorservice.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.printspooler.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.window.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.adaptiveauth is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.net.wifi.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.media.tv.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.usb.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.os.vibrator is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.hardware.devicestate.feature.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.usage is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.server is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.wm.shell is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.view.inputmethod is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.graphics.hwui.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.backup is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.internal.pm.pkg.component.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.view.accessibility is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.google.wear.sdk is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: android.media.audio is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.server.am is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.media.playback.flags is mapped to system
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.art.flags is mapped to com.android.art
12-03 15:09:18.571 18151 18151 I AconfigPackage: com.android.libcore is mapped to com.android.art
12-03 15:09:18.572 18151 18151 I AconfigPackage: com.android.media.extractor.flags is mapped to com.android.media
12-03 15:09:18.572 18151 18151 I AconfigPackage: com.android.media.mainline.flags is mapped to com.android.media
12-03 15:09:18.572 18151 18151 I AconfigPackage: com.android.wifi.flags is mapped to com.android.wifi
12-03 15:09:18.572 18151 18151 I AconfigPackage: com.android.org.conscrypt.flags is mapped to com.android.conscrypt
12-03 15:09:18.572 18151 18151 I AconfigPackage: com.android.healthfitness.flags is mapped to com.android.healthfitness
12-03 15:09:18.572 18151 18151 I AconfigPackage: com.google.android.input.twoshay.flags is mapped to vendor
12-03 15:09:18.572 18151 18151 I AconfigPackage: libgooglecamerahal.flags is mapped to vendor
12-03 15:09:18.572 18151 18151 I AconfigPackage: com.android.ipsec.flags is mapped to com.android.ipsec
12-03 15:09:18.572 18151 18151 I AconfigPackage: com.android.nfc.module.flags is mapped to com.android.nfcservices
12-03 15:09:18.572 18151 18151 I AconfigPackage: com.android.adservices.ondevicepersonalization.flags is mapped to com.android.ondevicepersonalization
12-03 15:09:18.572 18151 18151 I AconfigPackage: com.android.bluetooth.flags is mapped to com.android.bt
12-03 15:09:18.572 18151 18151 I AconfigPackage: com.android.devicelock.flags is mapped to com.android.devicelock
12-03 15:09:18.572 18151 18151 I AconfigPackage: android.os.profiling is mapped to com.android.profiling
12-03 15:09:18.572 18151 18151 I AconfigPackage: com.android.os.statsd.flags is mapped to com.android.os.statsd
12-03 15:09:18.572 18151 18151 I AconfigPackage: com.android.cellbroadcastreceiver.flags is mapped to com.android.cellbroadcast
12-03 15:09:18.572 18151 18151 I AconfigPackage: com.android.adservices.flags is mapped to com.android.adservices
12-03 15:09:18.572 18151 18151 I AconfigPackage: com.android.sdksandbox.flags is mapped to com.android.adservices
12-03 15:09:18.572 18151 18151 I AconfigPackage: com.android.uwb.flags is mapped to com.android.uwb
12-03 15:09:18.572 18151 18151 I AconfigPackage: com.android.ranging.flags is mapped to com.android.uwb
12-03 15:09:18.572 18151 18151 I AconfigPackage: android.graphics.pdf.flags is mapped to com.android.mediaprovider
12-03 15:09:18.572 18151 18151 I AconfigPackage: com.android.providers.media.flags is mapped to com.android.mediaprovider
12-03 15:09:18.572 18151 18151 I AconfigPackage: android.graphics.pdf.flags.readonly is mapped to com.android.mediaprovider
12-03 15:09:18.573 18151 18151 I AconfigPackage: com.android.net.ct.flags is mapped to com.android.tethering
12-03 15:09:18.573 18151 18151 I AconfigPackage: com.android.net.flags is mapped to com.android.tethering
12-03 15:09:18.573 18151 18151 I AconfigPackage: android.net.vcn is mapped to com.android.tethering
12-03 15:09:18.573 18151 18151 I AconfigPackage: com.android.nearby.flags is mapped to com.android.tethering
12-03 15:09:18.573 18151 18151 I AconfigPackage: android.net.http is mapped to com.android.tethering
12-03 15:09:18.573 18151 18151 I AconfigPackage: com.android.net.thread.flags is mapped to com.android.tethering
12-03 15:09:18.573 18151 18151 I AconfigPackage: com.android.system.virtualmachine.flags is mapped to com.android.virt
12-03 15:09:18.573 18151 18151 E FeatureFlagsImplExport: android.os.flagging.AconfigStorageReadException: ERROR_PACKAGE_NOT_FOUND: package android.xr cannot be found on the device
12-03 15:09:18.577 18151 18151 D UiAutomationConnection: Created on user UserHandle{0}
12-03 15:09:18.577 18151 18151 I UiAutomation: Initialized for user 0 on display 0
12-03 15:09:18.577 18151 18151 W UiAutomation: Created with deprecatead constructor, assumes DEFAULT_DISPLAY
12-03 15:09:18.579   703  5917 D AccessibilityManagerService: changeCurrentUserForTestAutomationIfNeededLocked(0): ignoring because device doesn't support visible background users
12-03 15:09:18.580   703  5917 I UiAutomationManager: Registering UiTestAutomationService (id=com.android.server.accessibility/UiAutomation, flags=0x0) when called by user 0
12-03 15:09:18.580 18151 18161 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:09:18.581 18151 18160 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:09:18.584 18151 18151 D AndroidRuntime: Shutting down VM
--------- beginning of crash
12-03 15:09:18.586 18151 18151 E AndroidRuntime: FATAL EXCEPTION: main
12-03 15:09:18.586 18151 18151 E AndroidRuntime: PID: 18151
12-03 15:09:18.586 18151 18151 E AndroidRuntime: java.lang.IllegalStateException: UiAutomationService android.accessibilityservice.IAccessibilityServiceClient$Stub$Proxy@d1636eealready registered!
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.os.Parcel.createExceptionOrNull(Parcel.java:3348)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.os.Parcel.createException(Parcel.java:3324)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.os.Parcel.readException(Parcel.java:3307)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.os.Parcel.readException(Parcel.java:3249)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.view.accessibility.IAccessibilityManager$Stub$Proxy.registerUiTestAutomationService(IAccessibilityManager.java:1154)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.app.UiAutomationConnection.registerUiTestAutomationServiceLocked(UiAutomationConnection.java:688)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.app.UiAutomationConnection.connect(UiAutomationConnection.java:117)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.app.UiAutomation.connectWithTimeout(UiAutomation.java:386)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.app.UiAutomation.connect(UiAutomation.java:331)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at com.android.uiautomator.core.UiAutomationShellWrapper.connect(UiAutomationShellWrapper.java:36)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at com.android.commands.uiautomator.DumpCommand.run(DumpCommand.java:78)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at com.android.commands.uiautomator.Launcher.main(Launcher.java:83)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at com.android.internal.os.RuntimeInit.nativeFinishInit(Native Method)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at com.android.internal.os.RuntimeInit.main(RuntimeInit.java:371)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: Caused by: android.os.RemoteException: Remote stack trace:
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at com.android.server.accessibility.UiAutomationManager.registerUiTestAutomationServiceLocked(UiAutomationManager.java:109)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at com.android.server.accessibility.AccessibilityManagerService.registerUiTestAutomationService(AccessibilityManagerService.java:1643)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.view.accessibility.IAccessibilityManager$Stub.onTransact(IAccessibilityManager.java:571)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.os.Binder.execTransactInternal(Binder.java:1421)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.os.Binder.execTransact(Binder.java:1365)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 
12-03 15:09:18.586 18151 18151 E IPCThreadState: Failed to get extended error: Bad file descriptor
12-03 15:09:18.586 18151 18151 E AndroidRuntime: Couldn't report crash. Here's the crash:
12-03 15:09:18.586 18151 18151 E AndroidRuntime: java.lang.IllegalStateException: UiAutomationService android.accessibilityservice.IAccessibilityServiceClient$Stub$Proxy@d1636eealready registered!
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.os.Parcel.createExceptionOrNull(Parcel.java:3348)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.os.Parcel.createException(Parcel.java:3324)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.os.Parcel.readException(Parcel.java:3307)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.os.Parcel.readException(Parcel.java:3249)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.view.accessibility.IAccessibilityManager$Stub$Proxy.registerUiTestAutomationService(IAccessibilityManager.java:1154)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.app.UiAutomationConnection.registerUiTestAutomationServiceLocked(UiAutomationConnection.java:688)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.app.UiAutomationConnection.connect(UiAutomationConnection.java:117)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.app.UiAutomation.connectWithTimeout(UiAutomation.java:386)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.app.UiAutomation.connect(UiAutomation.java:331)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at com.android.uiautomator.core.UiAutomationShellWrapper.connect(UiAutomationShellWrapper.java:36)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at com.android.commands.uiautomator.DumpCommand.run(DumpCommand.java:78)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at com.android.commands.uiautomator.Launcher.main(Launcher.java:83)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at com.android.internal.os.RuntimeInit.nativeFinishInit(Native Method)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at com.android.internal.os.RuntimeInit.main(RuntimeInit.java:371)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: Caused by: android.os.RemoteException: Remote stack trace:
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at com.android.server.accessibility.UiAutomationManager.registerUiTestAutomationServiceLocked(UiAutomationManager.java:109)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at com.android.server.accessibility.AccessibilityManagerService.registerUiTestAutomationService(AccessibilityManagerService.java:1643)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.view.accessibility.IAccessibilityManager$Stub.onTransact(IAccessibilityManager.java:571)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.os.Binder.execTransactInternal(Binder.java:1421)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.os.Binder.execTransact(Binder.java:1365)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 
12-03 15:09:18.586 18151 18151 E AndroidRuntime: Error reporting crash. Here's the error:
12-03 15:09:18.586 18151 18151 E AndroidRuntime: java.lang.RuntimeException: Bad file descriptor
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.os.BinderProxy.transactNative(Native Method)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.os.BinderProxy.transact(BinderProxy.java:592)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at android.app.IActivityManager$Stub$Proxy.handleApplicationCrash(IActivityManager.java:6016)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at com.android.internal.os.RuntimeInit$KillApplicationHandler.uncaughtException(RuntimeInit.java:170)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at java.lang.ThreadGroup.uncaughtException(ThreadGroup.java:1071)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at java.lang.ThreadGroup.uncaughtException(ThreadGroup.java:1066)
12-03 15:09:18.586 18151 18151 E AndroidRuntime: 	at java.lang.Thread.dispatchUncaughtException(Thread.java:2442)
12-03 15:09:18.586 18151 18151 I Process : Sending signal. PID: 18151 SIG: 9
12-03 15:09:18.696   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(1)
12-03 15:09:18.742   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(20)
12-03 15:09:18.744   703  5917 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=21028, buffered position=0, speed=1.0, updated=178467863, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:18.982  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:18.988  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:18.993  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:19.114   636 18085 D BufferPoolAccessor2.0: bufferpool2 0x74cd58e2e4f8 : 8(65536 size) total buffers - 5(40960 size) used buffers - 417/425 (recycle/alloc) - 8/846 (fetch/transfer)
12-03 15:09:19.115   642 18086 D BufferPoolAccessor2.0: bufferpool2 0x7c1b3e021da8 : 4(4608 size) total buffers - 1(1152 size) used buffers - 420/424 (recycle/alloc) - 10/423 (fetch/transfer)
12-03 15:09:19.198   703   730 I system_server: Background concurrent mark compact GC freed 22MB AllocSpace bytes, 57(1216KB) LOS objects, 43% free, 31MB/55MB, paused 889us,3.638ms total 234.972ms
12-03 15:09:19.436  1522  1795 I bbax    : (REDACTED) getHotwordActive::active query: %s, watch: %s, devices connected: %s
12-03 15:09:19.757   703  8522 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=22048, buffered position=0, speed=1.0, updated=178468883, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:19.986  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:19.986  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:19.987  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:20.510   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:20.778   703  3940 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=23067, buffered position=0, speed=1.0, updated=178469900, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:20.843   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(1)
12-03 15:09:21.043  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:21.054  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:21.055  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:21.094   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(6)
12-03 15:09:21.296   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(2)
12-03 15:09:21.550   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(1)
12-03 15:09:21.790   703  8522 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=24066, buffered position=0, speed=1.0, updated=178470909, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:22.010  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:22.011  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:22.011  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:22.802   703   811 W CpuMonitorService: Current CPU frequency (4051179) is greater than maximum CPU frequency (2) for policy ID (0). Skipping CPU frequency policy
12-03 15:09:22.804   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(15)
12-03 15:09:22.807   703   811 W CpuMonitorService: Current CPU frequency (4132990) is greater than maximum CPU frequency (2) for policy ID (1). Skipping CPU frequency policy
12-03 15:09:22.807   703   811 W CpuMonitorService: Current CPU frequency (3599623) is greater than maximum CPU frequency (2) for policy ID (2). Skipping CPU frequency policy
12-03 15:09:22.807   703   811 W CpuMonitorService: Current CPU frequency (3671775) is greater than maximum CPU frequency (2) for policy ID (3). Skipping CPU frequency policy
12-03 15:09:22.807   703  5917 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=25085, buffered position=0, speed=1.0, updated=178471928, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:22.852   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(1)
12-03 15:09:22.852   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.863   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.910   703  9885 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:09:22.920   703  9885 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:09:22.920   703  9885 D AccessibilityManagerService: restoreCurrentUserForTestAutomationIfNeededLocked(): ignoring because device doesn't support visible background users
12-03 15:09:22.924  1494  1542 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:09:22.925  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:22.925  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:22.925  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:22.925  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:22.925  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:22.925  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:22.925  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:22.925  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:22.925  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:22.925  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:22.926  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:09:22.926  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:09:22.926   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:09:22.926  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:09:22.926  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:22.926  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:22.926  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:22.926  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:09:22.926 18125 18125 D AndroidRuntime: Shutting down VM
12-03 15:09:22.927   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.927 18125 18137 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:09:22.928 18125 18135 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:09:22.929 18125 18139 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:09:22.872     0     0 W debug_low_async_space_locked: 14 callbacks suppressed
12-03 15:09:22.872     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3816 buffers allocated for a total size of 515760
12-03 15:09:22.970   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.972   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.972   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.972   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.972   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.972   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.973   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.915     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3500 buffers allocated for a total size of 475328
12-03 15:09:22.918     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3226 buffers allocated for a total size of 436576
12-03 15:09:22.980   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.980   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.988   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.990   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.990   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.990   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.990   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.990   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.990   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.991   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.926     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3817 buffers allocated for a total size of 515896
12-03 15:09:22.933     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3501 buffers allocated for a total size of 475464
12-03 15:09:22.935     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3227 buffers allocated for a total size of 436712
12-03 15:09:23.014   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.959     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3818 buffers allocated for a total size of 516032
12-03 15:09:23.029   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:23.035   968  1034 W Looper  : Slow dispatch took 44ms wmshell.main app=com.android.systemui main=false group=FOREGROUND h=android.view.ViewRootImpl$ViewRootHandler c=android.view.accessibility.AccessibilityManager$$ExternalSyntheticLambda0@bbacb71 m=0
12-03 15:09:22.975     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3502 buffers allocated for a total size of 475600
12-03 15:09:23.038   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:23.039   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:23.040   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:23.040   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:23.040   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:23.045   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:22.992     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3228 buffers allocated for a total size of 436848
12-03 15:09:23.054   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:23.055   703   703 D BatterySaverPolicy: accessibility changed to false, updating policy.
12-03 15:09:23.076  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:23.079  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:23.079  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:23.808   703  3940 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=26097, buffered position=0, speed=1.0, updated=178472931, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:24.025  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:24.034  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:24.038  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:24.577   636 18085 D BufferPoolAccessor2.0: bufferpool2 0x74cd58e2e4f8 : 8(65536 size) total buffers - 5(40960 size) used buffers - 521/529 (recycle/alloc) - 8/1054 (fetch/transfer)
12-03 15:09:24.579   642 18086 D BufferPoolAccessor2.0: bufferpool2 0x7c1b3e021da8 : 4(4608 size) total buffers - 1(1152 size) used buffers - 524/528 (recycle/alloc) - 11/527 (fetch/transfer)
12-03 15:09:24.632   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(11)
12-03 15:09:24.826   703  3940 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=27111, buffered position=0, speed=1.0, updated=178473947, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:24.837 18174 18174 D AndroidRuntime: >>>>>> START com.android.internal.os.RuntimeInit uid 0 <<<<<<
12-03 15:09:24.847 18174 18174 I AndroidRuntime: Using default boot image
12-03 15:09:24.853 18174 18174 I AndroidRuntime: Leaving lock profiling enabled
12-03 15:09:24.864 18174 18174 I app_process: Core platform API reporting enabled, enforcing=false
12-03 15:09:24.865 18174 18174 I app_process: Using CollectorTypeCMC GC.
12-03 15:09:24.968 18174 18174 D nativeloader: InitDefaultPublicLibraries for_preload=1: libandroid.so:libaaudio.so:libamidi.so:libbinder_ndk.so:libc.so:libcamera2ndk.so:libdl.so:libEGL.so:libGLESv1_CM.so:libGLESv2.so:libGLESv3.so:libicu.so:libicui18n.so:libicuuc.so:libjnigraphics.so:liblog.so:libmediandk.so:libm.so:libnativehelper.so:libnativewindow.so:libOpenMAXAL.so:libOpenSLES.so:libRS.so:libstdc++.so:libsync.so:libvulkan.so:libwebviewchromium_plat_support.so:libz.so
12-03 15:09:24.989 18174 18174 D nativeloader: Load libicu_jni.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:09:24.989 18174 18174 D app_process: u_setTimeZoneFilesDirectory("/apex/com.android.tzdata/etc/tz/versioned/9/icu") succeeded. 
12-03 15:09:24.989 18174 18174 D app_process: I18n APEX ICU file found: /apex/com.android.i18n/etc/icu/icudt76l.dat
12-03 15:09:24.991 18174 18174 D nativeloader: Load libjavacore.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:09:24.991 18174 18174 D nativeloader: Load libopenjdk.so using APEX ns com_android_art for caller /apex/com.android.art/javalib/core-oj.jar: ok
12-03 15:09:24.993 18174 18174 W app_process: Unexpected CPU variant for x86: x86_64.
12-03 15:09:24.993 18174 18174 W app_process: Known variants: atom, sandybridge, silvermont, goldmont, goldmont-plus, goldmont-without-sha-xsaves, tremont, kabylake, alderlake, default
12-03 15:09:24.994 18174 18174 W app_process: ClassLoaderContext shared library size mismatch. Expected=2, found=0 (PCL[]{PCL[/system/framework/android.test.base.jar*2789897741]#PCL[/system/framework/android.test.mock.jar*3361312393]} | PCL[])
12-03 15:09:24.996 18174 18174 W app_process: ClassLoaderContext classpath size mismatch. expected=0, found=1 (PCL[]{PCL[/system/framework/android.test.runner.jar*895143020]#PCL[/system/framework/android.test.base.jar*2789897741]} | PCL[/system/framework/android.test.runner.jar*895143020])
12-03 15:09:25.020 18174 18174 D nativeloader: Load libframework-connectivity-tiramisu-jni.so using APEX ns com_android_tethering for caller /apex/com.android.tethering/javalib/framework-connectivity-t.jar: ok
12-03 15:09:25.021 18174 18174 D AndroidRuntime: Calling main entry com.android.commands.uiautomator.Launcher
12-03 15:09:25.025 18174 18174 I AconfigPackage: android.media.swcodec.flags is mapped to com.android.media.swcodec
12-03 15:09:25.025 18174 18174 I AconfigPackage: com.google.android.settings.simplemode.flags is mapped to system_ext
12-03 15:09:25.025 18174 18174 I AconfigPackage: com.google.android.systemui is mapped to system_ext
12-03 15:09:25.025 18174 18174 I AconfigPackage: com.google.android.apps.nexuslauncher is mapped to system_ext
12-03 15:09:25.025 18174 18174 I AconfigPackage: com.android.settings.accessibility is mapped to system_ext
12-03 15:09:25.025 18174 18174 I AconfigPackage: com.android.settings.flags is mapped to system_ext
12-03 15:09:25.025 18174 18174 I AconfigPackage: com.google.android.apps.miphone.aiai.matchmaker.overview.ui is mapped to system_ext
12-03 15:09:25.025 18174 18174 I AconfigPackage: com.google.android.settings.flags is mapped to system_ext
12-03 15:09:25.025 18174 18174 I AconfigPackage: com.android.launcher3 is mapped to system_ext
12-03 15:09:25.025 18174 18174 I AconfigPackage: com.android.wallpaper is mapped to system_ext
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.settings.media_drm is mapped to system_ext
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.systemui.accessibility.accessibilitymenu is mapped to system_ext
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.settings.keyboard is mapped to system_ext
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.server.policy.feature.flags is mapped to system_ext
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.settings.factory_reset is mapped to system_ext
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.google.android.haptics.flags is mapped to system_ext
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.permission.flags is mapped to com.android.permission
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.icu is mapped to com.android.i18n
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.appsearch.flags is mapped to com.android.appsearch
12-03 15:09:25.026 18174 18174 I AconfigPackage: android.uprobestats.mainline.flags is mapped to com.android.uprobestats
12-03 15:09:25.026 18174 18174 I AconfigPackage: android.provider.flags is mapped to com.android.configinfrastructure
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.server.deviceconfig is mapped to com.android.configinfrastructure
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.nfc.flags is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: android.app.admin.flags is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: android.database.sqlite is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.providers.calendar is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.server.power.feature.flags is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.media.performance.flags is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: android.app.contextualsearch.flags is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: android.app.ondeviceintelligence.flags is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.media.projection.flags is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: android.companion is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: android.service.controls.flags is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.text.flags is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.providers.contactkeys.flags is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.intentresolver is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: android.companion.virtualdevice.flags is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: android.uprobestats.flags is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.net.thread.platform.flags is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: android.view.contentprotection.flags is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.server.dreams is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.graphics.surfaceflinger.flags is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.hardware.input is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: android.sdk is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.input.flags is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: android.tracing is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.server.biometrics is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: android.view.contentcapture.flags is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: android.app.job is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: android.content.res is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: android.net.platform.flags is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.aconfig.flags is mapped to system
12-03 15:09:25.026 18174 18174 I AconfigPackage: com.android.graphics.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.server.app is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.speech.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.stats is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.hardware.biometrics is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.car.feature is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.adpf is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.location.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.settingslib.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.managedprovisioning.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.app.assist.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.net is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.settingslib.widget.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.internal.camera.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.hardware.libsensor.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.internal.jank is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.providers.settings is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.multiuser is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.power.optimization is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.calllogbackup is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.media.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.graphics.libvulkan.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.app.appfunctions.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.app.smartspace.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.providers.contacts.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.shell.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.media.aaudio is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.hardware.radio is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.google.wear.services.infra.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: suspend_service.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.media.midi is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.libcore.readonly is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.settingslib.widget.selectorwithwidgetpreference.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.service.notification is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.systemui.shared is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.app.jank is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.app.wearable is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.media.audio is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.service.chooser is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.compat is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.alarm is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.apex.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.service.quickaccesswallet is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.app.usage is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.accessibility is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.app.supervision.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.utils is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.chre.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.content.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.media.codec is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.internal.os is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.nfc.nci.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.app is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.security.keystore2 is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.crashrecovery.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.tradeinmode.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.hardware.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.telecom.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.settingslib.media.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.policy is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.media.audiopolicy is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.egg.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.internal.compat.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.security is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.service.autofill is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.example.android.aconfig.demo.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.view.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.companion.virtual.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.aconfig_new_storage is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.feature.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.systemui is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.power.batterysaver is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.widget.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.media.editing.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.media.codec.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.powerstats is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.graphics.egl.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.media.audioserver is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.deviceidle is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.nfc is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.permission.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.service.voice.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.content.pm is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.power.hint is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.os is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.service.dreams is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.graphics.libgui.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.hardware.usb.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.provider is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.job is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.internal.foldables.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.internal.telephony.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.webkit is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.credentials.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.display.feature.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.notification is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.appwidget.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.frameworks.sensorservice.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.printspooler.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.window.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.adaptiveauth is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.net.wifi.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.media.tv.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.usb.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.os.vibrator is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.hardware.devicestate.feature.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.usage is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.server is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.wm.shell is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.view.inputmethod is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.graphics.hwui.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.backup is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.internal.pm.pkg.component.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.view.accessibility is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.google.wear.sdk is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: android.media.audio is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.server.am is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.media.playback.flags is mapped to system
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.art.flags is mapped to com.android.art
12-03 15:09:25.028 18174 18174 I AconfigPackage: com.android.libcore is mapped to com.android.art
12-03 15:09:25.029 18174 18174 I AconfigPackage: com.android.media.extractor.flags is mapped to com.android.media
12-03 15:09:25.029 18174 18174 I AconfigPackage: com.android.media.mainline.flags is mapped to com.android.media
12-03 15:09:25.029 18174 18174 I AconfigPackage: com.android.wifi.flags is mapped to com.android.wifi
12-03 15:09:25.029 18174 18174 I AconfigPackage: com.android.org.conscrypt.flags is mapped to com.android.conscrypt
12-03 15:09:25.029 18174 18174 I AconfigPackage: com.android.healthfitness.flags is mapped to com.android.healthfitness
12-03 15:09:25.029 18174 18174 I AconfigPackage: com.google.android.input.twoshay.flags is mapped to vendor
12-03 15:09:25.029 18174 18174 I AconfigPackage: libgooglecamerahal.flags is mapped to vendor
12-03 15:09:25.029 18174 18174 I AconfigPackage: com.android.ipsec.flags is mapped to com.android.ipsec
12-03 15:09:25.029 18174 18174 I AconfigPackage: com.android.nfc.module.flags is mapped to com.android.nfcservices
12-03 15:09:25.029 18174 18174 I AconfigPackage: com.android.adservices.ondevicepersonalization.flags is mapped to com.android.ondevicepersonalization
12-03 15:09:25.030 18174 18174 I AconfigPackage: com.android.bluetooth.flags is mapped to com.android.bt
12-03 15:09:25.030 18174 18174 I AconfigPackage: com.android.devicelock.flags is mapped to com.android.devicelock
12-03 15:09:25.030 18174 18174 I AconfigPackage: android.os.profiling is mapped to com.android.profiling
12-03 15:09:25.030 18174 18174 I AconfigPackage: com.android.os.statsd.flags is mapped to com.android.os.statsd
12-03 15:09:25.030 18174 18174 I AconfigPackage: com.android.cellbroadcastreceiver.flags is mapped to com.android.cellbroadcast
12-03 15:09:25.030 18174 18174 I AconfigPackage: com.android.adservices.flags is mapped to com.android.adservices
12-03 15:09:25.030 18174 18174 I AconfigPackage: com.android.sdksandbox.flags is mapped to com.android.adservices
12-03 15:09:25.030 18174 18174 I AconfigPackage: com.android.uwb.flags is mapped to com.android.uwb
12-03 15:09:25.030 18174 18174 I AconfigPackage: com.android.ranging.flags is mapped to com.android.uwb
12-03 15:09:25.030 18174 18174 I AconfigPackage: android.graphics.pdf.flags is mapped to com.android.mediaprovider
12-03 15:09:25.031 18174 18174 I AconfigPackage: com.android.providers.media.flags is mapped to com.android.mediaprovider
12-03 15:09:25.031 18174 18174 I AconfigPackage: android.graphics.pdf.flags.readonly is mapped to com.android.mediaprovider
12-03 15:09:25.031 18174 18174 I AconfigPackage: com.android.net.ct.flags is mapped to com.android.tethering
12-03 15:09:25.031 18174 18174 I AconfigPackage: com.android.net.flags is mapped to com.android.tethering
12-03 15:09:25.031 18174 18174 I AconfigPackage: android.net.vcn is mapped to com.android.tethering
12-03 15:09:25.031 18174 18174 I AconfigPackage: com.android.nearby.flags is mapped to com.android.tethering
12-03 15:09:25.031 18174 18174 I AconfigPackage: android.net.http is mapped to com.android.tethering
12-03 15:09:25.031 18174 18174 I AconfigPackage: com.android.net.thread.flags is mapped to com.android.tethering
12-03 15:09:25.031 18174 18174 I AconfigPackage: com.android.system.virtualmachine.flags is mapped to com.android.virt
12-03 15:09:25.031 18174 18174 E FeatureFlagsImplExport: android.os.flagging.AconfigStorageReadException: ERROR_PACKAGE_NOT_FOUND: package android.xr cannot be found on the device
12-03 15:09:25.042 18174 18174 D UiAutomationConnection: Created on user UserHandle{0}
12-03 15:09:25.042 18174 18174 I UiAutomation: Initialized for user 0 on display 0
12-03 15:09:25.042 18174 18174 W UiAutomation: Created with deprecatead constructor, assumes DEFAULT_DISPLAY
12-03 15:09:25.044   703   735 D AccessibilityManagerService: changeCurrentUserForTestAutomationIfNeededLocked(0): ignoring because device doesn't support visible background users
12-03 15:09:25.044   703   735 I UiAutomationManager: Registering UiTestAutomationService (id=com.android.server.accessibility/UiAutomation, flags=0x0) when called by user 0
12-03 15:09:25.044   703   735 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:09:25.046   703   735 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:09:25.046  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:25.046  1494  2881 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:09:25.046  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:25.047  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:25.047  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:25.047  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:25.047  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:25.052  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:25.052  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:25.052  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:25.052  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:25.052  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:25.052  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:09:25.052  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:25.052  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:25.053  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:09:25.054   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:09:25.059  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:09:25.059  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:25.059  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:25.059  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:25.059  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:09:25.061   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.062   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.063   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.006     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3819 buffers allocated for a total size of 516168
12-03 15:09:25.070 18174 18187 V UiAutomation: Init UiAutomation@7645538[id=742, displayId=0, flags=0]
12-03 15:09:25.071   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.071   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.071   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.071   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.071   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.074   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.074   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.074   703  3940 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:09:25.075   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.076   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.076   703  3940 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:09:25.079   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.079   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.079   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.079  1494  1524 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:09:25.079   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.080   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.080  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:25.097  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:25.097  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:25.097  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:25.100   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.100  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:25.107  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:25.109  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:25.109  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:25.109  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:25.109  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:25.112  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:09:25.115   968  1034 W Looper  : Slow dispatch took 35ms wmshell.main app=com.android.systemui main=false group=FOREGROUND h=android.view.ViewRootImpl$ViewRootHandler c=android.view.accessibility.AccessibilityManager$$ExternalSyntheticLambda0@5a9fac4 m=0
12-03 15:09:25.117   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.119   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.120   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.120   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.120   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.120   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.120   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.126   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.127   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:09:25.127  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:09:25.127   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.133  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:09:25.133  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:25.133  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:25.133  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:25.133  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:09:25.133   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.133   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.134   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.141   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.141   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.141   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.141   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.141   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.141   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.144   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.145   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.145   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.151   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.152   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.152   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.152   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.152   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.153   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:25.153   703   703 D BatterySaverPolicy: accessibility changed to true, updating policy.
12-03 15:09:25.825   703  2903 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=28115, buffered position=0, speed=1.0, updated=178474949, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:25.992  1083  1298 D SatelliteController: iisInCarrierRoamingNbIotNtn: satellite is disabled
12-03 15:09:26.071  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:26.072  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:26.074  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:26.858   703  3940 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=29143, buffered position=0, speed=1.0, updated=178475978, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:27.080  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:27.083  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:27.083  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:27.868   703  1033 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=30166, buffered position=0, speed=1.0, updated=178476996, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:28.097  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:28.097  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:28.097  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:28.368   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(7)
12-03 15:09:28.643   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(12)
12-03 15:09:28.821   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(2)
12-03 15:09:28.874   703  2903 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=31163, buffered position=0, speed=1.0, updated=178477996, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:29.102  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:29.126  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:29.126  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:29.650   636 18085 D BufferPoolAccessor2.0: bufferpool2 0x74cd58e2e4f8 : 8(65536 size) total buffers - 5(40960 size) used buffers - 618/626 (recycle/alloc) - 8/1248 (fetch/transfer)
12-03 15:09:29.663   642 18086 D BufferPoolAccessor2.0: bufferpool2 0x7c1b3e021da8 : 4(4608 size) total buffers - 1(1152 size) used buffers - 621/625 (recycle/alloc) - 13/624 (fetch/transfer)
12-03 15:09:29.876   703  2903 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=32166, buffered position=0, speed=1.0, updated=178479000, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:30.111  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:30.123  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:30.123  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:30.880   703  1033 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=33172, buffered position=0, speed=1.0, updated=178480006, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:31.132  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:31.133  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:31.137  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:31.892   703  3940 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=34179, buffered position=0, speed=1.0, updated=178481014, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:32.126  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:32.126  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:32.126  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:32.722   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(3)
12-03 15:09:32.923   703  3940 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=35216, buffered position=0, speed=1.0, updated=178482053, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:32.948   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:33.147  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:33.150  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:33.150  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:33.403   703   760 I WifiService: isFeatureSupported uid=1000 returns [WIFI_FEATURE_INFRA, WIFI_FEATURE_P2P, WIFI_FEATURE_MOBILE_HOTSPOT, WIFI_FEATURE_WPA3_SAE, WIFI_FEATURE_WPA3_SUITE_B, WIFI_FEATURE_OWE, WIFI_FEATURE_DPP, WIFI_FEATURE_AP_RAND_MAC, WIFI_FEATURE_MBO, WIFI_FEATURE_FILS_SHA256, WIFI_FEATURE_FILS_SHA384, WIFI_FEATURE_SAE_PK, WIFI_FEATURE_DPP_ENROLLEE_RESPONDER, WIFI_FEATURE_PASSPOINT_TERMS_AND_CONDITIONS, WIFI_FEATURE_WFD_R2, WIFI_FEATURE_DECORATED_IDENTITY, WIFI_FEATURE_TRUST_ON_FIRST_USE, WIFI_FEATURE_SET_TLS_MINIMUM_VERSION, WIFI_FEATURE_TLS_V1_3, WIFI_FEATURE_WEP, WIFI_FEATURE_WPA_PERSONAL]
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: Cannot acquire BluetoothActivityEnergyInfo
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: java.util.concurrent.ExecutionException: java.lang.RuntimeException: error: 11
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at java.util.concurrent.CompletableFuture.reportGet(CompletableFuture.java:372)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at java.util.concurrent.CompletableFuture.get(CompletableFuture.java:2072)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at com.android.server.power.stats.BluetoothPowerStatsCollector.collectBluetoothActivityInfo(BluetoothPowerStatsCollector.java:192)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at com.android.server.power.stats.BluetoothPowerStatsCollector.collectStats(BluetoothPowerStatsCollector.java:155)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at com.android.server.power.stats.PowerStatsCollector.collectAndDeliverStats(PowerStatsCollector.java:176)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at com.android.server.power.stats.PowerStatsCollector$$ExternalSyntheticLambda0.run(R8$$SyntheticClass:0)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at android.os.Handler.handleCallback(Handler.java:995)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at android.os.Handler.dispatchMessage(Handler.java:103)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at android.os.Looper.loopOnce(Looper.java:248)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at android.os.Looper.loop(Looper.java:338)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at android.os.HandlerThread.run(HandlerThread.java:85)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: Caused by: java.lang.RuntimeException: error: 11
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at com.android.server.power.stats.BluetoothPowerStatsCollector$1.onBluetoothActivityEnergyInfoError(BluetoothPowerStatsCollector.java:181)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at android.bluetooth.BluetoothAdapter$OnBluetoothActivityEnergyInfoProxy.lambda$onBluetoothActivityEnergyInfoAvailable$0(BluetoothAdapter.java:1037)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at android.bluetooth.BluetoothAdapter$OnBluetoothActivityEnergyInfoProxy$$ExternalSyntheticLambda1.run(D8$$SyntheticClass:0)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at android.bluetooth.BluetoothUtils.lambda$executeFromBinder$0(BluetoothUtils.java:343)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at android.bluetooth.BluetoothUtils$$ExternalSyntheticLambda1.run(D8$$SyntheticClass:0)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at com.android.server.SystemServerInitThreadPool$$ExternalSyntheticLambda0.execute(R8$$SyntheticClass:0)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at android.bluetooth.BluetoothUtils.executeFromBinder(BluetoothUtils.java:343)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at android.bluetooth.BluetoothAdapter$OnBluetoothActivityEnergyInfoProxy.onBluetoothActivityEnergyInfoAvailable(BluetoothAdapter.java:1035)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at android.bluetooth.IBluetoothActivityEnergyInfoListener$Stub.onTransact(IBluetoothActivityEnergyInfoListener.java:98)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at android.os.Binder.execTransactInternal(Binder.java:1426)
12-03 15:09:33.421   703   760 E BluetoothPowerStatsCollector: 	at android.os.Binder.execTransact(Binder.java:1365)
12-03 15:09:33.430   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(11)
12-03 15:09:33.433  1048  1054 W droid.bluetooth: Reducing the number of considered missed Gc histogram windows from 107 to 100
12-03 15:09:33.937   703  5917 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=36228, buffered position=0, speed=1.0, updated=178483060, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:34.175  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:34.175  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:34.176  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:34.683   636 18085 D BufferPoolAccessor2.0: bufferpool2 0x74cd58e2e4f8 : 8(65536 size) total buffers - 5(40960 size) used buffers - 714/722 (recycle/alloc) - 8/1440 (fetch/transfer)
12-03 15:09:34.701   642 18086 D BufferPoolAccessor2.0: bufferpool2 0x7c1b3e021da8 : 4(4608 size) total buffers - 1(1152 size) used buffers - 717/721 (recycle/alloc) - 15/720 (fetch/transfer)
12-03 15:09:34.944   703  5917 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=37228, buffered position=0, speed=1.0, updated=178484067, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:35.059   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.081   703   748 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.104   703  5917 V AccessibilityManagerService: onUserStateChangedLocked for userId: 0, forceUpdate: false
12-03 15:09:35.105   703  5917 W MagnificationConnectionManager: requestConnection duplicated request: connect=false, mConnectionState=DISCONNECTED
12-03 15:09:35.107   703  5917 D AccessibilityManagerService: restoreCurrentUserForTestAutomationIfNeededLocked(): ignoring because device doesn't support visible background users
12-03 15:09:35.107  1494  1524 I AiAiEcho: Settings changed for uri: content://settings/secure/accessibility_enabled
12-03 15:09:35.107   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.052     0     0 W debug_low_async_space_locked: 14 callbacks suppressed
12-03 15:09:35.115  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:35.052     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3824 buffers allocated for a total size of 516848
12-03 15:09:35.115  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:35.115  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:35.115  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:35.115  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:35.117  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:35.117  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:35.117  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:35.117  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:35.117  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:35.119   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.120 18174 18174 D AndroidRuntime: Shutting down VM
12-03 15:09:35.120 18174 18189 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:09:35.064     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3508 buffers allocated for a total size of 476416
12-03 15:09:35.123   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.123   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.123   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.123   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.123   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.123   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.125 18174 18185 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:09:35.127 18174 18184 W IPCThreadState: call to talkWithDriver in joinThreadPool returned error: -9 (Bad file descriptor), FD: -1
12-03 15:09:35.133   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.133  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:09:35.069     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3234 buffers allocated for a total size of 437664
12-03 15:09:35.134   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.134  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:09:35.137   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:09:35.143  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:09:35.144  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:35.144  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:35.144  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:35.144  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:09:35.144   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.079     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3825 buffers allocated for a total size of 516984
12-03 15:09:35.090     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3509 buffers allocated for a total size of 476552
12-03 15:09:35.167   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.167   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.167   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.167   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.167   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.168   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.176   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.177   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.113     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3235 buffers allocated for a total size of 437800
12-03 15:09:35.200   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.130     0     0 I binder_alloc: 3582: pid 703 spamming oneway? 3826 buffers allocated for a total size of 517120
12-03 15:09:35.146     0     0 I binder_alloc: 8732: pid 703 spamming oneway? 3510 buffers allocated for a total size of 476688
12-03 15:09:35.213   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.213   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.213   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.213   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.213   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.215   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(8)
12-03 15:09:35.216   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.218   703   703 W IPCThreadState: Sending oneway calls to frozen process.
12-03 15:09:35.161     0     0 I binder_alloc: 1706: pid 703 spamming oneway? 3236 buffers allocated for a total size of 437936
12-03 15:09:35.222  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:35.223   703   703 D BatterySaverPolicy: accessibility changed to false, updating policy.
12-03 15:09:35.229  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:35.229  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:35.264   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(10)
12-03 15:09:35.946   703  3940 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=38238, buffered position=0, speed=1.0, updated=178485072, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:35.990  1083  1298 D SatelliteController: iisInCarrierRoamingNbIotNtn: satellite is disabled
12-03 15:09:36.121 18202 18202 W dumpsys : Thread Pool max thread count is 0. Cannot cache binder as linkToDeath cannot be implemented. serviceName: media_session
12-03 15:09:36.194  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:36.198  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:36.210  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:36.249   703  1033 I WindowManager: Using new display size: 1080x2400
12-03 15:09:36.395  1494  1542 I AiAiEcho: Settings changed for uri: content://settings/secure/display_density_forced
12-03 15:09:36.396  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:36.396  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:36.396  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:36.396  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:36.396  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:36.401  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface lockscreen with targets# 0 (types=[])
12-03 15:09:36.401  1494  1910 I AiAiEcho: Predicting[0]:  [CONTEXT sampling_count=5 ]
12-03 15:09:36.401  1494  1910 I AiAiEcho: EchoTargets: 
12-03 15:09:36.401  1494  1910 I AiAiEcho: Filtered by AiAi flag check: 
12-03 15:09:36.401  1494  1910 I AiAiEcho: [CONTEXT ratelimit_period="10 SECONDS" ]
12-03 15:09:36.402  1494  1910 I AiAiEcho: #remoteViewsTwiddler: feature disabled.
12-03 15:09:36.402  1494  1910 I AiAiEcho: #postPredictionTargets: Sending updates to UISurface home with targets# 0 (types=[])
12-03 15:09:36.403   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(5)
12-03 15:09:36.404  1093  1093 D SsBaseTemplateCard: No text view can be set up
12-03 15:09:36.410  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:36.410  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:36.410  1093  1093 D SsBaseTemplateCard: Passed-in item info is null
12-03 15:09:36.410  1093  1093 I SsBaseTemplateCard: Secondary card pane is null
12-03 15:09:36.413   968   968 W PageIndicator: Total number of pages invalid: 0. Assuming 1 page.
12-03 15:09:36.462   558   661 D AudioFlinger: mixer(0x7524d59df770) throttle end: throttle time(8)
12-03 15:09:36.940 18231 18231 W dumpsys : Thread Pool max thread count is 0. Cannot cache binder as linkToDeath cannot be implemented. serviceName: package
12-03 15:09:36.950   703  1033 D MediaSessionService: onSessionPlaybackStateChanged: record=com.echohymn.app.lite/media-session/90 (userId=0) playbackState=PlaybackState {state=PLAYING(3), position=39244, buffered position=0, speed=1.0, updated=178486076, actions=3670015, custom actions=[], active item id=-1, error=null}
12-03 15:09:36.896     0     0 I servicemanager: Caller(pid=703,uid=1000,sid=u:r:system_server:s0) Since 'artd' could not be found trying to start it as a lazy AIDL service. (if it's not configured to be a lazy service, it may be stuck starting or still starting).
12-03 15:09:36.909     0     0 I init    : starting service 'artd'...
12-03 15:09:37.027 18236 18236 I artd    : Starting artd
12-03 15:09:36.948     0     0 I init    : ... started service 'artd' has pid 18236
12-03 15:09:36.972     0     0 I init    : Control message: Processed ctl.interface_start for 'aidl/artd' from pid: 238 (/system/bin/servicemanager)
12-03 15:09:37.034 18236 18236 I AidlLazyServiceRegistrar: Registering service artd
12-03 15:09:36.983     0     0 I servicemanager: Notifying artd they do (previously: don't) have clients when service is guaranteed to be in use
12-03 15:09:36.996     0     0 I BpBinder: onLastStrongRef automatically unlinking death recipients:
12-03 15:09:37.063 18236 18236 I AidlLazyServiceRegistrar: Process has 1 (of 1 available) client(s) in use after notification artd has clients: 1
12-03 15:09:37.086 18236 18236 I artd    : GetBestInfo: odex next to the dex file (/data/app/~~p2BpQou-fskXXiBxU8wgQA==/com.echohymn.app.lite-8nc9GGj27VGeV2iMSwSf1Q==/oat/x86_64/base.odex) is kOatUpToDate with filter 'verify' executable 'false'
12-03 15:09:37.185  1494  1969 W AiAiEcho: LyftNotificationParser Ridesharing ETA not enabled
12-03 15:09:37.185  1494  1969 I AiAiEcho: SmartspaceNotificationPredictor no parser can handle this notification or notification is invalid
12-03 15:09:37.189  1093  1093 I NotificationListener: received notification removed event - com.echohymn.app.lite#UserHandle{0},category=-1
12-03 15:09:37.127     0     0 I logd    : logdr: UID=0 GID=0 PID=18240 n tail=0 logMask=99 pid=0 start=0ns deadline=0ns
```

### 5.3 视觉复核汇总

（未启用：需 `DEEPSEEK_API_KEY` 或 `DASHSCOPE_API_KEY`，或使用了 `-NoVision`）

