package com.echohymn.adbime;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.inputmethodservice.InputMethodService;
import android.os.Build;
import android.util.Base64;
import android.view.View;
import android.view.inputmethod.EditorInfo;
import android.view.inputmethod.InputConnection;
import android.widget.FrameLayout;

/**
 * 仅供 EchoHymn Android UI 自动化测试使用的“无界面输入法”。
 *
 * 为什么需要它：`adb shell input text` 不支持非 ASCII（中文）文本，
 * 而 Android 的第三方输入法（如 ADBKeyboard 2.0）预编译包早于
 * `RECEIVER_EXPORTED` 修复，在 Android 14+ 上广播收不到。
 *
 * 协议（与 ADBKeyboard 兼容）：
 *   adb shell am broadcast -a ADB_INPUT_TEXT --es msg <文本>
 *   adb shell am broadcast -a ADB_INPUT_B64  --es msg <UTF-8 文本的 base64>
 *   adb shell am broadcast -a ADB_ACTION_SEARCH            (触发搜索)
 *   adb shell am broadcast -a ADB_CLEAR_TEXT               (清空当前输入框)
 *
 * 注意：本 APK 只用于测试环境（模拟器），不是应用依赖。
 */
public class TestIme extends InputMethodService {

    private static final String ACTION_TEXT = "ADB_INPUT_TEXT";
    private static final String ACTION_B64 = "ADB_INPUT_B64";
    private static final String ACTION_SEARCH = "ADB_ACTION_SEARCH";
    private static final String ACTION_CLEAR = "ADB_CLEAR_TEXT";

    private BroadcastReceiver receiver;

    @Override
    public void onCreate() {
        super.onCreate();
        if (receiver != null) return;
        IntentFilter filter = new IntentFilter(ACTION_TEXT);
        filter.addAction(ACTION_B64);
        filter.addAction(ACTION_SEARCH);
        filter.addAction(ACTION_CLEAR);
        receiver = new Receiver();
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            // API 33+：必须显式声明可导出，否则 adb（另一 UID）发来的广播收不到
            registerReceiver(receiver, filter, Context.RECEIVER_EXPORTED);
        } else {
            registerReceiver(receiver, filter);
        }
    }

    @Override
    public View onCreateInputView() {
        // 无界面输入法：给一个 1dp 高的容器，避免系统按 0 高度处理
        return new FrameLayout(this);
    }

    @Override
    public void onDestroy() {
        if (receiver != null) {
            unregisterReceiver(receiver);
            receiver = null;
        }
        super.onDestroy();
    }

    private class Receiver extends BroadcastReceiver {
        @Override
        public void onReceive(Context context, Intent intent) {
            String action = intent.getAction();
            if (action == null) return;
            InputConnection ic = getCurrentInputConnection();

            if (ACTION_TEXT.equals(action)) {
                String msg = intent.getStringExtra("msg");
                if (msg != null && ic != null) ic.commitText(msg, 1);
                return;
            }

            if (ACTION_B64.equals(action)) {
                String data = intent.getStringExtra("msg");
                if (data == null || ic == null) return;
                try {
                    String msg = new String(Base64.decode(data, Base64.DEFAULT), "UTF-8");
                    ic.commitText(msg, 1);
                } catch (Exception ignored) {
                }
                return;
            }

            if (ACTION_SEARCH.equals(action)) {
                if (ic != null) ic.performEditorAction(EditorInfo.IME_ACTION_SEARCH);
                return;
            }

            if (ACTION_CLEAR.equals(action)) {
                if (ic == null) return;
                ic.performContextMenuAction(android.R.id.selectAll);
                ic.commitText("", 1);
            }
        }
    }
}
