package id.medifirst.app;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

/**
 * Handles the "Matikan Alarm" notification action button so a nearby responder
 * can silence the SOS alarm immediately without even unlocking the app first.
 */
public class SosAlarmReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        if (intent != null && SosMonitorService.ACTION_STOP_ALARM.equals(intent.getAction())) {
            SosMonitorService.stopRinging(context);
        }
    }
}
