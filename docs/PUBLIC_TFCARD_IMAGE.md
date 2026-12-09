# Generic Orange Pi RV2 TF-card desktop image

## Scope and validation

`orangepi-rv2-riscv64-desktop.img.zst` is a **raw TF-card image**, not a PC ISO. It targets the Orange Pi RV2 with the SpacemiT X60 / Ky X1 RISC-V platform. Do not flash it to an x86 computer or to another SBC.

The 16 GiB raw image contains one bootable ext4 partition. The partition and filesystem are expanded automatically on first boot when the TF card is larger.

Offline validation completed on the Orange Pi RV2:

- Chromium 159.0.8154.58 stable, native riscv64;
- setuid sandbox helper `4755 root:root`;
- headless Chromium as the generic user without `--no-sandbox`;
- disposable Nextcloud 35.0.2 SQLite installation;
- Nginx, OpenSSH and Samba configuration checks;
- ext4 filesystem checks;
- full-image identity scan, excluding only Hunspell lexical entries such as the city name `Iskenderun`;
- private-key and personal-state checks;
- Zstandard integrity test.

**Physical TF-card boot has not yet been tested because no TF card was detected during construction.** The image is structurally prepared for the existing RV2 SPI/U-Boot boot flow, but this distinction must remain explicit until a real boot test is completed.

## Image identity

| Item | Value |
|---|---|
| Compressed file | `orangepi-rv2-riscv64-desktop.img.zst` |
| Compressed size | 1,998,641,565 bytes |
| Raw size | 17,179,869,184 bytes |
| SHA-256 | `5f0a4960e2307e3d591b99c11154f6512cd058a0bf5eba1b84f6e5bbc2d8111b` |
| Filesystem UUID | `52763247-5276-3247-9000-527632475276` |
| Generic user | `orangepi` |
| Initial generic password | `orangepi` — change it immediately |

The SHA-256 covers the compressed `.img.zst` file.

## Flash safely

A TF card of **16 GiB or larger** is required; 32 GiB or larger is recommended. Flashing destroys the selected device. Verify its model, capacity and serial number before writing. Never select the eMMC or NVMe by mistake.

Linux example:

```bash
sha256sum orangepi-rv2-riscv64-desktop.img.zst
zstd -t orangepi-rv2-riscv64-desktop.img.zst
lsblk -b -o NAME,PATH,SIZE,TYPE,RM,MODEL,SERIAL,MOUNTPOINTS

# Replace /dev/sdX only after positively identifying the removable TF-card writer.
sudo zstd -dc orangepi-rv2-riscv64-desktop.img.zst | \
  sudo dd of=/dev/sdX bs=16M status=progress conv=fsync
sync
```

Balena Etcher or Raspberry Pi Imager can also write the compressed raw image where Zstandard input is supported. If necessary, decompress it first with `zstd -d`.

Insert the card into the Orange Pi RV2 and select the TF-card boot option supported by the installed bootloader. Keep a known-good rescue card before changing boot order or SPI contents.

## First boot and accounts

The desktop auto-login user is `orangepi`. The initial password is the public, generic value `orangepi`; run `passwd` immediately. Root login is locked.

At first boot the image:

1. expands the root partition and ext4 filesystem;
2. generates new SSH host keys and a new local TLS snakeoil certificate;
3. initializes an empty Nextcloud SQLite instance;
4. writes the random Nextcloud administrator password to `/root/nextcloud-initial-credentials.txt`, mode `0600`.

Read that file locally with `sudo cat /root/nextcloud-initial-credentials.txt`, sign in, then replace the initial administrator credentials according to your own security policy.

Nextcloud listens on HTTP port `8080`. Use `http://<board-address>:8080/`. Configure HTTPS before exposing it beyond a trusted LAN. No port should be exposed directly to the Internet without an appropriate authentication and TLS design.

## Included and deliberately removed

Included:

- Armbian Ubuntu 24.04 Noble, Xfce desktop;
- native riscv64 Chromium 159.0.8154.58 stable with its sandbox;
- Synaptic package manager;
- Nextcloud application files with a fresh first-boot SQLite setup;
- a generic Samba configuration for `/srv/nas`.

Removed or reset:

- the original personal account, home directory, email addresses and personal repository source;
- SSH user keys and host keys;
- Tailscale identity and state;
- Wi-Fi connections and network secrets;
- Nextcloud accounts, private files and databases;
- old Chromium build trees and deployment artifacts;
- logs, histories, CUPS jobs and desktop session state.

Samba is intentionally disabled until a real password is assigned:

```bash
sudo smbpasswd -a orangepi
sudo systemctl enable --now smbd nmbd
```

The image does **not** automatically mount an NVMe drive. This prevents accidental exposure of an existing private NAS corpus. Create an explicit mount only after identifying the target filesystem and reviewing sharing permissions.

## Why RISC-V on the Orange Pi RV2

The SpacemiT X60 / Ky X1 provides eight native 64-bit RISC-V CPU cores. A native riscv64 userspace avoids x86 emulation for the main desktop and browser workload.

RISC-V is an open instruction-set architecture. That openness can improve auditability, portability and long-term platform choice, while reducing dependence on a single proprietary ISA licensor. It does **not** make the complete board automatically sovereign: firmware, boot components, drivers, foundries, peripherals and supply chains still need independent assessment.

The RV2 is versatile enough for a small desktop, a local Nextcloud/Samba node, education, software porting and RISC-V validation. This image is a practical starting point for those uses, not a claim of mainline support for every peripheral.

## Browser limits

Chromium sandboxing and headless startup were validated. Google Sync, Widevine DRM playback and hardware acceleration remain **unvalidated**. Build-time codec or Widevine options are not evidence of functional playback or GPU/VPU acceleration.

## Community status

This is an unofficial community image, not an Orange Pi, Armbian, Ubuntu, Google or Nextcloud release. Upstream components retain their respective licenses. Report issues with the exact image SHA-256, TF-card model, bootloader state and serial-console log.
