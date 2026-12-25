#!/bin/zsh
# Prepares the version in Info.plist.in for publishing: builds the DMG and the zip, signs the zip
# for Sparkle, and adds it to appcast.xml with the notes in docs/novedades/<version>.html.
# It publishes nothing: it ends by printing the commands that do.
#
# The private key is in the login keychain, account InnovaVoz, the same one NookIA uses.
# Never lose it: installed copies only accept updates signed with it.
set -euo pipefail
here=${0:A:h}
repo=${here:h}
version=$(sed -n 's/.*<key>CFBundleShortVersionString<\/key><string>\(.*\)<\/string>.*/\1/p' "$repo/Info.plist.in")
notes="$repo/docs/novedades/$version.html"
[[ -f "$notes" ]] || { echo "missing $notes: what is new, for the people who use it"; exit 1; }

"$here/make_dmg.sh"
zip="$repo/dist/Eyeballs-$version.zip"
sign="$HOME/Library/Developer/Eyeballs/dist-build/artifacts/sparkle/Sparkle/bin/sign_update"
signature=$("$sign" --account InnovaVoz -p "$zip")

# Check the signature against the public key inside the app, not with the tool that made it.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ditto -x -k "$zip" "$tmp"
plist="$tmp/Eyeballs.app/Contents/Info.plist"
build=$(plutil -extract CFBundleVersion raw "$plist")
{ printf '\x30\x2a\x30\x05\x06\x03\x2b\x65\x70\x03\x21\x00'; plutil -extract SUPublicEDKey raw "$plist" | base64 -d; } > "$tmp/key.der"
print -n -- "$signature" | base64 -d > "$tmp/signature"
/usr/bin/env openssl pkeyutl -verify -pubin -keyform DER -inkey "$tmp/key.der" -rawin -in "$zip" -sigfile "$tmp/signature" \
  || { echo "the signature does not match the key in the app"; exit 1; }

python3 - "$repo/appcast.xml" "$version" "$build" "$signature" "$(stat -f %z "$zip")" "$notes" <<'PY'
import re, sys
from email.utils import formatdate
path, version, build, signature, length, notes = sys.argv[1:]
item = f'''        <item>
            <title>{version}</title>
            <pubDate>{formatdate(localtime=True)}</pubDate>
            <sparkle:version>{build}</sparkle:version>
            <sparkle:shortVersionString>{version}</sparkle:shortVersionString>
            <sparkle:minimumSystemVersion>26.0</sparkle:minimumSystemVersion>
            <description><![CDATA[
{open(notes).read().strip()}
            ]]></description>
            <enclosure url="https://github.com/sergiojmazure/eyeballs/releases/download/v{version}/Eyeballs-{version}.zip" type="application/octet-stream" sparkle:edSignature="{signature}" length="{length}"/>
        </item>
'''
try:
    feed = open(path).read()
except FileNotFoundError:
    feed = '''<?xml version="1.0" encoding="utf-8"?>
<rss xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle" version="2.0">
    <channel>
        <title>Eyeballs</title>
    </channel>
</rss>
'''
# Preparing the same version again replaces it.
feed = re.sub(r'        <item>\n            <title>' + re.escape(version) + r'</title>.*?</item>\n', '', feed, flags=re.S)
feed = feed.replace('<title>Eyeballs</title>\n', '<title>Eyeballs</title>\n' + item, 1)
open(path, 'w').write(feed)
PY
xmllint --noout "$repo/appcast.xml"

echo "ready: Eyeballs $version ($build). To publish, in this order, so the list never names a missing file:"
echo "  commit and push everything except appcast.xml"
echo "  gh release create v$version dist/Eyeballs-$version.zip dist/Eyeballs-$version.dmg --title \"Eyeballs $version\" --notes-file docs/novedades/$version.html"
echo "  commit and push appcast.xml: from then on every installed copy is offered $version"
