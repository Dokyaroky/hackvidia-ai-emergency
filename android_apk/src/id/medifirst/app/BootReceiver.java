package id.medifirst.app;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

/**
 * Restarts the Medifirst 1 km SOS background monitor when the phone reboots.
 * Safely catches Android 14/15 foreground-service background launch restrictions.
 */
public class BootReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        if (intent != null && Intent.ACTION_BOOT_COMPLETED.equals(intent.getAction())) {
            try {
                SosMonitorService.startMonitor(context);
            } catch (Exception ignored) {
                // Android 15 may restrict dataSync FGS directly from BOOT_COMPLETED;
                // service starts automatically the next time user opens Medifirst.
            }
        }
    }
}
