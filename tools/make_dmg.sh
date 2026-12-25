#!/bin/zsh
# Builds a universal Eyeballs.app (Apple silicon and Intel), signs it ad hoc,
# and packs it twice: with an Applications shortcut and the install guide into
# dist/Eyeballs-<version>.dmg, for new users, and alone into
# dist/Eyeballs-<version>.zip, which Sparkle hands to the ones who have it.
# To publish a version run tools/release.sh, which starts here.
#
# The app is not notarized: there is no Developer ID certificate. People who
# download it follow docs/INSTALAR.md to get past Gatekeeper.
# It is signed ad hoc on purpose, so the DMG carries no personal certificate.
set -euo pipefail
here=${0:A:h}
repo=${here:h}
name=Eyeballs
version=$(sed -n 's/.*<key>CFBundleShortVersionString<\/key><string>\(.*\)<\/string>.*/\1/p' "$repo/Info.plist.in")
scratch="$HOME/Library/Developer/$name/dist-build"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT

bin="$scratch/apple/Products/Release/$name"
# Start without the last binary: a failed build must never pack an old app under a new version.
rm -f "$bin"
swift build -c release --arch arm64 --arch x86_64 --package-path "$repo" --scratch-path "$scratch" 2>&1 \
  | grep -E "error|warning|Build complete" || true
[[ -x "$bin" ]] || { echo "build failed"; exit 1; }

app="$stage/$name.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin" "$app/Contents/MacOS/$name"
sed -e "s/__BUILD__/$(date +%Y%m%d%H%M)/" "$repo/Info.plist.in" > "$app/Contents/Info.plist"
# Compiling the icon gives different bytes every time: like build.sh, only do it when it changed.
car="$repo/Resources/Assets.car"
if [[ ! -f "$car" || -n "$(find "$repo/Icon/AppIcon.icon" -newer "$car" | head -1)" ]]; then
  "$here/make_icon.sh" >/dev/null
fi
cp -X "$repo/Resources/Assets.car" "$repo/Resources/AppIcon.icns" "$app/Contents/Resources/"
mkdir -p "$app/Contents/Frameworks"
ditto "$scratch/apple/Products/Release/Sparkle.framework" "$app/Contents/Frameworks/Sparkle.framework"
xattr -cr "$app"
codesign --force --deep --sign - "$app/Contents/Frameworks/Sparkle.framework"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"

mkdir -p "$repo/dist"
zip="$repo/dist/$name-$version.zip"
rm -f "$zip"
ditto -c -k --sequesterRsrc --keepParent "$app" "$zip"
echo "wrote $zip"

ln -s /Applications "$stage/Aplicaciones"
# Plain text opens on any Mac with a double click.
sed -e 's/^#\{1,3\} //' -e 's/\*\*//g' -e '/^```/d' -e 's/`//g' "$repo/docs/INSTALAR.md" > "$stage/Cómo instalar.txt"

dmg="$repo/dist/$name-$version.dmg"
rm -f "$dmg"
hdiutil create -volname "$name" -srcfolder "$stage" -fs HFS+ -format UDZO -quiet "$dmg"
echo "wrote $dmg"
