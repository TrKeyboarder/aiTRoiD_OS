package org.lineageos.pcpreferredapps;

import android.content.ComponentName;
import android.util.Log;
import android.util.Xml;

import org.xmlpull.v1.XmlPullParser;
import org.xmlpull.v1.XmlPullParserException;

import java.io.File;
import java.io.FileInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.function.Function;

/**
 * Reads a preferred-apps file: {@code <item name="package/.Activity">} with {@code <filter>}s of
 * {@code action}, {@code cat}, {@code scheme} and {@code type}, the parts these files use.
 */
final class PreferredAppsParser {
    private static final String TAG = "PcPreferredApps";

    /** The parts of one {@code <filter>}, as written (types keep their "/*"). */
    record Filter(List<String> actions, List<String> categories, List<String> schemes, List<String> types) {
        Filter() {
            this(new ArrayList<>(), new ArrayList<>(), new ArrayList<>(), new ArrayList<>());
        }
    }

    /** One component and one of its filters. */
    record Entry(ComponentName component, Filter filter) {}

    private static final Map<String, Function<Filter, List<String>>> FILTER_PARTS = Map.of(
            "action", Filter::actions,
            "cat", Filter::categories,
            "scheme", Filter::schemes,
            "type", Filter::types);

    private PreferredAppsParser() {}

    static List<Entry> read(File file) {
        try (InputStream in = new FileInputStream(file)) {
            final XmlPullParser parser = Xml.newPullParser();
            parser.setInput(in, null);
            return readEntries(parser);
        } catch (IOException | XmlPullParserException e) {
            Log.w(TAG, "Skipping " + file, e);
            return List.of();
        }
    }

    private static List<Entry> readEntries(XmlPullParser parser)
            throws IOException, XmlPullParserException {
        final List<Entry> entries = new ArrayList<>();
        ComponentName component = null;
        Filter filter = null;
        for (int type = parser.next(); type != XmlPullParser.END_DOCUMENT; type = parser.next()) {
            final String tag = parser.getName();
            if (type == XmlPullParser.END_TAG && "filter".equals(tag) && component != null && filter != null) {
                entries.add(new Entry(component, filter));
            }
            if (type != XmlPullParser.START_TAG) {
                continue;
            }
            final String name = parser.getAttributeValue(null, "name");
            if ("item".equals(tag)) {
                component = ComponentName.unflattenFromString(String.valueOf(name));
            }
            if ("filter".equals(tag)) {
                filter = new Filter();
            }
            final Function<Filter, List<String>> part = FILTER_PARTS.get(tag);
            if (part != null && filter != null && name != null) {
                part.apply(filter).add(name);
            }
        }
        return entries;
    }
}
