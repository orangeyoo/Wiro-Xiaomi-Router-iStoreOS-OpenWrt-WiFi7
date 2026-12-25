# Wiro Xiaomi 详细安装、使用与救砖教程

> [!WARNING]
> **操作前必读**：本教程与系统包**仅适用于 64 位 ARM64（`aarch64`）支持机型**（**BE7200 Pro / BE10000 Pro / BE6500 Pro / BE10000 / BE7000**）。
> - **内置闪存 < 512MB 的机型（BE10000 256MB、BE7000 128MB）**：**必须提前插入 `ext4` 格式的 U 盘/移动硬盘**（不可用 FAT32 / exFAT / NTFS），不能裸机安装！
> - **切勿**在 AX3000T、BE3600、BE6500 非 Pro、全屋路由子母机等小闪存无 USB 机型或非 ARM64 设备上使用！

---

## 方式一：使用「Wiro-xiaomi一键刷机」（推荐 · 赞助开发，3~5 分钟全自动）

> `Wiro-xiaomi一键刷机` 为**赞助开发**配套工具（用于分摊长期维护、真机测试与 AI 研发 Token 成本），**支持 2026 年 12 月 15 日前发布的所有官方最新固件包（无需降级）**；赞助会员除免拆机全自动刷机外，还可加入会员群（`1061612207`）获得及时答疑及领先开源 2 个版本的第一手固件更新。不想赞助的用户也可直接看下方「方式二」免费手动部署开源版本。

### 准备工作
1. 一台 Windows 10 / 11（64 位）电脑，准备一根网线。
2. 前往 [Releases 最新版](../../releases/latest) 下载 **`Wiro-Xiaomi-OneClick-v1.0.10.zip`** 并完整解压（保留包内的 `ssh` 目录）。
3. 前往 [赞助会员商店](https://wzyp.cn/shop/155QK568) 获取激活密钥（格式：`WIRO-MI-XXXXXXXXXX-XXXXXXXXXX`）。
4. 用网线将电脑连接到小米路由器的 **LAN 口**，在浏览器确认能正常打开路由器管理后台（默认 `http://192.168.31.1`），并记住**路由器后台管理密码**（注意不是 Wi-Fi 密码）。

### 操作步骤

![Wiro-xiaomi 一键刷机主界面](docs/images/oneclick-ui.png)

1. 右键点击 **`Wiro-xiaomi一键刷机.exe`**，选择 **「以管理员身份运行」**。
2. 在界面中填入 **激活密钥** 和 **路由器后台管理密码**（可点右侧「显示」核对，防止输错）。
3. 核对 **电脑网口** 是否已自动选中连接路由器的有线网卡（如电脑多网卡可手动切换）。
4. 如果你修改过路由器内网网段（不是 `192.168.31.1`），展开下方 **「高级设置」** 填入实际后台地址。
5. 点击 **「开始刷机」**，等待约 3~5 分钟自动完成全部 6 个步骤（期间**切勿给路由器断电或拔网线**）：
   - 核验密钥与环境 → 连接小米路由器 → 开启路由器 SSH → 配置软固化 → 安装 Wiro iStoreOS → 完成并验证。
6. 看到 **「刷机完成」** 后，点击 **「打开 Wiro 管理后台 →」** 即可进入系统。

---

## 方式二：极客手动部署开源版（需路由器已自行开启 SSH）

如果你已经通过其他方式开启了路由器的 SSH，可以直接使用本仓库的开源代码与 Release 中的 `wiro-os-arm64.tar.gz` 手动安装：

### 1. 检查架构与存储空间（必须先确认！）
通过 SSH 登录小米路由器后执行：

```sh
uname -m
df -h /data /data/other /mnt/* /extdisks/* 2>/dev/null
```

- `uname -m` 必须输出 **`aarch64`**。
- `/data/other`（或外接 USB / M.2 盘）总容量需 **≥ 120 MB**，且可用空间需 **≥ 85 MB**（为米家中枢 `miot_central` 预留至少 25 MB 余量）。

### 2. 下载并上传开源文件
从本仓库及 [Releases 最新版](../../releases/latest) 获取以下 3 个文件并传到路由器：
- `payload/bin/wiro-ctl` → 放到 `/data/wiro/bin/wiro-ctl`（赋予 `chmod +x`）
- `payload/data/oui.txt` → 放到 `/data/wiro/data/oui.txt`
- `wiro-os-arm64.tar.gz` → 解压到 `/data/other/wiro-os`（或外接盘目录，例如 `/mnt/sda1/wiro-os`）

```sh
mkdir -p /data/wiro/bin /data/wiro/config /data/wiro/data /data/other/wiro-os
chmod +x /data/wiro/bin/wiro-ctl

# 写入安装路径配置
echo 'CHROOT_DIR="/data/other/wiro-os"' > /data/wiro/config/wiro.conf

# 解压开源根文件系统底包（注意去掉顶层 rootfs/ 目录）
tar -xzf /tmp/wiro-os-arm64.tar.gz -C /data/other/wiro-os --strip-components=1

# 启动并集成到小米后台顶栏
/data/wiro/bin/wiro-ctl install
/data/wiro/bin/wiro-ctl status
```

看到 `uhttpd(:8899): running` 即表示安装成功！

---

## 首次登录与日常使用

![Wiro iStoreOS 首页与默认密码提醒](docs/images/wiro-dashboard.png)

1. **访问地址**：
   - 在小米原厂后台顶栏直接点击渐变色 **「Wiro」** 按钮；
   - 或浏览器直接访问 `http://<你的路由器IP>:8899/`（默认 `http://192.168.31.1:8899/`）。
2. **默认账号与改密**：
   - 默认账号：`root`，默认密码：`password`（SSH 默认密码同为 `password`）。
   - 登录后页面顶部会显示黄色提醒，请立即前往 **「系统 → 管理权」** 修改默认密码，改密后提醒自动消失。
3. **安装插件（iStore 应用商店）**：
   - 点击左侧 **「iStore」** 可直接在线搜索安装常用插件；
   - 如需手动安装第三方 `.ipk`（如 OpenClash、PassWall 等），在 iStore 顶部点 **「手动安装」** 拖入 `.ipk` 上传即可（请勿下载 `.apk` 格式）；
   - 安装或卸载完成后，刷新页面即可在左侧 **「服务」** 中立即看到对应菜单。
4. **外接 USB / M.2 硬盘运行 Docker**：
   - 插入硬盘并在小米后台开启外置 Docker 后，Wiro 会自动优先接管 `docker1.sock`，在 Wiro 左侧 **「Docker」** 中直接管理外接硬盘容器，不占用路由器内置闪存。
5. **配置备份、热升级与一键纯净卸载**：
   - 进入 **「系统 → 备份与升级」**，可导出/恢复 Wiro 配置，也可随时点击 **「一键纯净卸载」** 秒级还原为 100% 纯净小米原厂后台。

---

## 官方协议一键救砖指南

![Wiro-xiaomi 一键救砖主界面](docs/images/rescue-ui.png)

如果因为误操作导致路由器无法开机或想彻底刷回纯净官方固件，可使用 Releases 中配套的 **`Wiro-Xiaomi-Rescue-v1.0.10.zip`**：

1. 前往 [小米路由器官网下载页](https://www.miwifi.com/miwifi_download.html) 下载对应型号的官方 `.bin` 固件包。
2. 电脑网线直连路由器 **LAN 口**，以管理员身份运行 **`Wiro-xiaomi一键救砖.exe`**。
3. 选择对应有线网口与官方 `.bin` 固件包，点击 **「开始救砖」**。
4. 按界面引导：路由器断电 → 按住 **Reset** 不松手插电 → 约 10 秒指示灯**橙色闪烁**后松开 Reset。
5. 等待固件传输完成与指示灯变为**蓝色闪烁** → 点击界面确认按钮 → 拔掉路由器电源等 10 秒再重新插上 → 坐等程序提示 **「救砖成功（100%）」** 即可（程序会自动把电脑网口恢复为自动获取 IP）。
