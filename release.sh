#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
version=${1:?Version required}
build=${2:?Build required}
bash build.sh "$version" "$build"
out=${OUTPUT_DIR:-dist}
archive="mefings-$version.zip"
signer="${SPARKLE_DIR:-vendor}/bin/sign_update"
signature=$("$signer" --account mefings -p "$out/$archive")
"$signer" --account mefings --verify "$out/$archive" "$signature"
size=$(stat -f %z "$out/$archive")
cat > "$out/appcast.xml" <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
<channel>
<title>mefings</title>
<item>
<title>mefings $version</title>
<sparkle:version>$build</sparkle:version>
<sparkle:shortVersionString>$version</sparkle:shortVersionString>
<sparkle:minimumSystemVersion>14.0</sparkle:minimumSystemVersion>
<enclosure url="https://github.com/leolunelove/mefings/releases/download/v$version/$archive" length="$size" type="application/octet-stream" sparkle:edSignature="$signature"/>
</item>
</channel>
</rss>
XML
