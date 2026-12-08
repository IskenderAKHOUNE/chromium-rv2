#!/usr/bin/env bash
set -Eeuo pipefail

DEB="${1:-}"
if [[ -z "$DEB" || ! -s "$DEB" ]]; then
  echo "Usage: $0 <paquet.deb>" >&2
  exit 2
fi
DEB=$(readlink -f "$DEB")
NAME=$(basename "$DEB")
PKG_NAME=$(dpkg-deb -f "$DEB" Package)
REPO=/home/builder/chromium-rv2-apt
TEST=/home/builder/chromium-rv2-apt-test
export GNUPGHOME=/home/builder/.gnupg
mkdir -p -m 0700 "$GNUPGHOME"
chmod 0700 "$GNUPGHOME"

FPR=$(gpg --batch --list-keys --with-colons 2>/dev/null | awk -F: '/^fpr:/ {print $10; exit}')
if [[ -z "$FPR" ]]; then
  cat > /tmp/chromium-rv2-gpg.batch <<'EOF'
%no-protection
Key-Type: eddsa
Key-Curve: ed25519
Key-Usage: sign
Name-Real: Chromium RV2 APT Signing
Name-Email: chromium-rv2@users.noreply.github.com
Expire-Date: 2y
%commit
EOF
  gpg --batch --gen-key /tmp/chromium-rv2-gpg.batch
  rm -f /tmp/chromium-rv2-gpg.batch
  FPR=$(gpg --batch --list-keys --with-colons | awk -F: '/^fpr:/ {print $10; exit}')
fi
test -n "$FPR"

rm -rf "$REPO"
mkdir -p "$REPO/dists/stable/main/binary-riscv64" "$REPO/pool/main/c/$PKG_NAME"
install -m 0644 "$DEB" "$REPO/pool/main/c/$PKG_NAME/$NAME"
cd "$REPO"
dpkg-scanpackages --arch riscv64 pool/main /dev/null > dists/stable/main/binary-riscv64/Packages
gzip -9n -c dists/stable/main/binary-riscv64/Packages > dists/stable/main/binary-riscv64/Packages.gz
apt-ftparchive \
  -o APT::FTPArchive::Release::Origin='Chromium RV2' \
  -o APT::FTPArchive::Release::Label='Chromium RV2 riscv64' \
  -o APT::FTPArchive::Release::Suite='stable' \
  -o APT::FTPArchive::Release::Codename='stable' \
  -o APT::FTPArchive::Release::Architectures='riscv64' \
  -o APT::FTPArchive::Release::Components='main' \
  -o APT::FTPArchive::Release::Description='Chromium stable for Orange Pi RV2' \
  release dists/stable > dists/stable/Release

gpg --batch --yes --local-user "$FPR" --clearsign --output dists/stable/InRelease dists/stable/Release
gpg --batch --yes --local-user "$FPR" --armor --detach-sign --output dists/stable/Release.gpg dists/stable/Release
gpg --batch --yes --armor --export "$FPR" > KEY.gpg
gpg --batch --yes --export "$FPR" > chromium-rv2-archive-keyring.gpg
gpg --batch --verify dists/stable/Release.gpg dists/stable/Release
gpg --batch --verify dists/stable/InRelease
sha256sum "$DEB" > SHA256SUMS
gpg --batch --yes --local-user "$FPR" --armor --detach-sign --output SHA256SUMS.asc SHA256SUMS
gpg --batch --verify SHA256SUMS.asc SHA256SUMS

# Test APT réel, isolé de la configuration système et sans installer le paquet x86.
rm -rf "$TEST"
mkdir -p "$TEST/etc/apt" "$TEST/lists/partial" "$TEST/cache/archives/partial"
touch "$TEST/status"
cat > "$TEST/etc/apt/sources.list" <<EOF
deb [arch=riscv64 signed-by=$REPO/KEY.gpg] file:$REPO stable main
EOF
APT_OPTS=(
  -o "Dir::Etc::sourcelist=$TEST/etc/apt/sources.list"
  -o 'Dir::Etc::sourceparts=-'
  -o "Dir::State::status=$TEST/status"
  -o "Dir::State::Lists=$TEST/lists"
  -o "Dir::Cache=$TEST/cache"
  -o 'APT::Architecture=riscv64'
  -o 'APT::Architectures=riscv64'
  -o 'Acquire::AllowInsecureRepositories=false'
  -o 'APT::Get::List-Cleanup=0'
)
apt-get "${APT_OPTS[@]}" update
apt-cache "${APT_OPTS[@]}" policy "$PKG_NAME" | tee "$TEST/policy.txt"
grep -q "$REPO" "$TEST/policy.txt"
grep -q 'Candidate:' "$TEST/policy.txt"
! grep -R -E '^(W:|E:|Err:)' "$TEST/lists" >/dev/null 2>&1

printf 'APT_REPOSITORY_VALIDATED=%s\n' "$REPO"
printf 'APT_SIGNING_FINGERPRINT=%s\n' "$FPR"
printf 'PACKAGE=%s\n' "$DEB"
sha256sum "$DEB"
