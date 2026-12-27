#!/bin/bash
# Builds Outloud.app.   ./build.sh            → build/Outloud.app
#                       ./build.sh --install  → also copies it to /Applications and opens it
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release --product Outloud
app=build/Outloud.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/Outloud" "$app/Contents/MacOS/"
cp Resources/Info.plist "$app/Contents/"
cp Resources/AppIcon.icns "$app/Contents/Resources/"

# macOS ties permissions to the signature. With a certificate they survive a rebuild;
# with an ad-hoc signature ("-") every rebuild looks like a new app.
identity="${SIGN_IDENTITY:-$(security find-identity -v -p codesigning | awk 'NR==1 && /"/ {print $2}')}"
codesign --force --sign "${identity:--}" "$app"
echo "Built $app"

if [[ "${1:-}" == "--install" ]]; then
    target=/Applications/Outloud.app
    if [[ -e "$target" ]] && [[ "$(defaults read "$target/Contents/Info" CFBundleIdentifier 2>/dev/null)" != com.outloud.app ]]; then
        echo "$target is a different app. Not replacing it." >&2
        exit 1
    fi
    pkill -x Outloud && sleep 1 || true
    # Clear Outloud's old Accessibility entry, which no longer matches and would look "on" but not work.
    [[ -n "$identity" ]] || tccutil reset Accessibility com.outloud.app >/dev/null 2>&1 || true
    rm -rf "$target"
    cp -R "$app" "$target"
    open "$target"
    echo "Installed to $target"
fi
