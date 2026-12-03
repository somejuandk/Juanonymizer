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
fetch "$acq/python-full.tar.zst" 3f8f56c9001ca6c1e4ab9f4d79db954b62a339a95f3ce3ace62a7b315c07b66b 'https://github.com/astral-sh/python-build-standalone/releases/download/20260602/cpython-3.10.20%2B20260602-aarch64-apple-darwin-pgo%2Blto-full.tar.zst'
stage=$(mktemp -d "$build/stage.XXXXXX")
image="$stage/image"
app="$image/Juanonymizer.app"
contents="$app/Contents"
res="$contents/Resources"
mkdir -p "$res/Licenses" "$contents/MacOS" "$stage/python"
tar -xf "$acq/python-full.tar.zst" -C "$stage" python/install python/licenses
mv "$stage/python/licenses" "$res/Licenses/Python"
mv "$stage/python/install" "$res/Runtime"
python="$res/Runtime/bin/python3.10"
site="$res/Runtime/lib/python3.10/site-packages"
# Stage exactly the locked dependencies into the private interpreter.
uv --cache-dir "$build/uv" pip install --only-binary=:all: --no-deps --link-mode copy \
    --python "$python" --target "$stage/site" -r engine/requirements.lock "$wheel"
"$python" -I -B scripts/assemble.py "$site" "$stage/site" "$res/Runtime"
cp LICENSE NOTICE "$res/Licenses/"
cp LICENSE NOTICE "$res/"
cp engine/scan.py "$res/"
cp app/Info.plist "$contents/"
xcrun swiftc -parse-as-library -O -module-cache-path "$build/swift-cache" \
    -target arm64-apple-macosx15.0 app/App.swift -o "$contents/MacOS/Juanonymizer"
identity=${DEVELOPER_ID_APPLICATION:--}
"$python" -I -B scripts/sign.py "$app" "$identity"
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
