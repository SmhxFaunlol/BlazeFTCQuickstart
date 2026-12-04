#!/bin/bash
# Builds libblaze_ftc_neutrino.so (what the blazeftc AAR loads) from the biobuzz-fixes fork,
# then repackages it into 24064-BioBuzz/libs/maven as dev.anygeneric:blazeftc:0.1.67.1.
#
# Needs: rustup nightly (on Windows use the *-msvc host), rust-src, targets armv7-linux-androideabi and
#        aarch64-linux-android, `cargo install cargo-ndk`, ANDROID_NDK_HOME pointing at an NDK (r27c works).
# Usage: ./build_biobuzz.sh [path/to/24064-BioBuzz]
set -euo pipefail
ROBOT_REPO="${1:-../24064-BioBuzz}"
TC="${BLAZE_TOOLCHAIN:-nightly}"
cargo update -p blaze_ftc
cargo +$TC ndk -t armeabi-v7a -o ./out build -Z build-std --release
RUSTFLAGS='-C target-cpu=cortex-a53' cargo +$TC ndk -t arm64-v8a -o ./out build -Z build-std --release

DEST="$ROBOT_REPO/libs/maven/dev/anygeneric/blazeftc/0.1.67.1"
mkdir -p "$DEST"
python3 - "$DEST/blazeftc-0.1.67.1.aar" ./out <<'PY'
import zipfile, sys, os, shutil, tempfile
dst, out = sys.argv[1:]
src = dst + ".prev"
shutil.copy(dst, src)  # reuse the Kotlin classes already in the existing AAR
zi = zipfile.ZipFile(src); zo = zipfile.ZipFile(dst, "w", zipfile.ZIP_DEFLATED)
for it in zi.infolist():
    data = zi.read(it.filename)
    if it.filename.endswith("libblaze_ftc_neutrino.so"):
        data = open(os.path.join(out, it.filename.split("/")[1], "libblaze_ftc_quickstart.so"), "rb").read()
        print("replaced", it.filename, len(data))
    zo.writestr(it, data)
zo.close(); zi.close(); os.remove(src)
PY
echo "Done. Rebuild the robot app in Android Studio (Gradle may need a 'Refresh dependencies')."
