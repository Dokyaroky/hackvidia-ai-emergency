package id.medifirst.app;

import android.Manifest;
import android.annotation.SuppressLint;
import android.app.Activity;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.WindowManager;
import android.webkit.CookieManager;
import android.webkit.GeolocationPermissions;
import android.webkit.JavascriptInterface;
import android.webkit.PermissionRequest;
import android.webkit.ValueCallback;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.TextView;

import java.util.ArrayList;
import java.util.List;

/**
 * Medifirst Native Android App Shell (v1.1.0).
 * - Hosts the live Medifirst AI Emergency Platform (medifirst.up.railway.app).
 * - Runs persistent SosMonitorService for 1 km Haversine SOS auto-ringing even when closed.
 * - Exposes window.MedifirstAndroid JS bridge for real BLE GATT Smartwatch & native alarm control.
 * - Handles lock-screen wake & deep-link routing straight into /#/sos-nakes on incoming SOS.
 */
public class MainActivity extends Activity {

    private static final String APP_URL = "https://medifirst.up.railway.app/";
    private static final String APP_HOST = "medifirst.up.railway.app";

    private static final int REQ_INITIAL_PERMS = 1001;
    private static final int REQ_MEDIA_PERMS = 1002;
    private static final int REQ_GEO_PERMS = 1003;
    private static final int REQ_FILE_CHOOSER = 1004;
    private static final int REQ_BLE_PERMS = 1005;

    private WebView webView;
    private LinearLayout splashOverlay;
    private LinearLayout offlineOverlay;
    private ProgressBar topProgress;
    private MedifirstBleBridge bleBridge;

    private PermissionRequest pendingWebPermission;
    private String pendingGeoOrigin;
    private GeolocationPermissions.Callback pendingGeoCallback;
    private ValueCallback<Uri[]> filePathCallback;

    /**
     * JavaScript interface injected as window.MedifirstAndroid inside WebView.
     */
    private class MedifirstJsBridge {
        @JavascriptInterface
        public void connectSmartwatchBle() {
            if (bleBridge != null) {
                bleBridge.connect();
            }
        }

        @JavascriptInterface
        public void disconnectSmartwatchBle() {
            if (bleBridge != null) {
                bleBridge.disconnect();
            }
        }

        @JavascriptInterface
        public void setDeviceId(String deviceId) {
            SosMonitorService.saveDeviceId(MainActivity.this, deviceId);
        }

        @JavascriptInterface
        public void stopSosAlarm() {
            SosMonitorService.stopRinging(MainActivity.this);
        }

        @JavascriptInterface
        public boolean isBackgroundSosActive() {
            return true;
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        // Allow incoming background 1 km SOS Full-Screen Intent to wake the lock screen
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true);
            setTurnScreenOn(true);
        } else {
            @SuppressWarnings("deprecation")
            int lockFlags = WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED
                    | WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON;
            getWindow().addFlags(lockFlags);
        }
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);

        FrameLayout root = new FrameLayout(this);
        root.setBackgroundColor(Color.WHITE);

        webView = new WebView(this);
        webView.setLayoutParams(new FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT));

        bleBridge = new MedifirstBleBridge(this, webView);
        configureWebView(webView);
        root.addView(webView);

        // Slim top progress bar
        topProgress = new ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal);
        FrameLayout.LayoutParams progLp = new FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, 10);
        progLp.gravity = Gravity.TOP;
        topProgress.setLayoutParams(progLp);
        topProgress.setMax(100);
        root.addView(topProgress);

        // Native Medifirst Splash Overlay (Figma Crimson -> Medical Teal gradient)
        splashOverlay = buildSplashOverlay();
        root.addView(splashOverlay);

        // Native Offline Retry Overlay
        offlineOverlay = buildOfflineOverlay();
        offlineOverlay.setVisibility(View.GONE);
        root.addView(offlineOverlay);

        setContentView(root);

        requestInitialRuntimePermissions();
        startBackgroundSosMonitorSafely();

        String targetUrl = resolveTargetUrl(getIntent());
        if (savedInstanceState != null && targetUrl.equals(APP_URL)) {
            webView.restoreState(savedInstanceState);
        } else {
            webView.loadUrl(targetUrl);
        }
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        String targetUrl = resolveTargetUrl(intent);
        if (webView != null && !targetUrl.equals(APP_URL)) {
            webView.loadUrl(targetUrl);
        }
    }

    private String resolveTargetUrl(Intent intent) {
        if (intent != null) {
            String route = intent.getStringExtra(SosMonitorService.EXTRA_OPEN_ROUTE);
            if (route != null && !route.trim().isEmpty()) {
                if (route.startsWith("/")) {
                    return "https://" + APP_HOST + route;
                }
                return APP_URL + route;
            }
        }
        return APP_URL;
    }

    private void startBackgroundSosMonitorSafely() {
        try {
            SosMonitorService.startMonitor(this);
        } catch (Exception ignored) {
            // Gracefully handle strict OEM or Android 15 background start limits
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    private void configureWebView(WebView wv) {
        WebSettings s = wv.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setDatabaseEnabled(true);
        s.setGeolocationEnabled(true);
        s.setAllowFileAccess(true);
        s.setAllowContentAccess(true);
        s.setJavaScriptCanOpenWindowsAutomatically(true);
        s.setSupportMultipleWindows(false);
        s.setLoadWithOverviewMode(true);
        s.setUseWideViewPort(true);
        s.setCacheMode(WebSettings.LOAD_DEFAULT);
        s.setMediaPlaybackRequiresUserGesture(false);

        CookieManager.getInstance().setAcceptCookie(true);
        CookieManager.getInstance().setAcceptThirdPartyCookies(wv, true);

        // Expose native Android BLE + Background 1 km SOS bridge to Flutter Web
        wv.addJavascriptInterface(new MedifirstJsBridge(), "MedifirstAndroid");

        wv.setWebViewClient(new WebViewClient() {
            @Override
            public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
                Uri uri = request.getUrl();
                if (uri == null) return false;
                String scheme = uri.getScheme() != null ? uri.getScheme().toLowerCase() : "";
                String host = uri.getHost() != null ? uri.getHost().toLowerCase() : "";

                if (("https".equals(scheme) || "http".equals(scheme)) && APP_HOST.equals(host)) {
                    return false;
                }

                try {
                    Intent intent = new Intent(Intent.ACTION_VIEW, uri);
                    startActivity(intent);
                    return true;
                } catch (Exception ignored) {
                    return false;
                }
            }

            @Override
            public void onPageFinished(WebView view, String url) {
                super.onPageFinished(view, url);
                splashOverlay.setVisibility(View.GONE);
                topProgress.setVisibility(View.GONE);
            }

            @Override
            public void onReceivedError(WebView view, WebResourceRequest request, WebResourceError error) {
                super.onReceivedError(view, request, error);
                if (request != null && request.isForMainFrame()) {
                    splashOverlay.setVisibility(View.GONE);
                    offlineOverlay.setVisibility(View.VISIBLE);
                }
            }
        });

        wv.setWebChromeClient(new WebChromeClient() {
            @Override
            public void onProgressChanged(WebView view, int newProgress) {
                if (newProgress >= 95) {
                    topProgress.setVisibility(View.GONE);
                    splashOverlay.setVisibility(View.GONE);
                } else {
                    topProgress.setVisibility(View.VISIBLE);
                    topProgress.setProgress(newProgress);
                }
            }

            @Override
            public void onPermissionRequest(final PermissionRequest request) {
                runOnUiThread(() -> {
                    List<String> needed = new ArrayList<>();
                    for (String res : request.getResources()) {
                        if (PermissionRequest.RESOURCE_VIDEO_CAPTURE.equals(res)
                                && checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
                            needed.add(Manifest.permission.CAMERA);
                        }
                        if (PermissionRequest.RESOURCE_AUDIO_CAPTURE.equals(res)
                                && checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
                            needed.add(Manifest.permission.RECORD_AUDIO);
                        }
                    }
                    if (needed.isEmpty()) {
                        request.grant(request.getResources());
                    } else {
                        pendingWebPermission = request;
                        requestPermissions(needed.toArray(new String[0]), REQ_MEDIA_PERMS);
                    }
                });
            }

            @Override
            public void onGeolocationPermissionsShowPrompt(
                    String origin, GeolocationPermissions.Callback callback) {
                if (checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
                        || checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED) {
                    callback.invoke(origin, true, false);
                } else {
                    pendingGeoOrigin = origin;
                    pendingGeoCallback = callback;
                    requestPermissions(
                            new String[]{Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION},
                            REQ_GEO_PERMS);
                }
            }

            @Override
            public boolean onShowFileChooser(
                    WebView view,
                    ValueCallback<Uri[]> filePathCb,
                    FileChooserParams fileChooserParams) {
                if (filePathCallback != null) {
                    filePathCallback.onReceiveValue(null);
                }
                filePathCallback = filePathCb;
                try {
                    Intent intent = new Intent(Intent.ACTION_GET_CONTENT);
                    intent.addCategory(Intent.CATEGORY_OPENABLE);
                    intent.setType("image/*");
                    startActivityForResult(Intent.createChooser(intent, "Pilih Foto Lesi Kulit"), REQ_FILE_CHOOSER);
                    return true;
                } catch (Exception e) {
                    filePathCallback = null;
                    return false;
                }
            }
        });
    }

    private LinearLayout buildSplashOverlay() {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setGravity(Gravity.CENTER);
        GradientDrawable grad = new GradientDrawable(
                GradientDrawable.Orientation.TL_BR,
                new int[]{Color.parseColor("#9F0608"), Color.parseColor("#246F8A")});
        box.setBackground(grad);
        box.setPadding(64, 64, 64, 64);

        TextView title = new TextView(this);
        title.setText("MEDIFIRST");
        title.setTextColor(Color.WHITE);
        title.setTextSize(30);
        title.setTypeface(Typeface.DEFAULT_BOLD);
        title.setGravity(Gravity.CENTER);
        box.addView(title);

        TextView sub = new TextView(this);
        sub.setText("SOS 1 km Otomatis · Smartwatch BLE · AI Medico");
        sub.setTextColor(Color.parseColor("#F1F5F9"));
        sub.setTextSize(13.5f);
        sub.setPadding(0, 12, 0, 40);
        sub.setGravity(Gravity.CENTER);
        box.addView(sub);

        ProgressBar spinner = new ProgressBar(this);
        box.addView(spinner);

        return box;
    }

    private LinearLayout buildOfflineOverlay() {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setGravity(Gravity.CENTER);
        box.setBackgroundColor(Color.WHITE);
        box.setPadding(64, 64, 64, 64);

        TextView title = new TextView(this);
        title.setText("Koneksi Terputus");
        title.setTextColor(Color.parseColor("#0F172A"));
        title.setTextSize(20);
        title.setTypeface(Typeface.DEFAULT_BOLD);
        title.setGravity(Gravity.CENTER);
        box.addView(title);

        TextView msg = new TextView(this);
        msg.setText("Pastikan koneksi internet aktif untuk mengakses Medifirst AI & layanan SOS 1 km real-time.");
        msg.setTextColor(Color.parseColor("#475569"));
        msg.setTextSize(14);
        msg.setPadding(0, 16, 0, 32);
        msg.setGravity(Gravity.CENTER);
        box.addView(msg);

        Button retry = new Button(this);
        retry.setText("Coba Muat Ulang");
        retry.setBackgroundColor(Color.parseColor("#246F8A"));
        retry.setTextColor(Color.WHITE);
        retry.setPadding(48, 24, 48, 24);
        retry.setOnClickListener(v -> {
            offlineOverlay.setVisibility(View.GONE);
            splashOverlay.setVisibility(View.VISIBLE);
            webView.loadUrl(APP_URL);
        });
        box.addView(retry);

        return box;
    }

    private void requestInitialRuntimePermissions() {
        List<String> perms = new ArrayList<>();
        String[] desired = new String[]{
                Manifest.permission.CAMERA,
                Manifest.permission.RECORD_AUDIO,
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.ACCESS_COARSE_LOCATION
        };
        for (String p : desired) {
            if (checkSelfPermission(p) != PackageManager.PERMISSION_GRANTED) {
                perms.add(p);
            }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (checkSelfPermission(Manifest.permission.BLUETOOTH_SCAN) != PackageManager.PERMISSION_GRANTED) {
                perms.add(Manifest.permission.BLUETOOTH_SCAN);
            }
            if (checkSelfPermission(Manifest.permission.BLUETOOTH_CONNECT) != PackageManager.PERMISSION_GRANTED) {
                perms.add(Manifest.permission.BLUETOOTH_CONNECT);
            }
        }
        if (Build.VERSION.SDK_INT >= 33
                && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
            perms.add(Manifest.permission.POST_NOTIFICATIONS);
        }
        if (!perms.isEmpty()) {
            requestPermissions(perms.toArray(new String[0]), REQ_INITIAL_PERMS);
        }
    }

    @Override
    public void onRequestPermissionsResult(int requestCode, String[] permissions, int[] grantResults) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults);
        if (requestCode == REQ_INITIAL_PERMS) {
            // Re-sync SosMonitorService so it upgrades to location foreground type once GPS is granted
            startBackgroundSosMonitorSafely();
        } else if (requestCode == REQ_MEDIA_PERMS && pendingWebPermission != null) {
            boolean anyGranted = false;
            for (int r : grantResults) {
                if (r == PackageManager.PERMISSION_GRANTED) {
                    anyGranted = true;
                }
            }
            if (anyGranted) {
                pendingWebPermission.grant(pendingWebPermission.getResources());
            } else {
                pendingWebPermission.deny();
            }
            pendingWebPermission = null;
        } else if (requestCode == REQ_GEO_PERMS && pendingGeoCallback != null) {
            boolean granted = grantResults.length > 0 && grantResults[0] == PackageManager.PERMISSION_GRANTED;
            pendingGeoCallback.invoke(pendingGeoOrigin, granted, false);
            pendingGeoCallback = null;
            pendingGeoOrigin = null;
            if (granted) {
                startBackgroundSosMonitorSafely();
            }
        } else if (requestCode == REQ_BLE_PERMS && bleBridge != null) {
            if (bleBridge.hasBlePermissions()) {
                bleBridge.connect();
            }
        }
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (requestCode == REQ_FILE_CHOOSER && filePathCallback != null) {
            Uri[] results = null;
            if (resultCode == RESULT_OK && data != null) {
                Uri uri = data.getData();
                if (uri != null) {
                    results = new Uri[]{uri};
                }
            }
            filePathCallback.onReceiveValue(results);
            filePathCallback = null;
        }
    }

    @Override
    @SuppressWarnings("deprecation")
    public void onBackPressed() {
        if (webView != null && webView.canGoBack()) {
            webView.goBack();
        } else {
            super.onBackPressed();
        }
    }

    @Override
    protected void onSaveInstanceState(Bundle outState) {
        super.onSaveInstanceState(outState);
        if (webView != null) {
            webView.saveState(outState);
        }
    }

    @Override
    protected void onDestroy() {
        if (bleBridge != null) {
            bleBridge.destroy();
        }
        if (webView != null) {
            webView.destroy();
        }
        super.onDestroy();
    }
}
