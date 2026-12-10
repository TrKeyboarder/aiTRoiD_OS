package org.lineageos.pcpreferredapps;

import android.content.Context;
import android.content.SharedPreferences;

import java.io.File;
import java.util.List;

/**
 * Applies the default apps files once per person and per version of the files: the first start after an
 * update that adds or changes them. Only what Android would ask about is set, so a choice the person made
 * stays.
 */
final class PreferredApps {
    private static final String PREFS = "preferred_apps";
    private static final String KEY_STAMP = "applied_stamp";

    private PreferredApps() {}

    static void applyIfChanged(Context context) {
        final List<File> files = PreferredAppsFiles.find();
        final String stamp = PreferredAppsFiles.stampOf(files);
        final SharedPreferences prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
        if (stamp.equals(prefs.getString(KEY_STAMP, null))) {
            return;
        }
        final DefaultSetter setter = new DefaultSetter(context);
        files.stream()
                .flatMap(file -> PreferredAppsParser.read(file).stream())
                .forEach(setter::apply);
        prefs.edit().putString(KEY_STAMP, stamp).commit();
    }
}
