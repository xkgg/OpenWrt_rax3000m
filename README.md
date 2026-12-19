<div align="center">

# OpenWrt / ImmortalWrt for MT798x

面向 **CMCC RAX3000M** 与 **Redmi AX6000** 的 GitHub Actions 自动编译固件仓库

[![Release](https://img.shields.io/github/v/release/xkgg/OpenWrt_rax3000m?style=flat-square&color=2ea44f)](https://github.com/xkgg/OpenWrt_rax3000m/releases)
[![RAX3000M](https://github.com/xkgg/OpenWrt_rax3000m/actions/workflows/CMCC-RAX3000M-Lede.yml/badge.svg)](https://github.com/xkgg/OpenWrt_rax3000m/actions/workflows/CMCC-RAX3000M-Lede.yml)
[![Redmi AX6000](https://github.com/xkgg/OpenWrt_rax3000m/actions/workflows/redmiax6000.yml/badge.svg)](https://github.com/xkgg/OpenWrt_rax3000m/actions/workflows/redmiax6000.yml)
[![Stars](https://img.shields.io/github/stars/xkgg/OpenWrt_rax3000m?style=flat-square)](https://github.com/xkgg/OpenWrt_rax3000m/stargazers)
[![Last Commit](https://img.shields.io/github/last-commit/xkgg/OpenWrt_rax3000m?style=flat-square)](https://github.com/xkgg/OpenWrt_rax3000m/commits/main)

**OpenWrt 24.10 · Linux 6.6 · 每日自动构建 · 双设备维护**

[下载固件](https://github.com/xkgg/OpenWrt_rax3000m/releases) · [构建状态](https://github.com/xkgg/OpenWrt_rax3000m/actions) · [问题反馈](https://github.com/xkgg/OpenWrt_rax3000m/issues)

</div>

---

## 项目简介

本仓库基于 GitHub Actions 自动编译适用于联发科 Filogic / MT798x 平台的 OpenWrt 固件，当前维护两台主力设备：

- **CMCC RAX3000M**：`DEVICE_cmcc_rax3000m-emmc-mtk`，eMMC-MTK 布局
- **Redmi AX6000**：`DEVICE_xiaomi_redmi-router-ax6000-ubootmod`，U-Boot Mod 布局

主力源码来自 [padavanonly/immortalwrt-mt798x-6.6](https://github.com/padavanonly/immortalwrt-mt798x-6.6) 的 `openwrt-24.10-6.6` 分支，使用 Linux 6.6 内核。两个主力工作流每天北京时间 **04:00** 自动构建，也支持在 Actions 页面手动运行。

> 构建成功不代表所有硬件版本均已真机验证。刷机前请确认设备型号、闪存类型和分区布局，并先校验下载文件。

## 快速导航

| 内容 | 入口 |
| :--- | :--- |
| 下载最新固件 | [Releases](https://github.com/xkgg/OpenWrt_rax3000m/releases) |
| 查看构建状态 | [Actions](https://github.com/xkgg/OpenWrt_rax3000m/actions) |
| RAX3000M 配置 | [Config/RAX3000m.txt](Config/RAX3000m.txt) |
| Redmi AX6000 配置 | [Config/redmiax6000.txt](Config/redmiax6000.txt) |
| RAX3000M 工作流 | [CMCC-RAX3000M-Lede.yml](.github/workflows/CMCC-RAX3000M-Lede.yml) |
| Redmi AX6000 工作流 | [redmiax6000.yml](.github/workflows/redmiax6000.yml) |
| OpenClash 内核安装脚本 | [Scripts/Plugins.sh](Scripts/Plugins.sh) |

## 设备对照

| 项目 | CMCC RAX3000M | Redmi AX6000 |
| :--- | :--- | :--- |
| 目标平台 | Filogic / MT7981B | Filogic / MT7986A |
| 编译 Profile | `cmcc_rax3000m-emmc-mtk` | `xiaomi_redmi-router-ax6000-ubootmod` |
| 闪存 / 分区布局 | eMMC-MTK | U-Boot Mod |
| 默认管理地址 | `192.168.10.1` | `192.168.31.1` |
| 默认主机名 | `CMCC-RAX3000m` | `redmi-ax6000` |
| Wi-Fi SSID | 沿用上游默认 | `Redmi_5A21` |
| 登录密码 | 未由构建流程修改 | 未由构建流程修改 |
| 自动构建 | 每天 04:00 | 每天 04:00 |
| Release 保留 | 约 3 天，至少保留最新 1 个 | 最近 3 个 |
| 构建日志 Artifact | 7 天 | 7 天 |

> 两个工作流都不会主动修改登录密码。Release 说明中默认标注的密码为 `password`；如果后台提示输入密码，可先尝试该值，仍失败请按上游源码的默认设置处理。

## 下载与刷入

1. 打开 [Releases](https://github.com/xkgg/OpenWrt_rax3000m/releases)，按设备型号选择对应 Release。
2. 下载固件、`sha256sums` 和配置文件，先校验文件完整性：

```bash
sha256sum -c sha256sums
```

3. 确认设备布局后再刷入：
   - **RAX3000M**：当前固件面向 `eMMC-MTK` 版本，不要刷入 NAND / SPIM-NAND 版本。
   - **Redmi AX6000**：当前固件面向 `ubootmod` 分区布局，不要与原厂或其他分区布局混刷。
4. 从其他固件首次切换时，建议不保留配置；同源同版本升级可按需保留。

## 预置功能

两个主力配置均内置 OpenClash，并预置 Meta / Smart 双内核与 GEO 数据。其他常用插件按设备有所不同：

| 功能 | RAX3000M | Redmi AX6000 |
| :--- | :---: | :---: |
| OpenClash + Meta / Smart 双内核 | ✓ | ✓ |
| GEO 数据：`Country.mmdb`、`GeoSite.dat`、`GeoIP.dat` | ✓ | ✓ |
| OpenList | ✓ | ✓ |
| DiskMan 磁盘管理 | ✓ | - |
| Turbo ACC | ✓ MTK 版本 | ✓ |
| EQoS MTK | ✓ | ✓ |
| MTWiFi 配置 | ✓ | ✓ |
| WRTBWMon 流量监控 | ✓ | - |
| FRP 0.72.1 内网穿透 | ✓ | ✓ |
| DDNS-Go | ✓ | ✓ |
| TTYD 终端 | ✓ | ✓ |
| UPnP / WoL | ✓ | ✓ |
| Argon 主题与配置页 | ✓ | ✓ |
| QuickStart 快速向导 | ✓ | - |
| Lucky | ✓ | - |

> PassWall 源码会在构建准备阶段被克隆，但当前两个主力 `.config` 均未选中 `luci-app-passwall`，因此不会默认编入固件。

## OpenClash 内核

OpenClash 使用 `dev` 分支。构建流程会在 `make defconfig` 生成最终 `owrt/.config` 后，严格读取其中的 `CONFIG_TARGET_ARCH_PACKAGES`，按 OpenClash 官方架构映射选择内核：

```text
aarch64_cortex-a53 -> linux-arm64
```

随后下载：

```text
core/dev/smart/clash-linux-arm64.tar.gz
core/dev/meta/clash-linux-arm64.tar.gz
```

下载前读取官方 `checksums.txt`，下载后校验 SHA256 与压缩包完整性，再安装为 `/etc/openclash/core/clash_smart` 和 `/etc/openclash/core/clash_meta`。

## 构建流程

```text
定时 / 手动触发
  -> 初始化 Ubuntu 24.04 环境
  -> 拉取 OpenWrt 源码与 feeds
  -> 应用 Settings.sh / Extras.sh
  -> 克隆 OpenClash、PassWall、FRP 源码
  -> 写入设备 .config
  -> make defconfig
  -> 按最终 .config 下载 OpenClash 对应架构内核
  -> make download
  -> 编译固件
  -> 打包、生成 sha256sums 与 Release 说明
  -> 发布 Release
```

## 工作流说明

| 工作流 | 触发方式 | 说明 |
| :--- | :--- | :--- |
| [CMCC-RAX3000M-Lede.yml](.github/workflows/CMCC-RAX3000M-Lede.yml) | 每天 04:00 / 手动 | 手动运行时可选择 `publish` 开关；默认发布 Release |
| [redmiax6000.yml](.github/workflows/redmiax6000.yml) | 每天 04:00 / 手动 | 手动运行成功后直接发布 Release |
| [update-checker.yml](.github/workflows/update-checker.yml) | 每 18 小时 / 手动 | 检查 OpenWrt master 是否有新提交，并触发旧设备工作流 |
| [AX6S-5.15.yml](.github/workflows/AX6S-5.15.yml) | 手动 | AX6S 5.15 固件 |
| [k2p.yml](.github/workflows/k2p.yml) | 手动 | K2P 固件 |
| [newifi3-d2.yml](.github/workflows/newifi3-d2.yml) | 手动 | newifi3 D2 固件 |

> 其他设备工作流以手动触发为主，同时会接收 `update-checker` 发出的 `Source Code Update` 事件；它们不属于当前主力构建范围。

## 目录结构

```text
.
├── Config/
│   ├── RAX3000m.txt          # CMCC RAX3000M 配置
│   ├── redmiax6000.txt        # Redmi AX6000 配置
│   └── ...                   # 其他设备与通用配置
├── Scripts/
│   ├── Plugins.sh             # 插件准备、OpenClash 内核安装
│   ├── Settings.sh            # 源码与默认设置调整
│   ├── Extras.sh              # 附加配置
│   ├── ReleaseNotes.sh        # Release 说明生成
│   └── ...
├── .github/workflows/         # GitHub Actions 工作流
├── Depends.txt                # 编译依赖
└── README.md
```

## 使用提醒

- 构建通过仅代表 CI 编译成功，不代表所有硬件版本均已真机验证。
- 刷机前核对设备型号、闪存类型和分区布局，RAX3000M 尤其要区分 eMMC 与 NAND。
- 下载后先校验 `sha256sums`，避免文件不完整。
- 首次切换固件建议不保留配置；升级前请备份当前配置。
- 如果遇到问题，提交 Issue 时请附上设备型号、Release 标签、刷入方式和构建日志。

## 致谢

- [OpenWrt](https://openwrt.org/)
- [ImmortalWrt MT798x](https://github.com/padavanonly/immortalwrt-mt798x-6.6)
- [OpenClash](https://github.com/vernesong/OpenClash)
- [Openwrt-Passwall](https://github.com/Openwrt-Passwall)
- [kenzok8/small](https://github.com/kenzok8/small)
- [kenzok8/small-package](https://github.com/kenzok8/small-package)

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
