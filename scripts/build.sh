#!/bin/bash
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/.."
root=$PWD
build="$root/.build"
acq="$build/acquisition"
mkdir -p "$acq" "$root/dist"
test "$(uname -m)" = arm64

fetch() {
    local file=$1 digest=$2 url=$3
    if ! test -f "$file"; then
        curl -fLsS --retry 2 "$url" -o "$file.part"
        mv "$file.part" "$file"
    fi
    echo "$digest  $file" | /usr/bin/shasum -a 256 -c -
}

wheel="$acq/da_dacy_small_trf-0.2.0-py3-none-any.whl"
fetch "$wheel" a2375d7fa15779923cc3583195eabb5276c656acd11d3ac95b645d33fba6ecc1 'https://huggingface.co/chcaa/da_dacy_small_trf/resolve/17a2ed0d197543c3ce82f67daec4dcd43a48cfc0/da_dacy_small_trf-any-py3-none-any.whl'
fetch "$acq/python-3.11.18-full.tar.zst" 11e5947ee3fb0a68aa14a1199a54b3512d418853718d459545a866246d47a055 'https://github.com/astral-sh/python-build-standalone/releases/download/20261201/cpython-3.11.18%2B20261201-aarch64-apple-darwin-pgo%2Blto-full.tar.zst'
stage=$(mktemp -d "$build/stage.XXXXXX")
image="$stage/image"
app="$image/Juanonymizer.app"
contents="$app/Contents"
res="$contents/Resources"
mkdir -p "$res/Licenses" "$contents/MacOS" "$contents/Helpers" "$stage/python"
tar -xf "$acq/python-3.11.18-full.tar.zst" -C "$stage" python/install python/licenses
mv "$stage/python/licenses" "$res/Licenses/Python"
mv "$stage/python/install" "$res/Runtime"
python="$res/Runtime/bin/python3.11"
site="$res/Runtime/lib/python3.11/site-packages"
# Stage exactly the locked dependencies into the private interpreter.
uv --cache-dir "$build/uv" pip install --only-binary=:all: --no-deps --link-mode copy \
    --python "$python" --target "$stage/site" -r engine/requirements.lock "$wheel"
"$python" -I -B scripts/assemble.py "$site" "$stage/site" "$res/Runtime"
cp LICENSE NOTICE "$res/Licenses/"
cp LICENSE NOTICE "$res/"
cp engine/scan.py "$res/"
"$python" -I -B scripts/bundle-checks.py "$res"
cp app/Info.plist "$contents/"
cp app/AppIcon.icns "$res/"
xcrun swiftc -parse-as-library -O -module-cache-path "$build/swift-cache" \
    -target arm64-apple-macosx15.0 app/App.swift app/TerminalCLI.swift -o "$contents/MacOS/Juanonymizer"
cp "$contents/MacOS/Juanonymizer" "$contents/Helpers/JuanonymizerCLIHelper"
identity=${DEVELOPER_ID_APPLICATION:--}
python3 -I -B scripts/sign.py "$app" "$identity"
"$contents/MacOS/Juanonymizer" --check-installation
ln -s /Applications "$image/Applications"
name="Juanonymizer-$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' app/Info.plist)-arm64"
if test "$identity" = "-"; then name="$name-local"; fi
hdiutil create -quiet -fs HFS+ -format UDZO -volname Juanonymizer -srcfolder "$image" "$stage/$name.dmg"
if test "$identity" != "-"; then
    codesign --force --timestamp --sign "$identity" "$stage/$name.dmg"
    xcrun notarytool submit "$stage/$name.dmg" --keychain-profile "${NOTARY_PROFILE:?Specify the notarytool profile}" --wait
    xcrun stapler staple "$stage/$name.dmg"
    xcrun stapler validate "$stage/$name.dmg"
fi
hdiutil verify -quiet "$stage/$name.dmg"
mv "$stage/$name.dmg" "$root/dist/$name.dmg"
echo "$root/dist/$name.dmg"
