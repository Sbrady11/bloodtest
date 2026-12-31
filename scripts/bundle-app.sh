#!/bin/sh
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
APP="$ROOT/BloodTest.app"
BIN="$ROOT/bloodtest"
SVG="$ROOT/assets/BloodTest.svg"
ICNS="$ROOT/assets/AppIcon.icns"

export PATH="$HOME/.blood/bin:$PATH"

echo "Building BloodTest native release binary..."
(cd "$ROOT" && blood build --release bloodtest.main -o "$BIN")

if [ -f "$SVG" ] && command -v qlmanage >/dev/null 2>&1 && command -v sips >/dev/null 2>&1 && command -v iconutil >/dev/null 2>&1; then
  echo "Generating macOS AppIcon.icns from assets/BloodTest.svg..."
  TMP_ICON="$(mktemp -d)"
  ICONSET="$TMP_ICON/AppIcon.iconset"
  mkdir -p "$ICONSET"
  qlmanage -t -s 1024 -o "$TMP_ICON" "$SVG" >/dev/null 2>&1
  MASTER_PNG="$TMP_ICON/BloodTest.svg.png"
  for sz in 16 32 128 256 512; do
    sips -z "$sz" "$sz" "$MASTER_PNG" --out "$ICONSET/icon_${sz}x${sz}.png" >/dev/null 2>&1
    dbl=$((sz * 2))
    sips -z "$dbl" "$dbl" "$MASTER_PNG" --out "$ICONSET/icon_${sz}x${sz}@2x.png" >/dev/null 2>&1
  done
  iconutil -c icns "$ICONSET" -o "$ICNS"
  rm -rf "$TMP_ICON"
fi

echo "Bundling $APP..."
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp "$BIN" "$APP/Contents/MacOS/bloodtest-bin"
chmod +x "$APP/Contents/MacOS/bloodtest-bin"

if [ -f "$ICNS" ]; then
  cp "$ICNS" "$APP/Contents/Resources/AppIcon.icns"
fi

CFG_PATH="$ROOT/bloodtest.json"
if [ -f "$ROOT/bloodtest.local.json" ]; then
  CFG_PATH="$ROOT/bloodtest.local.json"
fi

cat > "$APP/Contents/MacOS/BloodTest" <<EOF
#!/bin/sh
export PATH="\$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:\$HOME/.blood/bin:\$PATH"
exec "$APP/Contents/MacOS/bloodtest-bin" --gui --config "$CFG_PATH" "\$@"
EOF
chmod +x "$APP/Contents/MacOS/BloodTest"

cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key>
  <string>BloodTest</string>
  <key>CFBundleDisplayName</key>
  <string>BloodTest</string>
  <key>CFBundleIdentifier</key>
  <string>local.bloodtest.app</string>
  <key>CFBundleVersion</key>
  <string>0.1.0</string>
  <key>CFBundleShortVersionString</key>
  <string>0.1.0</string>
  <key>CFBundleExecutable</key>
  <string>BloodTest</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
EOF

touch "$APP"
echo "Done! Launch with: open \"$APP\""
