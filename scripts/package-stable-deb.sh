#!/usr/bin/env bash
set -Eeuo pipefail

VERSION="${1:-}"
if [[ -z "$VERSION" ]]; then
  echo "Usage: $0 <version-chromium>" >&2
  exit 2
fi

SRC=${SRC:-/home/builder/chromium/src}
OUT=${OUT:-$SRC/out/Stable-rv2-x60}
ARTIFACTS=${ARTIFACTS:-/home/builder/artifacts}
REPO=${REPO:-/home/builder/chromium-rv2}
PKG_NAME=${PKG_NAME:-chromium-browser-stable}
PKG_VERSION="${VERSION}-1"
STAGE="$ARTIFACTS/pkg-$PKG_NAME-$PKG_VERSION"
DEB="$ARTIFACTS/${PKG_NAME}_${PKG_VERSION}_riscv64.deb"
REV=$(git -C "$SRC" rev-parse HEAD)

for f in chrome.stripped chrome_sandbox chrome_crashpad_handler resources.pak icudtl.dat v8_context_snapshot.bin; do
  test -s "$OUT/$f" || { echo "Fichier de build manquant: $OUT/$f" >&2; exit 3; }
done
file "$OUT/chrome.stripped" | grep -q 'RISC-V' || { echo 'Le binaire final n’est pas RISC-V.' >&2; exit 4; }

rm -rf "$STAGE"
INSTALL_DIR="$STAGE/opt/chromium-rv2"
mkdir -p "$INSTALL_DIR/locales" "$STAGE/usr/bin" \
  "$STAGE/usr/share/applications" "$STAGE/usr/share/doc/$PKG_NAME" \
  "$STAGE/DEBIAN"

install -m 0755 "$OUT/chrome.stripped" "$INSTALL_DIR/chrome"
install -m 4755 "$OUT/chrome_sandbox" "$INSTALL_DIR/chrome-sandbox"
install -m 0755 "$OUT/chrome_crashpad_handler" "$INSTALL_DIR/chrome_crashpad_handler"
for f in chrome_100_percent.pak chrome_200_percent.pak resources.pak icudtl.dat v8_context_snapshot.bin; do
  test ! -f "$OUT/$f" || install -m 0644 "$OUT/$f" "$INSTALL_DIR/$f"
done
for f in libqt5_shim.so libqt6_shim.so libEGL.so libGLESv2.so libvk_swiftshader.so libvulkan.so.1; do
  test ! -f "$OUT/$f" || install -m 0755 "$OUT/$f" "$INSTALL_DIR/$f"
done
for f in vk_swiftshader_icd.json; do
  test ! -f "$OUT/$f" || install -m 0644 "$OUT/$f" "$INSTALL_DIR/$f"
done
install -m 0644 "$OUT/locales/"*.pak "$INSTALL_DIR/locales/"
if test -d "$OUT/MEIPreload"; then cp -a "$OUT/MEIPreload" "$INSTALL_DIR/"; fi
if test -f "$OUT/chrome-management-service"; then install -m 0755 "$OUT/chrome-management-service" "$INSTALL_DIR/"; fi

for size in 16 24 32 48 64 128 256; do
  ICON="$SRC/chrome/app/theme/chromium/product_logo_${size}.png"
  test ! -f "$ICON" || install -m 0644 "$ICON" "$INSTALL_DIR/product_logo_${size}.png"
done

cat > "$STAGE/usr/bin/$PKG_NAME" <<'EOF'
#!/bin/sh
export CHROME_WRAPPER=/usr/bin/chromium-browser-stable
export CHROME_VERSION_EXTRA=stable
export GNOME_DISABLE_CRASH_DIALOG=SET_BY_CHROMIUM
exec /opt/chromium-rv2/chrome "$@"
EOF
chmod 0755 "$STAGE/usr/bin/$PKG_NAME"

cat > "$STAGE/usr/share/applications/$PKG_NAME.desktop" <<'EOF'
[Desktop Entry]
Version=1.0
Name=Chromium stable RV2
GenericName=Web Browser
Comment=Chromium stable for Orange Pi RV2 (RISC-V SpacemiT X60)
Exec=/usr/bin/chromium-browser-stable %U
Terminal=false
Type=Application
Icon=chromium-browser-stable
Categories=Network;WebBrowser;
MimeType=text/html;text/xml;application/xhtml+xml;x-scheme-handler/http;x-scheme-handler/https;
StartupNotify=true
StartupWMClass=chromium
EOF

cat > "$STAGE/DEBIAN/control" <<EOF
Package: $PKG_NAME
Version: $PKG_VERSION
Architecture: riscv64
Maintainer: Iskender AKHOUNE <chromium-rv2@users.noreply.github.com>
Installed-Size: $(du -sk "$STAGE" | awk '{print $1}')
Depends: ca-certificates, fonts-liberation, libasound2t64 (>= 1.0.17), libatk-bridge2.0-0t64 (>= 2.5.3), libatk1.0-0t64 (>= 2.11.90), libatspi2.0-0t64 (>= 2.9.90), libc6 (>= 2.34), libcairo2 (>= 1.14.0), libcups2t64 (>= 1.7.0), libcurl4 | libcurl3-gnutls | libcurl3-nss | libcurl3, libdbus-1-3 (>= 1.10), libexpat1 (>= 2.1~beta3), libgbm1 (>= 17.1.0~rc2), libglib2.0-0t64 (>= 2.50.0), libgtk-3-0t64 (>= 3.9.10) | libgtk-4-1, libnspr4 (>= 2:4.9-2~), libnss3 (>= 2:3.35), libpango-1.0-0 (>= 1.14.0), libsecret-1-0, libudev1 (>= 183), libvulkan1, libx11-6 (>= 2:1.4.99.1), libxcb1 (>= 1.9.2), libxcomposite1 (>= 1:0.4.4-1), libxdamage1 (>= 1:1.1), libxext6, libxfixes3, libxkbcommon0 (>= 0.5.0), libxrandr2, xdg-utils (>= 1.0.2)
Provides: www-browser
Section: web
Priority: optional
Homepage: https://github.com/IskenderAKHOUNE/chromium-rv2
Description: Chromium stable for Orange Pi RV2
 Chromium stable built for riscv64 and the SpacemiT X60 CPU.
 The Chromium sandbox is retained. Widevine interface support is built in,
 but DRM playback requires separate functional validation on the RV2.
EOF

cat > "$STAGE/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = configure ]; then
  update-alternatives --install /usr/bin/x-www-browser x-www-browser /usr/bin/chromium-browser-stable 200
  update-alternatives --install /usr/bin/gnome-www-browser gnome-www-browser /usr/bin/chromium-browser-stable 200
  update-alternatives --install /usr/bin/chromium-browser chromium-browser /usr/bin/chromium-browser-stable 200
  if command -v update-desktop-database >/dev/null 2>&1; then update-desktop-database >/dev/null 2>&1 || true; fi
  if command -v xdg-icon-resource >/dev/null 2>&1; then
    for size in 16 24 32 48 64 128 256; do
      icon="/opt/chromium-rv2/product_logo_${size}.png"
      [ ! -f "$icon" ] || xdg-icon-resource install --novendor --size "$size" "$icon" chromium-browser-stable >/dev/null 2>&1 || true
    done
  fi
fi
exit 0
EOF
cat > "$STAGE/DEBIAN/prerm" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = remove ] || [ "$1" = deconfigure ]; then
  update-alternatives --remove x-www-browser /usr/bin/chromium-browser-stable || true
  update-alternatives --remove gnome-www-browser /usr/bin/chromium-browser-stable || true
  update-alternatives --remove chromium-browser /usr/bin/chromium-browser-stable || true
fi
exit 0
EOF
chmod 0755 "$STAGE/DEBIAN/postinst" "$STAGE/DEBIAN/prerm"

install -m 0644 "$SRC/LICENSE" "$STAGE/usr/share/doc/$PKG_NAME/copyright"
{
  echo "Chromium version: $VERSION"
  echo "Chromium revision: $REV"
  echo "Target: riscv64 / SpacemiT X60"
  echo "Built at: $(date -Is)"
  echo
  cat "$OUT/args.gn"
} > "$STAGE/usr/share/doc/$PKG_NAME/BUILD-INFO"

dpkg-deb --root-owner-group --build -Zxz "$STAGE" "$DEB"
sha256sum "$DEB" > "$DEB.sha256"

# Contrôles locaux du paquet, sans exécuter un binaire RISC-V sur l’hôte x86.
dpkg-deb -f "$DEB" Package Version Architecture Depends
ar t "$DEB" | grep -qx control.tar.xz
ar t "$DEB" | grep -qx data.tar.xz
dpkg-deb --fsys-tarfile "$DEB" | tar -tvf - | grep -E 'opt/chromium-rv2/chrome-sandbox$' | grep -Eq '^-rwsr-xr-x[[:space:]]+root/root'
dpkg-deb --fsys-tarfile "$DEB" | tar -xOf - ./opt/chromium-rv2/chrome | file - | grep -q RISC-V
! tar -tf "$DEB" 2>/dev/null | grep -Ei '(id_rsa|id_ed25519|private.*key|client_secret|oauth)'
mkdir -p "$REPO/artifacts"
ln -f "$DEB" "$REPO/artifacts/$(basename "$DEB")"
ln -f "$DEB.sha256" "$REPO/artifacts/$(basename "$DEB").sha256"
echo "PACKAGE_VALIDATED=$DEB"
sha256sum "$DEB"
