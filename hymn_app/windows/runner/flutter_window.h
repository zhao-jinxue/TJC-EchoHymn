#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include <memory>
#include <string>

#include "win32_window.h"

// COM 接口前向声明（完整定义在 flutter_window.cpp 内引入 mmdeviceapi.h）
struct IMMDeviceEnumerator;
struct IMMNotificationClient;

// A window that does nothing but host a Flutter view.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  // 蓝牙输出设备断开 → 自动暂停（2026-12-25）：
  // 注册 IMMNotificationClient 监听默认渲染设备变化，评估「蓝牙端点是否已断开」。
  void StartAudioRouteMonitor();
  void StopAudioRouteMonitor();
  void EvaluateAudioRoute();

  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;

  // MethodChannel for window size control from Dart.
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      window_channel_;

  // MethodChannel：音频输出路由（蓝牙设备断开 → 通知 Dart 自动暂停）
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      audio_route_channel_;

  // 音频输出路由监视状态（见 flutter_window.cpp）
  IMMDeviceEnumerator* audio_route_enumerator_ = nullptr;
  IMMNotificationClient* audio_route_notifier_ = nullptr;
  bool audio_route_running_ = false;
  bool audio_route_need_uninit_ = false;
  // 上一次评估时「默认输出设备」若为蓝牙端点，记录其 id / 名称
  std::wstring last_bt_default_id_;
  std::wstring last_bt_default_name_;

  // 最近一次推送给 Dart 的最大化状态（避免 WM_SIZE 频繁重复推送）
  bool last_maximized_ = false;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
