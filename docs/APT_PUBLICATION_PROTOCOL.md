# APT publication protocol

This protocol describes the reproducible and secure publication path for Chromium RV2 packages.

## 1. Build and inspect

1. Confirm the Google stable version and Chromium revision.
2. Build for `target_cpu="riscv64"` and `riscv_mcpu="spacemit-x60"`.
3. Keep the Chromium sandbox enabled and build `chrome`, `chrome.stripped`, and `chrome_sandbox`.
4. Verify that the executable is a RISC-V ELF and that `chrome-sandbox` is owned by `root:root` with mode `4755`.
5. Inspect package dependencies with `dpkg-deb -f` and record the exact byte size and SHA-256.

## 2. Test the package

1. Verify the payload SHA-256 before every installation.
2. Install on a clean or restorable RV2 environment with `apt install ./PACKAGE.deb`.
3. Test `chromium-browser-stable --version`.
4. Test a headless HTTP page without `--no-sandbox`.
5. Test graphical startup on the real RV2 display and render a known page.
6. Test Google Sync, Widevine playback, and hardware acceleration separately. Build-time switches are not functional validation.

## 3. Sign the repository

1. Keep the private GPG key only on the build machine; never commit or upload it.
2. Generate `Packages` with a **relative** `Filename`, for example `pool/main/c/chromium-browser-stable/PACKAGE.deb`.
3. Generate `Release`, `InRelease`, and `Release.gpg`.
4. Publish only `KEY.gpg`, never the private key.
5. Generate `SHA256SUMS` using the package basename and create a fresh detached `SHA256SUMS.asc` after every checksum-file change.
6. Verify all signatures locally before publication.

## 4. Binary hosting requirement

APT joins a relative `Filename` to the repository base URL. An absolute external URL such as `https://files.catbox.moe/...` is not a portable substitute and may be concatenated to the repository URL. The complete `.deb` must therefore be hosted at the relative path declared in `Packages`.

The preferred target is a GitHub Release asset or equivalent repository-compatible binary host. After uploading, independently verify the downloaded byte count and SHA-256 before updating the signed index.

## 5. Public end-to-end gate

Publication is complete only when all of these checks pass from a separate machine:

```bash
sudo apt update
apt-cache policy chromium-browser-stable
sudo apt install chromium-browser-stable
chromium-browser-stable --version
stat -c '%a %U:%G %n' /opt/chromium-rv2/chrome-sandbox
```

Then repeat the headless and graphical browsing tests. If binary download fails, the repository remains metadata-only and must not be described as fully deployable.

## 6. Secret hygiene

Never publish the APT private key, GitHub tokens, OAuth client secrets, user passwords, or SSH private keys. Rotate any secret accidentally pasted into a public channel. OAuth credentials for Google Sync must be supplied locally and tested independently.
