#!/usr/bin/env bash

set -euo pipefail

# ICU versions to support (Debian has no virtual package, must list all)
# Format: array of version numbers
ICU_VERSIONS=( 78 77 76 74 72 71 70 69 68 67 66 65 63 )

arch=
appimage_arch=
target=
skip_appimage=false
case "$RUNTIME" in
    linux-x64)
        arch=amd64
        appimage_arch=x86_64
        target=x86_64;;
    linux-arm64)
        arch=arm64
        appimage_arch=arm_aarch64
        target=aarch64;;
    linux-loongarch64)
        # appimagetool is only available for x86_64 and rpm is not required
        # for this loong64 port: only the deb package is produced here.
        arch=loong64
        appimage_arch=loongarch64
        target=loongarch64
        skip_appimage=true;;
    *)
        echo "Unknown runtime $RUNTIME"
        exit 1;;
esac

VERSION="${VERSION:-$(cat VERSION)}"

APPIMAGETOOL_URL=https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage

cd build

rm -f SourceGit/{*.dbg,*.pdb}
chmod 755 -R SourceGit

if [[ "$skip_appimage" == false ]]; then
    if [[ ! -f "appimagetool" ]]; then
        curl --fail -o appimagetool -L "$APPIMAGETOOL_URL"
        chmod +x appimagetool
    fi

    rm -rf SourceGit.AppDir
    mkdir -p SourceGit.AppDir/opt SourceGit.AppDir/usr/share/{metainfo,applications}

    cp -r SourceGit SourceGit.AppDir/opt/sourcegit
    desktop-file-install resources/_common/applications/sourcegit.desktop --dir SourceGit.AppDir/usr/share/applications \
        --set-icon com.sourcegit_scm.SourceGit --set-key=Exec --set-value=AppRun
    mv SourceGit.AppDir/usr/share/applications/{sourcegit,com.sourcegit_scm.SourceGit}.desktop
    cp resources/_common/icons/sourcegit.png SourceGit.AppDir/com.sourcegit_scm.SourceGit.png
    ln -rsf SourceGit.AppDir/opt/sourcegit/sourcegit SourceGit.AppDir/AppRun
    ln -rsf SourceGit.AppDir/usr/share/applications/com.sourcegit_scm.SourceGit.desktop SourceGit.AppDir
    cp resources/appimage/sourcegit.appdata.xml SourceGit.AppDir/usr/share/metainfo/com.sourcegit_scm.SourceGit.appdata.xml

    ARCH="$appimage_arch" ./appimagetool -v \
        -u "gh-releases-zsync|sourcegit-org|sourcegit|latest|sourcegit-*.linux.$arch.AppImage.zsync" \
        SourceGit.AppDir "sourcegit-$VERSION.linux.$arch.AppImage"
fi

# Stage the deb payload in a temporary tree so the tracked control template
# in resources/deb is never modified by repeated local builds.
DEB_ROOT=deb-root
rm -rf "$DEB_ROOT"
mkdir -p "$DEB_ROOT/DEBIAN" "$DEB_ROOT/opt/sourcegit" "$DEB_ROOT/usr/bin" "$DEB_ROOT/usr/share"
cp -a resources/deb/DEBIAN "$DEB_ROOT/"
cp -a SourceGit/. "$DEB_ROOT/opt/sourcegit/"
ln -rsf "$DEB_ROOT/opt/sourcegit/sourcegit" "$DEB_ROOT/usr/bin/"
cp -r resources/_common/applications "$DEB_ROOT/usr/share"
cp -r resources/_common/icons "$DEB_ROOT/usr/share"

# Calculate installed size in KB
installed_size=$(du -sk "$DEB_ROOT" | cut -f1)

# Generate ICU dependencies string for Debian
# Debian lacks libicu virtual package, must list all versions with OR operator
icu_deps="libicu"
for v in "${ICU_VERSIONS[@]}"; do
    icu_deps+=" | libicu$v"
done

# loong64 builds link against SkiaSharp/HarfBuzz native libraries that need
# fontconfig and freetype at runtime.
extra_deps=
if [[ "$arch" == "loong64" ]]; then
    extra_deps=", libfontconfig1, libfreetype6"
fi

sed -i -e "s/^Version:.*/Version: $VERSION/" \
    -e "s/^Architecture:.*/Architecture: $arch/" \
    -e "s/^Installed-Size:.*/Installed-Size: $installed_size/" \
    -e "s/@ICU_DEPS@/$icu_deps$extra_deps/" \
    "$DEB_ROOT/DEBIAN/control"

# Build deb package with gzip compression
dpkg-deb -Zgzip --root-owner-group --build "$DEB_ROOT" "sourcegit_$VERSION-1_$arch.deb"

if [[ "$skip_appimage" == false ]]; then
    rpmbuild -bb --target="$target" resources/rpm/SPECS/build.spec --define "_topdir $(pwd)/resources/rpm" --define "_version $VERSION"
    mv "resources/rpm/RPMS/$target/sourcegit-$VERSION-1.$target.rpm" ./
fi

echo "Built build/sourcegit_$VERSION-1_$arch.deb"
