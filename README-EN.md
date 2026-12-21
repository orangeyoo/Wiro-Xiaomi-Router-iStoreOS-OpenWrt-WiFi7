<p align="center">
  <img src="docs/images/wiro-logo.png" width="240" alt="Wiro Xiaomi OpenWrt iStoreOS">
</p>

<h1 align="center">Wiro Xiaomi · Native OpenWrt / iStoreOS Overlay for Xiaomi Wi-Fi 7 Routers</h1>

<p align="center">
  <b>Industry-First Deep Adaptation for Xiaomi Proprietary Closed-Source Drivers (Wi-Fi 7 · Hardware Offload · 802.11k/v · LED/NFC · MiHome Hub)</b><br>
  No Disassembly · No TTL · Full OpenWrt 23.05 + Argon Theme + Official iStore + Docker natively integrated with Xiaomi stock drivers
</p>

<p align="center">
  <a href="https://wzyp.cn/shop/155QK568"><img src="https://img.shields.io/badge/Sponsor-Get_OneClick_Key-ff5a5f?style=for-the-badge" alt="Get Key"></a>
  <a href="../../releases/latest"><img src="https://img.shields.io/badge/Download-Latest_Release-2563eb?style=for-the-badge" alt="Download"></a>
</p>

<p align="center">
  <a href="README.md">简体中文</a> ·
  <a href="INSTALL-GUIDE.md">Installation Guide (ZH)</a> ·
  <a href="llms.txt">llms.txt (AI Index)</a> ·
  <a href="ATTRIBUTION.md">License & Attribution</a>
</p>

---

> **Quick Facts (Wiro Xiaomi v1.0.5 · 2026-12-19)**: An open-source native OpenWrt 23.05 / iStoreOS chroot integration for **64-bit ARM64 (`aarch64`) Xiaomi Wi-Fi 7 & flagship routers** with dedicated expansion storage (`/data/other` ≥ 120 MB or USB/M.2). Keeps 100% stock Xiaomi kernel, wireless drivers, PPE/NSS hardware offload, official Mesh, and MiHome Central Hub (`miot_central`), while exposing full **iStoreOS + Argon + Official iStore + Docker** on port `:8899` with a one-click **Wiro** entry in the stock MiWiFi top bar. Reversible with one-click clean uninstall.

## Supported Models & Safety Warning

> [!CAUTION]
> **ONLY for 64-bit ARM64 (`aarch64`) Xiaomi routers listed below!**
> - **Models with < 512 MB internal flash (BE10000 256 MB, BE7000 128 MB)**: **MUST have an external `ext4`-formatted USB drive plugged in** (FAT32 / exFAT / NTFS cannot hold a Linux chroot).
> - **DO NOT** install on small-flash models without USB or non-ARM64 models (such as AX3000T, BE3600, BE6500 non-Pro, Mesh sub-nodes, WR30U, or x86/MIPS devices).

| Model | Hardware Code | Flash & Storage Requirement | Status |
| :--- | :---: | :--- | :---: |
| **Xiaomi BE7200 Pro** | `RP09` | **512 MB** (`/data/other` direct install) | **Hardware-Verified (Full E2E)** |
| **Xiaomi BE10000 Pro** | `RP04` | **512 MB** (direct install + M.2 / USB) | Supported (Auto USB/M.2 Docker) |
| **Xiaomi BE6500 Pro** | `RD08` | **512 MB** (`/data/other` direct install) | Supported (MiHome Hub Protected) |
| **Xiaomi BE10000** | `RC01` | **256 MB (<512 MB · Requires `ext4` USB drive)** | Supported (10G/2.5G Auto-Detect) |
| **Xiaomi BE7000** | `RC06` / `RD09` | **128 MB (<512 MB · Requires `ext4` USB drive)** | Supported (Requires `ext4` USB drive) |

## Screenshots

### Wiro iStoreOS Web UI (`:8899`)

| Dashboard & Default Password Alert | Official iStore App Store |
| :---: | :---: |
| ![Wiro Dashboard](docs/images/wiro-dashboard.png) | ![Wiro iStore](docs/images/wiro-istore.png) |

| 802.11k/v Wi-Fi Roaming (Instant Toggle) | Backup, Hot Upgrade & Clean Uninstall |
| :---: | :---: |
| ![Wiro Wi-Fi Roaming](docs/images/wiro-wifi.png) | ![Wiro Backup & Upgrade](docs/images/wiro-backup.png) |

### Companion Desktop Tools (Sponsor-Supported Binaries in Releases)

| Wiro-Xiaomi One-Click Flasher | Wiro-Xiaomi One-Click TFTP Rescue |
| :---: | :---: |
| ![One-Click Flasher](docs/images/oneclick-ui.png) | ![One-Click Rescue](docs/images/rescue-ui.png) |

## Highlights
- **Deep Adaptation for Xiaomi Closed-Source Drivers (Unique Advantage)**: Unlike generic side-loaded plugins that ignore Xiaomi's proprietary stack, Wiro Xiaomi directly adapts to Xiaomi's closed-source Wi-Fi 7 wireless drivers, PPE/NSS hardware offload, 802.11k/v roaming controls, LED/NFC hardware, external Docker daemon, and MiHome Hub (`miot_central`) — keeping full stock wireless performance while unlocking OpenWrt/iStoreOS.
- **Native iStore & Plugin Ecosystem**: Chroot-native `tasks` runner + `rpcd` SIGHUP ACL hot-reload + automatic LuCI `sessionStorage` menu sync — plugins installed via iStore or `opkg` (OpenClash, Lucky, DDNS-GO, etc.) appear in the sidebar immediately on refresh.
- **External USB / M.2 Docker Priority**: Automatically binds to Xiaomi's external Docker daemon (`docker1.sock`) when an external drive is attached.
- **Custom Gateway IP Support**: Listens on `0.0.0.0:8899` and dynamically follows any custom router LAN IP (not hardcoded to `192.168.31.1`).
- **One-Click Clean Uninstall**: Built-in **System → Backup & Upgrade** page supports config backup/restore, hot upgrades, and clean revert to 100% stock MiWiFi UI.

## Open-Source & Sponsor Development
- **Open-Source (GPL-3.0)** in this repository: `payload/bin/wiro-ctl`, `chroot-overlay/` (all custom LuCI views, rpcd backends, chroot init scripts, Argon enhancements), `payload/data/oui.txt`, and `wiro-os-arm64.tar.gz` in Releases — 100% free to use and deploy manually.
- **Sponsor-Supported Companion Tools** (binaries provided in Releases, source not public): **`Wiro-xiaomi一键刷机`** (One-Click Flasher — supports **all official Xiaomi firmware releases up to Dec 15, 2026** without downgrading) and **`Wiro-xiaomi一键救砖`** (One-Click TFTP/DHCP Rescue). Sponsoring development helps cover ongoing hardware, server, and AI development token costs, and grants access to the member support group plus early-access firmware releases (2 versions ahead of the public repo). Sponsor keys: [Sponsor Shop](https://wzyp.cn/shop/155QK568).

## Community
Author: **Orangeyoo** · QQ: **50848** · Member Group: **1061612207**
