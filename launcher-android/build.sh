#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
[[ -n "$sdk" ]] || { echo "Set ANDROID_HOME to the Android SDK path." >&2; exit 1; }
tools="$sdk/build-tools/35.0.0"
platform="$sdk/platforms/android-35/android.jar"
output="${1:-$PWD/build}"
mkdir -p "$output"
output="$(cd "$output" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/gen" "$work/classes" "$work/dex"

"$tools/aapt2" compile --dir res -o "$work/resources.zip"
"$tools/aapt2" link --manifest AndroidManifest.xml -I "$platform" --java "$work/gen" -o "$work/resources.apk" "$work/resources.zip"
compiler=(javac --release 8)
if [[ -n "${AITROID_ECJ_JAR:-}" ]]; then
    compiler=(java -jar "$AITROID_ECJ_JAR" -8 -proc:none)
fi
"${compiler[@]}" -cp "$platform" -d "$work/classes" src/MainActivity.java "$work/gen/org/aitroid/launcher/R.java"
(cd "$work/classes" && zip -qr "$work/classes.jar" org)
"$tools/d8" --min-api 30 --lib "$platform" --output "$work/dex" "$work/classes.jar"
(cd "$work/dex" && zip -q "$work/resources.apk" classes.dex)
"$tools/zipalign" -f 4 "$work/resources.apk" "$work/aligned.apk"

key="${AITROID_KEYSTORE:-$output/aitroid-debug.p12}"
if [[ ! -f "$key" ]]; then
    keytool -genkeypair -keystore "$key" -storetype PKCS12 -storepass android -alias aitroid-test -keyalg RSA -keysize 2048 -validity 3650 -dname "CN=aiTRoiD Launcher Test" >/dev/null
fi
"$tools/apksigner" sign --ks "$key" --ks-pass pass:android --ks-key-alias aitroid-test --v4-signing-enabled false --out "$output/aiTRoiD_Launcher.apk" "$work/aligned.apk"
"$tools/apksigner" verify --verbose "$output/aiTRoiD_Launcher.apk"
