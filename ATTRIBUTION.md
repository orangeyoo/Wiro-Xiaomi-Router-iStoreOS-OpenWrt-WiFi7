# 开源协议与致谢 (Attribution & License)

## 开源范围

1. **开源部分（GPL-3.0）**：
   - 本仓库内的全部代码与配置文件（包括 `payload/bin/wiro-ctl`、`payload/config/`、`payload/data/oui.txt`、`chroot-overlay/`）以及 Release 中发布的 `wiro-os-arm64.tar.gz` 底包，均遵循 **GNU General Public License v3.0 (GPL-3.0)** 开源协议。
2. **赞助开发配套工具（非开源）**：
   - **`Wiro-xiaomi一键刷机`** 与 **`Wiro-xiaomi一键救砖`** 为作者独立开发的赞助支持工具（仅在 Releases 中提供成品程序），所得赞助用于覆盖长期研发、真机采购与 AI Token 消耗，保障项目长久更新；未经授权禁止反编译、二次打包或倒卖分发。不想赞助的用户可免费使用本仓库的全部开源代码与底包。

## 致谢

本项目由 **Orangeyoo**（QQ: `50848`）开发与维护，感谢以下上游开源社区与项目：
- [OpenWrt](https://openwrt.org/) — 开源路由器操作系统
- [iStoreOS / linkease](https://github.com/linkease/istore) — 官方 iStore 应用商店与生态组件
- [luci-theme-argon](https://github.com/jerrykuku/luci-theme-argon) — Argon LuCI 主题
- [IEEE OUI Registry](https://standards-oui.ieee.org/) — 网卡 MAC 厂商前缀数据
- [@fantasy8080/rp09-tproxy](https://github.com/fantasy8080/rp09-tproxy)（GPL-2.0）— 小米 BE7200 Pro (`RP09` / 固件 `1.0.36` / 内核 `6.6.47`) `xt_TPROXY` / `xt_socket` 内核模块与 `iptables 1.6.2` 扩展插件

## 免责声明

本项目为非官方社区开源作品，与小米科技（Xiaomi / MiWiFi）无任何隶属或合作关系。请严格核对设备型号（仅限 64 位 ARM64 大闪存支持机型），因违规刷机或误操作导致的一切损失由使用者自行承担。
