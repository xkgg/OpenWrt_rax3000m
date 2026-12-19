#!/bin/bash
set -euo pipefail

# 输出固件 manifest 中主要插件的版本表（Markdown）
# 用法：PluginVersions.sh [manifest 路径]

manifest="${1:-}"

if [[ -z "$manifest" ]]; then
  shopt -s nullglob
  candidates=(bin/targets/*/*/*.manifest upload/*.manifest)
  shopt -u nullglob
  if (( ${#candidates[@]} > 0 )); then
    for candidate in "${candidates[@]}"; do
      [[ -s "$candidate" ]] || continue
      manifest="$candidate"
      break
    done
  fi
  if [[ -z "$manifest" ]]; then
    echo "未找到固件 manifest，无法生成插件版本列表。" >&2
    exit 1
  fi
fi

if [[ ! -s "$manifest" ]]; then
  echo "固件 manifest 不存在或为空：$manifest" >&2
  exit 1
fi

version_of() {
  local pkg="$1"
  awk -v pkg="$pkg" '$1 == pkg && $2 == "-" { print $3; exit }' "$manifest"
}

# 插件名称|首选软件包|备选软件包（按顺序取第一个存在的）
plugin_specs=(
  "OpenClash|luci-app-openclash"
  "PassWall|luci-app-passwall"
  "OpenList|openlist|luci-app-openlist"
  "DiskMan 磁盘管理|luci-app-diskman"
  "Turbo ACC|luci-app-turboacc-mtk|luci-app-turboacc"
  "EQoS MTK|luci-app-eqos-mtk"
  "MTWiFi 配置|mtwifi-cfg|luci-app-mtwifi-cfg"
  "FRP 内网穿透|frpc|frps|luci-app-frpc"
  "DDNS-Go|ddns-go|luci-app-ddns-go"
  "TTYD 终端|ttyd|luci-app-ttyd"
  "UPnP|miniupnpd-nftables|miniupnpd|luci-app-upnp"
  "网络唤醒 (WoL)|wol|luci-app-wol"
  "WRTBWMon 流量监控|luci-app-wrtbwmon|wrtbwmon"
  "Argon 主题|luci-theme-argon|luci-app-argon-config"
  "QuickStart|luci-app-quickstart|quickstart"
  "Lucky|lucky|luci-app-lucky"
  "访问控制|luci-app-accesscontrol"
  "文件传输|luci-app-filetransfer"
)

rows=""
for spec in "${plugin_specs[@]}"; do
  IFS='|' read -r -a fields <<< "$spec"
  label="${fields[0]}"
  version=""
  matched=""
  for pkg in "${fields[@]:1}"; do
    version=$(version_of "$pkg" || true)
    if [[ -n "$version" ]]; then
      matched="$pkg"
      break
    fi
  done
  [[ -z "$version" ]] && continue
  rows+="| ${label} | \`${matched}\` | \`${version}\` |"$'\n'
done

if [[ -z "$rows" ]]; then
  echo "未在固件 manifest 中匹配到主要插件：$manifest" >&2
  exit 1
fi

cat <<EOF
| 插件 | 软件包 | 版本 |
| :--- | :--- | :--- |
${rows}
EOF
