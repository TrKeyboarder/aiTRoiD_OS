package org.lineageos.pcpreferredapps;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

/** Each person's start: their default apps, off the main thread. */
public final class BootReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        if (!Intent.ACTION_BOOT_COMPLETED.equals(intent.getAction())) {
            return;
        }
        final PendingResult result = goAsync();
        new Thread(() -> {
            try {
                PreferredApps.applyIfChanged(context);
            } finally {
                result.finish();
            }
        }, "PcPreferredApps").start();
    }
}
