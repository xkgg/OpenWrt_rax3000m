#!/bin/bash
set -euo pipefail

# 输出固件 manifest 中主要插件的版本表（Markdown）
# 用法：PluginVersions.sh [manifest 路径] [上一版 Release 正文路径]
# 可选环境变量：
#   PREV_RELEASE_BODY_FILE : 上一版 Release 正文文件路径（用于对比插件版本变化）
#   PLUGIN_DIFF_OUT        : 输出插件变更摘要列表的文件路径

manifest="${1:-}"
prev_body_file="${2:-${PREV_RELEASE_BODY_FILE:-}}"
diff_out_file="${PLUGIN_DIFF_OUT:-}"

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

# 解析上一版 Release 正文中的软件包版本（兼容 3 列旧表与 4/5 列分类表）
declare -A prev_versions=()
has_prev=0
if [[ -n "$prev_body_file" && -s "$prev_body_file" ]]; then
  while IFS=$'\t' read -r old_pkg old_ver; do
    [[ -n "$old_pkg" && -n "$old_ver" ]] || continue
    prev_versions["$old_pkg"]="$old_ver"
    has_prev=1
  done < <(
    awk -F'|' '
      function trim(s) {
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", s)
        return s
      }
      function unbacktick(s) {
        s = trim(s)
        if (substr(s, 1, 1) == "`" && substr(s, length(s), 1) == "`" && length(s) >= 3) {
          return substr(s, 2, length(s) - 2)
        }
        return ""
      }
      /^\|/ {
        pkg = ""
        ver = ""
        if (NF >= 6) {
          pkg = unbacktick($4)
          ver = unbacktick($5)
        }
        if ((pkg == "" || ver == "") && NF >= 5) {
          pkg = unbacktick($3)
          ver = unbacktick($4)
        }
        if (pkg ~ /^[A-Za-z0-9._+-]+$/ && ver != "" && ver !~ /^-+$/) {
          print pkg "\t" ver
        }
      }
    ' "$prev_body_file"
  )
fi

# 类别|插件名称|首选软件包|备选软件包（按顺序取第一个存在的）
plugin_specs=(
  "科学上网|OpenClash|luci-app-openclash"
  "科学上网|PassWall|luci-app-passwall"
  "存储共享|OpenList|openlist|luci-app-openlist"
  "存储共享|DiskMan 磁盘管理|luci-app-diskman"
  "存储共享|文件传输|luci-app-filetransfer"
  "穿透远程|FRP 内网穿透|frpc|frps|luci-app-frpc"
  "穿透远程|DDNS-Go|ddns-go|luci-app-ddns-go"
  "穿透远程|Lucky|lucky|luci-app-lucky"
  "穿透远程|TTYD 终端|ttyd|luci-app-ttyd"
  "网络加速|Turbo ACC|luci-app-turboacc-mtk|luci-app-turboacc"
  "网络工具|EQoS MTK|luci-app-eqos-mtk"
  "网络工具|WRTBWMon 流量监控|luci-app-wrtbwmon|wrtbwmon"
  "网络工具|MTWiFi 配置|mtwifi-cfg|luci-app-mtwifi-cfg"
  "网络工具|UPnP|miniupnpd-nftables|miniupnpd|luci-app-upnp"
  "网络工具|网络唤醒 (WoL)|wol|luci-app-wol"
  "网络工具|访问控制|luci-app-accesscontrol"
  "界面管理|Argon 主题|luci-theme-argon|luci-app-argon-config"
  "界面管理|QuickStart|luci-app-quickstart|quickstart"
  "界面管理|iStore 应用商店|luci-app-store"
)

rows_plain=""
rows_with_status=""
diff_lines=""
has_changes=0

for spec in "${plugin_specs[@]}"; do
  IFS='|' read -r -a fields <<< "$spec"
  category="${fields[0]}"
  label="${fields[1]}"
  version=""
  matched=""
  for pkg in "${fields[@]:2}"; do
    version=$(version_of "$pkg" || true)
    if [[ -n "$version" ]]; then
      matched="$pkg"
      break
    fi
  done

  old_ver=""
  old_pkg=""
  if (( has_prev )); then
    if [[ -n "$matched" && -n "${prev_versions[$matched]+x}" ]]; then
      old_pkg="$matched"
      old_ver="${prev_versions[$matched]}"
    else
      for pkg in "${fields[@]:2}"; do
        if [[ -n "${prev_versions[$pkg]+x}" ]]; then
          old_pkg="$pkg"
          old_ver="${prev_versions[$pkg]}"
          break
        fi
      done
    fi
  fi

  if [[ -z "$version" ]]; then
    if (( has_prev )) && [[ -n "$old_ver" ]]; then
      diff_lines+="- **${label}** (\`${old_pkg}\`)：已移除（原 \`${old_ver}\`）"$'\n'
      has_changes=1
    fi
    continue
  fi

  status_cell="—"
  if (( has_prev )); then
    if [[ -z "$old_ver" ]]; then
      status_cell="**新增**"
      diff_lines+="- **${label}** (\`${matched}\`)：新增 \`${version}\`"$'\n'
      has_changes=1
    elif [[ "$old_ver" != "$version" ]]; then
      status_cell="**已更新**"
      diff_lines+="- **${label}** (\`${matched}\`)：\`${old_ver}\` → \`${version}\`"$'\n'
      has_changes=1
    fi
  fi

  rows_plain+="| ${category} | **${label}** | \`${matched}\` | \`${version}\` |"$'\n'
  rows_with_status+="| ${category} | **${label}** | \`${matched}\` | \`${version}\` | ${status_cell} |"$'\n'
done

if [[ -z "$rows_plain" ]]; then
  echo "未在固件 manifest 中匹配到主要插件：$manifest" >&2
  exit 1
fi

if [[ -n "$diff_out_file" ]]; then
  printf '%s' "$diff_lines" > "$diff_out_file"
fi

if (( has_changes )); then
  cat <<EOF
| 类别 | 插件 | 软件包 | 版本 | 状态 |
| :--- | :--- | :--- | :--- | :---: |
${rows_with_status%$'\n'}
EOF
else
  cat <<EOF
| 类别 | 插件 | 软件包 | 版本 |
| :--- | :--- | :--- | :--- |
${rows_plain%$'\n'}
EOF
fi
