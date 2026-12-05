package org.aitroid.launcher;

import android.app.Activity;
import android.app.role.RoleManager;
import android.content.ActivityNotFoundException;
import android.content.ComponentName;
import android.content.Intent;
import android.content.pm.LauncherActivityInfo;
import android.content.pm.LauncherApps;
import android.content.pm.ShortcutInfo;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.Drawable;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.os.Process;
import android.os.UserHandle;
import android.provider.Settings;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.Gravity;
import android.view.KeyEvent;
import android.view.View;
import android.view.inputmethod.EditorInfo;
import android.widget.*;

import java.util.ArrayList;
import java.util.Collections;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;

public final class MainActivity extends Activity {
    private static final String TERMINAL = "org.lineageos.pcterminal";
    private static final String WAYLAND = "org.lineageos.pcwayland";
    private static final String DIAGNOSTICS = "org.lineageos.pcdiagnostics";
    private static final String LINUX_SHORTCUT = WAYLAND + ".category.LINUX_APP";
    private static final int TEXT = 0xffeffafa;
    private static final int MINT = 0xff80f2ee;

    private enum Group {
        ALL("Tümü"), ANDROID("Android"), LINUX("Linux"), SYSTEM("Sistem"), PINNED("Sabitlenenler");
        final String label;
        Group(String label) { this.label = label; }
    }

    private static final class Entry {
        final String id, title, detail;
        final Group group;
        final Drawable icon;
        final Runnable action;

        Entry(String id, String title, String detail, Group group, Drawable icon, Runnable action) {
            this.id = id;
            this.title = title;
            this.detail = detail;
            this.group = group;
            this.icon = icon;
            this.action = action;
        }
    }

    private final List<Entry> entries = new ArrayList<>();
    private final List<Entry> visible = new ArrayList<>();
    private final UserHandle user = Process.myUserHandle();
    private final Locale turkish = Locale.forLanguageTag("tr");
    private LauncherApps launcher;
    private Group filter = Group.ALL;
    private EditText search;
    private LinearLayout list;
    private TextView status;
    private Button homeRole;
    private final List<Button> filters = new ArrayList<>();

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        launcher = getSystemService(LauncherApps.class);
        buildDesktop();
    }

    @Override protected void onResume() {
        super.onResume();
        RoleManager roles = getSystemService(RoleManager.class);
        homeRole.setVisibility(roles.isRoleAvailable(RoleManager.ROLE_HOME) &&
            !roles.isRoleHeld(RoleManager.ROLE_HOME) ? View.VISIBLE : View.GONE);
        loadEntries();
        render();
    }

    private void buildDesktop() {
        FrameLayout desktop = new FrameLayout(this);
        ImageView wallpaper = new ImageView(this);
        wallpaper.setImageResource(R.drawable.desktop);
        wallpaper.setScaleType(ImageView.ScaleType.CENTER_CROP);
        desktop.addView(wallpaper, new FrameLayout.LayoutParams(-1, -1));

        LinearLayout panel = new LinearLayout(this);
        panel.setOrientation(LinearLayout.VERTICAL);
        panel.setPadding(dp(20), dp(14), dp(20), dp(12));
        panel.setBackground(surface(0xf21a272b, 20));
        FrameLayout.LayoutParams position = new FrameLayout.LayoutParams(
            Math.min(dp(620), getResources().getDisplayMetrics().widthPixels - dp(32)), -1);
        position.gravity = Gravity.START | Gravity.TOP;
        position.setMargins(dp(16), dp(16), dp(16), dp(16));
        desktop.addView(panel, position);
        desktop.setOnApplyWindowInsetsListener((view, insets) -> {
            android.graphics.Insets safe = insets.getInsets(
                android.view.WindowInsets.Type.systemBars() | android.view.WindowInsets.Type.displayCutout());
            position.setMargins(dp(16) + safe.left, dp(16) + safe.top, dp(16) + safe.right, dp(16) + safe.bottom);
            position.width = Math.min(dp(620), Math.max(dp(180), view.getWidth() - position.leftMargin - position.rightMargin));
            panel.setLayoutParams(position);
            return insets;
        });
        TextView heading = label("aiTRoiD_OS", 25, MINT);
        heading.setTypeface(Typeface.DEFAULT, Typeface.BOLD);
        panel.addView(heading);

        search = new EditText(this);
        search.setSingleLine(true);
        search.setTextColor(TEXT);
        search.setHintTextColor(0xffa8c6c7);
        search.setHint("Uygulama veya işlem ara");
        search.setImeOptions(EditorInfo.IME_ACTION_SEARCH);
        search.setPadding(dp(12), dp(8), dp(12), dp(8));
        search.setBackground(surface(0xff0d191d, 9));
        panel.addView(search, new LinearLayout.LayoutParams(-1, dp(46)));
        search.addTextChangedListener(new TextWatcher() {
            public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            public void onTextChanged(CharSequence s, int start, int before, int count) { render(); }
            public void afterTextChanged(Editable s) {}
        });
        search.setOnEditorActionListener((view, action, event) -> {
            boolean enter = event != null && (event.getKeyCode() == KeyEvent.KEYCODE_ENTER ||
                event.getKeyCode() == KeyEvent.KEYCODE_NUMPAD_ENTER);
            if (enter && event.getAction() == KeyEvent.ACTION_DOWN) return true;
            if ((enter || action == EditorInfo.IME_ACTION_SEARCH) && !visible.isEmpty()) {
                run(visible.get(0));
                return true;
            }
            return false;
        });

        HorizontalScrollView scroller = new HorizontalScrollView(this);
        scroller.setHorizontalScrollBarEnabled(false);
        LinearLayout tabs = new LinearLayout(this);
        scroller.addView(tabs);
        panel.addView(scroller, new LinearLayout.LayoutParams(-1, dp(52)));
        for (Group group : Group.values()) {
            Button tab = new Button(this);
            tab.setText(group.label);
            tab.setAllCaps(false);
            tab.setMinWidth(0);
            tab.setOnClickListener(view -> { filter = group; render(); });
            filters.add(tab);
            tabs.addView(tab, new LinearLayout.LayoutParams(-2, -1));
        }

        ScrollView results = new ScrollView(this);
        list = new LinearLayout(this);
        list.setOrientation(LinearLayout.VERTICAL);
        results.addView(list);
        panel.addView(results, new LinearLayout.LayoutParams(-1, 0, 1));
        status = label("", 13, MINT);
        status.setAccessibilityLiveRegion(View.ACCESSIBILITY_LIVE_REGION_POLITE);
        panel.addView(status);

        homeRole = new Button(this);
        homeRole.setText("Varsayılan başlatıcı olarak seç");
        homeRole.setAllCaps(false);
        homeRole.setOnClickListener(view -> {
            RoleManager roles = getSystemService(RoleManager.class);
            startActivityForResult(roles.createRequestRoleIntent(RoleManager.ROLE_HOME), 1);
        });
        panel.addView(homeRole);
        setContentView(desktop);
    }

    private void loadEntries() {
        entries.clear();
        addSystem("USB aygıtları", "Terminal açılır. USB aygıtlarını Terminal içinden seç.", TERMINAL);
        addSystem("Linux çalışma alanı", "Konteynerleri Terminal içinden aç veya kur.", TERMINAL);
        addSystem("Ses tanılama", "Tanılama açılır. Ses bölümünü seç.", DIAGNOSTICS);
        entries.add(new Entry("settings", "Ayarlar", "Android sistem ayarları", Group.SYSTEM,
            getDrawable(R.drawable.aitroid), () -> startActivity(new Intent(Settings.ACTION_SETTINGS))));

        List<Entry> installed = new ArrayList<>();
        for (LauncherActivityInfo app : launcher.getActivityList(null, user)) {
            ComponentName component = app.getComponentName();
            String pkg = component.getPackageName();
            if (pkg.equals(getPackageName()) || pkg.equals(WAYLAND)) continue;
            installed.add(new Entry("app:" + component.flattenToShortString(), app.getLabel().toString(),
                pkg, Group.ANDROID, app.getIcon(0), () -> launcher.startMainActivity(component, user, null, null)));
        }

        if (launcher.hasShortcutHostPermission()) {
            LauncherApps.ShortcutQuery query = new LauncherApps.ShortcutQuery().setPackage(WAYLAND)
                .setQueryFlags(LauncherApps.ShortcutQuery.FLAG_MATCH_DYNAMIC |
                    LauncherApps.ShortcutQuery.FLAG_MATCH_PINNED);
            try {
                List<ShortcutInfo> shortcuts = launcher.getShortcuts(query, user);
                if (shortcuts != null) for (ShortcutInfo item : shortcuts) {
                    if (!item.isEnabled() || item.getCategories() == null ||
                        !item.getCategories().contains(LINUX_SHORTCUT)) continue;
                    CharSequence label = item.getShortLabel();
                    installed.add(new Entry("linux:" + item.getId(), label == null ? item.getId() : label.toString(),
                        "PcWayland", Group.LINUX, launcher.getShortcutIconDrawable(item, 0),
                        () -> launcher.startShortcut(WAYLAND, item.getId(), null, null, user)));
                }
            } catch (IllegalStateException | SecurityException ignored) {
                // A HOME role change or a locked profile can invalidate this query.
            }
        }
        installed.sort((left, right) -> java.text.Collator.getInstance(turkish).compare(left.title, right.title));
        entries.addAll(installed);
    }

    private void addSystem(String title, String detail, String pkg) {
        entries.add(new Entry("system:" + title, title, detail, Group.SYSTEM, getDrawable(R.drawable.aitroid), () -> {
            List<LauncherActivityInfo> apps = launcher.getActivityList(pkg, user);
            if (apps.isEmpty()) throw new ActivityNotFoundException();
            launcher.startMainActivity(apps.get(0).getComponentName(), user, null, null);
        }));
    }

    private void render() {
        Set<String> pinned = pins();
        String query = search.getText().toString().trim().toLowerCase(turkish);
        for (int i = 0; i < filters.size(); i++) {
            boolean chosen = filter.ordinal() == i;
            filters.get(i).setSelected(chosen);
            filters.get(i).setTextColor(chosen ? MINT : TEXT);
        }
        list.removeAllViews();
        visible.clear();
        for (Entry entry : entries) {
            boolean pin = pinned.contains(entry.id);
            if (filter != Group.ALL && (filter == Group.PINNED ? !pin : filter != entry.group)) continue;
            if (!(entry.title + " " + entry.detail).toLowerCase(turkish).contains(query)) continue;
            visible.add(entry);
            Button row = new Button(this);
            row.setGravity(Gravity.START | Gravity.CENTER_VERTICAL);
            row.setAllCaps(false);
            row.setTextColor(TEXT);
            row.setText(entry.title + (pin ? "   ★" : "") + "\n" + entry.detail);
            row.setContentDescription(entry.title + ". " + entry.detail + (pin ? " Sabitlenmiş." : ""));
            Drawable icon = entry.icon;
            if (icon != null) {
                icon.setBounds(0, 0, dp(34), dp(34));
                row.setCompoundDrawablesRelative(icon, null, null, null);
                row.setCompoundDrawablePadding(dp(10));
            }
            row.setBackground(surface(0xff213338, 9));
            row.setPadding(dp(12), dp(7), dp(12), dp(7));
            row.setOnClickListener(view -> run(entry));
            row.setOnLongClickListener(view -> {
                Set<String> updated = pins();
                if (!updated.remove(entry.id)) updated.add(entry.id);
                getPreferences(MODE_PRIVATE).edit().putStringSet("pinned", updated).apply();
                render();
                status.setText(updated.contains(entry.id) ? "Sabitlendi" : "Sabitleme kaldırıldı");
                return true;
            });
            LinearLayout.LayoutParams spacing = new LinearLayout.LayoutParams(-1, -2);
            spacing.bottomMargin = dp(5);
            list.addView(row, spacing);
        }
        status.setText(!visible.isEmpty() ? "" : filter == Group.LINUX && !launcher.hasShortcutHostPermission()
            ? "Linux kısayolları için aiTRoiD’i varsayılan başlatıcı olarak seç."
            : "Eşleşen uygulama veya işlem bulunamadı.");
    }

    private Set<String> pins() {
        return new HashSet<>(getPreferences(MODE_PRIVATE).getStringSet("pinned", Collections.emptySet()));
    }

    private void run(Entry entry) {
        try {
            entry.action.run();
        } catch (ActivityNotFoundException | SecurityException | IllegalStateException error) {
            status.setText(entry.title + " açılamadı. Uygulamanın kurulu ve erişilebilir olduğunu kontrol et.");
        }
    }

    private TextView label(String value, int size, int color) {
        TextView view = new TextView(this);
        view.setText(value);
        view.setTextSize(size);
        view.setTextColor(color);
        return view;
    }

    private GradientDrawable surface(int color, int radius) {
        GradientDrawable drawable = new GradientDrawable();
        drawable.setColor(color);
        drawable.setCornerRadius(dp(radius));
        drawable.setStroke(dp(1), Color.rgb(55, 97, 101));
        return drawable;
    }

    private int dp(int value) {
        return Math.round(value * getResources().getDisplayMetrics().density);
    }
}
