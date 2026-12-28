#!/bin/zsh
# Builds Crate.app, installs it in ~/Applications and opens it.
set -e
cd "${0:a:h}"
xcrun swift build -c release
A=Crate.app
rm -rf "$A"; mkdir -p "$A/Contents/MacOS" "$A/Contents/Resources"
cp "$(xcrun swift build -c release --show-bin-path)/Crate" "$A/Contents/MacOS/Crate"
if [[ ! -f icon/Crate.icns ]]; then
  T=$(mktemp -d)/Crate.iconset; mkdir -p "$T"
  xcrun swiftc -O Sources/Crate/Ink.swift icon/main.swift -o "${T:h}/draw" && "${T:h}/draw" "$T/icon_512x512@2x.png"
  for n in 16 32 128 256 512; do
    sips -z $n $n "$T/icon_512x512@2x.png" --out "$T/icon_${n}x${n}.png" >/dev/null
    (( n < 512 )) && sips -z $((n*2)) $((n*2)) "$T/icon_512x512@2x.png" --out "$T/icon_${n}x${n}@2x.png" >/dev/null
  done
  iconutil -c icns "$T" -o icon/Crate.icns
fi
cp icon/Crate.icns "$A/Contents/Resources/"
cat > "$A/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Crate</string>
<key>CFBundleIdentifier</key><string>local.oncehuman.crate</string>
<key>CFBundleExecutable</key><string>Crate</string>
<key>CFBundleIconFile</key><string>Crate</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>2.0</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>LSApplicationCategoryType</key><string>public.app-category.developer-tools</string>
</dict></plist>
PLIST
ID=$(security find-identity -v -p codesigning | awk '/Apple Development/{print $2; exit}')
codesign --force -s "${ID:--}" "$A"
mkdir -p ~/Applications
ditto "$A" ~/Applications/Crate.app
[[ $1 == --no-open ]] || open ~/Applications/Crate.app
