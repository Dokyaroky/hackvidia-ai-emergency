package id.medifirst.app;

import android.Manifest;
import android.annotation.SuppressLint;
import android.app.Activity;
import android.bluetooth.BluetoothAdapter;
import android.bluetooth.BluetoothDevice;
import android.bluetooth.BluetoothGatt;
import android.bluetooth.BluetoothGattCallback;
import android.bluetooth.BluetoothGattCharacteristic;
import android.bluetooth.BluetoothGattDescriptor;
import android.bluetooth.BluetoothGattService;
import android.bluetooth.BluetoothManager;
import android.bluetooth.BluetoothProfile;
import android.bluetooth.le.BluetoothLeScanner;
import android.bluetooth.le.ScanCallback;
import android.bluetooth.le.ScanFilter;
import android.bluetooth.le.ScanResult;
import android.bluetooth.le.ScanSettings;
import android.content.Context;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.os.ParcelUuid;
import android.webkit.WebView;

import org.json.JSONObject;

import java.util.Collections;
import java.util.UUID;

/**
 * Real Native Android BLE GATT Smartwatch Bridge for Medifirst.
 * Scans and connects to real Bluetooth Low Energy smartwatches / heart-rate bands
 * implementing standard GATT profiles:
 *   - 0x180D Heart Rate Service -> 0x2A37 Heart Rate Measurement
 *   - 0x1822 Pulse Oximeter Service -> 0x2A5F PLX Continuous Measurement
 *   - 0x180F Battery Service -> 0x2A19 Battery Level
 * NEVER fabricates or mocks heart rate / SpO2 readings when disconnected.
 */
public class MedifirstBleBridge {

    private static final UUID UUID_HR_SERVICE = UUID.fromString("0000180d-0000-1000-8000-00805f9b34fb");
    private static final UUID UUID_HR_MEASUREMENT = UUID.fromString("00002a37-0000-1000-8000-00805f9b34fb");
    private static final UUID UUID_PLX_SERVICE = UUID.fromString("00001822-0000-1000-8000-00805f9b34fb");
    private static final UUID UUID_PLX_CONTINUOUS = UUID.fromString("00002a5f-0000-1000-8000-00805f9b34fb");
    private static final UUID UUID_BATTERY_SERVICE = UUID.fromString("0000180f-0000-1000-8000-00805f9b34fb");
    private static final UUID UUID_BATTERY_LEVEL = UUID.fromString("00002a19-0000-1000-8000-00805f9b34fb");
    private static final UUID UUID_CCCD = UUID.fromString("00002902-0000-1000-8000-00805f9b34fb");

    private static final long SCAN_TIMEOUT_MS = 12_000L;

    private final Activity activity;
    private final WebView webView;
    private final Handler mainHandler = new Handler(Looper.getMainLooper());

    private BluetoothLeScanner scanner;
    private BluetoothGatt activeGatt;
    private boolean scanning = false;
    private String connectedName = null;
    private Integer lastBatteryPct = null;
    private boolean pendingPlxSubscribe = false;
    private boolean pendingBatteryRead = false;

    private final Runnable scanTimeoutRunnable = new Runnable() {
        @Override
        public void run() {
            if (scanning) {
                stopScanInternal();
                emitBleEvent("disconnected", null, null, null, null,
                        "Tidak ada smartwatch BLE Heart Rate (0x180D) terdeteksi. Aktifkan 'Broadcast Heart Rate' pada smartwatch Anda lalu coba lagi.");
            }
        }
    };

    public MedifirstBleBridge(Activity activity, WebView webView) {
        this.activity = activity;
        this.webView = webView;
    }

    public boolean hasBlePermissions() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            return activity.checkSelfPermission(Manifest.permission.BLUETOOTH_SCAN) == PackageManager.PERMISSION_GRANTED
                    && activity.checkSelfPermission(Manifest.permission.BLUETOOTH_CONNECT) == PackageManager.PERMISSION_GRANTED;
        }
        return activity.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED;
    }

    @SuppressLint("MissingPermission")
    public void connect() {
        mainHandler.post(() -> {
            if (!hasBlePermissions()) {
                emitBleEvent("error", null, null, null, null,
                        "Izin Bluetooth belum diberikan. Izinkan Bluetooth & Lokasi pada dialog Android lalu coba lagi.");
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    activity.requestPermissions(new String[]{
                            Manifest.permission.BLUETOOTH_SCAN,
                            Manifest.permission.BLUETOOTH_CONNECT
                    }, 1005);
                } else {
                    activity.requestPermissions(new String[]{
                            Manifest.permission.ACCESS_FINE_LOCATION
                    }, 1005);
                }
                return;
            }

            BluetoothManager bm = (BluetoothManager) activity.getSystemService(Context.BLUETOOTH_SERVICE);
            BluetoothAdapter adapter = bm != null ? bm.getAdapter() : null;
            if (adapter == null) {
                emitBleEvent("unsupported", null, null, null, null,
                        "Perangkat ini tidak memiliki modul Bluetooth Low Energy (BLE).");
                return;
            }
            if (!adapter.isEnabled()) {
                emitBleEvent("error", null, null, null, null,
                        "Bluetooth mati. Nyalakan Bluetooth di pengaturan HP Anda lalu tekan Hubungkan kembali.");
                return;
            }

            disconnectInternal(false);

            scanner = adapter.getBluetoothLeScanner();
            if (scanner == null) {
                emitBleEvent("error", null, null, null, null,
                        "Scanner BLE belum siap. Pastikan Bluetooth aktif dan coba lagi.");
                return;
            }

            emitBleEvent("scanning", null, null, null, null, null);
            scanning = true;

            ScanFilter hrFilter = new ScanFilter.Builder()
                    .setServiceUuid(new ParcelUuid(UUID_HR_SERVICE))
                    .build();
            ScanSettings settings = new ScanSettings.Builder()
                    .setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY)
                    .build();

            try {
                scanner.startScan(Collections.singletonList(hrFilter), settings, scanCallback);
                mainHandler.removeCallbacks(scanTimeoutRunnable);
                mainHandler.postDelayed(scanTimeoutRunnable, SCAN_TIMEOUT_MS);
            } catch (Exception e) {
                scanning = false;
                emitBleEvent("error", null, null, null, null, "Gagal memulai pemindaian BLE: " + e.getMessage());
            }
        });
    }

    public void disconnect() {
        mainHandler.post(() -> disconnectInternal(true));
    }

    @SuppressLint("MissingPermission")
    private void stopScanInternal() {
        mainHandler.removeCallbacks(scanTimeoutRunnable);
        if (scanning && scanner != null) {
            try {
                scanner.stopScan(scanCallback);
            } catch (Exception ignored) {
            }
        }
        scanning = false;
    }

    @SuppressLint("MissingPermission")
    private void disconnectInternal(boolean emitEvent) {
        stopScanInternal();
        if (activeGatt != null) {
            try {
                activeGatt.disconnect();
            } catch (Exception ignored) {
            }
            try {
                activeGatt.close();
            } catch (Exception ignored) {
            }
            activeGatt = null;
        }
        connectedName = null;
        lastBatteryPct = null;
        pendingPlxSubscribe = false;
        pendingBatteryRead = false;
        if (emitEvent) {
            emitBleEvent("disconnected", null, null, null, null, null);
        }
    }

    private final ScanCallback scanCallback = new ScanCallback() {
        @SuppressLint("MissingPermission")
        @Override
        public void onScanResult(int callbackType, ScanResult result) {
            if (!scanning || result == null || result.getDevice() == null) return;
            stopScanInternal();
            BluetoothDevice device = result.getDevice();
            String name = device.getName();
            if (name == null || name.trim().isEmpty()) {
                name = "Smartwatch BLE (" + device.getAddress() + ")";
            }
            connectedName = name;
            try {
                activeGatt = device.connectGatt(activity, false, gattCallback, BluetoothDevice.TRANSPORT_LE);
            } catch (Exception e) {
                emitBleEvent("error", null, null, null, null, "Gagal menghubungkan GATT: " + e.getMessage());
            }
        }

        @Override
        public void onScanFailed(int errorCode) {
            stopScanInternal();
            emitBleEvent("error", null, null, null, null,
                    "Pemindaian BLE gagal (kode " + errorCode + "). Pastikan Bluetooth dan Lokasi aktif.");
        }
    };

    private final BluetoothGattCallback gattCallback = new BluetoothGattCallback() {
        @SuppressLint("MissingPermission")
        @Override
        public void onConnectionStateChange(BluetoothGatt gatt, int status, int newState) {
            if (newState == BluetoothProfile.STATE_CONNECTED && status == BluetoothGatt.GATT_SUCCESS) {
                emitBleEvent("connected", connectedName, null, null, lastBatteryPct, null);
                gatt.discoverServices();
            } else if (newState == BluetoothProfile.STATE_DISCONNECTED) {
                try {
                    gatt.close();
                } catch (Exception ignored) {
                }
                if (activeGatt == gatt) {
                    activeGatt = null;
                }
                String oldName = connectedName;
                connectedName = null;
                lastBatteryPct = null;
                emitBleEvent("disconnected", oldName, null, null, null, "Koneksi smartwatch terputus.");
            }
        }

        @SuppressLint("MissingPermission")
        @Override
        public void onServicesDiscovered(BluetoothGatt gatt, int status) {
            if (status != BluetoothGatt.GATT_SUCCESS) {
                emitBleEvent("error", connectedName, null, null, null, "Layanan GATT tidak dapat dibaca.");
                return;
            }
            BluetoothGattService plxSvc = gatt.getService(UUID_PLX_SERVICE);
            pendingPlxSubscribe = plxSvc != null && plxSvc.getCharacteristic(UUID_PLX_CONTINUOUS) != null;
            BluetoothGattService batSvc = gatt.getService(UUID_BATTERY_SERVICE);
            pendingBatteryRead = batSvc != null && batSvc.getCharacteristic(UUID_BATTERY_LEVEL) != null;

            BluetoothGattService hrSvc = gatt.getService(UUID_HR_SERVICE);
            if (hrSvc != null) {
                BluetoothGattCharacteristic hrChar = hrSvc.getCharacteristic(UUID_HR_MEASUREMENT);
                if (hrChar != null) {
                    enableNotification(gatt, hrChar);
                    return;
                }
            }
            emitBleEvent("error", connectedName, null, null, null,
                    "Perangkat terhubung tetapi tidak menyediakan karakteristik Heart Rate (0x2A37).");
        }

        @SuppressLint("MissingPermission")
        @Override
        public void onDescriptorWrite(BluetoothGatt gatt, BluetoothGattDescriptor descriptor, int status) {
            if (pendingPlxSubscribe) {
                pendingPlxSubscribe = false;
                BluetoothGattService plxSvc = gatt.getService(UUID_PLX_SERVICE);
                if (plxSvc != null) {
                    BluetoothGattCharacteristic plxChar = plxSvc.getCharacteristic(UUID_PLX_CONTINUOUS);
                    if (plxChar != null) {
                        enableNotification(gatt, plxChar);
                        return;
                    }
                }
            }
            if (pendingBatteryRead) {
                pendingBatteryRead = false;
                BluetoothGattService batSvc = gatt.getService(UUID_BATTERY_SERVICE);
                if (batSvc != null) {
                    BluetoothGattCharacteristic batChar = batSvc.getCharacteristic(UUID_BATTERY_LEVEL);
                    if (batChar != null) {
                        gatt.readCharacteristic(batChar);
                    }
                }
            }
        }

        @Override
        @SuppressWarnings("deprecation")
        public void onCharacteristicRead(BluetoothGatt gatt, BluetoothGattCharacteristic characteristic, int status) {
            if (status == BluetoothGatt.GATT_SUCCESS && characteristic != null) {
                handleCharacteristicValue(characteristic.getUuid(), characteristic.getValue());
            }
        }

        @Override
        public void onCharacteristicRead(BluetoothGatt gatt, BluetoothGattCharacteristic characteristic, byte[] value, int status) {
            if (status == BluetoothGatt.GATT_SUCCESS && characteristic != null) {
                handleCharacteristicValue(characteristic.getUuid(), value);
            }
        }

        @Override
        @SuppressWarnings("deprecation")
        public void onCharacteristicChanged(BluetoothGatt gatt, BluetoothGattCharacteristic characteristic) {
            if (characteristic != null) {
                handleCharacteristicValue(characteristic.getUuid(), characteristic.getValue());
            }
        }

        @Override
        public void onCharacteristicChanged(BluetoothGatt gatt, BluetoothGattCharacteristic characteristic, byte[] value) {
            if (characteristic != null) {
                handleCharacteristicValue(characteristic.getUuid(), value);
            }
        }
    };

    @SuppressLint("MissingPermission")
    private void enableNotification(BluetoothGatt gatt, BluetoothGattCharacteristic ch) {
        gatt.setCharacteristicNotification(ch, true);
        BluetoothGattDescriptor cccd = ch.getDescriptor(UUID_CCCD);
        if (cccd != null) {
            if (Build.VERSION.SDK_INT >= 33) {
                gatt.writeDescriptor(cccd, BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE);
            } else {
                @SuppressWarnings("deprecation")
                boolean ignored = cccd.setValue(BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE);
                @SuppressWarnings("deprecation")
                boolean written = gatt.writeDescriptor(cccd);
            }
        }
    }

    private void handleCharacteristicValue(UUID uuid, byte[] value) {
        if (uuid == null || value == null || value.length == 0) return;

        if (UUID_HR_MEASUREMENT.equals(uuid) && value.length >= 2) {
            int flags = value[0] & 0xFF;
            boolean is16Bit = (flags & 0x01) != 0;
            int bpm;
            if (is16Bit && value.length >= 3) {
                bpm = (value[1] & 0xFF) | ((value[2] & 0xFF) << 8);
            } else {
                bpm = value[1] & 0xFF;
            }
            if (bpm > 0 && bpm < 250) {
                emitBleEvent("connected", connectedName, (double) bpm, null, lastBatteryPct, null);
            }
        } else if (UUID_PLX_CONTINUOUS.equals(uuid) && value.length >= 3) {
            int raw = (value[1] & 0xFF) | ((value[2] & 0xFF) << 8);
            int spo2 = raw & 0x0FFF;
            if (spo2 >= 50 && spo2 <= 100) {
                emitBleEvent("connected", connectedName, null, (double) spo2, lastBatteryPct, null);
            }
        } else if (UUID_BATTERY_LEVEL.equals(uuid)) {
            int bat = value[0] & 0xFF;
            if (bat >= 0 && bat <= 100) {
                lastBatteryPct = bat;
                emitBleEvent("connected", connectedName, null, null, lastBatteryPct, null);
            }
        }
    }

    private void emitBleEvent(
            String status,
            String deviceName,
            Double hrBpm,
            Double spo2Pct,
            Integer batteryPct,
            String error) {
        try {
            JSONObject obj = new JSONObject();
            obj.put("status", status);
            if (deviceName != null) obj.put("deviceName", deviceName);
            if (hrBpm != null) obj.put("hrBpm", hrBpm);
            if (spo2Pct != null) obj.put("spo2Pct", spo2Pct);
            if (batteryPct != null) obj.put("batteryPct", batteryPct);
            if (error != null) obj.put("error", error);
            final String payload = obj.toString();
            mainHandler.post(() -> {
                if (webView != null) {
                    webView.evaluateJavascript(
                            "window.__medifirstBleEvent && window.__medifirstBleEvent(" + payload + ");",
                            null);
                }
            });
        } catch (Exception ignored) {
        }
    }

    public void destroy() {
        disconnectInternal(false);
    }
}
