#!/bin/bash
set -eo pipefail

# 通用下载函数
download() {
  local output="$1" url="$2"
  curl --fail --location --retry 5 --retry-delay 3 --connect-timeout 30 --max-time 600 --output "$output" "$url"
}

# ==============================
# 主题（按需启用）
# ==============================

# 设计主题
#git clone --depth=1 --single-branch --branch $(echo $OWRT_URL | grep -iq "lede" && echo "main" || echo "js") https://github.com/gngpp/luci-theme-design.git
#git clone --depth=1 --single-branch https://github.com/gngpp/luci-app-design-config.git
#sed -i 's/dark/light/g' luci-app-design-config/root/etc/config/design

# Argon 主题
#git clone --depth=1 --single-branch --branch $(echo $OWRT_URL | grep -iq "lede" && echo "18.06" || echo "master") https://github.com/jerrykuku/luci-theme-argon.git
#git clone --depth=1 --single-branch --branch $(echo $OWRT_URL | grep -iq "lede" && echo "18.06" || echo "master") https://github.com/jerrykuku/luci-app-argon-config.git

# ==============================
# OpenClash
# ==============================

# 下载 OpenClash 内核，并使用官方 checksums.txt 校验
download_openclash_core() {
  local core_type="$1" output="$2" core_arch="$3"
  local base_url="https://raw.githubusercontent.com/vernesong/OpenClash/core/dev/${core_type}"
  local archive_name="clash-${core_arch}.tar.gz"
  local checksums_file="${output}.checksums"
  local expected actual

  download "$checksums_file" "${base_url}/checksums.txt"

  expected=$(awk -v file="./${archive_name}" '$2 == file {print $1; exit}' "$checksums_file")
  if [[ -z "$expected" ]]; then
    echo "未找到 OpenClash ${core_type} 内核的校验值：${archive_name}" >&2
    return 1
  fi

  download "$output" "${base_url}/${archive_name}"

  actual=$(sha256sum "$output" | awk '{print $1}')
  if [[ "$actual" != "$expected" ]]; then
    echo "OpenClash ${core_type} 内核校验失败：${archive_name}" >&2
    return 1
  fi

  if ! gzip -t "$output"; then
    echo "OpenClash ${core_type} 内核压缩包损坏：${archive_name}" >&2
    return 1
  fi
}

# 克隆 OpenClash 开发分支
prepare_openclash() {
  git clone --depth=1 --single-branch --branch "dev" https://github.com/vernesong/OpenClash.git ./OpenClash
}

# 严格读取 OpenWrt 主目录下的 .config，安装 OpenClash 内核和 GEO 数据
install_openclash_core() {
  local config_file="${owrt_root}/.config"
  local openclash_root="${package_dir}/OpenClash/luci-app-openclash/root/etc/openclash"
  local arch_packages
  local core_arch
  local geo_mmdb="https://github.com/alecthw/mmdb_china_ip_list/raw/release/lite/Country.mmdb"
  local geo_site="https://github.com/Loyalsoldier/v2ray-rules-dat/raw/release/geosite.dat"
  local geo_ip="https://github.com/Loyalsoldier/v2ray-rules-dat/raw/release/geoip.dat"

  if [[ ! -s "$config_file" ]]; then
    echo "未找到 OpenWrt 主目录下的 .config：$config_file" >&2
    echo "请先执行 make defconfig 生成最终配置" >&2
    return 1
  fi

  # 只有 OpenClash 被编译进固件时，才预置内核
  if ! grep -qx 'CONFIG_PACKAGE_luci-app-openclash=y' "$config_file"; then
    echo "::notice::未检测到 luci-app-openclash 配置为编译进固件，跳过 OpenClash 内核下载"
    return 0
  fi

  arch_packages=$(sed -n 's/^CONFIG_TARGET_ARCH_PACKAGES="\([^"]*\)"[[:space:]]*$/\1/p' "$config_file" | head -n 1)
  if [[ -z "$arch_packages" ]]; then
    echo "配置文件中未找到 CONFIG_TARGET_ARCH_PACKAGES：$config_file" >&2
    return 1
  fi

  # 按照 OpenClash 官方映射，将 OpenWrt 架构转换为内核架构
  case "$arch_packages" in
    aarch64_*) core_arch="linux-arm64" ;;
    armeb_*) core_arch="" ;;
    arm_*_neon*|arm_*_vfpv3*|arm_*_vfpv4*) core_arch="linux-armv7" ;;
    arm_*_vfp*) core_arch="linux-armv6" ;;
    arm*) core_arch="linux-armv5" ;;
    i386_*) core_arch="linux-386" ;;
    mips64el_*) core_arch="linux-mips64le" ;;
    mips64_*) core_arch="linux-mips64" ;;
    mips_*) core_arch="linux-mips-softfloat" ;;
    mipsel_*) core_arch="linux-mipsle-softfloat" ;;
    riscv64*) core_arch="linux-riscv64" ;;
    loongarch64*|loongarch_*) core_arch="linux-loong64-abi2" ;;
    x86_64) core_arch="linux-amd64-v1" ;;
    *) core_arch="" ;;
  esac

  if [[ -z "$core_arch" ]]; then
    echo "不支持的 OpenClash 内核架构：$arch_packages" >&2
    return 1
  fi

  echo "::notice::检测到 luci-app-openclash 配置为编译进固件，下载架构为 ${core_arch} 的 OpenClash 内核"

  (
    cd "$openclash_root"

    # 下载 GEO 数据
    download ./Country.mmdb "$geo_mmdb"
    download ./GeoSite.dat "$geo_site"
    download ./GeoIP.dat "$geo_ip"

    mkdir -p ./core
    cd ./core

    # 下载并安装 Smart 内核
    download_openclash_core smart ./smart.tar.gz "$core_arch"
    tar -zxf ./smart.tar.gz
    if [[ ! -f ./clash ]]; then
      echo "Smart 内核压缩包中没有 clash 文件" >&2
      exit 1
    fi
    mv ./clash ./clash_smart

    # 下载并安装 Meta 内核
    download_openclash_core meta ./meta.tar.gz "$core_arch"
    tar -zxf ./meta.tar.gz
    if [[ ! -f ./clash ]]; then
      echo "Meta 内核压缩包中没有 clash 文件" >&2
      exit 1
    fi
    mv ./clash ./clash_meta

    chmod +x ./clash_smart ./clash_meta
    rm -f ./*.tar.gz ./*.checksums
  )
}

# ==============================
# 第三方插件
# ==============================

# 准备 FRP，每次构建使用最新稳定版
prepare_frp() {
  local frp_version frp_release="1" frp_hash source_url tmp_file

  frp_version="$(
    git ls-remote --tags --refs https://github.com/fatedier/frp.git 'refs/tags/v*' \
      | awk -F/ '$NF ~ /^v[0-9]+\.[0-9]+\.[0-9]+$/ { print substr($NF, 2) }' \
      | sort -V \
      | tail -n 1
  )"
  if [[ -z "$frp_version" ]]; then
    echo "未能获取 FRP 最新版本号" >&2
    return 1
  fi

  source_url="https://codeload.github.com/fatedier/frp/tar.gz/v${frp_version}"
  tmp_file="$(mktemp "${TMPDIR:-/tmp}/frp-XXXXXX.tar.gz")"
  trap 'rm -f "$tmp_file"' EXIT

  download "$tmp_file" "$source_url"
  gzip -t "$tmp_file"
  frp_hash="$(sha256sum "$tmp_file" | awk '{print $1}')"

  local frp_release="1"

  git clone --depth=1 --filter=blob:none --sparse https://github.com/kenzok8/small-package.git ./spkg-frp
  git -C ./spkg-frp sparse-checkout set frp
  rm -rf ./frp
  cp -r ./spkg-frp/frp ./frp
  rm -rf ./spkg-frp

  # small-package 上游可能滞后，这里写入当次构建探测到的最新稳定版本与源码哈希
  sed -i -E "s/^PKG_VERSION:=.*/PKG_VERSION:=${frp_version}/" ./frp/Makefile
  sed -i -E "s/^PKG_RELEASE:=.*/PKG_RELEASE:=${frp_release}/" ./frp/Makefile
  sed -i -E "s/^PKG_HASH:=.*/PKG_HASH:=${frp_hash}/" ./frp/Makefile

  grep -qx "PKG_VERSION:=${frp_version}" ./frp/Makefile
  grep -qx "PKG_RELEASE:=${frp_release}" ./frp/Makefile
  grep -qx "PKG_HASH:=${frp_hash}" ./frp/Makefile
}

# 直接从 kenzok8/openwrt-packages 拉取 DDNS-Go、Argon、QuickStart 与 Lucky
prepare_openwrt_packages() {
  git clone --depth=1 --single-branch --branch master \
    --filter=blob:none --sparse \
    https://github.com/kenzok8/openwrt-packages.git ./openwrt-packages

  git -C ./openwrt-packages sparse-checkout set \
    ddns-go \
    luci-app-ddns-go \
    luci-theme-argon \
    luci-app-lucky \
    lucky \
    luci-app-quickstart \
    quickstart \
    luci-app-store \
    luci-lib-taskd \
    luci-lib-xterm \
    taskd

  # 默认不随开机启动，避免首次刷入后自动运行 Lucky。
  local lucky_config=./openwrt-packages/lucky/files/luckyuci
  test -s "$lucky_config"
  sed -i -E "s/^([[:space:]]*option[[:space:]]+enabled[[:space:]]+)'1'[[:space:]]*\$/\1'0'/" "$lucky_config"
  grep -Eq "^[[:space:]]*option[[:space:]]+enabled[[:space:]]+'0'[[:space:]]*\$" "$lucky_config"

  # procd 不继承 init 脚本里的 umask；用 shell 包装器让 Lucky 服务进程固定 077。
  local lucky_init=./openwrt-packages/lucky/files/lucky.init
  test -s "$lucky_init"
  sed -i \
    "s|^[[:space:]]*procd_set_param command \"\$PROG\" -cd \"\$config_dir\"[[:space:]]*\$|\tprocd_set_param command /bin/sh -c \x27umask 077; exec \"\$1\" -cd \"\$2\"\x27 sh \"\$PROG\" \"\$config_dir\"|" \
    "$lucky_init"
  grep -q 'umask 077; exec "$1" -cd "$2"' "$lucky_init"

  # ddns-go 每次构建使用上游最新稳定版，并保证 Go module 路径与主版本一致。
  local ddns_go_makefile=./openwrt-packages/ddns-go/Makefile
  local ddns_go_version ddns_go_hash ddns_go_major ddns_tmp_file
  test -s "$ddns_go_makefile"

  ddns_go_version="$(
    git ls-remote --tags --refs https://github.com/jeessy2/ddns-go.git 'refs/tags/v*' \
      | awk -F/ '$NF ~ /^v[0-9]+\.[0-9]+\.[0-9]+$/ { print substr($NF, 2) }' \
      | sort -V \
      | tail -n 1
  )"
  if [[ -z "$ddns_go_version" ]]; then
    echo "未能获取 ddns-go 最新版本号" >&2
    return 1
  fi

  ddns_tmp_file="$(mktemp "${TMPDIR:-/tmp}/ddns-go-XXXXXX.tar.gz")"
  download "$ddns_tmp_file" "https://codeload.github.com/jeessy2/ddns-go/tar.gz/v${ddns_go_version}"
  gzip -t "$ddns_tmp_file"
  ddns_go_hash="$(sha256sum "$ddns_tmp_file" | awk '{print $1}')"

  # 源码 go.mod 的 module 路径必须与主版本一致，否则 GO_PKG 找不到包
  ddns_go_major="${ddns_go_version%%.*}"
  if ! tar -xzOf "$ddns_tmp_file" "ddns-go-${ddns_go_version}/go.mod" \
      | grep -qx "module github.com/jeessy2/ddns-go/v${ddns_go_major}"; then
    rm -f "$ddns_tmp_file"
    echo "::error::ddns-go ${ddns_go_version} 源码 go.mod 模块路径与 /v${ddns_go_major} 不一致" >&2
    return 1
  fi
  rm -f "$ddns_tmp_file"

  # kenzok8 上游可能滞后，这里写入当次构建探测到的最新稳定版本与源码哈希
  sed -i -E "s/^PKG_VERSION:=.*/PKG_VERSION:=${ddns_go_version}/" "$ddns_go_makefile"
  sed -i -E "s/^PKG_RELEASE:=.*/PKG_RELEASE:=1/" "$ddns_go_makefile"
  sed -i -E "s/^PKG_HASH:=.*/PKG_HASH:=${ddns_go_hash}/" "$ddns_go_makefile"
  grep -qx "PKG_VERSION:=${ddns_go_version}" "$ddns_go_makefile"
  grep -qx "PKG_HASH:=${ddns_go_hash}" "$ddns_go_makefile"

  # GO_PKG 兼容：动态表达式已随主版本；旧的固定 /vN 需要改写
  if ! grep -Fq 'GO_PKG:=github.com/jeessy2/ddns-go/v$(firstword $(subst ., ,$(PKG_VERSION)))' "$ddns_go_makefile" &&
     ! grep -qx "GO_PKG:=github.com/jeessy2/ddns-go/v${ddns_go_major}" "$ddns_go_makefile"; then
    sed -i -E "s|^GO_PKG:=github\.com/jeessy2/ddns-go/v[0-9]+$|GO_PKG:=github.com/jeessy2/ddns-go/v${ddns_go_major}|" "$ddns_go_makefile"
    if ! grep -qx "GO_PKG:=github.com/jeessy2/ddns-go/v${ddns_go_major}" "$ddns_go_makefile"; then
      echo "::error::ddns-go 的 GO_PKG 与 PKG_VERSION 主版本不一致：$ddns_go_makefile" >&2
      return 1
    fi
  fi
  echo "ddns-go 已更新到 v${ddns_go_version}"

  # 默认启用 Bing 在线壁纸
  local argon_config=./openwrt-packages/luci-theme-argon/root/etc/config/argon
  test -s "$argon_config"
  sed -i -E "s/^([[:space:]]*option[[:space:]]+online_wallpaper[[:space:]]+)'[^']*'/\1'bing'/" "$argon_config"
  grep -Eq "^[[:space:]]*option[[:space:]]+online_wallpaper[[:space:]]+'bing'[[:space:]]*$" "$argon_config"
}

# 在 make defconfig 前准备 OpenClash、PassWall 和 FRP
prepare_plugins() {
  cd "$package_dir"

  # OpenClash
  prepare_openclash

  # PassWall
  git clone --depth=1 --single-branch --branch "main" https://github.com/Openwrt-Passwall/openwrt-passwall.git ./pw_luci
  git clone --depth=1 --single-branch --branch "main" https://github.com/Openwrt-Passwall/openwrt-passwall-packages.git ./pw_packages

  # FRP
  prepare_frp

  # DDNS-Go、Argon、QuickStart 与 Lucky
  prepare_openwrt_packages
}

# 根据脚本位置定位仓库和 OpenWrt 主目录
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd -- "${script_dir}/.." && pwd)"
owrt_root="${repo_root}/owrt"
package_dir="${owrt_root}/package"

# 按设备使用固定的 UPnP 默认配置
prepare_upnpd_config() {
  local target="${1:-rax3000m}"
  local config="$owrt_root/feeds/packages/net/miniupnpd/files/upnpd.config"
  local router_ip
  local keep_stun=0

  case "$target" in
    rax3000m)
      router_ip='192.168.10.1'
      ;;
    redmiax6000)
      router_ip='192.168.31.1'
      keep_stun=1
      ;;
    *)
      echo "未知 UPnP 配置目标：$target" >&2
      return 1
      ;;
  esac

  test -s "$config"

  sed -i \
    -e 's/^\([[:space:]]*option[[:space:]]\+enabled[[:space:]]\+\)0[[:space:]]*$/\11/' \
    -e 's/^\([[:space:]]*option[[:space:]]\+secure_mode[[:space:]]\+\)1[[:space:]]*$/\10/' \
    "$config"

  if (( keep_stun )); then
    sed -i -E 's|^#([[:space:]]*option[[:space:]]+external_iface[[:space:]]+wan[[:space:]]*)$| \1|' "$config"
  else
    sed -i -E 's|^#([[:space:]]*option[[:space:]]+external_iface[[:space:]]+wan[[:space:]]*)$|\1|' "$config"
  fi

  if (( ! keep_stun )); then
    sed -i \
      -e '/^[[:space:]]*option[[:space:]]\+ipv6_disable[[:space:]]/s/1/0/' \
      -e '/^[[:space:]]*option[[:space:]]\+use_stun[[:space:]]/d' \
      -e '/^[[:space:]]*option[[:space:]]\+stun_host[[:space:]]/d' \
      -e '/^[[:space:]]*option[[:space:]]\+stun_port[[:space:]]/d' \
      -e '/^[[:space:]]*option[[:space:]]\+force_forwarding[[:space:]]/d' \
      "$config"
  fi

  if ! grep -Eq '^[[:space:]]*option[[:space:]]+presentation_url[[:space:]]+' "$config"; then
    if (( keep_stun )); then
      sed -i -E "s|^([[:space:]]*option[[:space:]]+force_forwarding[[:space:]]+1[[:space:]]*)$|\1\n    option presentation_url 'http://${router_ip}'\n|" "$config"
    else
      sed -i -E "s|^([[:space:]]*option[[:space:]]+ipv6_disable[[:space:]]+[01][[:space:]]*)$|\1\n\toption presentation_url\t'http://${router_ip}'|" "$config"
    fi
  fi
  sed -i -E "s|^([[:space:]]*option[[:space:]]+presentation_url[[:space:]]+)'[^']*'|\1'http://${router_ip}'|" "$config"

  grep -Eq '^[[:space:]]*option[[:space:]]+enabled[[:space:]]+1[[:space:]]*$' "$config"
  grep -Eq '^[[:space:]]*option[[:space:]]+secure_mode[[:space:]]+0[[:space:]]*$' "$config"
  if (( keep_stun )); then
    if ! grep -Eq '^[[:space:]]*option[[:space:]]+external_ip[[:space:]]+' "$config"; then
      sed -i -E "s|^([[:space:]]*option[[:space:]]+secure_mode[[:space:]]+0[[:space:]]*)$|\1\n    option external_ip '8.8.8.8'|" "$config"
    fi
    sed -i -E "s|^([[:space:]]*option[[:space:]]+external_ip[[:space:]]+)'[^']*'|\1'8.8.8.8'|" "$config"
  fi
  grep -Eq '^[[:space:]]*option[[:space:]]+external_iface[[:space:]]+wan[[:space:]]*$' "$config"
  grep -Eq "^[[:space:]]*option[[:space:]]+presentation_url[[:space:]]+'http://${router_ip//./\\.}'[[:space:]]*$" "$config"

  if (( keep_stun )); then
    grep -Eq '^[[:space:]]*option[[:space:]]+ipv6_disable[[:space:]]+1[[:space:]]*$' "$config"
    grep -Eq '^[[:space:]]*option[[:space:]]+use_stun[[:space:]]+0[[:space:]]*$' "$config"
    grep -Eq '^[[:space:]]*option[[:space:]]+stun_host[[:space:]]+stun\.miwifi\.com[[:space:]]*$' "$config"
    grep -Eq '^[[:space:]]*option[[:space:]]+stun_port[[:space:]]+3478[[:space:]]*$' "$config"
    grep -Eq '^[[:space:]]*option[[:space:]]+force_forwarding[[:space:]]+1[[:space:]]*$' "$config"
  else
    grep -Eq '^[[:space:]]*option[[:space:]]+ipv6_disable[[:space:]]+0[[:space:]]*$' "$config"
    ! grep -Eq '^[[:space:]]*option[[:space:]]+(use_stun|stun_host|stun_port|force_forwarding)[[:space:]]' "$config"
  fi
}

case "${1:-}" in
  prepare)
    prepare_plugins
    ;;
  openclash-core)
    install_openclash_core
    ;;
  upnpd-config)
    prepare_upnpd_config "${2:-rax3000m}"
    ;;
  *)
    echo "用法：$0 {prepare|openclash-core|upnpd-config [rax3000m|redmiax6000]}" >&2
    exit 1
    ;;
esac
