#include "flutter_window.h"

#include <atomic>
#include <optional>

#include <endpointvolume.h>
#include <mmdeviceapi.h>
#include <propsys.h>

#include "flutter/generated_plugin_registrant.h"
#include "flutter/method_channel.h"
#include "flutter/standard_method_codec.h"

namespace {

// 读取系统默认音频输出设备的音量（0.0~1.0）与静音状态（Core Audio / WASAPI）。
// 用于「应用初始化音量 = 系统音量」，避免启动时固定 100% 与系统不一致。
bool GetSystemVolume(double* volume, bool* muted) {
  *volume = 1.0;
  *muted = false;
  HRESULT hr = ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
  // S_OK = 本线程新初始化（需配套 CoUninitialize）；S_FALSE = 已初始化过
  const bool need_uninit = hr == S_OK;
  if (!SUCCEEDED(hr)) return false;

  IMMDeviceEnumerator* enumerator = nullptr;
  IMMDevice* device = nullptr;
  IAudioEndpointVolume* endpoint = nullptr;
  hr = ::CoCreateInstance(__uuidof(MMDeviceEnumerator), nullptr, CLSCTX_ALL,
                          IID_PPV_ARGS(&enumerator));
  if (SUCCEEDED(hr)) {
    hr = enumerator->GetDefaultAudioEndpoint(eRender, eConsole, &device);
  }
  if (SUCCEEDED(hr)) {
    hr = device->Activate(__uuidof(IAudioEndpointVolume), CLSCTX_ALL, nullptr,
                          reinterpret_cast<void**>(&endpoint));
  }
  if (SUCCEEDED(hr) && endpoint != nullptr) {
    float level = 1.0f;
    BOOL is_muted = FALSE;
    endpoint->GetMasterVolumeLevelScalar(&level);
    endpoint->GetMute(&is_muted);
    *volume = static_cast<double>(level);
    *muted = is_muted != FALSE;
  }
  if (endpoint != nullptr) endpoint->Release();
  if (device != nullptr) device->Release();
  if (enumerator != nullptr) enumerator->Release();
  if (need_uninit) ::CoUninitialize();
  return SUCCEEDED(hr);
}

// 写入系统默认音频输出设备的音量（0.0~1.0）与静音状态。
// 用于「应用音量与系统音量双向同步」：应用滑条/快捷键调音量时写回系统。
bool SetSystemVolume(double volume, bool muted) {
  HRESULT hr = ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
  const bool need_uninit = hr == S_OK;
  if (!SUCCEEDED(hr)) return false;

  IMMDeviceEnumerator* enumerator = nullptr;
  IMMDevice* device = nullptr;
  IAudioEndpointVolume* endpoint = nullptr;
  hr = ::CoCreateInstance(__uuidof(MMDeviceEnumerator), nullptr, CLSCTX_ALL,
                          IID_PPV_ARGS(&enumerator));
  if (SUCCEEDED(hr)) {
    hr = enumerator->GetDefaultAudioEndpoint(eRender, eConsole, &device);
  }
  if (SUCCEEDED(hr)) {
    hr = device->Activate(__uuidof(IAudioEndpointVolume), CLSCTX_ALL, nullptr,
                          reinterpret_cast<void**>(&endpoint));
  }
  if (SUCCEEDED(hr) && endpoint != nullptr) {
    endpoint->SetMasterVolumeLevelScalar(static_cast<float>(volume), &GUID_NULL);
    endpoint->SetMute(muted ? TRUE : FALSE, &GUID_NULL);
  }
  if (endpoint != nullptr) endpoint->Release();
  if (device != nullptr) device->Release();
  if (enumerator != nullptr) enumerator->Release();
  if (need_uninit) ::CoUninitialize();
  return SUCCEEDED(hr);
}

// ================= 蓝牙输出设备断开 → 自动暂停（2026-12-25）=================
//
// 判据：默认渲染端点（eRender / eConsole）的 `PKEY_Device_EnumeratorName` 为蓝牙枚举器。
//   实测该属性在音频端点上返回的是**父设备**的枚举器名（本机 Realtek 板载 → "HDAUDIO"，
//   显示器音频 → "HDAUDIO"）；蓝牙音频端点为 "BTHENUM"（经典蓝牙）/ "BTHLE"（BLE）。
//   因此 `BTH` 前缀即蓝牙输出设备，与系统语言无关。
//
// 事件：`IMMNotificationClient`（默认设备变化 / 设备状态变化 / 设备移除）→ 只
//   `PostMessage` 回主线程（不在 COM 回调线程做任何查询）→ `EvaluateAudioRoute` 评估：
//   - 记住「当前默认输出若是蓝牙端点」的 id；
//   - 默认输出不再是它、且它**已不 ACTIVE**（断开/拔出）→ 通知 Dart 自动暂停；
//   - 默认输出不再是它、但它仍 ACTIVE（用户在系统里手动切换输出）→ 不暂停。
constexpr UINT kAudioRouteEvalMessage = WM_APP + 0x41;

// 手写 PKEY（不引 functiondiscoverykeys_devpkey.h，避免 DEFINE_PROPERTYKEY 宏冲突）：
//   PKEY_Device_EnumeratorName = {a45c254e-df1c-4efd-8020-67d146a850e0}, 24
//   PKEY_Device_FriendlyName   = {a45c254e-df1c-4efd-8020-67d146a850e0}, 14
const PROPERTYKEY kPkeyDeviceEnumeratorName = {
    {0xa45c254e, 0xdf1c, 0x4efd,
     {0x80, 0x20, 0x67, 0xd1, 0x46, 0xa8, 0x50, 0xe0}},
    24};
const PROPERTYKEY kPkeyDeviceFriendlyName = {
    {0xa45c254e, 0xdf1c, 0x4efd,
     {0x80, 0x20, 0x67, 0xd1, 0x46, 0xa8, 0x50, 0xe0}},
    14};

// s 是否以 prefix 开头（ASCII 大小写不敏感；避免 CRT 弃用告警，手写比较）
bool StartsWithNoCase(const std::wstring& s, const wchar_t* prefix) {
  if (prefix == nullptr) return false;
  size_t i = 0;
  for (; prefix[i] != L'\0'; ++i) {
    if (i >= s.size()) return false;
    const wchar_t a = s[i];
    const wchar_t b = prefix[i];
    const wchar_t la =
        (a >= L'A' && a <= L'Z') ? static_cast<wchar_t>(a - L'A' + L'a') : a;
    const wchar_t lb =
        (b >= L'A' && b <= L'Z') ? static_cast<wchar_t>(b - L'A' + L'a') : b;
    if (la != lb) return false;
  }
  return true;
}

// 读字符串属性（失败返回空串）
std::wstring ReadStringProp(IPropertyStore* store, const PROPERTYKEY& key) {
  std::wstring out;
  if (store == nullptr) return out;
  PROPVARIANT pv;
  PropVariantInit(&pv);
  if (SUCCEEDED(store->GetValue(key, &pv)) && pv.vt == VT_LPWSTR &&
      pv.pwszVal != nullptr) {
    out = pv.pwszVal;
  }
  PropVariantClear(&pv);
  return out;
}

// 宽字符串 → UTF-8（传给 Dart 的字符串必须是 UTF-8）
std::string WideToUtf8(const std::wstring& w) {
  if (w.empty()) return std::string();
  const int len = ::WideCharToMultiByte(CP_UTF8, 0, w.c_str(),
                                        static_cast<int>(w.size()), nullptr, 0,
                                        nullptr, nullptr);
  if (len <= 0) return std::string();
  std::string out(static_cast<size_t>(len), '\0');
  ::WideCharToMultiByte(CP_UTF8, 0, w.c_str(), static_cast<int>(w.size()),
                        out.data(), len, nullptr, nullptr);
  return out;
}

// 默认渲染端点快照
struct RenderEndpointSnapshot {
  bool valid = false;
  bool is_bluetooth = false;
  std::wstring id;
  std::wstring name;
};

RenderEndpointSnapshot ReadDefaultRenderEndpoint(
    IMMDeviceEnumerator* enumerator) {
  RenderEndpointSnapshot snap;
  if (enumerator == nullptr) return snap;
  IMMDevice* device = nullptr;
  if (FAILED(enumerator->GetDefaultAudioEndpoint(eRender, eConsole, &device)) ||
      device == nullptr) {
    return snap;
  }
  LPWSTR id = nullptr;
  if (SUCCEEDED(device->GetId(&id)) && id != nullptr) {
    snap.id = id;
    ::CoTaskMemFree(id);
  }
  IPropertyStore* store = nullptr;
  if (SUCCEEDED(device->OpenPropertyStore(STGM_READ, &store)) &&
      store != nullptr) {
    const std::wstring enumerator_name =
        ReadStringProp(store, kPkeyDeviceEnumeratorName);
    snap.name = ReadStringProp(store, kPkeyDeviceFriendlyName);
    snap.is_bluetooth = StartsWithNoCase(enumerator_name, L"BTH");
    store->Release();
  }
  device->Release();
  snap.valid = !snap.id.empty();
  return snap;
}

// 该渲染端点是否仍 ACTIVE（设备断开 / 拔出 → false）
bool IsRenderEndpointActive(IMMDeviceEnumerator* enumerator,
                            const std::wstring& id) {
  if (enumerator == nullptr || id.empty()) return false;
  IMMDevice* device = nullptr;
  if (FAILED(enumerator->GetDevice(id.c_str(), &device)) ||
      device == nullptr) {
    return false;
  }
  DWORD state = DEVICE_STATE_NOTPRESENT;
  const bool ok = SUCCEEDED(device->GetState(&state));
  device->Release();
  return ok && state == DEVICE_STATE_ACTIVE;
}

// IMMNotificationClient：COM 回调线程里只做一件事 —— PostMessage 回窗口主线程。
// （COM 要求引用计数；对象由 FlutterWindow 持有一个引用。）
class AudioRouteNotificationClient : public IMMNotificationClient {
 public:
  AudioRouteNotificationClient(HWND window, UINT message)
      : window_(window), message_(message) {}

  HRESULT STDMETHODCALLTYPE QueryInterface(REFIID riid,
                                           void** object) override {
    if (object == nullptr) return E_POINTER;
    if (riid == __uuidof(IUnknown) ||
        riid == __uuidof(IMMNotificationClient)) {
      *object = static_cast<IMMNotificationClient*>(this);
      AddRef();
      return S_OK;
    }
    *object = nullptr;
    return E_NOINTERFACE;
  }
  ULONG STDMETHODCALLTYPE AddRef() override { return ++refs_; }
  ULONG STDMETHODCALLTYPE Release() override {
    const ULONG refs = --refs_;
    if (refs == 0) delete this;
    return refs;
  }

  HRESULT STDMETHODCALLTYPE OnDefaultDeviceChanged(
      EDataFlow flow, ERole /*role*/, LPCWSTR /*id*/) override {
    if (flow == eRender) NotifyWindow();
    return S_OK;
  }
  HRESULT STDMETHODCALLTYPE OnDeviceAdded(LPCWSTR /*id*/) override {
    return S_OK;
  }
  HRESULT STDMETHODCALLTYPE OnDeviceRemoved(LPCWSTR /*id*/) override {
    NotifyWindow();
    return S_OK;
  }
  HRESULT STDMETHODCALLTYPE OnDeviceStateChanged(LPCWSTR /*id*/,
                                                 DWORD new_state) override {
    if (new_state != DEVICE_STATE_ACTIVE) NotifyWindow();
    return S_OK;
  }
  HRESULT STDMETHODCALLTYPE OnPropertyValueChanged(
      LPCWSTR /*id*/, const PROPERTYKEY /*key*/) override {
    return S_OK;
  }

 private:
  void NotifyWindow() {
    if (window_ != nullptr && message_ != 0) {
      ::PostMessage(window_, message_, 0, 0);
    }
  }

  std::atomic<ULONG> refs_{1};
  HWND window_;
  UINT message_;
};

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  // MethodChannel：Dart 侧控制窗口客户区尺寸（侧栏展开/收起时加宽窗口）
  window_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "echo_hymn/window",
          &flutter::StandardMethodCodec::GetInstance());
  window_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        const auto& method = call.method_name();
        if (method == "setClientSize") {
          int width = 850;
          int height = 890;
          int left_panel = 0;
          int right_panel = 0;
          const auto* args =
              std::get_if<flutter::EncodableMap>(call.arguments());
          if (args != nullptr) {
            auto it = args->find(flutter::EncodableValue("width"));
            if (it != args->end()) {
              if (auto* v = std::get_if<int>(&it->second)) width = *v;
            }
            auto it_h = args->find(flutter::EncodableValue("height"));
            if (it_h != args->end()) {
              if (auto* v = std::get_if<int>(&it_h->second)) height = *v;
            }
            auto it_l = args->find(flutter::EncodableValue("leftPanelWidth"));
            if (it_l != args->end()) {
              if (auto* v = std::get_if<int>(&it_l->second)) left_panel = *v;
            }
            auto it_r = args->find(flutter::EncodableValue("rightPanelWidth"));
            if (it_r != args->end()) {
              if (auto* v = std::get_if<int>(&it_r->second)) right_panel = *v;
            }
          }
          this->SetClientSize(static_cast<unsigned int>(width),
                              static_cast<unsigned int>(height),
                              static_cast<unsigned int>(left_panel),
                              static_cast<unsigned int>(right_panel));
          result->Success();
        } else if (method == "minimize") {
          // 自定义标题栏最小化按钮（等价系统最小化，音频播放不中断）
          ::ShowWindow(this->GetHandle(), SW_MINIMIZE);
          result->Success();
        } else if (method == "maximizeToggle") {
          // 自定义标题栏最大化/还原按钮（拖到屏幕顶部/ Win+↑ 等同理）
          HWND hwnd = this->GetHandle();
          if (::IsZoomed(hwnd)) {
            ::ShowWindow(hwnd, SW_RESTORE);
          } else {
            ::ShowWindow(hwnd, SW_MAXIMIZE);
          }
          result->Success();
        } else if (method == "close") {
          // 自定义标题栏关闭按钮（走 WM_CLOSE 正常关闭流程，状态落盘）
          ::PostMessage(this->GetHandle(), WM_CLOSE, 0, 0);
          result->Success();
        } else if (method == "hideToTray") {
          // 关闭按钮选择「进入系统托盘」：隐藏窗口（播放不中断），托盘图标可恢复/退出
          this->HideToTray();
          result->Success();
        } else if (method == "showFromTray") {
          this->ShowFromTray();
          result->Success();
        } else if (method == "startWindowDrag") {
          // 让系统进入标题栏拖拽循环：窗口跟随鼠标移动；
          // 最大化状态下拖拽会自动还原为浮动窗口（系统默认行为）。
          ::ReleaseCapture();
          ::SendMessage(this->GetHandle(), WM_NCLBUTTONDOWN, HTCAPTION, 0);
          result->Success();
        } else if (method == "setWindowAppearance") {
          // 随应用主题设置窗口外观（DWM 深色模式 + 边框色）：
          // 修复暗夜墨等深色主题下顶部残留系统浅色边框带（#F1F3F9）。
          bool is_dark = false;
          int rgb = 0xFFFFFFFF;
          const auto* args =
              std::get_if<flutter::EncodableMap>(call.arguments());
          if (args != nullptr) {
            auto it_d = args->find(flutter::EncodableValue("isDark"));
            if (it_d != args->end()) {
              if (auto* v = std::get_if<bool>(&it_d->second)) is_dark = *v;
            }
            auto it_c = args->find(flutter::EncodableValue("borderColor"));
            if (it_c != args->end()) {
              if (auto* v = std::get_if<int>(&it_c->second)) rgb = *v;
            }
          }
          this->SetAppearance(
              is_dark, RGB((rgb >> 16) & 0xFF, (rgb >> 8) & 0xFF, rgb & 0xFF));
          result->Success();
        } else if (method == "getSystemVolume") {
          // 初始化音量 = 系统默认输出设备音量（非固定 100%）
          double volume = 1.0;
          bool muted = false;
          GetSystemVolume(&volume, &muted);
          flutter::EncodableMap map;
          map[flutter::EncodableValue("volume")] =
              flutter::EncodableValue(volume);
          map[flutter::EncodableValue("muted")] =
              flutter::EncodableValue(muted);
          result->Success(flutter::EncodableValue(map));
        } else if (method == "setSystemVolume") {
          // 应用音量/静音变化 → 写回系统（双向同步）
          double volume = 1.0;
          bool muted = false;
          const auto* args =
              std::get_if<flutter::EncodableMap>(call.arguments());
          if (args != nullptr) {
            auto it_v = args->find(flutter::EncodableValue("volume"));
            if (it_v != args->end()) {
              if (auto* v = std::get_if<double>(&it_v->second)) volume = *v;
            }
            auto it_m = args->find(flutter::EncodableValue("muted"));
            if (it_m != args->end()) {
              if (auto* v = std::get_if<bool>(&it_m->second)) muted = *v;
            }
          }
          SetSystemVolume(volume, muted);
          result->Success();
        } else {
          result->NotImplemented();
        }
      });

  // MethodChannel：音频输出路由（蓝牙设备断开 → 通知 Dart 自动暂停，2026-12-25）
  // 开关由 Dart 侧控制（AudioRouteMonitor.start / stop），Windows 只响应调用。
  audio_route_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "echo_hymn/audio_route",
          &flutter::StandardMethodCodec::GetInstance());
  audio_route_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        if (call.method_name() == "startAudioRouteMonitor") {
          this->StartAudioRouteMonitor();
          result->Success(flutter::EncodableValue(true));
        } else if (call.method_name() == "stopAudioRouteMonitor") {
          this->StopAudioRouteMonitor();
          result->Success(flutter::EncodableValue(true));
        } else if (call.method_name() == "setPlaybackActive") {
          // Windows 侧是事件驱动（IMMNotificationClient），无需播放态轮询 → 确认即可
          result->Success(flutter::EncodableValue(true));
        } else {
          result->NotImplemented();
        }
      });

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  // 注销 COM 设备通知回调（避免窗口销毁后仍被回调 / 泄漏）
  StopAudioRouteMonitor();
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

// ---- 蓝牙输出设备断开 → 自动暂停（2026-12-25）----

void FlutterWindow::StartAudioRouteMonitor() {
  if (audio_route_running_) return;
  HRESULT hr = ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
  if (!SUCCEEDED(hr)) return;
  audio_route_need_uninit_ = (hr == S_OK);

  IMMDeviceEnumerator* enumerator = nullptr;
  hr = ::CoCreateInstance(__uuidof(MMDeviceEnumerator), nullptr, CLSCTX_ALL,
                          IID_PPV_ARGS(&enumerator));
  if (FAILED(hr) || enumerator == nullptr) {
    if (audio_route_need_uninit_) {
      ::CoUninitialize();
      audio_route_need_uninit_ = false;
    }
    return;
  }
  audio_route_enumerator_ = enumerator;
  audio_route_notifier_ =
      new AudioRouteNotificationClient(GetHandle(), kAudioRouteEvalMessage);
  enumerator->RegisterEndpointNotificationCallback(audio_route_notifier_);
  audio_route_running_ = true;
  // 初始化快照：若当前默认输出已是蓝牙端点则记住它（拔掉时才判定为「蓝牙断开」）
  EvaluateAudioRoute();
}

void FlutterWindow::StopAudioRouteMonitor() {
  if (!audio_route_running_) return;
  audio_route_running_ = false;
  if (audio_route_enumerator_ != nullptr) {
    if (audio_route_notifier_ != nullptr) {
      audio_route_enumerator_->UnregisterEndpointNotificationCallback(
          audio_route_notifier_);
      audio_route_notifier_->Release();
      audio_route_notifier_ = nullptr;
    }
    audio_route_enumerator_->Release();
    audio_route_enumerator_ = nullptr;
  }
  if (audio_route_need_uninit_) {
    ::CoUninitialize();
    audio_route_need_uninit_ = false;
  }
  last_bt_default_id_.clear();
  last_bt_default_name_.clear();
}

// 评估「默认输出设备的蓝牙状态」变化（只在窗口主线程调用）
void FlutterWindow::EvaluateAudioRoute() {
  if (audio_route_enumerator_ == nullptr) return;
  const RenderEndpointSnapshot now =
      ReadDefaultRenderEndpoint(audio_route_enumerator_);

  if (!last_bt_default_id_.empty()) {
    const bool still_default_bluetooth =
        now.valid && now.is_bluetooth && now.id == last_bt_default_id_;
    if (!still_default_bluetooth) {
      // 之前默认输出是蓝牙端点，现在不是它：只有该端点**不再 ACTIVE**
      // （蓝牙设备断开 / 拔出）才通知 Dart；用户手动切换输出（端点仍 ACTIVE）不暂停。
      if (!IsRenderEndpointActive(audio_route_enumerator_,
                                  last_bt_default_id_)) {
        if (audio_route_channel_) {
          flutter::EncodableMap map;
          map[flutter::EncodableValue("reason")] =
              flutter::EncodableValue("bluetooth-device-disconnected");
          map[flutter::EncodableValue("deviceName")] =
              flutter::EncodableValue(WideToUtf8(last_bt_default_name_));
          map[flutter::EncodableValue("platform")] =
              flutter::EncodableValue("windows");
          audio_route_channel_->InvokeMethod(
              "onAudioOutputLost",
              std::make_unique<flutter::EncodableValue>(map));
        }
      }
    }
  }

  if (now.valid && now.is_bluetooth) {
    last_bt_default_id_ = now.id;
    last_bt_default_name_ = now.name;
  } else {
    last_bt_default_id_.clear();
    last_bt_default_name_.clear();
  }
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case kAudioRouteEvalMessage:
      // 音频设备变化 → 主线程评估「蓝牙输出是否已断开」（见 EvaluateAudioRoute）
      EvaluateAudioRoute();
      return 0;
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
    case WM_SIZE: {
      // 最大化/还原状态变化时通知 Dart（切换最大化按钮图标）。
      // 处理完仍会落入 Win32Window::MessageHandler 走默认子窗口铺满逻辑。
      const bool zoomed = ::IsZoomed(hwnd) != FALSE;
      if (zoomed != last_maximized_) {
        last_maximized_ = zoomed;
        if (window_channel_) {
          window_channel_->InvokeMethod(
              "onWindowMaximizedChanged",
              std::make_unique<flutter::EncodableValue>(zoomed));
        }
      }
      break;
    }
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
