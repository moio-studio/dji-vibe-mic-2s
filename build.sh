#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export MACOSX_DEPLOYMENT_TARGET=26.0
target="$(uname -m)-apple-macosx$MACOSX_DEPLOYMENT_TARGET"
if [[ -z "${LIBUSB_PREFIX:-}" ]]; then
    ./usb-library.sh
    LIBUSB_PREFIX="$PWD/.build/usb"
fi
prefix="$LIBUSB_PREFIX"
if [[ ! -f "$prefix/include/libusb-1.0/libusb.h" || ! -f "$prefix/lib/libusb-1.0.0.dylib" ]]; then
    echo 'Set LIBUSB_PREFIX to a valid installation or unset it for the bundled source.' >&2
    exit 1
fi

mkdir -p .build
swiftc -target "$target" -O -whole-module-optimization -parse-as-library -module-name RemoteCore -emit-module \
    -emit-module-path .build/RemoteCore.swiftmodule -emit-library -static \
    Sources/Core/*.swift -o .build/libRemoteCore.a
if [[ "${1:-}" == --core-only ]]; then exit 0; fi

app=".build/Vibe Mic 2S.app"
out="$app/Contents"
exe="$out/MacOS/VibeMic2S"
library=libusb-1.0.0.dylib
embedded="$out/Frameworks/$library"
install_name="@executable_path/../Frameworks/$library"
mkdir -p "$out/MacOS" "$out/Resources/Licenses" "$out/Frameworks"
cp -X Resources/Info.plist "$out/"
cp -X Resources/{AppIcon.icns,Transmitter.metal,Transmitter.png,Inlay.png} "$out/Resources/"
for region in en ja zh-Hans; do
    mkdir -p "$out/Resources/$region.lproj"
    cp -X "Resources/$region.lproj/InfoPlist.strings" "$out/Resources/$region.lproj/"
done
cp -X Licenses/*.txt "$out/Resources/Licenses/"
cp -X NOTICE.md "$out/Resources/"

# Change only the bundled copy. The linker picks up its new install name.
cp -Xf "$prefix/lib/$library" "$embedded"
chmod u+w "$embedded"
minimum=$(otool -arch "$(uname -m)" -l "$embedded" | awk '$1=="minos" {print $2}')
if [[ -n "$minimum" && "$minimum" != 26.0 ]] && (( ${minimum%%.*} >= 26 )); then
    echo "This libusb requires macOS $minimum. Use LIBUSB_PREFIX to select a different build." >&2
    plutil -replace LSMinimumSystemVersion -string "$minimum" "$out/Info.plist"
fi
if codesign -d "$embedded" 2>/dev/null; then codesign --remove-signature "$embedded"; fi
install_name_tool -id "$install_name" "$embedded"
sign_identity="${CODESIGN_IDENTITY:--}"
codesign --force --sign "$sign_identity" --timestamp=none "$embedded"

clang++ -std=c++17 -Wall -O2 -I"$prefix/include/libusb-1.0" \
    -c Sources/Bridge/power.cpp -o .build/power.o
swiftc -target "$target" -O -whole-module-optimization -parse-as-library -default-isolation MainActor \
    -import-objc-header Sources/Bridge/api.h -I .build -L .build -lRemoteCore -lc++ \
    Sources/App/*.swift .build/power.o "$embedded" \
    -framework IOKit -framework Security -framework CoreFoundation -o "$exe"
otool -L "$exe" | grep -F "$install_name ("
# Synced folders may reattach FinderInfo between signing and verification.
# Sign the freshly built bundle in a private staging directory first.
stage=$(mktemp -d "${TMPDIR:-/tmp}/VibeMic2S.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
staged="$stage/Vibe Mic 2S.app"
ditto --norsrc --noextattr "$app" "$staged"
codesign --force --sign "$sign_identity" --timestamp=none "$staged"
codesign --verify --strict --deep "$staged"
ditto --norsrc --noextattr "$staged" "$app"
codesign --verify --deep "$app"
printf 'Built %s\n' "$app"
