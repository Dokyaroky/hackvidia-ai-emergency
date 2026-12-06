package id.medifirst.app;

import android.Manifest;
import android.annotation.SuppressLint;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.content.pm.ServiceInfo;
import android.location.Location;
import android.location.LocationListener;
import android.location.LocationManager;
import android.media.AudioAttributes;
import android.media.MediaPlayer;
import android.os.Build;
import android.os.Bundle;
import android.os.IBinder;
import android.os.Looper;
import android.os.PowerManager;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.os.VibratorManager;

import org.json.JSONObject;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.net.HttpURLConnection;
import java.net.URL;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.Locale;
import java.util.UUID;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;

/**
 * Persistent Medifirst 1 km Background SOS Radar & Auto-Ringing Service.
 * Runs as an Android Foreground Service so nearby phones connected to the internet
 * receive real geodesic (<= 1000 m Haversine) SOS alerts and ring automatically on
 * AudioAttributes.USAGE_ALARM with full-screen wake intent — EVEN WHEN THE APP IS CLOSED.
 */
public class SosMonitorService extends Service {

    public static final String ACTION_START = "id.medifirst.app.ACTION_START_MONITOR";
    public static final String ACTION_STOP_ALARM = "id.medifirst.app.ACTION_STOP_ALARM";
    public static final String EXTRA_OPEN_ROUTE = "open_route";

    private static final String POLL_BASE_URL = "https://medifirst.up.railway.app/api/emergency/sos/active";
    private static final String PREFS_NAME = "medifirst_prefs";
    private static final String KEY_DEVICE_ID = "device_id";
    private static final String KEY_LAST_ALERT_SEQ = "last_alert_seq";

    private static final String CHANNEL_STANDBY = "medifirst_siaga_standby";
    private static final String CHANNEL_ALARM = "medifirst_sos_alarm_v2";
    private static final int NOTIF_ID_STANDBY = 1001;
    private static final int NOTIF_ID_ALARM = 2001;

    private static final Object ALARM_LOCK = new Object();
    private static MediaPlayer sMediaPlayer;
    private static Vibrator sVibrator;
    private static PowerManager.WakeLock sWakeLock;
    private static volatile boolean sRinging = false;

    private ScheduledExecutorService scheduler;
    private LocationManager locationManager;
    private LocationListener locationListener;

    private volatile Double lastLat = null;
    private volatile Double lastLng = null;
    private volatile int lastAlertedSeq = -1;

    public static void startMonitor(Context context) {
        Intent intent = new Intent(context, SosMonitorService.class);
        intent.setAction(ACTION_START);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(intent);
        } else {
            context.startService(intent);
        }
    }

    public static void saveDeviceId(Context context, String deviceId) {
        if (deviceId == null || deviceId.trim().isEmpty()) return;
        SharedPreferences prefs = context.getSharedPreferences(PREFS_NAME, MODE_PRIVATE);
        prefs.edit().putString(KEY_DEVICE_ID, deviceId.trim()).apply();
    }

    public static String getOrCreateDeviceId(Context context) {
        SharedPreferences prefs = context.getSharedPreferences(PREFS_NAME, MODE_PRIVATE);
        String id = prefs.getString(KEY_DEVICE_ID, null);
        if (id == null || id.trim().isEmpty()) {
            id = "android-" + UUID.randomUUID().toString().replace("-", "").substring(0, 12);
            prefs.edit().putString(KEY_DEVICE_ID, id).apply();
        }
        return id;
    }

    public static void stopRinging(Context context) {
        synchronized (ALARM_LOCK) {
            sRinging = false;
            if (sMediaPlayer != null) {
                try {
                    if (sMediaPlayer.isPlaying()) {
                        sMediaPlayer.stop();
                    }
                } catch (Exception ignored) {
                }
                try {
                    sMediaPlayer.release();
                } catch (Exception ignored) {
                }
                sMediaPlayer = null;
            }
            if (sVibrator != null) {
                try {
                    sVibrator.cancel();
                } catch (Exception ignored) {
                }
                sVibrator = null;
            }
            if (sWakeLock != null) {
                try {
                    if (sWakeLock.isHeld()) {
                        sWakeLock.release();
                    }
                } catch (Exception ignored) {
                }
                sWakeLock = null;
            }
        }
        try {
            NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
            if (nm != null) {
                nm.cancel(NOTIF_ID_ALARM);
            }
        } catch (Exception ignored) {
        }
    }

    @Override
    public void onCreate() {
        super.onCreate();
        createNotificationChannels();
        SharedPreferences prefs = getSharedPreferences(PREFS_NAME, MODE_PRIVATE);
        lastAlertedSeq = prefs.getInt(KEY_LAST_ALERT_SEQ, -1);
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        if (intent != null && ACTION_STOP_ALARM.equals(intent.getAction())) {
            stopRinging(this);
            return START_STICKY;
        }

        boolean hasLocationPerm = hasLocationPermission();
        Notification standbyNotif = buildStandbyNotification(hasLocationPerm);

        if (Build.VERSION.SDK_INT >= 29) {
            int fgType = ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC;
            if (hasLocationPerm) {
                fgType |= ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION;
            }
            startForeground(NOTIF_ID_STANDBY, standbyNotif, fgType);
        } else {
            startForeground(NOTIF_ID_STANDBY, standbyNotif);
        }

        if (hasLocationPerm) {
            startLocationUpdates();
        }

        ensurePollingStarted();
        return START_STICKY;
    }

    private boolean hasLocationPermission() {
        return checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
                || checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED;
    }

    @SuppressLint("MissingPermission")
    private void startLocationUpdates() {
        try {
            if (locationManager == null) {
                locationManager = (LocationManager) getSystemService(Context.LOCATION_SERVICE);
            }
            if (locationManager == null) return;

            // Seed immediately from last known GPS or Network location
            Location best = null;
            for (String provider : new String[]{LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER}) {
                try {
                    if (locationManager.isProviderEnabled(provider)) {
                        Location loc = locationManager.getLastKnownLocation(provider);
                        if (loc != null && (best == null || loc.getTime() > best.getTime())) {
                            best = loc;
                        }
                    }
                } catch (Exception ignored) {
                }
            }
            if (best != null) {
                lastLat = best.getLatitude();
                lastLng = best.getLongitude();
            }

            if (locationListener == null) {
                locationListener = new LocationListener() {
                    @Override
                    public void onLocationChanged(Location location) {
                        if (location != null) {
                            lastLat = location.getLatitude();
                            lastLng = location.getLongitude();
                        }
                    }

                    @Override
                    @SuppressWarnings("deprecation")
                    public void onStatusChanged(String provider, int status, Bundle extras) {
                    }

                    @Override
                    public void onProviderEnabled(String provider) {
                    }

                    @Override
                    public void onProviderDisabled(String provider) {
                    }
                };
                if (locationManager.isProviderEnabled(LocationManager.GPS_PROVIDER)) {
                    locationManager.requestLocationUpdates(
                            LocationManager.GPS_PROVIDER, 15000L, 15f, locationListener, Looper.getMainLooper());
                }
                if (locationManager.isProviderEnabled(LocationManager.NETWORK_PROVIDER)) {
                    locationManager.requestLocationUpdates(
                            LocationManager.NETWORK_PROVIDER, 20000L, 25f, locationListener, Looper.getMainLooper());
                }
            }
        } catch (Exception ignored) {
        }
    }

    private void ensurePollingStarted() {
        if (scheduler != null && !scheduler.isShutdown()) {
            return;
        }
        scheduler = Executors.newSingleThreadScheduledExecutor();
        scheduler.scheduleWithFixedDelay(this::pollOnce, 1, 3, TimeUnit.SECONDS);
    }

    private void pollOnce() {
        HttpURLConnection conn = null;
        try {
            String deviceId = getOrCreateDeviceId(this);
            StringBuilder urlSb = new StringBuilder(POLL_BASE_URL)
                    .append("?radius_m=1000&device_id=")
                    .append(URLEncoder.encode(deviceId, StandardCharsets.UTF_8.name()));
            Double lat = lastLat;
            Double lng = lastLng;
            if (lat != null && lng != null) {
                urlSb.append(String.format(Locale.US, "&lat=%.6f&lng=%.6f", lat, lng));
            }

            URL url = new URL(urlSb.toString());
            conn = (HttpURLConnection) url.openConnection();
            conn.setRequestMethod("GET");
            conn.setConnectTimeout(5000);
            conn.setReadTimeout(5000);
            conn.setUseCaches(false);
            conn.setRequestProperty("Cache-Control", "no-cache");

            if (conn.getResponseCode() != 200) {
                return;
            }

            StringBuilder body = new StringBuilder();
            try (BufferedReader reader = new BufferedReader(
                    new InputStreamReader(conn.getInputStream(), StandardCharsets.UTF_8))) {
                String line;
                while ((line = reader.readLine()) != null) {
                    body.append(line);
                }
            }

            JSONObject json = new JSONObject(body.toString());
            boolean active = json.optBoolean("active", false);
            int seq = json.optInt("seq", 0);
            boolean acknowledged = json.optBoolean("acknowledged", false);
            boolean shouldAlert = json.optBoolean("should_alert", false);

            if (!active || acknowledged) {
                if (sRinging) {
                    stopRinging(this);
                }
                return;
            }

            if (shouldAlert && seq > 0 && seq != lastAlertedSeq) {
                lastAlertedSeq = seq;
                getSharedPreferences(PREFS_NAME, MODE_PRIVATE)
                        .edit()
                        .putInt(KEY_LAST_ALERT_SEQ, seq)
                        .apply();

                JSONObject ev = json.optJSONObject("event");
                String patientName = "Pasien Darurat";
                String emergencyType = "DARURAT MEDIS";
                String address = "Lokasi dalam radius 1 km";
                if (ev != null) {
                    emergencyType = ev.optString("emergency_type", emergencyType);
                    JSONObject patient = ev.optJSONObject("patient");
                    if (patient != null) {
                        patientName = patient.optString("name", patientName);
                    }
                    JSONObject loc = ev.optJSONObject("location");
                    if (loc != null) {
                        address = loc.optString("address", address);
                    }
                }
                int distanceM = json.isNull("distance_m") ? -1 : json.optInt("distance_m", -1);
                int etaMin = json.isNull("eta_min") ? -1 : json.optInt("eta_min", -1);

                triggerEmergencyAlarm(patientName, emergencyType, distanceM, etaMin, address);
            }
        } catch (Exception ignored) {
            // Network glitches are expected on mobile; retry cleanly on next 3-second tick.
        } finally {
            if (conn != null) {
                conn.disconnect();
            }
        }
    }

    private void triggerEmergencyAlarm(
            String patientName,
            String emergencyType,
            int distanceM,
            int etaMin,
            String address) {
        synchronized (ALARM_LOCK) {
            // Stop any prior ringing instance before starting fresh
            if (sMediaPlayer != null) {
                try {
                    sMediaPlayer.stop();
                    sMediaPlayer.release();
                } catch (Exception ignored) {
                }
                sMediaPlayer = null;
            }
            sRinging = true;

            // Keep CPU awake so alarm plays reliably with screen off
            try {
                PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);
                if (pm != null) {
                    sWakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "medifirst:sos_alarm");
                    sWakeLock.acquire(90_000L);
                }
            } catch (Exception ignored) {
            }

            // Play bundled SOS alarm MP3 on ALARM audio stream (audible even on media mute)
            try {
                MediaPlayer mp = new MediaPlayer();
                AudioAttributes attrs = new AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build();
                mp.setAudioAttributes(attrs);
                android.content.res.AssetFileDescriptor afd = getResources().openRawResourceFd(R.raw.sos_alarm);
                if (afd != null) {
                    mp.setDataSource(afd.getFileDescriptor(), afd.getStartOffset(), afd.getLength());
                    afd.close();
                    mp.setLooping(true);
                    mp.prepare();
                    mp.start();
                    sMediaPlayer = mp;
                }
            } catch (Exception ignored) {
            }

            // Repeating emergency vibration pattern
            try {
                Vibrator vib;
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    VibratorManager vm = (VibratorManager) getSystemService(Context.VIBRATOR_MANAGER_SERVICE);
                    vib = vm != null ? vm.getDefaultVibrator() : null;
                } else {
                    @SuppressWarnings("deprecation")
                    Vibrator legacy = (Vibrator) getSystemService(Context.VIBRATOR_SERVICE);
                    vib = legacy;
                }
                if (vib != null && vib.hasVibrator()) {
                    long[] pattern = new long[]{0, 500, 200, 500, 200, 800, 400};
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        vib.vibrate(VibrationEffect.createWaveform(pattern, 0));
                    } else {
                        @SuppressWarnings("deprecation")
                        long[] p = pattern;
                        vib.vibrate(p, 0);
                    }
                    sVibrator = vib;
                }
            } catch (Exception ignored) {
            }
        }

        showEmergencyNotification(patientName, emergencyType, distanceM, etaMin, address);
    }

    private void showEmergencyNotification(
            String patientName,
            String emergencyType,
            int distanceM,
            int etaMin,
            String address) {
        Intent openIntent = new Intent(this, MainActivity.class);
        openIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_SINGLE_TOP | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        openIntent.putExtra(EXTRA_OPEN_ROUTE, "/#/sos-nakes");

        int piFlags = PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE;
        PendingIntent openPi = PendingIntent.getActivity(this, 10, openIntent, piFlags);

        Intent stopIntent = new Intent(this, SosAlarmReceiver.class);
        stopIntent.setAction(ACTION_STOP_ALARM);
        PendingIntent stopPi = PendingIntent.getBroadcast(this, 11, stopIntent, piFlags);

        String distText = distanceM >= 0
                ? String.format(Locale.US, "%d m (~%d mnt) · ", distanceM, Math.max(1, etaMin))
                : "Radius <= 1 km · ";
        String contentText = distText + patientName + " — " + emergencyType + " (" + address + ")";

        Notification.Builder nb = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
                ? new Notification.Builder(this, CHANNEL_ALARM)
                : new Notification.Builder(this);

        nb.setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle("🚨 DARURAT SOS 1 KM — " + patientName)
                .setContentText(contentText)
                .setStyle(new Notification.BigTextStyle().bigText(contentText))
                .setCategory(Notification.CATEGORY_ALARM)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .setOngoing(true)
                .setAutoCancel(false)
                .setContentIntent(openPi)
                .setFullScreenIntent(openPi, true)
                .addAction(new Notification.Action.Builder(null, "Bantu Sekarang", openPi).build())
                .addAction(new Notification.Action.Builder(null, "Matikan Alarm", stopPi).build());

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            @SuppressWarnings("deprecation")
            int maxPri = Notification.PRIORITY_MAX;
            nb.setPriority(maxPri);
        }

        NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm != null) {
            nm.notify(NOTIF_ID_ALARM, nb.build());
        }
    }

    private Notification buildStandbyNotification(boolean hasLocationPerm) {
        Intent openIntent = new Intent(this, MainActivity.class);
        openIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_SINGLE_TOP);
        PendingIntent openPi = PendingIntent.getActivity(
                this, 1, openIntent, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        String subtitle = hasLocationPerm
                ? "Siaga 24/7: Memantau sinyal darurat SOS dalam radius 1 km"
                : "Siaga aktif · Beri izin Lokasi GPS untuk filter jarak 1 km presisi";

        Notification.Builder nb = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
                ? new Notification.Builder(this, CHANNEL_STANDBY)
                : new Notification.Builder(this);

        nb.setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle("Medifirst Siaga 1 km Aktif")
                .setContentText(subtitle)
                .setOngoing(true)
                .setContentIntent(openPi);

        return nb.build();
    }

    private void createNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return;
        NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm == null) return;

        NotificationChannel standby = new NotificationChannel(
                CHANNEL_STANDBY,
                "Medifirst Siaga 1 km",
                NotificationManager.IMPORTANCE_LOW);
        standby.setDescription("Memantau darurat SOS radius 1 km di latar belakang meski aplikasi ditutup.");
        standby.setShowBadge(false);
        nm.createNotificationChannel(standby);

        NotificationChannel alarm = new NotificationChannel(
                CHANNEL_ALARM,
                "Alarm Darurat SOS 1 km",
                NotificationManager.IMPORTANCE_HIGH);
        alarm.setDescription("Peringatan darurat medis radius 1 km dengan suara alarm dan layar penuh.");
        alarm.setLockscreenVisibility(Notification.VISIBILITY_PUBLIC);
        alarm.enableVibration(true);
        alarm.setBypassDnd(true);
        // Sound is driven directly by MediaPlayer on USAGE_ALARM so it loops reliably until silenced
        alarm.setSound(null, null);
        nm.createNotificationChannel(alarm);
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }

    @Override
    public void onDestroy() {
        if (scheduler != null) {
            scheduler.shutdownNow();
            scheduler = null;
        }
        if (locationManager != null && locationListener != null) {
            try {
                locationManager.removeUpdates(locationListener);
            } catch (Exception ignored) {
            }
            locationListener = null;
        }
        stopRinging(this);
        super.onDestroy();
    }
}
