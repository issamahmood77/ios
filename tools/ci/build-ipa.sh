#!/bin/bash
# Builds the unsigned IPA on a clean Mac (GitHub Actions or Codemagic): fetches the sources the build scripts expect,
# takes VLCKit from VideoLAN and the torrent engine from the official release, then tools/ios/build-deps.sh, build.sh, ipa.sh.
# Output: dist/stremio-origin-ios-<version>.ipa
set -euxo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; cd "$ROOT"
export ORIGIN_BUILD="${ORIGIN_BUILD:-$HOME/origin-build}"; P="$ORIGIN_BUILD"; mkdir -p "$P/src" "$P/mac" "$P/ffmpeg" "$P/ios/deps/lib"
export IOS_SDK="${IOS_SDK:-$(xcrun --sdk iphoneos --show-sdk-path)}"
export JOBS="${JOBS:-$(sysctl -n hw.ncpu)}"

# tools
command -v ninja >/dev/null || brew install ninja
command -v cmake >/dev/null || brew install cmake
command -v go >/dev/null || brew install go
export GO="${GO:-$(command -v go)}"
[ -x "$HOME/.cargo/bin/cargo" ] || curl -fsSL https://sh.rustup.rs | sh -s -- -y --profile minimal
"$HOME/.cargo/bin/rustup" target add aarch64-apple-ios
xcodebuild -version
# libraries built with another Xcode: built again (the cache keeps them between builds)
XV="$(xcodebuild -version | tr '\n' ' ')"; [ "$(cat "$P/ios/deps/.xcode" 2>/dev/null)" = "$XV" ] || { find "$P/ios/deps/lib" -mindepth 1 -maxdepth 1 ! -name sbengine.framework -exec rm -rf {} +; rm -rf "$P/ios/deps/include" "$P/ios/work"; mkdir -p "$P/ios/deps"; echo "$XV" > "$P/ios/deps/.xcode"; }

dl() { curl -fsSL --retry 3 -o "$2" "$1"; }
[ -f "$P/src/mbedtls-3.6.2.tar.bz2" ] || dl https://github.com/Mbed-TLS/mbedtls/releases/download/mbedtls-3.6.2/mbedtls-3.6.2.tar.bz2 "$P/src/mbedtls-3.6.2.tar.bz2"
[ -f "$P/src/curl-8.11.1.tar.xz" ] || dl https://curl.se/download/curl-8.11.1.tar.xz "$P/src/curl-8.11.1.tar.xz"
[ -d "$P/mac/SDL2-2.30.12" ] || { dl https://github.com/libsdl-org/SDL/releases/download/release-2.30.12/SDL2-2.30.12.tar.gz /tmp/sdl.tgz; tar -xzf /tmp/sdl.tgz -C "$P/mac"; }
[ -d "$P/ffmpeg/ffmpeg-7.1.1" ] || { dl https://ffmpeg.org/releases/ffmpeg-7.1.1.tar.xz /tmp/ff.txz; tar -xJf /tmp/ff.txz -C "$P/ffmpeg"; }
G="$P/gopeed/src"
if [ ! -d "$G/.git" ]; then
  mkdir -p "$G"; git -C "$G" init -q; git -C "$G" remote add origin https://github.com/GopeedLab/gopeed.git
  git -C "$G" fetch -q --depth 1 origin e0951de270dee2703bb5bea0e81832c7e701aeef; git -C "$G" checkout -q --detach FETCH_HEAD
fi

# VLCKit: VideoLAN's prebuilt framework (the pod's tarball)
V="$P/ios/vlckit"
if ! ls -d "$V"/x/*.xcframework >/dev/null 2>&1; then
  mkdir -p "$V/x"
  URL=$(curl -fsSL https://cdn.cocoapods.org/Specs/b/f/7/MobileVLCKit/3.6.0/MobileVLCKit.podspec.json | python3 -c 'import sys,json; print(json.load(sys.stdin)["source"]["http"])')
  curl -fsSL --retry 3 -o /tmp/vlc.tar.xz "$URL"; tar -xf /tmp/vlc.tar.xz -C "$V/x"
  find "$V/x" -mindepth 2 -maxdepth 4 -name '*.xcframework' -exec mv {} "$V/x/" \; || true
fi
export VLCKIT="$(find "$V/x" -maxdepth 3 -type d -name 'ios-arm64*' | grep -v -i simulator | head -1)"
ls "$VLCKIT/MobileVLCKit.framework"

# the torrent engine: the one shipped in the official release (its build needs zig and a long C++ build)
E="$P/ios/deps/lib/sbengine.framework"
if [ ! -f "$E/sbengine" ]; then
  IPA_URL=$(curl -fsSL https://api.github.com/repos/stremio-origin/ios/releases/latest | python3 -c 'import sys,json; print([a["browser_download_url"] for a in json.load(sys.stdin)["assets"] if a["name"].endswith(".ipa")][0])')
  curl -fsSL --retry 3 -o /tmp/rel.ipa "$IPA_URL"; rm -rf /tmp/relx; unzip -q /tmp/rel.ipa -d /tmp/relx
  cp -R /tmp/relx/Payload/StremioOrigin.app/Frameworks/sbengine.framework "$P/ios/deps/lib/"
fi

tools/ios/build-deps.sh mbedtls curl sdl dl dovi prev
SB_RELEASE=1 tools/ios/build.sh
tools/ios/ipa.sh
ls -l dist/*.ipa
