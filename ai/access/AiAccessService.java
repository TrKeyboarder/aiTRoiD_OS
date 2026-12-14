package org.lineageos.aitroidai;

import android.accessibilityservice.AccessibilityService;
import android.view.accessibility.AccessibilityEvent;
import android.view.accessibility.AccessibilityWindowInfo;

import java.util.Collections;
import java.util.List;

/**
 * aiTRoiD AI accessibility bridge (system app, pre-enabled by the ROM).
 *
 * This is the in-system equivalent of Buddy's AccessibilityService: it lets
 * the AI engine read the focused window tree and perform taps/swipes/typing
 * on real and virtual displays. Unlike a stock-phone app it does not need
 * the user to hunt through Settings: first-boot provisioning enables it
 * (see README.md in this directory), and the user can turn it off there.
 *
 * The engine never talks to this class directly. AiEngine (native service)
 * exposes window/input tools over its token-gated MCP broker; this service
 * is the Android-side actuator those tools call into. Every actuation still
 * goes through the PolicyEngine tiers in ai/POLICY.md.
 */
public class AiAccessService extends AccessibilityService {

    private static volatile AiAccessService instance;

    public static AiAccessService getInstance() {
        return instance;
    }

    @Override
    public void onServiceConnected() {
        instance = this;
    }

    @Override
    public void onAccessibilityEvent(AccessibilityEvent event) {
        // Intentionally empty in v1: the engine polls window snapshots on
        // demand (read_screen tool) instead of streaming every event, which
        // keeps CPU use near zero while the assistant is idle.
    }

    @Override
    public void onInterrupt() {
        // No-op: interruption is a normal lifecycle signal, not an error.
    }

    @Override
    public void onDestroy() {
        if (instance == this) {
            instance = null;
        }
        super.onDestroy();
    }

    /** Windows on every display (virtual agent displays included), API 34+. */
    public List<AccessibilityWindowInfo> windowsOnAllDisplays() {
        try {
            List<AccessibilityWindowInfo> wins = getWindowsOnAllDisplays();
            return wins != null ? wins : Collections.emptyList();
        } catch (NoSuchMethodError e) {
            AccessibilityWindowInfo root = getRootInActiveWindow();
            return root != null ? List.of(root) : Collections.emptyList();
        }
    }
}
