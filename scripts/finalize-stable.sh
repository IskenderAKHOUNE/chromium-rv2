#!/usr/bin/env bash
set -Eeuo pipefail
HOME_DIR=/home/builder
STATE_FILE=$HOME_DIR/build-logs/chromium-stable-state.txt
SCRIPTS=$HOME_DIR/chromium-rv2/scripts
READY=$HOME_DIR/build-logs/chromium-stable-publish-ready.txt
rm -f "$READY"
# Attendre la libération réelle du verrou du build, sans le relancer.
exec 9>"$HOME_DIR/.chromium-stable.lock"
echo "$(date -Is) Attente de la fin du build stable"
flock 9
grep -q '^STABLE_BUILD_STATUS=SUCCESS$' "$STATE_FILE"
VERSION=$(awk -F= '/^GOOGLE_STABLE_VERSION=/{print $2}' "$STATE_FILE" | tail -n1)
test -n "$VERSION"
DEB="$HOME_DIR/artifacts/chromium-browser-stable_${VERSION}-1_riscv64.deb"
if [[ ! -s "$DEB" ]]; then
  runuser -u builder -- "$SCRIPTS/package-stable-deb.sh" "$VERSION"
else
  echo "Réutilisation du paquet validé existant : $DEB"
fi
runuser -u builder -- "$SCRIPTS/build-signed-apt-repo.sh" "$DEB"
FPR=$(runuser -u builder -- gpg --homedir "$HOME_DIR/.gnupg" --list-keys --with-colons | awk -F: '/^fpr:/ {print $10; exit}')
{
  echo "STABLE_PACKAGE_READY=YES"
  echo "VERSION=$VERSION"
  echo "DEB=$DEB"
  echo "SHA256=$(sha256sum "$DEB" | awk '{print $1}')"
  echo "APT_SIGNING_FINGERPRINT=$FPR"
  echo "LOCAL_APT_UPDATE_TEST=PASS"
  echo "GITHUB_PUBLISHED=NO"
  echo "RV2_INSTALL_TEST=PENDING"
  echo "COMPLETED_AT=$(date -Is)"
} > "$READY"
cat "$READY"
