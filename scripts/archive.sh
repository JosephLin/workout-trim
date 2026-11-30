#!/bin/sh
# Builds a signed App Store archive and exports an upload-ready .ipa. It uploads nothing.
#
#   scripts/archive.sh            # → data/out/archive/WorkoutTrim.xcarchive and export/WorkoutTrim.ipa
#
# Needs Config/Local.xcconfig (team and bundle ID) and the Apple account signed into
# Xcode, so run it from a normal shell, not a sandboxed one. The version and build
# number come from project.yml (MARKETING_VERSION, CURRENT_PROJECT_VERSION); bump the
# build number for every upload.
set -eu
cd "$(dirname "$0")/.."

[ -f Config/Local.xcconfig ] || { echo "Config/Local.xcconfig is missing; copy Config/Local.xcconfig.example" >&2; exit 1; }
team=$(sed -n 's/^DEVELOPMENT_TEAM *= *//p' Config/Local.xcconfig)

out=data/out/archive
rm -rf "$out"
mkdir -p "$out"

xcodegen generate --quiet

xcodebuild archive -quiet \
  -scheme WorkoutTrim \
  -configuration Release \
  -derivedDataPath DerivedData \
  -destination 'generic/platform=iOS' \
  -archivePath "$out/WorkoutTrim.xcarchive" \
  -allowProvisioningUpdates

cat > "$out/ExportOptions.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>export</string>
  <key>teamID</key><string>$team</string>
  <key>signingStyle</key><string>automatic</string>
  <key>uploadSymbols</key><true/>
  <key>manageAppVersionAndBuildNumber</key><false/>
</dict>
</plist>
EOF

xcodebuild -exportArchive -quiet \
  -archivePath "$out/WorkoutTrim.xcarchive" \
  -exportOptionsPlist "$out/ExportOptions.plist" \
  -exportPath "$out/export" \
  -allowProvisioningUpdates

echo "$out/export/WorkoutTrim.ipa"
