#!/bin/bash
set -eu
cd "$(dirname "$0")"
app=".build.noindex/M1 OverClocking Lab.app"
bin="$app/Contents/MacOS"
res="$app/Contents/Resources"
obj=".build.noindex/Objects"
mkdir -p "$bin" "$res" "$obj"
install -m 755 Resources/Optimize.command "$res/Optimize.command"
cp Art/Dock/{Dial.icns,Icon.png} Art/{CustomBadge.png,EcoBadge.png,PowerBadge.png,ThermalBadge.png,ConsoleBadge.png,Hero.png,Title.png,studio.html} "$res/"
cp Resources/Three-LICENSE.txt "$res/Three-LICENSE.txt"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleDisplayName</key><string>M1 OverClocking Lab</string>
<key>CFBundleName</key><string>M1 OverClocking Lab</string>
<key>CFBundleExecutable</key><string>ClockLab</string>
<key>CFBundleIdentifier</key><string>local.krrish.M1ClockLab</string>
<key>CFBundleVersion</key><string>8</string>
<key>CFBundleIconFile</key><string>Dial.icns</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
clang -O3 Sources/Workers/load.c -o "$bin/CpuTrial"
clang -fobjc-arc -O2 Sources/Workers/metal.m -framework Foundation -framework Metal -o "$bin/GpuTrial"
clang -O2 -c Sources/Hardware/Sensors.m -o "$obj/Sensors.o"
clang -O2 -fobjc-arc -c Sources/Hardware/Power.m -o "$obj/Power.o"
objects=("$obj/Power.o" "$obj/Sensors.o")
clang -O2 -fobjc-arc -ISources/Hardware Sources/Workers/Budget.m "${objects[@]}" \
    -framework Foundation -framework IOKit -lIOReport -o "$bin/Budget"
swiftc -parse-as-library -import-objc-header Sources/Hardware/Sensors.h \
    Sources/App/*.swift "${objects[@]}" -framework IOKit -lIOReport -o "$bin/ClockLab"
codesign --force --deep -s - "$app"
codesign --verify --deep --strict "$app"
echo "Built $app"
