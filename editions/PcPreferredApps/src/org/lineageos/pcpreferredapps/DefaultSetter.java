package org.lineageos.pcpreferredapps;

import android.app.AppGlobals;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.pm.IPackageManager;
import android.content.pm.PackageManager;
import android.content.pm.ResolveInfo;
import android.net.Uri;
import android.os.RemoteException;
import android.util.Log;

import java.util.Collections;
import java.util.List;
import java.util.Objects;
import java.util.Set;

/**
 * Makes an entry's component the default for each intent its filter stands for, the way Android does when a
 * person is set up (one preferred activity per scheme and type, over every app that can open it), but only
 * where Android would ask which app to use: when one app opens it, or the person already chose, nothing
 * changes.
 */
final class DefaultSetter {
    private static final String TAG = "PcPreferredApps";
    // Content URIs carry an authority; filters that ask for one (any host) match this placeholder.
    private static final String AUTHORITY = "preferred.apps";

    private final PackageManager mPackages;
    private final IPackageManager mService = AppGlobals.getPackageManager();
    private final int mUserId;

    DefaultSetter(Context context) {
        mPackages = context.getPackageManager();
        mUserId = context.getUserId();
    }

    void apply(PreferredAppsParser.Entry entry) {
        final PreferredAppsParser.Filter filter = entry.filter();
        if (filter.actions().isEmpty()) {
            return;
        }
        final List<String> schemes = orNone(filter.schemes());
        final List<String> types = orNone(filter.types());
        schemes.forEach(scheme -> types.forEach(type -> applyOne(entry.component(), filter, scheme, type)));
    }

    private void applyOne(ComponentName component, PreferredAppsParser.Filter filter, String scheme,
            String type) {
        final boolean defaultOnly = filter.categories().contains(Intent.CATEGORY_DEFAULT);
        final int flags = defaultOnly ? PackageManager.MATCH_DEFAULT_ONLY : 0;
        final Intent intent = buildIntent(filter, scheme, type);
        final List<ResolveInfo> handlers = mPackages.queryIntentActivities(intent, flags);
        final ResolveInfo target = findComponent(handlers, component);
        if (target == null || isDecided(intent, flags, handlers)) {
            return;
        }
        save(buildFilter(intent, defaultOnly, scheme, type), target.match, componentsOf(handlers), component);
    }

    /** One app opens it, or the person chose one: Android does not ask. */
    private boolean isDecided(Intent intent, int flags, List<ResolveInfo> handlers) {
        final ResolveInfo current = mPackages.resolveActivity(intent, flags);
        return current != null && findComponent(handlers, componentOf(current)) != null;
    }

    private void save(IntentFilter filter, int match, ComponentName[] set, ComponentName component) {
        try {
            mService.addPreferredActivity(filter, match, set, component, mUserId, true);
        } catch (RemoteException e) {
            Log.w(TAG, "Cannot set " + component.flattenToShortString(), e);
        }
    }

    private static Intent buildIntent(PreferredAppsParser.Filter filter, String scheme, String type) {
        final Intent intent = new Intent(filter.actions().get(0));
        filter.categories().stream()
                .filter(category -> !Intent.CATEGORY_DEFAULT.equals(category))
                .forEach(intent::addCategory);
        final Uri data = scheme == null ? null : new Uri.Builder().scheme(scheme).authority(AUTHORITY).build();
        intent.setDataAndType(data, type);
        return intent;
    }

    private static IntentFilter buildFilter(Intent intent, boolean defaultOnly, String scheme, String type) {
        final IntentFilter filter = new IntentFilter(intent.getAction());
        Objects.requireNonNullElse(intent.getCategories(), Set.<String>of()).forEach(filter::addCategory);
        if (defaultOnly) {
            filter.addCategory(Intent.CATEGORY_DEFAULT);
        }
        if (scheme != null) {
            filter.addDataScheme(scheme);
        }
        if (type != null) {
            addType(filter, type);
        }
        return filter;
    }

    private static void addType(IntentFilter filter, String type) {
        try {
            filter.addDataType(type);
        } catch (IntentFilter.MalformedMimeTypeException e) {
            Log.w(TAG, "Skipping type " + type, e);
        }
    }

    private static ResolveInfo findComponent(List<ResolveInfo> handlers, ComponentName component) {
        return handlers.stream()
                .filter(handler -> componentOf(handler).equals(component))
                .findFirst()
                .orElse(null);
    }

    private static ComponentName[] componentsOf(List<ResolveInfo> handlers) {
        return handlers.stream().map(DefaultSetter::componentOf).toArray(ComponentName[]::new);
    }

    private static ComponentName componentOf(ResolveInfo info) {
        return new ComponentName(info.activityInfo.packageName, info.activityInfo.name);
    }

    /** A filter without schemes or types stands for intents without them: one null entry. */
    private static List<String> orNone(List<String> values) {
        return values.isEmpty() ? Collections.singletonList(null) : values;
    }
}
