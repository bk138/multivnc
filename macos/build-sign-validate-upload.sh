#!/bin/sh

[ -z "$CODESIGN_ID_DISTRIBUTION" ] && {
    echo "Please set CODESIGN_ID_DISTRIBUTION env var. You can get it via 'security find-identity -p codesigning -v | grep Distribution'"
    exit 1
}

[ -z "$CODESIGN_ID_INSTALLER" ] && {
    echo "Please set CODESIGN_ID_INSTALLER env var. You can get it via 'security find-identity -v | grep Installer'"
    exit 1
}

[ -z "$APPLE_ID_EMAIL" ] && {
    echo "Please set APPLE_ID_EMAIL env var."
    exit 1
}

[ -z "$APPLE_ID_PASSWORD" ] && {
    echo "Please set APPLE_ID_PASSWORD env var.  Might need an app-specific password if using 2FA, which you can create at https://account.apple.com/account/manage"
    exit 1
}

[ -z "$MIN_MACOS_VERSION" ] && {
    echo "Please set MIN_MACOS_VERSION env var."
    exit 1
}

HOST_ARCH=$(uname -m)
if [ "$HOST_ARCH" = "arm64" ] && ! arch -x86_64 /usr/bin/true 2>/dev/null; then
    echo "Building the x86_64 slice on Apple Silicon requires Rosetta 2."
    echo "Install it via: softwareupdate --install-rosetta --agree-to-license"
    exit 1
fi

set -e

# start from a clean state for reproducible builds
rm -rf build-dir
mkdir -p build-dir
cd build-dir

#
# build for both x86_64 and arm64
#
build_arch() {
    ARCH=$1
    BUILD_DIR=$ARCH
    # Conan's arch setting for Apple Silicon is armv8, while CMake/lipo call it arm64
    CONAN_ARCH=$ARCH
    [ "$ARCH" = "arm64" ] && CONAN_ARCH=armv8
    # on Apple Silicon, run the x86_64 slice under Rosetta so host tools are x86_64
    ROSETTA=""
    if [ "$HOST_ARCH" = "arm64" ] && [ "$ARCH" = "x86_64" ]; then
        ROSETTA="arch -x86_64"
    fi

    echo
    echo "Install build deps for $ARCH"
    echo
    $ROSETTA conan install ../.. --output-folder=$BUILD_DIR --build=missing -s os.version=$MIN_MACOS_VERSION -s arch=$CONAN_ARCH -s build_type=Release

    echo
    echo "Build release app bundle for $ARCH"
    echo
    cd $BUILD_DIR
    MACOSX_DEPLOYMENT_TARGET=$MIN_MACOS_VERSION $ROSETTA cmake ../../.. -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_ARCHITECTURES=$ARCH -DCMAKE_TOOLCHAIN_FILE=conan_toolchain.cmake -DCMAKE_SYSTEM_IGNORE_PREFIX_PATH="/usr/local;/opt/homebrew"
    make -j$(sysctl -n hw.ncpu)
    $ROSETTA cmake --install . --prefix .
    cd ..
}

build_arch x86_64
build_arch arm64

echo
echo "Merge both slices into a universal binary with lipo"
echo
# lipo-merge every Mach-O file of the arm64 bundle into the x86_64-based one,
# recursing into .framework bundles, PlugIns etc.
X86_APP=$PWD/x86_64/MultiVNC.app
ARM_APP=$PWD/arm64/MultiVNC.app
APP=MultiVNC.app
DST_APP=$PWD/$APP
cp -R "$X86_APP" "$APP"
find "$X86_APP" -type f | while IFS= read -r F; do
    REL=${F#"$X86_APP"/}
    [ -f "$ARM_APP/$REL" ] || continue
    lipo -archs "$F" >/dev/null 2>&1 || continue
    lipo -create "$ARM_APP/$REL" "$F" -output "$DST_APP/$REL.lipo-tmp"
    mv "$DST_APP/$REL.lipo-tmp" "$DST_APP/$REL"
done

echo
echo "Verify all binaries are universal"
echo
FAT_FAIL=0
while IFS= read -r F; do
    lipo -archs "$F" >/dev/null 2>&1 || continue
    ARCHS=$(lipo -archs "$F")
    case "$ARCHS" in
        *arm64*x86_64*|*x86_64*arm64*) ;;
        *) echo "ERROR: $F is not a universal binary (archs: $ARCHS)"; FAT_FAIL=1 ;;
    esac
done <<EOF
$(find "$DST_APP" -type f)
EOF
if [ "$FAT_FAIL" -ne 0 ]; then
    echo "ERROR: not all Mach-O binaries in $APP are universal"
    exit 1
fi
echo "OK: all Mach-O binaries in the app bundle contain both arm64 and x86_64"


echo
echo "Sign embedded libs"
echo
test -d MultiVNC.app/Contents/Frameworks && codesign -s $CODESIGN_ID_DISTRIBUTION -f -i net.christianbeier.MultiVNC.libs MultiVNC.app/Contents/Frameworks/*

echo
echo "Sign app"
echo
codesign -s $CODESIGN_ID_DISTRIBUTION --entitlements ../MultiVNC.entitlements MultiVNC.app


echo
echo "Verify signing"
echo
codesign -d -vv MultiVNC.app

echo
echo "Build an installer package for App Store distribution"
echo
productbuild --sign $CODESIGN_ID_INSTALLER --component MultiVNC.app /Applications MultiVNC.pkg

echo
echo "Validate package"
echo
xcrun altool --validate-app -f MultiVNC.pkg -t osx -u $APPLE_ID_EMAIL -p $APPLE_ID_PASSWORD --output-format xml

if [ "$1" = "-u" ]
then
    echo
    echo "Upload package"
    echo
    xcrun altool --upload-app -f MultiVNC.pkg -t osx -u $APPLE_ID_EMAIL -p $APPLE_ID_PASSWORD --output-format xml
else
    echo
    echo "Provide -u to upload package"
    echo
fi
