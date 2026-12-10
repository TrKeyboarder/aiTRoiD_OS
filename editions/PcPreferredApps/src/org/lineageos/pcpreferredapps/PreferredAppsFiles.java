package org.lineageos.pcpreferredapps;

import android.util.Log;

import java.io.File;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.Arrays;
import java.util.Comparator;
import java.util.HexFormat;
import java.util.List;
import java.util.Objects;
import java.util.stream.Stream;

/** The etc/preferred-apps files Android reads when a person is set up, in its partition order. */
final class PreferredAppsFiles {
    private static final String TAG = "PcPreferredApps";
    private static final List<String> DIRS = List.of(
            "/system/etc/preferred-apps",
            "/vendor/etc/preferred-apps",
            "/odm/etc/preferred-apps",
            "/product/etc/preferred-apps",
            "/system_ext/etc/preferred-apps");

    private PreferredAppsFiles() {}

    static List<File> find() {
        return DIRS.stream()
                .map(File::new)
                .flatMap(PreferredAppsFiles::listXml)
                .toList();
    }

    /** Changes whenever a file is added, removed or edited. */
    static String stampOf(List<File> files) {
        final MessageDigest digest = sha256();
        files.forEach(file -> {
            digest.update(file.getPath().getBytes(StandardCharsets.UTF_8));
            digest.update(readBytes(file));
        });
        return HexFormat.of().formatHex(digest.digest());
    }

    private static Stream<File> listXml(File dir) {
        final File[] files = Objects.requireNonNullElse(dir.listFiles(), new File[0]);
        return Arrays.stream(files)
                .filter(file -> file.isFile() && file.getName().endsWith(".xml"))
                .sorted(Comparator.comparing(File::getName));
    }

    private static byte[] readBytes(File file) {
        try {
            return Files.readAllBytes(file.toPath());
        } catch (IOException e) {
            Log.w(TAG, "Cannot read " + file, e);
            return new byte[0];
        }
    }

    private static MessageDigest sha256() {
        try {
            return MessageDigest.getInstance("SHA-256");
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }
}
