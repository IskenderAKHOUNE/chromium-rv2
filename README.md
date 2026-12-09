# Chromium stable for Orange Pi RV2

Unofficial Chromium stable builds for the **Orange Pi RV2 8 GB** and its **SpacemiT X60 / Ky X1 RISC-V CPU**. The browser is compiled for `riscv64`; it is not an emulated x86 build.

## Current build

| Item | Value |
|---|---|
| Chromium | **159.0.8154.58 stable** |
| Debian package | `chromium-browser-stable` |
| Architecture | `riscv64` |
| Target | Orange Pi RV2 / SpacemiT X60 |
| Chromium revision | `dddaafb376caed960222ec039fe068737c3bb2db` |
| Full payload SHA-256 | `c00f5eb9c4b55fd0511c96471ddfc7f35f2ec91de8ee6515e5cf48caadae94b6` |
| APT signing key fingerprint | `937396A09E8A2A766F0A877AC6AC5FAD28295717` |

## Features and validation status

- RISC-V native executable: **validated on the RV2**.
- Chromium version and package architecture: **validated**.
- Setuid sandbox helper (`4755 root:root`): **validated**.
- Headless browsing without `--no-sandbox`: **validated**.
- Graphical launch and Nextcloud login-page rendering: **validated**.
- Proprietary codecs and Chromium FFmpeg branding: **enabled at build time**.
- Widevine build interface: **enabled at build time**.
- Widevine DRM playback: **not yet validated**.
- Google Sync: **not yet validated; OAuth credentials are required**.
- Hardware acceleration: **not yet validated**.

Compilation support must not be confused with functional DRM, sync, or GPU support.

## Direct installation

This method installs the complete package and verifies its exact SHA-256 before installation:

```bash
curl -fL --retry 4 --retry-all-errors \
  https://files.catbox.moe/ux4mq1.deb \
  -o chromium-browser-stable_159.0.8154.58-1_riscv64.deb

echo 'c00f5eb9c4b55fd0511c96471ddfc7f35f2ec91de8ee6515e5cf48caadae94b6  chromium-browser-stable_159.0.8154.58-1_riscv64.deb' \
  | sha256sum -c -

sudo apt install ./chromium-browser-stable_159.0.8154.58-1_riscv64.deb
chromium-browser-stable --version
```

Expected version output:

```text
Chromium 159.0.8154.58 stable
```

## Signed APT repository

The repository metadata is published under [`apt/`](apt/) and signed with the key above. Configure it with:

```bash
curl -fL https://raw.githubusercontent.com/IskenderAKHOUNE/chromium-rv2/main/apt/KEY.gpg \
  | gpg --dearmor \
  | sudo tee /usr/share/keyrings/chromium-rv2-archive-keyring.gpg >/dev/null

echo 'deb [arch=riscv64 signed-by=/usr/share/keyrings/chromium-rv2-archive-keyring.gpg] https://raw.githubusercontent.com/IskenderAKHOUNE/chromium-rv2/main/apt stable main' \
  | sudo tee /etc/apt/sources.list.d/chromium-rv2.list

sudo apt update
apt-cache policy chromium-browser-stable
```

**Current limitation:** the signed metadata is usable, but APT cannot consume the absolute Catbox URL stored in the package index as a relative repository path. Use the direct installation above until the full binary is attached to a GitHub Release or another repository-compatible host. Do not substitute an unverified mirror.

## Verify the installed sandbox

```bash
stat -c '%a %U:%G %n' /opt/chromium-rv2/chrome-sandbox
file /opt/chromium-rv2/chrome
```

Expected sandbox permissions and owner:

```text
4755 root:root /opt/chromium-rv2/chrome-sandbox
```

## Source patches

The [`patches/`](patches/) directory contains the RISC-V seccomp changes used for the stable build. The sandbox remains enabled; these patches do not use `--no-sandbox` as a workaround.

## Build configuration highlights

```text
target_cpu="riscv64"
riscv_mcpu="spacemit-x60"
is_official_build=true
proprietary_codecs=true
ffmpeg_branding="Chrome"
enable_widevine=true
```

## Security and support

This is an unofficial community build, not a Google or Orange Pi release. Never publish the APT private signing key, GitHub tokens, OAuth client secrets, or user credentials. Report build-specific issues in this repository with the RV2 OS version, kernel version, package version, and relevant logs.

## License

Chromium and its dependencies retain their respective upstream licenses. Repository-specific packaging scripts and patches are supplied for reproducibility and community testing.
