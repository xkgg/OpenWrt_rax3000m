<div align="center">

# OpenWrt / ImmortalWrt for MT798x

**面向 CMCC RAX3000M 与 Redmi AX6000 的 GitHub Actions 自动化云编译固件**

<p>
  <a href="https://github.com/xkgg/OpenWrt_rax3000m/releases">
    <img src="https://img.shields.io/github/v/release/xkgg/OpenWrt_rax3000m?style=flat-square&logo=github&color=2ea44f&label=Release" alt="Latest Release" />
  </a>
  <a href="https://github.com/xkgg/OpenWrt_rax3000m/actions/workflows/CMCC-RAX3000M-Lede.yml">
    <img src="https://github.com/xkgg/OpenWrt_rax3000m/actions/workflows/CMCC-RAX3000M-Lede.yml/badge.svg" alt="CMCC-RAX3000M Build" />
  </a>
  <a href="https://github.com/xkgg/OpenWrt_rax3000m/actions/workflows/redmiax6000.yml">
    <img src="https://github.com/xkgg/OpenWrt_rax3000m/actions/workflows/redmiax6000.yml/badge.svg" alt="Redmi AX6000 Build" />
  </a>
  <a href="https://github.com/xkgg/OpenWrt_rax3000m/stargazers">
    <img src="https://img.shields.io/github/stars/xkgg/OpenWrt_rax3000m?style=flat-square&logo=github&color=eab308&label=Stars" alt="GitHub Stars" />
  </a>
  <a href="https://github.com/xkgg/OpenWrt_rax3000m/commits/main">
    <img src="https://img.shields.io/github/last-commit/xkgg/OpenWrt_rax3000m?style=flat-square&logo=git&color=0969da&label=Last%20Commit" alt="Last Commit" />
  </a>
</p>

<p>
  <img src="https://img.shields.io/badge/OpenWrt-24.10-00B5E2?style=flat-square&logo=openwrt&logoColor=white" alt="OpenWrt 24.10" />
  <img src="https://img.shields.io/badge/Kernel-Linux%206.6-FCC624?style=flat-square&logo=linux&logoColor=black" alt="Linux 6.6" />
  <img src="https://img.shields.io/badge/Arch-aarch64__cortex--a53-555555?style=flat-square" alt="aarch64_cortex-a53" />
  <img src="https://img.shields.io/badge/Schedule-Daily%2004%3A00%20CST-6f42c1?style=flat-square&logo=githubactions&logoColor=white" alt="Daily Build 04:00 CST" />
</p>

<p>
  <a href="https://github.com/xkgg/OpenWrt_rax3000m/releases">下载固件</a> &nbsp;·&nbsp;
  <a href="https://github.com/xkgg/OpenWrt_rax3000m/actions">构建状态</a> &nbsp;·&nbsp;
  <a href="#设备对照">设备参数</a> &nbsp;·&nbsp;
  <a href="#下载与刷入">刷机指南</a> &nbsp;·&nbsp;
  <a href="#预置功能">预置功能</a> &nbsp;·&nbsp;
  <a href="https://github.com/xkgg/OpenWrt_rax3000m/issues">问题反馈</a>
</p>

</div>

---

## 项目简介

本仓库基于 GitHub Actions 自动构建适用于联发科 **Filogic / MT798x** 平台的 OpenWrt 固件，上游主力源码追踪 [padavanonly/immortalwrt-mt798x-6.6](https://github.com/padavanonly/immortalwrt-mt798x-6.6) 的 `openwrt-24.10-6.6` 分支（Linux 6.6 内核），当前持续维护两台主力路由器：

- **CMCC RAX3000M**：`DEVICE_cmcc_rax3000m-emmc-mtk`（Filogic 820 / MT7981B，eMMC-MTK 分区布局）
- **Redmi AX6000**：`DEVICE_xiaomi_redmi-router-ax6000-ubootmod`（Filogic 830 / MT7986A，U-Boot Mod 分区布局）

两个主力工作流均于每天北京时间 **04:00**（UTC 20:00）自动触发编译，也支持在 Actions 页面随时手动运行；每次发布都会自动汇总 **Linux 内核版本、主要插件版本表、增量提交日志与 SHA-256 校验码**。

> [!WARNING]
> 云编译成功仅代表 CI 流水线编译通过，不代表所有硬件批次均已实机验证。刷机前请务必核对路由器型号、闪存类型与分区布局，并校验固件完整性。

---

## 快速导航

| 类别 | 配置 / 入口 | 工作流 / 脚本 |
| :--- | :--- | :--- |
| **CMCC RAX3000M** | [Config/RAX3000m.txt](Config/RAX3000m.txt) | [CMCC-RAX3000M-Lede.yml](.github/workflows/CMCC-RAX3000M-Lede.yml) |
| **Redmi AX6000** | [Config/redmiax6000.txt](Config/redmiax6000.txt) | [redmiax6000.yml](.github/workflows/redmiax6000.yml) |
| **插件与内核预置** | [Scripts/Plugins.sh](Scripts/Plugins.sh) | [Scripts/Settings.sh](Scripts/Settings.sh) |
| **Release 说明生成** | [Scripts/ReleaseNotes.sh](Scripts/ReleaseNotes.sh) | [Scripts/PluginVersions.sh](Scripts/PluginVersions.sh) |
| **产物与日志** | [GitHub Releases](https://github.com/xkgg/OpenWrt_rax3000m/releases) | [GitHub Actions](https://github.com/xkgg/OpenWrt_rax3000m/actions) |

---

## 设备对照

| 参数项 | CMCC RAX3000M | Redmi AX6000 |
| :--- | :--- | :--- |
| **目标平台 / SoC** | Filogic 820 / MT7981B | Filogic 830 / MT7986A |
| **软件架构** | `aarch64_cortex-a53` | `aarch64_cortex-a53` |
| **编译 Profile** | `cmcc_rax3000m-emmc-mtk` | `xiaomi_redmi-router-ax6000-ubootmod` |
| **闪存 / 分区布局** | `eMMC-MTK` | `U-Boot Mod` |
| **默认后台地址** | `192.168.10.1` | `192.168.31.1` |
| **默认主机名** | `CMCC-RAX3000m` | `redmi-ax6000` |
| **默认 Wi-Fi SSID** | 沿用上游默认 | `Redmi_5A21` |
| **默认登录密码** | 未由构建流程修改 | 未由构建流程修改 |
| **UPnP 预设配置** | 已启用（`miniupnpd-nftables`） | 已启用（`miniupnpd`，保留 STUN 与强制转发） |
| **构建缓存加速** | `dl` 源码缓存 | `dl` 源码 + `ccache` 编译缓存 |
| **自动构建周期** | 每天 04:00 (CST) | 每天 04:00 (CST) |
| **Release 保留策略** | 约 3 天（至少保留最新 1 个） | 保留最近 3 个 |
| **构建日志 Artifact** | 保留 7 天 | 保留 7 天 |

> [!NOTE]
> 构建脚本不会主动覆盖系统登录密码。Release 页面默认标注密码为 `password`：若后台要求输入密码可优先尝试 `password` 或留空，仍不匹配请以当前上游源码默认设置为准。

---

## 下载与刷入

1. 前往 [GitHub Releases](https://github.com/xkgg/OpenWrt_rax3000m/releases)，按路由器型号与构建日期选择对应版本。
2. 下载固件文件及同目录下的 `sha256sums`，刷入前在本地执行校验以确保文件未损坏：

```bash
sha256sum -c sha256sums
```

3. 确认路由器分区布局后在 Web 界面或 U-Boot 下刷入：
   - **CMCC RAX3000M**：仅适用于 `eMMC-MTK` 布局版本，**严禁刷入 NAND / SPIM-NAND 硬件版本**。
   - **Redmi AX6000**：仅适用于 `ubootmod` 分区布局，**不要与原厂布局或其他第三方布局混刷**。
4. 从其他分支或旧版本固件首次迁移时，建议取消勾选保留配置；同源同版本常规升级可按需保留配置。

> [!CAUTION]
> 错误的闪存类型或 U-Boot 分区布局可能导致设备无法启动。刷入前请先确认设备已刷好对应的 U-Boot / 分区环境，并提前做好原厂备份。

---

## 预置功能

两台主力设备均基于 [Scripts/Plugins.sh](Scripts/Plugins.sh) 统一处理第三方插件与默认优化（例如自动追踪最新稳定版 FRP、启用 Argon 主题 Bing 在线壁纸、按设备预置 UPnP 参数等）：

| 类别 | 插件 / 功能 | RAX3000M | Redmi AX6000 | 特性说明 |
| :--- | :--- | :---: | :---: | :--- |
| 科学上网 | OpenClash | ✓ | ✓ | `dev` 分支，预置 Meta / Smart 双内核与 GEO 数据 |
| 存储共享 | OpenList | ✓ | ✓ | 兼容 Alist v3 的轻量文件列表服务 |
| 存储共享 | DiskMan 磁盘管理 | ✓ | - | 磁盘分区管理，含 Btrfs 与 `lsblk` 工具 |
| 远程穿透 | FRP (`frpc` / `frps`) | ✓ | ✓ | 构建时自动获取上游最新稳定版本 |
| 远程穿透 | DDNS-Go | ✓ | - | 动态域名解析（自动修正 Go 7.x 模块路径） |
| 远程穿透 | Lucky | ✓ | - | 默认禁用开机自启，进程限定 `umask 077` |
| 网络加速 | Turbo ACC | ✓ (`MTK 版`) | ✓ | 硬件转发与网络协议栈加速 |
| 流量管理 | EQoS MTK / WRTBWMon | ✓ | - | MTK 流控限速与终端实时流量监控 |
| 无线管理 | MTWiFi 配置 | ✓ | ✓ | 联发科 MT798x 原生无线驱动 LuCI 配置 |
| 实用工具 | TTYD 终端 | ✓ | ✓ | 浏览器直连系统命令行终端 |
| 实用工具 | UPnP / 网络唤醒 (WoL) | ✓ | ✓ | 已自动预开启 UPnP 默认端口映射配置 |
| 实用工具 | 访问控制 / 文件传输 | - | ✓ | `accesscontrol` 上网时间控制与 `filetransfer` |
| 界面主题 | Argon 主题与配置页 | ✓ | ✓ | 预装配置面板，默认启用 Bing 在线壁纸 |
| 界面主题 | QuickStart | ✓ | - | 路由器状态概览与快速向导面板 |

> [!NOTE]
> - 构建准备阶段会克隆 PassWall 源码（`pw_luci` / `pw_packages`），但当前两台设备的默认 `.config` 均未启用 `luci-app-passwall`。
> - 每次构建生成的 Release 正文均会自动解析 `*.manifest` 并展示实际编入的插件版本号。

---

## OpenClash 内核机制

OpenClash 固定使用 `dev` 分支源码，内核下载严格在 `make defconfig` 生成最终 `owrt/.config` 之后执行，确保内核架构与目标固件完全一致：

1. 校验 `.config` 中是否启用 `CONFIG_PACKAGE_luci-app-openclash=y`。
2. 读取 `CONFIG_TARGET_ARCH_PACKAGES`，按 OpenClash 官方映射关系转换架构：

```text
aarch64_cortex-a53 -> linux-arm64
```

3. 下载内核前先拉取官方 `checksums.txt`，下载后逐一校验 `sha256sum` 与 `gzip -t` 完整性，再写入固件目录：

```text
/etc/openclash/core/clash_smart    <- core/dev/smart/clash-linux-arm64.tar.gz
/etc/openclash/core/clash_meta     <- core/dev/meta/clash-linux-arm64.tar.gz
/etc/openclash/Country.mmdb        <- China IP Lite MMDB
/etc/openclash/GeoSite.dat         <- Loyalsoldier v2ray-rules-dat
/etc/openclash/GeoIP.dat           <- Loyalsoldier v2ray-rules-dat
```

---

## 自动化构建流程

```mermaid
flowchart LR
  subgraph S1["1. 环境与源码准备"]
    direction TB
    A["定时 04:00 / 手动触发"] --> B["清理预装环境并安装依赖"]
    B --> C["克隆 ImmortalWrt 与 small 源"]
    C --> D["恢复 dl / ccache 缓存"]
  end
  subgraph S2["2. 配置与插件集成"]
    direction TB
    E["Settings.sh 冲突清理与 Go 1.26"] --> F["Plugins.sh 准备插件与 UPnP"]
    F --> G["写入设备 .config 并执行 defconfig"]
    G --> H["按 .config 校验安装 OpenClash 内核"]
  end
  subgraph S3["3. 编译与发布归档"]
    direction TB
    I["make download 与多线程编译"] --> J["打包固件并生成 sha256sums"]
    J --> K["ReleaseNotes.sh 生成说明与版本表"]
    K --> L["发布 Release 并清理过期记录"]
  end
  D --> E
  H --> I
```

---

## 工作流与目录结构

### 核心工作流

| 工作流 | 触发方式 | 用途说明 |
| :--- | :--- | :--- |
| [CMCC-RAX3000M-Lede.yml](.github/workflows/CMCC-RAX3000M-Lede.yml) | 每天 04:00 / 手动 | 构建 CMCC RAX3000M，手动运行可切换 `publish` 开关（默认发布） |
| [redmiax6000.yml](.github/workflows/redmiax6000.yml) | 每天 04:00 / 手动 | 构建 Redmi AX6000，内置 `ccache` 加速，成功后直接发布 Release |
| [stargazers.yml](.github/workflows/stargazers.yml) | Star 事件 / 手动 | 自动将新点赞用户追加记录至本页末尾的 Stargazers 表格 |

<details>
<summary>查看其他辅助与历史工作流（非当前主力构建范围）</summary>

| 工作流 | 触发方式 | 用途说明 |
| :--- | :--- | :--- |
| [update-checker.yml](.github/workflows/update-checker.yml) | 每 18 小时 / 手动 | 检测 OpenWrt `master` 上游提交变化并触发旧设备工作流 |
| [AX6S-5.15.yml](.github/workflows/AX6S-5.15.yml) | 手动 / `Source Code Update` | AX6S 5.15 历史设备构建 |
| [k2p.yml](.github/workflows/k2p.yml) | 手动 / `Source Code Update` | K2P 历史设备构建 |
| [newifi3-d2.yml](.github/workflows/newifi3-d2.yml) | 手动 / `Source Code Update` | Newifi3 D2 历史设备构建 |

</details>

### 目录结构

```text
.
├── Config/
│   ├── RAX3000m.txt               # CMCC RAX3000M 编译配置
│   ├── redmiax6000.txt            # Redmi AX6000 编译配置
│   └── ...                        # 通用与其余设备配置
├── Scripts/
│   ├── cleanup_env.sh             # Runner 系统磁盘空间深度清理
│   ├── Settings.sh                # 冲突源清理、Go 工具链与默认网络参数调整
│   ├── Plugins.sh                 # 第三方插件准备、OpenClash 内核校验与 UPnP 配置
│   ├── Extras.sh                  # 附加配置注入
│   ├── PluginVersions.sh          # 从 manifest 提取插件版本表
│   ├── ReleaseNotes.sh            # 生成 Release 说明（硬件参数 / 内核 / 日志 / 校验）
│   └── Renames.sh                 # 固件产物按源码、型号、日期批量重命名
├── .github/workflows/             # GitHub Actions 自动化工作流
├── Depends.txt                    # Ubuntu 编译依赖包清单
└── README.md                      # 项目说明与 Stargazers 鸣谢墙
```

---

## 致谢

感谢以下开源项目与维护者的长期贡献：

- [OpenWrt](https://openwrt.org/) — 开源嵌入式路由器操作系统
- [padavanonly/immortalwrt-mt798x-6.6](https://github.com/padavanonly/immortalwrt-mt798x-6.6) — MT798x 平台 ImmortalWrt 上游源码
- [vernesong/OpenClash](https://github.com/vernesong/OpenClash) — Clash LuCI 客户端与双核支持
- [Openwrt-Passwall](https://github.com/Openwrt-Passwall) — PassWall 插件与依赖包仓库
- [kenzok8/small](https://github.com/kenzok8/small) · [small-package](https://github.com/kenzok8/small-package) · [openwrt-packages](https://github.com/kenzok8/openwrt-packages) · [golang](https://github.com/kenzok8/golang) — 常用插件与 Go 工具链支持
- [fatedier/frp](https://github.com/fatedier/frp) — 高性能内网穿透反向代理

---

## Stargazers

感谢所有为项目点亮 Star 的朋友。新记录由自动化工作流追加到文件末尾。

| 用户头像 | 用户名 | 主页链接 | 点赞日期 |
| :---: | :--- | :--- | :---: |
| <img src="https://avatars.githubusercontent.com/Kylinink?s=40" width="40" height="40" style="border-radius:50%"/> | **Kylinink** | [@Kylinink](https://github.com/Kylinink) | 2025-03-03 |
| <img src="https://avatars.githubusercontent.com/youaokok?s=40" width="40" height="40" style="border-radius:50%"/> | **youaokok** | [@youaokok](https://github.com/youaokok) | 2025-07-15 |
| <img src="https://avatars.githubusercontent.com/AiPaozao?s=40" width="40" height="40" style="border-radius:50%"/> | **AiPaozao** | [@AiPaozao](https://github.com/AiPaozao) | 2026-05-27 |
| <img src="https://avatars.githubusercontent.com/xkgg?s=40" width="40" height="40" style="border-radius:50%"/> | **xkgg** | [@xkgg](https://github.com/xkgg) | 2026-10-01 |
| <img src="https://avatars.githubusercontent.com/wii-me?s=40" width="40" height="40" style="border-radius:50%"/> | **wii-me** | [@wii-me](https://github.com/wii-me) | 2026-10-26 |
| <img src="https://avatars.githubusercontent.com/Gang945?s=40" width="40" height="40" style="border-radius:50%"/> | **Gang945** | [@Gang945](https://github.com/Gang945) | 2026-11-19 |
| <img src="https://avatars.githubusercontent.com/cschengliang?s=40" width="40" height="40" style="border-radius:50%"/> | **cschengliang** | [@cschengliang](https://github.com/cschengliang) | 2026-11-20 |
| <img src="https://avatars.githubusercontent.com/ymfsing?s=40" width="40" height="40" style="border-radius:50%"/> | **ymfsing** | [@ymfsing](https://github.com/ymfsing) | 2026-11-30 |
| <img src="https://avatars.githubusercontent.com/AOSP-sm8150?s=40" width="40" height="40" style="border-radius:50%"/> | **AOSP-sm8150** | [@AOSP-sm8150](https://github.com/AOSP-sm8150) | 2026-12-01 |
