#!/bin/zsh
# A real update from start to end, without touching the installed app: takes the zip in dist/, makes
# an older copy of it with its own identifier, serves the new one from this Mac, and lets the old
# copy find it, check its signature, install it and start again.
#   tools/test_update.sh            the older copy is signed ad hoc, like the published one
#   tools/test_update.sh <identity> signed with a certificate, like the one build.sh installs
set -euo pipefail
here=${0:A:h}
repo=${here:h}
identity=${1:--}
version=$(sed -n 's/.*<key>CFBundleShortVersionString<\/key><string>\(.*\)<\/string>.*/\1/p' "$repo/Info.plist.in")
id="com.sergio.eyeballs.prueba$$"
port=$((20000 + $$ % 20000))
tmp=$(mktemp -d)
old="$tmp/instalada/Eyeballs prueba.app"
sign="$HOME/Library/Developer/Eyeballs/dist-build/artifacts/sparkle/Sparkle/bin/sign_update"
server=""
finish() {
  pkill -f "$tmp" 2>/dev/null || true
  [[ -n "$server" ]] && kill "$server" 2>/dev/null || true
  sleep 1   # the app saves its preferences as it quits
  defaults delete "$id" 2>/dev/null || true
  rm -rf "$tmp" "$HOME/Library/Caches/$id" "$HOME/Library/HTTPStorages/$id" "$HOME/Library/Preferences/$id.plist"
}
trap finish EXIT

mkdir -p "$tmp/nueva" "$tmp/instalada" "$tmp/feed"
ditto -x -k "$repo/dist/Eyeballs-$version.zip" "$tmp/nueva"
ditto "$tmp/nueva/Eyeballs.app" "$old"
new="$tmp/nueva/Eyeballs.app"
for app in "$new" "$old"; do
  plist="$app/Contents/Info.plist"
  plutil -replace CFBundleIdentifier -string "$id" "$plist"
  plutil -replace SUFeedURL -string "http://127.0.0.1:$port/appcast.xml" "$plist"
  plutil -replace NSAppTransportSecurity -json '{"NSAllowsLocalNetworking":true}' "$plist"
done
plutil -replace CFBundleShortVersionString -string "0.0.1" "$old/Contents/Info.plist"
plutil -replace CFBundleVersion -string "1" "$old/Contents/Info.plist"
codesign --force --sign - "$new" 2>/dev/null
codesign --force --deep --sign "$identity" "$old/Contents/Frameworks/Sparkle.framework" 2>/dev/null
codesign --force --sign "$identity" "$old" 2>/dev/null

zip="$tmp/feed/nueva.zip"
ditto -c -k --sequesterRsrc --keepParent "$new" "$zip"
signature=$("$sign" --account InnovaVoz -p "$zip")
[[ -n "${TAMPER:-}" ]] && print x >> "$zip"   # TAMPER=1: a changed file must be refused
cat > "$tmp/feed/appcast.xml" <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle" version="2.0"><channel><title>Prueba</title><item>
<title>$version</title><sparkle:version>$(plutil -extract CFBundleVersion raw "$new/Contents/Info.plist")</sparkle:version>
<sparkle:shortVersionString>$version</sparkle:shortVersionString><description><![CDATA[<p>Prueba</p>]]></description>
<enclosure url="http://127.0.0.1:$port/nueva.zip" type="application/octet-stream" sparkle:edSignature="$signature" length="$(stat -f %z "$zip")"/>
</item></channel></rss>
XML
python3 -m http.server "$port" --bind 127.0.0.1 --directory "$tmp/feed" >/dev/null 2>&1 &
server=$!
sleep 1

EYEBALLS_UPDATETEST=1 "$old/Contents/MacOS/Eyeballs" > "$tmp/log" 2>&1 &
installed() { plutil -extract CFBundleShortVersionString raw "$old/Contents/Info.plist" 2>/dev/null || true; }
for second in {1..40}; do
  sleep 1
  [[ "$(installed)" == "$version" ]] && break
done
sleep 3
grep updatetest "$tmp/log" || true
if [[ "$(installed)" == "$version" ]] && codesign --verify --deep --strict "$old"; then
  pgrep -f "$old/Contents/MacOS/Eyeballs" >/dev/null && echo "update: 0.0.1 → $version in $second s, running again" \
    || { echo "update FAILED: installed, but it did not start again"; exit 1; }
else
  echo "update FAILED: still $(installed)"; tail -5 "$tmp/log"; exit 1
fi
