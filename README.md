<p align="center">
  <img src="docs/images/wiro-logo.png" width="260" alt="Wiro Xiaomi 小米路由器 iStoreOS">
</p>

<h1 align="center">Wiro Xiaomi · 小米路由器原生融合 iStoreOS / OpenWrt</h1>

<p align="center">
  <b>全网独一份：深度适配小米原厂闭源驱动（Wi-Fi 7 / 硬件加速 / 802.11k/v / LED·NFC / 米家智能中枢）</b><br>
  不刷底包 · 不拆机 · 不接 TTL · 既享小米闭源驱动满血无线与硬件转发，又获完整 OpenWrt 23.05 + Argon + 官方 iStore + Docker
</p>

<p align="center">
  <a href="https://wzyp.cn/shop/155QK568"><img src="https://img.shields.io/badge/赞助会员-获取一键刷机密钥-ff5a5f?style=for-the-badge" alt="赞助会员获取刷机密钥"></a>
  <a href="../../releases/latest"><img src="https://img.shields.io/badge/下载最新版本-一键刷机_%2F_救砖_%2F_开源底包-2563eb?style=for-the-badge" alt="下载最新版本"></a>
</p>

<p align="center">
  <a href="../../releases/latest"><img src="https://img.shields.io/badge/最新版-v1.0.22-2563eb" alt="最新版"></a>
  <a href="../../releases"><img src="https://img.shields.io/github/downloads/orangeyoo/Wiro-Xiaomi-Router-iStoreOS-OpenWrt-WiFi7/total?label=%E4%B8%8B%E8%BD%BD%E9%87%8F&color=0ea5e9" alt="下载量"></a>
  <a href="#会员群"><img src="https://img.shields.io/badge/会员群-1061612207-10b981" alt="会员群"></a>
  <img src="https://img.shields.io/badge/架构-ARM64_(aarch64)-6366f1" alt="ARM64">
  <img src="https://img.shields.io/badge/系统底座-OpenWrt_23.05_%2B_iStoreOS-0284c7" alt="iStoreOS">
  <img src="https://img.shields.io/badge/原厂驱动-Wi--Fi_7_%2B_米家中枢保留-16a34a" alt="保留原厂驱动">
  <a href="ATTRIBUTION.md"><img src="https://img.shields.io/badge/协议-GPL--3.0_(工具赞助开发)-f59e0b" alt="许可证"></a>
</p>

<p align="center">
  <a href="#支持机型与安全警告">支持机型</a> ·
  <a href="#避坑指南非赞助会员--手动部署必读">避坑指南</a> ·
  <a href="#界面预览">界面预览</a> ·
  <a href="#核心特性">核心特性</a> ·
  <a href="#两种安装方式">安装方式</a> ·
  <a href="INSTALL-GUIDE.md">详细教程</a> ·
  <a href="#常见问题">常见问题</a> ·
  <a href="../../releases/latest">下载</a> ·
  <a href="#开源范围说明">开源说明</a> ·
  <a href="#会员群">会员群</a> ·
  <a href="README-EN.md">English</a>
</p>

---

> **30 秒参数速览（Wiro Xiaomi · 最新版 v1.0.22 · 2026-12-26）**：**业内罕见深度适配小米原厂闭源驱动**的原生融合 **iStoreOS / OpenWrt 23.05** 扩展系统（面向小米 64 位 ARM64 大闪存 Wi-Fi 7 / 旗舰路由器）。区别于市面上仅做“旁挂壳子”、完全不对接小米闭源驱动的同类插件，Wiro Xiaomi 在不拆机、不接 TTL、不替换官方内核的前提下，**直接与小米原厂闭源 Wi-Fi 7 无线驱动、PPE/NSS 硬件加速引擎、LED/NFC 硬件控制、外置 Docker 及米家智能中枢（`miot_central`）深度打通**：既 100% 保持原厂闭源驱动的满血无线吞吐、硬件转发与官方 Mesh，又能直接在 Wiro 后台（`:8899`）控制 **802.11k/v 无线漫游、实时监控 1G/2.5G/10G 网口与流量温度、运行官方 iStore 应用商店与外接 USB/M.2 硬盘 Docker**，并在小米原厂后台顶栏无痕嵌入渐变 **「Wiro」** 快捷入口。核心系统与底层脚本完全免费开源，极客玩家可直接手动免费部署；希望省时省力、支持项目长期迭代的朋友，欢迎通过**赞助开发**使用 **Wiro-xiaomi一键刷机** 3 分钟全自动完成（含软固化、智能分区选择/一键格式化 `ext4`、会员群答疑及抢先更新）。

---

## 支持机型与安全警告

> [!CAUTION]
> **重要提醒：本项目仅限下表所列的 64 位 ARM64（`aarch64`）支持机型使用！**
> - **不支持**任何 32 位 ARM、MIPS、x86 设备。
> - **内置闪存 < 512MB 的机型（如 BE10000 256MB、BE7000 128MB）**：**不能裸机安装**，必须提前在路由器 USB 口插入格式化为 **`ext4`** 的 U 盘或移动硬盘（不可用 FAT32 / exFAT / NTFS，不支持 Linux 权限与软链接）！
> - **严禁**在既无独立扩展分区（`/data/other` < 120MB）又无 USB 口的小闪存机型上强行安装（例如 **AX3000T、BE3600、BE6500 非 Pro、全屋路由子母机、WR30U、AX6000** 等），强行安装可能导致系统存储爆满、米家中枢异常甚至设备变砖！
> - 为保护米家智能中枢容器（`miot_central`），Wiro 强制校验目标分区剩余空间（全新安装需 ≥ 85MB，覆盖升级需 ≥ 60MB，预留至少 25MB 安全余量）。

### 目前支持的 64 位 ARM64 机型列表

| 机型名称 | 硬件代号 | 内置闪存与存储要求 | 适配状态 | 备注 |
| :--- | :---: | :--- | :---: | :--- |
| **小米路由器 BE7200 Pro** | `RP09` | **512MB 闪存**（`/data/other` 裸机直装） | **真机全流程实测通过** | 已实测一键刷机、软固化、官方救砖、iStore、Docker、OpenClash、米家中枢 |
| **小米路由器 BE10000 Pro** | `RP04` | **512MB 闪存**（裸机直装 + M.2 / USB） | **架构与存储通配** | 原生兼容外接 M.2 / USB Docker (`docker1.sock`) 自动优先挂载 |
| **小米路由器 BE6500 Pro** | `RD08` | **512MB 闪存**（`/data/other` 裸机直装） | **架构与存储通配** | 保留内置米家蓝牙/中枢网关容器与安全空间余量 |
| **小米万兆路由器 BE10000** | `RC01` | **256MB 闪存（<512MB，必须外接 `ext4` U 盘）** | **真机实测通过** | 已实测通过，v1.0.6 完整适配平台/温度与 64GB 外接盘显示 |
| **小米路由器 BE7000** | `RC06` / `RD09` | **128MB 闪存（<512MB，必须外接 `ext4` U 盘）** | **真机实测通过** | 已实测通过，裸机内置闪存不足，必须外接 `ext4` 格式 U 盘安装 |

> **说明**：如果你使用的是上述列表之外的机型，请勿强行刷入或安装；不确定的用户可先在 [会员群](#会员群) 咨询确认。

---

## 界面预览

### Wiro iStoreOS 路由器管理后台（`:8899`）

| 首页仪表盘与默认密码提醒 | 官方 iStore 应用商店（开箱即用） |
| :---: | :---: |
| ![Wiro iStoreOS 首页仪表盘](docs/images/wiro-dashboard.png) | ![Wiro 官方 iStore 应用商店](docs/images/wiro-istore.png) |

| 802.11k/v 无线漫游配置（胶囊开关即刻生效） | 配置备份、底包热升级与一键纯净卸载 |
| :---: | :---: |
| ![Wiro 无线漫游配置](docs/images/wiro-wifi.png) | ![Wiro 备份还原与热升级](docs/images/wiro-backup.png) |

### 配套桌面工具（赞助开发 · Releases 下载）

| Wiro-xiaomi 一键刷机（3~5 分钟全自动） | Wiro-xiaomi 一键救砖（官方协议防呆救砖） |
| :---: | :---: |
| ![Wiro-xiaomi 一键刷机界面](docs/images/oneclick-ui.png) | ![Wiro-xiaomi 一键救砖界面](docs/images/rescue-ui.png) |

---

## 核心特性

- **🔥 核心优势：深度适配小米原厂闭源驱动（同类插件无此适配）**
  - 市面上多数小米插件仅做简单外挂，无法联动小米官方闭源驱动；**Wiro Xiaomi 直接对小米闭源驱动体系做了深度双向适配**：
    - **原厂闭源 Wi-Fi 7 驱动直通**：保留小米满血射频校准、Wi-Fi 7 MLO 与官方 Mesh，同时在 Wiro 界面直接提供 **802.11k / 802.11v 无线漫游胶囊开关**，直写原厂闭源无线配置即刻生效。
    - **硬件加速与硬件状态直读**：完整保留高通/联发科原厂闭源 PPE/NSS 硬件加速与米家智能中枢（`miot_central`），仪表盘实时对接底层 1G/2.5G/10G 网口、CPU 温度、LED/NFC 硬件控制与闪存健康度。
    - **原厂安全防线**：不改分区表、不刷第三方 U-Boot，并可逆屏蔽小米后台静默 OTA 升级（卸载 Wiro 时自动恢复原厂状态）。
- **原生融合 iStoreOS + Argon 界面**
  - 小米原厂管理后台顶栏无痕嵌入 **「Wiro」** 按钮，点击直达 Wiro iStoreOS（`:8899`），完美跟随自定义网关 IP（不限于 `192.168.31.1`）。
  - 首页仪表盘实时展示 **CPU 负载/温度、内存占用、实时上下行流量、1G/2.5G/10G 网口自适应状态、内置/外接磁盘空间**。
- **官方 iStore 应用商店开箱即用**
  - 完整适配 chroot 原生 `tasks` 任务引擎、`rpcd` ACL 热重载与前端菜单自动刷新：在 iStore 商店安装、手动上传 `.ipk` 或卸载插件（如 OpenClash、Lucky、DDNS-GO 等）后，**刷新页面菜单即刻同步**，无需重登或清缓存。
  - 默认出厂为**纯净底座**，不捆绑任何第三方代理插件，按需自由安装。
- **Docker 无缝打通外接存储**
  - 自动优先接管小米官方外置 USB / M.2 硬盘的 Docker 守护进程（`docker1.sock`），支持冷启动与延迟挂载热切换，避免把容器镜像塞满内置闪存。
- **实用增强与一键安全撤退**
  - **无线漫游配置**：提供胶囊开关一键控制 `802.11k / 802.11v`，与小米原生配置打通。
  - **离线终端识别**：内置 40,000+ 条 OUI 厂商库，离线精准识别局域网设备品牌。
  - **系统 → 备份与升级**：支持配置备份/还原、Wiro 在线热升级，以及**一键纯净卸载**（秒级恢复 100% 纯净小米原厂后台）。
  - **默认密码安全提醒**：首次登录默认账号 `root` / 密码 `password`，未改密前顶部持续提醒前往「系统 → 管理权」修改。

---

## 两种安装方式

### 方式一：使用「Wiro-xiaomi一键刷机」（推荐普通用户 · 赞助开发）

> **为什么需要赞助开发？**
> 持续适配新机型、排查深层驱动兼容与维护图形化零门槛工具，长期消耗大量的真机测试设备、服务器与 AI 研发 Token 成本。为了让 Wiro 项目能够更长久、稳定地持续更新，配套的一键刷机工具采用**自愿赞助开发**模式。
>
> **赞助会员权益**：
> - **省心省力**：获取一键刷机激活密钥，全程图形化引导、3~5 分钟自动搞定，无需折腾命令行；
> - **抢先更新**：会员群内长期提供**领先开源仓库 2 个版本**的第一手固件与新特性更新；
> - **及时答疑**：加入专属赞助会员群（`1061612207`），遇到问题可获作者与群友及时解答。
>
> 💡 **完全自愿**：不想赞助也完全没关系，本项目核心系统坚持免费开源，有动手能力的朋友可以直接看下方「方式二」免费手动部署。
>
> 📌 **官方固件版本兼容**：一键刷机**支持 2026 年 12 月 15 日前发布的所有官方最新固件包**（无需降级，直接原厂最新固件即可开刷）。

1. 前往 [Releases 最新版](../../releases/latest) 下载 `Wiro-Xiaomi-OneClick-v1.0.22.zip` 并解压，在 [赞助会员商店](https://wzyp.cn/shop/155QK568) 支持开发并获取激活密钥。
2. 电脑用网线直连小米路由器 LAN 口，右键**以管理员身份运行** `Wiro-xiaomi一键刷机.exe`。
3. 填入 **激活密钥** 和 **路由器后台管理密码**（如改过内网网段，在下方「高级设置」填入实际地址），点击 **「开始刷机」** 即可全自动完成：开启 SSH → 配置软固化 → 探测并智能选择安装分区（多分区或非 `ext4` 外接盘时自动弹窗选择，支持一键格式化为 `ext4` 或仅保留 SSH）→ 部署 Wiro iStoreOS → 自动验证。

> **关于软固化**：一键刷机采用**零风险双通道软固化**（不写 `bdata`、不碰底层分区），路由器正常重启后 SSH 与 Wiro 自动生效；如需完全恢复原厂，只需在路由器恢复出厂设置或使用 **Wiro-xiaomi一键救砖** 即可。

### 方式二：手动部署开源版（适合极客 / 已有 SSH 的开发者 · 免费开源）

如果你已经自行开启了路由器的 SSH，可以直接下载 [Releases](../../releases/latest) 中的开源底包 `wiro1.0.22-xiaomi-arm64.tar.gz` 配合本仓库的 `payload/bin/wiro-ctl` 手动部署。详细命令与步骤请参阅 **[安装与使用完整教程 (INSTALL-GUIDE.md)](INSTALL-GUIDE.md)**。

---

## 避坑指南（非赞助会员 / 手动部署必读）

> [!WARNING]
> **以下为真实机型实测中总结的高频踩坑点，手动部署前请务必逐条核对：**

1. **外接 U 盘 / 移动硬盘必须是 `ext4`（严禁 `NTFS` / `FAT32` / `exFAT`）**：
   - 小米 Linux 5.4 内核的 `ntfs3` 驱动存在内核级 B-tree 目录删除 Bug，在含大量软链接/小文件的目录执行 `rm -rf` 会报 `Directory not empty`，直接导致后台原地热升级失败或无法重启；`FAT32` / `exFAT` 则完全不支持 Linux 文件权限与软链接，解压会直接报错。
   - **正确做法**：如果硬盘上有多个分区，务必把 Wiro 安装在 **`ext4`** 分区（或提前用 DiskGenius / 路由器 `mkfs.ext4` 单独划出一个 `ext4` 分区；使用新版一键刷机可在弹窗里一键格式化为 `ext4`）。
2. **小米原厂 BusyBox `tar` 不支持 `--strip-components=1`（特别是 BE10000 / RC01）**：
   - 手动解压 `wiro1.0.22-xiaomi-arm64.tar.gz` 时，**不要**在命令行写 `tar --strip-components=1`，否则旧版 BusyBox 会原样解出多套一层 `wiro-os/rootfs/bin/sh` 导致找不到 `bin/sh`。
   - **正确做法**：先解压到临时目录，再把里面的 `rootfs/` 整体移动改名为 `wiro-os`（`tar -xzf wiro1.0.22-xiaomi-arm64.tar.gz -C /目标盘 && mv /目标盘/rootfs /目标盘/wiro-os`）。
3. **老版本（v1.0.5～v1.0.10）热升级到新版**：
   - 从 `v1.0.11 / v1.0.22` 起，底包内置了宿主机 `wiro-ctl`，网页端「系统 → 备份与升级」上传新版 `.tar.gz` 会**自动同步宿主机控制器并带部署锁与原子换名**，后续升级彻底免重刷、免 SSH。
   - 如果你当前停留在更老版本且网页热升级不生效，先通过 SSH 用本仓库最新 `payload/bin/wiro-ctl` 覆盖 `/data/wiro/bin/wiro-ctl` 并 `chmod 755` 后，再进后台点热升级即可。
4. **插外置硬盘 / U 盘后小米顶栏「Wiro」入口消失**：
   - `v1.0.22` 已内置 **10 秒实时自愈巡检** 与热插拔硬盘免重启自动挂载进容器；如果仍未看到顶栏按钮，可直接访问 `http://路由器IP:8899/` 进入 **「状态 → 故障诊断」** 点击 **「一键修复顶栏入口与外置盘挂载」**。
5. **QuickStart 里的「内网测速」无法测速 / 显示 192.168.1.1 / 卡在 25%**：
   - 该页面是上游 iStoreOS 官方 `luci-app-quickstart`（截至最新 `0.18.0-r1`）尚未完工的静态占位演示页，并非 Wiro 故障。如需实测内网速率，建议在 iStore 商店或 Docker 安装 **LibreSpeed / OpenSpeedTest / Homebox**。
6. **第三方插件安装中断导致后台红屏（如 `cannot open .../openclash_version.lua`）**：
   - 多发生在非 `ext4` 盘或安装 `.ipk` 中途断网导致残缺控制脚本残留。SSH 进入路由器执行以下 4 行即可 5 秒恢复后台（不丢配置）：
     ```sh
     /data/wiro/bin/wiro-ctl enter
     rm -f /usr/lib/lua/luci/controller/openclash.lua
     rm -rf /tmp/luci-indexcache* /tmp/luci-modulecache/*
     exit
     ```
7. **遇到疑难问题如何快速排错（新增「状态 → 故障诊断」）**：
   - 进入 Wiro 后台 **「状态 → 故障诊断」** 可一键执行红绿灯体检，并选择 **本地下载脱敏报告（`.txt`）** 或 **主动上传生成 6 位排错码（24 小时自动销毁）**。该功能 **100% 用户手动触发、绝不后台静默上报**，且自动严格脱敏（不含任何密码、Wi-Fi 密钥、宽带账号、代理节点/订阅链接与公网 IP），提 Issue 时附带报告或排错码即可快速定位。

---

## 常见问题

<details>
<summary><b>1. 装了 Wiro 会影响小米原厂 Wi-Fi 7 速度、Mesh 或米家智能中枢吗？</b></summary>

不会。Wiro 运行在独立隔离的 OpenWrt chroot 环境中，不替换小米官方内核、无线驱动、硬件转发引擎或米家中枢容器（`miot_central`），原厂功能 100% 保留。
</details>

<details>
<summary><b>2. 重启路由器后 Wiro 和 SSH 还在吗？怎么恢复成纯原厂？</b></summary>

使用软固化后，正常重启路由器约 5~60 秒内 SSH 与 Wiro 会自动拉起。如需彻底还原为纯净原厂：
- **仅卸载 Wiro**：在 Wiro 后台进入「系统 → 备份与升级」点击「一键纯净卸载」；
- **完全恢复出厂**：在小米后台恢复出厂设置，或使用配套的 `Wiro-xiaomi一键救砖` 刷回小米官方固件包。
</details>

<details>
<summary><b>3. 我的路由器后台地址改成了 192.168.1.1 或 10.0.0.1，能正常使用吗？</b></summary>

完全支持。Wiro 的管理端口监听在全网卡 `:8899`，小米后台顶栏按钮与跳转规则均动态跟随当前域名/IP。使用一键刷机时，只需展开底部「高级设置」填入你的实际路由器后台地址即可。
</details>

<details>
<summary><b>4. 一键刷机失败会扣激活密钥次数吗？</b></summary>

不会。只有完整走完刷机与最终验证后才会核销次数；中途取消、密码填错或网络中断都会自动退回本次额度，同一台设备重试也不重复计次。
</details>

<details>
<summary><b>5. Wiro 登录账号密码是什么？</b></summary>

默认登录账号为 `root`，默认密码为 `password`（SSH 默认密码同为 `password`）。首次登录后请按页面顶部提示前往「系统 → 管理权」尽快修改密码。
</details>

---

## 开源范围说明

- **本仓库开源部分（GPL-3.0）**：
  - `payload/bin/wiro-ctl`：Wiro-OS 控制器（顶栏注入、Nginx 转发、Docker 外置盘适配、可逆 OTA 拦截、启停与卸载）
  - `chroot-overlay/`：Wiro iStoreOS 全部定制 LuCI 页面、rpcd 后端、原生 `tasks`/`rpcd` 守护脚本与 Argon 主题增强
  - `payload/data/oui.txt`：离线终端 OUI 厂商库
  - Release 附带的 `wiro-os-arm64.tar.gz` 开源系统底包
- **赞助开发配套工具（非开源，提供成品下载）**：
  - **`Wiro-xiaomi一键刷机`**（自动开 SSH、双通道软固化与全自动部署，赞助开发用于分摊持续研发、真机与 AI Token 成本，同时享会员群答疑及领先开源 2 个版本的抢先固件）
  - **`Wiro-xiaomi一键救砖`**（官方 DHCP + TFTP 协议全自动防呆救砖工具）

完整开源协议与致谢详见 [ATTRIBUTION.md](ATTRIBUTION.md) 与 [LICENSE](LICENSE)。

---

## Wiro 家族其它项目

| 机型 | 硬件平台 | 亮点 | 链接 |
| :--- | :--- | :--- | :--- |
| **Spectrum SBE1V1K (Askey RTQ7300T)** | 高通 IPQ9574 + 3× QCN9224 · 万兆三频 Wi-Fi 7 | 高通 PPE 硬件 QoS 游戏低延迟 · 6GHz Mesh · 免拆机一键刷机 | [GitHub 仓库](https://github.com/orangeyoo/SBE1V1K-RTQ7300T-IPQ9574-OpenWrt-iStoreOS-WiFi7) · [官网专页](https://orangeyoo.github.io/sbe1v1k/) |
| **Gemtek XG2010G** | 达发 AN7581 · 10G PON 万兆光猫 | XG-PON / GPON 猫棒替代 · 实测 9.0Gbps · 免拆机一键刷机 | [GitHub 仓库](https://github.com/orangeyoo/XG2010G-AN7581-OpenWrt-iStoreOS-10G-PON) |
| **Gemtek XR1710G** | 达发 AN7581 + MT7996 · 双 10G 三频 Wi-Fi 7 | 双 10G 电口 · 6GHz 802.11s 专线 Mesh · 实测 9.835Gbps | [GitHub 仓库](https://github.com/orangeyoo/XR1710G-OpenWrt-iStoreOS-Community) |

---

## 会员群

作者 **Orangeyoo** · QQ **50848** · 会员群 **1061612207**（[赞助会员获取密钥](https://wzyp.cn/shop/155QK568)后可加入获取技术支持）

本项目为非官方社区开源项目，与小米科技（Xiaomi / MiWiFi）无关。刷机与系统改造存在风险，请严格核对机型后再操作，因操作不当造成的设备损坏由使用者自行承担。

<sub>Wiro Xiaomi · 小米路由器刷 iStoreOS · 小米路由器 OpenWrt · BE7200 Pro 刷机 · BE7200 Pro SSH · BE7200 Pro iStoreOS · BE7200 Pro Docker · BE7200 Pro OpenClash · BE10000 Pro 刷机 · BE10000 Pro iStoreOS · BE6500 Pro 刷机 · BE6500 Pro 米家中枢 · 小米万兆路由器 BE10000 iStoreOS · BE7000 刷机 · 小米路由器免拆机刷机 · 小米路由器软固化 SSH · 小米路由器关闭自动更新 OTA · 小米路由器一键救砖 · MiWiFi chroot OpenWrt · ARM64 aarch64</sub>
