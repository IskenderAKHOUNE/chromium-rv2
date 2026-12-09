# Orange Pi RV2 community image: hardware, software and Chromium rebuilding

This document is intentionally generic. It contains no personal account name, personal email address or private contact information. All repository references are relative.

## 1. Hardware platform

| Component | Description |
|---|---|
| Board | Orange Pi RV2 |
| Memory target | 8 GB RAM |
| Processor | SpacemiT X60 / Ky X1 platform |
| CPU architecture | Eight native 64-bit RISC-V cores, `riscv64` userspace |
| Firmware/boot | On-board SPI flash components with U-Boot and an `extlinux.conf` boot description |
| Device tree | `k1-orangepi-rv2.dtb` |
| System media | Raw TF-card image; the original development system used a 256 GB eMMC |
| Optional storage | NVMe SSD, detected and mounted explicitly by the administrator |
| Display | Xfce graphical desktop through the board display output |
| Recovery | A separate, known-good TF card is recommended before changing boot configuration |

The public raw image uses one bootable ext4 partition. Its initial raw size is 16 GiB and the first-boot service expands the partition and filesystem on larger cards. It is not an x86 ISO and must not be presented as one.

### RISC-V, sovereignty and portability

RISC-V is an open instruction-set architecture. It supports software portability, independent implementations, education and long-term platform choice. It can reduce dependency on a single proprietary ISA licensor.

An open ISA does not automatically make a complete product sovereign. Firmware, peripheral controllers, drivers, fabrication, memory, networking components and supply chains require separate evaluation. The appropriate claim is improved architectural openness and potential independence, not guaranteed end-to-end sovereignty.

## 2. Operating system and base environment

- Armbian with Ubuntu 24.04 Noble userspace;
- native `riscv64` packages;
- Xfce desktop and LightDM graphical login;
- NetworkManager for Ethernet and Wi-Fi configuration;
- systemd services and zram-based memory support inherited from the Armbian environment;
- OpenSSH server with host keys generated again on first public-image boot;
- Synaptic for graphical Debian package management;
- standard Ubuntu and Armbian package sources.

The public image has a generic `orangepi` account. Its documented initial password is `orangepi`; change it immediately. Root password login is locked. Saved Wi-Fi connections, Tailscale identity, personal home directories, private SSH keys, old host keys and user histories are not included.

## 3. Applications and services

### Chromium stable

- Version: **159.0.8154.58 stable**;
- Debian package: `chromium-browser-stable`;
- architecture: `riscv64`;
- upstream revision: `dddaafb376caed960222ec039fe068737c3bb2db`;
- native executable under `/opt/chromium-rv2`;
- launcher: `/usr/bin/chromium-browser-stable`;
- setuid sandbox helper: `/opt/chromium-rv2/chrome-sandbox`, expected mode and owner `4755 root:root`;
- proprietary codec support and Chromium FFmpeg branding enabled at build time;
- Widevine interface enabled at build time.

Validated on the RV2: native RISC-V execution, package architecture, headless startup without `--no-sandbox`, graphical startup and Nextcloud login-page rendering. Google Sync, Widevine DRM playback and hardware GPU/VPU acceleration remain unvalidated. Compilation options are not functional proof.

### Nextcloud

The public image includes Nextcloud **35.0.2** application files and performs a fresh SQLite initialization on first boot. No private Nextcloud account, uploaded document or previous database is carried into the public image. A random administrator password is written locally to `/root/nextcloud-initial-credentials.txt`, readable only by root.

Nginx and PHP-FPM serve Nextcloud on HTTP port `8080`. Configure HTTPS and review network exposure before using it outside a trusted LAN.

### Samba and optional NAS storage

A generic Samba configuration defines an `RV2NAS` share at `/srv/nas`. Samba is deliberately disabled until the administrator assigns a real SMB password and enables `smbd` and `nmbd`.

The public image never automatically mounts an existing private NVMe filesystem. This prevents accidental disclosure of an old NAS corpus. Identify the storage device, its model, capacity, serial number and filesystem before mounting or sharing it.

## 4. Why Chromium must be rebuilt for this distribution

Ubuntu 24.04 does not provide a suitable native Chromium `.deb` for this Orange Pi RV2 configuration through its ordinary riscv64 package selection. The community package therefore builds Chromium for `riscv64` and the SpacemiT X60 target instead of attempting to run an emulated x86 browser.

The repository contains RISC-V seccomp/sandbox patches and packaging helpers. The build must retain Chromium's sandbox. `--no-sandbox` is not an acceptable compatibility workaround.

## 5. Rebuild Chromium stable

A large amount of RAM, storage, CPU time and a reliable network connection are required. Read the upstream Chromium build documentation and inspect every repository patch before applying it.

Typical source preparation:

```bash
sudo apt update
sudo apt install -y git curl python3 python3-pip pkg-config ninja-build \
  clang lld build-essential dpkg-dev devscripts

git clone https://chromium.googlesource.com/chromium/tools/depot_tools.git
export PATH="$PWD/depot_tools:$PATH"
mkdir -p "$HOME/chromium-stable"
cd "$HOME/chromium-stable"
fetch --nohooks chromium
cd src
git checkout dddaafb376caed960222ec039fe068737c3bb2db
gclient sync -D --with_branch_heads --with_tags
```

Review and apply the relevant patches from [`patches/`](../patches/) for this exact revision. Do not blindly apply patches intended for another Chromium version.

Representative GN arguments:

```bash
gn gen out/rv2 --args='
  target_cpu="riscv64"
  riscv_mcpu="spacemit-x60"
  is_official_build=true
  is_debug=false
  symbol_level=0
  proprietary_codecs=true
  ffmpeg_branding="Chrome"
  enable_widevine=true
'
autoninja -C out/rv2 chrome
```

Toolchain, sysroot and additional GN settings can vary between a native riscv64 builder and a cross-building VM. Use the validated build configuration and logs as the reference rather than assuming that a minimal argument set is sufficient on every host.

The packaging and finalization helpers are in [`scripts/package-stable-deb.sh`](../scripts/package-stable-deb.sh), [`scripts/finalize-stable.sh`](../scripts/finalize-stable.sh) and [`scripts/build-signed-apt-repo.sh`](../scripts/build-signed-apt-repo.sh). Review paths and inputs before execution. Verify the resulting package:

```bash
dpkg-deb -f chromium-browser-stable_159.0.8154.58-1_riscv64.deb \
  Package Version Architecture Depends
sha256sum chromium-browser-stable_159.0.8154.58-1_riscv64.deb
```

Expected canonical package SHA-256:

```text
c00f5eb9c4b55fd0511c96471ddfc7f35f2ec91de8ee6515e5cf48caadae94b6
```

Never publish the APT private signing key, OAuth client secrets, GitHub tokens or user credentials.

## 6. Optional unstable build for testers

The historical unstable package is **161.0.8206.0**, based on revision `ea4e04e94253e186e8cc4f3c62db0b60837dddd9`. It is provided only for isolated testing, not as the default browser and not as a security-supported replacement for Stable.

Download and verify:

```bash
curl -fL --retry 4 --retry-all-errors \
  https://files.catbox.moe/4j6d1y.zst \
  -o chromium-rv2-unstable-161.0.8206.0-riscv64.tar.zst

echo 'e4cf17f3988c80f97c09c8dafdbc57b74688af2c85c5c3da22b291ea6f9ce30f  chromium-rv2-unstable-161.0.8206.0-riscv64.tar.zst' \
  | sha256sum -c -

sudo mkdir -p /opt/chromium-rv2-unstable
sudo tar --zstd -xf chromium-rv2-unstable-161.0.8206.0-riscv64.tar.zst \
  -C /opt/chromium-rv2-unstable --strip-components=1
/opt/chromium-rv2-unstable/chromium --version
```

The historical unstable archive does not include the Stable package's setuid sandbox helper. Do not copy a sandbox helper between different Chromium builds and do not use `--no-sandbox`.

To rebuild Unstable, use the same source workflow but check out `ea4e04e94253e186e8cc4f3c62db0b60837dddd9`, synchronize dependencies again and use patches compatible with that revision. Keep its output directory and installation prefix separate from Stable.

## 7. Public image integrity and current boot status

| Item | Value |
|---|---|
| File | `orangepi-rv2-riscv64-desktop.img.zst` |
| Raw bytes | 17,179,869,184 |
| Compressed bytes | 1,998,641,565 |
| SHA-256 | `5f0a4960e2307e3d591b99c11154f6512cd058a0bf5eba1b84f6e5bbc2d8111b` |
| Root UUID | `52763247-5276-3247-9000-527632475276` |

Offline tests passed: Chromium with sandbox, disposable Nextcloud installation, service configuration, ext4 checks, identity/private-key scans and Zstandard integrity. Physical TF-card boot must be reported as unvalidated until a real hardware test has been completed.

See [`PUBLIC_TFCARD_IMAGE.md`](PUBLIC_TFCARD_IMAGE.md) for flashing instructions.

## 8. YouTube short 1 — ready-to-paste text

### Title

Native RISC-V Desktop on Orange Pi RV2 | Chromium + TF-Card Image

### Description

Explore a native riscv64 desktop for the Orange Pi RV2 with the SpacemiT X60, Armbian Ubuntu 24.04, Xfce and Chromium 159 Stable. The community TF-card image includes a fresh Nextcloud setup and removes personal accounts, saved network identities and private keys. See the repository for the build guide, image integrity information and current hardware-boot status. Google Sync, Widevine playback and hardware acceleration are not claimed as validated.

### Search phrases

Orange Pi RV2 Chromium, RISC-V desktop, SpacemiT X60 Linux, riscv64 Chromium build, Orange Pi RV2 TF card image, Armbian RISC-V, Nextcloud on RISC-V.

### Hashtags

#OrangePiRV2 #RISCV #RISCVD desktop #Linux #Chromium #Armbian #Ubuntu #SBC #OpenSource #Nextcloud

Use `#RISCVDesktop` instead of the spaced form above if the platform does not normalize hashtags automatically.

### Pinned-comment template

```text
Project, documentation, checksums and download status:
PROJECT_URL

Stable build guide:
PROJECT_URL/docs/COMMUNITY_RV2_IMAGE_AND_BUILD_GUIDE.md

Physical TF-card boot is reported separately from offline validation.
```

## 9. YouTube short 2 — ready-to-paste text

### Title

Build Chromium for Orange Pi RV2 | Stable + Unstable RISC-V Packages

### Description

Learn why this Orange Pi RV2 setup uses a native riscv64 Chromium build and how to approach rebuilding Stable from source. The guide also includes an isolated Unstable package for testers, sandbox verification, package checksums and clear limits for DRM, Google Sync and hardware acceleration. RISC-V offers an open instruction set and greater platform choice, but full supply-chain sovereignty still requires a broader audit.

### Search phrases

compile Chromium RISC-V, Chromium riscv64 Ubuntu, Orange Pi RV2 browser, SpacemiT X60 Chromium, Chromium Stable Unstable Linux, RISC-V open ISA, cross compile Chromium riscv64.

### Hashtags

#OrangePiRV2 #RISCV #Chromium #ChromiumBuild #Linux #Ubuntu #OpenISA #SBC #SoftwarePorting #OpenSource

### Pinned-comment template

```text
Stable and Unstable packages, source patches and rebuilding notes:
PROJECT_URL

Unstable is for isolated testing only. Keep the Chromium sandbox enabled.
Google Sync, Widevine playback and hardware acceleration remain unvalidated.
```

## 10. Community and support status

This is unofficial community work. It is not an Orange Pi, Armbian, Ubuntu, Google, Nextcloud or RISC-V International release. Upstream projects retain their respective licenses and trademarks. Reports should include the exact package or image checksum, board revision, RAM capacity, boot medium, OS version and relevant serial-console or service logs without secrets.
