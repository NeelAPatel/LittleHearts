#!/bin/sh
# Writes dist/appcast.xml for one release and signs it. The private key is read from
# SPARKLE_PRIVATE_KEY and passed on standard input, so it is never written to disk.
# usage: make-appcast.sh <disk image> <its download URL> <the app inside it>
set -eu
here=$(cd "$(dirname "$0")" && pwd)
dmg=$1
url=$2
app=$3
: "${SPARKLE_PRIVATE_KEY:?Set SPARKLE_PRIVATE_KEY to the update signing key}"
tools=${SPARKLE_TOOLS:-$here/.cache/build-release/artifacts/sparkle/Sparkle/bin}
plist="$app/Contents/Info.plist"
value() { plutil -extract "$1" raw "$plist"; }
sign() { printf '%s\n' "$SPARKLE_PRIVATE_KEY" | "$tools/sign_update" --ed-key-file - "$@"; }

version=$(value CFBundleShortVersionString)
build=$(value CFBundleVersion)
feed="$here/dist/appcast.xml"
enclosure=$(sign "$dmg")
mkdir -p "$here/dist"
cat > "$feed" <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
<channel>
<title>Little Hearts</title>
<sparkle:bundleIdentifier>$(value CFBundleIdentifier)</sparkle:bundleIdentifier>
<item>
<title>$version</title>
<sparkle:version>$build</sparkle:version>
<sparkle:shortVersionString>$version</sparkle:shortVersionString>
<sparkle:minimumSystemVersion>$(value LSMinimumSystemVersion)</sparkle:minimumSystemVersion>
<sparkle:hardwareRequirements>arm64</sparkle:hardwareRequirements>
<enclosure url="$url" type="application/octet-stream" $enclosure/>
</item>
</channel>
</rss>
XML
sign "$feed"
