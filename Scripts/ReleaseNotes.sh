#!/bin/bash
set -euo pipefail

# 在 owrt 目录下执行，生成美观且信息完整的 Release Notes (release.md)
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

repo_url="${OWRT_URL:-https://github.com/padavanonly/immortalwrt-mt798x-6.6.git}"
repo_clean_url="${repo_url%.git}"
repo_name="${repo_clean_url##*/}"
repo_branch="${REPO_BRANCH:-openwrt-24.10-6.6}"
commit_hash="${OWRT_COMMIT:-$(git rev-parse HEAD 2>/dev/null || echo unknown)}"
short_commit="${commit_hash:0:8}"
target_name="${OWRT_TARGET:-RAX3000m}"
host_name="${OWRT_NAME:-OpenWrt}"
default_ip="${OWRT_IP:-192.168.1.1}"
default_pw="${OWRT_PW:-password}"
build_date="${OWRT_DATE:-$(TZ="Asia/Shanghai" date +"%Y.%m.%d_%H.%M.%S")}"
build_date_display="${build_date//_/ }"
target_arch=$(sed -nE 's/^CONFIG_TARGET_ARCH_PACKAGES="([^"]+)".*/\1/p' .config 2>/dev/null | head -n 1 || true)

prev_body_file=$(mktemp)
plugin_diff_file=$(mktemp)
trap 'rm -f "$prev_body_file" "$plugin_diff_file"' EXIT

# 查询同设备的上一条已发布 Release（避免多设备共用仓库时跨设备误对比）
prev_tag=""
last_release_commit=""
prev_kernel_ver=""
if command -v gh >/dev/null 2>&1 && [[ -n "${GITHUB_REPOSITORY:-}" ]]; then
  prefix="${target_name}_${repo_name}_"
  legacy_prefix="${target_name}_${repo_name}.git_"
  prev_tag=$(
    gh api "repos/${GITHUB_REPOSITORY}/releases?per_page=50" \
      --jq '.[] | select(.draft == false and .prerelease == false) | [.published_at, .tag_name] | @tsv' 2>/dev/null \
      | sort -r \
      | awk -F'\t' -v p1="$prefix" -v p2="$legacy_prefix" '
          $2 != "" && (index($2, p1) == 1 || index($2, p2) == 1) { print $2; exit }
        ' || true
  )
  if [[ -n "$prev_tag" ]]; then
    gh release view "$prev_tag" --repo "$GITHUB_REPOSITORY" --json body -q .body > "$prev_body_file" 2>/dev/null || true
  fi
fi

if [[ -s "$prev_body_file" ]]; then
  last_release_commit=$(
    awk -v prefix="${repo_clean_url}/commit/" '
      {
        idx = index($0, prefix)
        if (idx > 0) {
          rest = substr($0, idx + length(prefix))
          if (match(rest, /^[0-9a-f]{40}/)) {
            print substr(rest, 1, 40)
            exit
          }
        }
      }
    ' "$prev_body_file" || true
  )
  prev_kernel_ver=$(sed -nE 's/.*\*\*内核版本\*\*.*Linux[[:space:]]+`([^`]+)`.*/\1/p' "$prev_body_file" | head -n 1 || true)
fi

# 提取上游源码最近更新日志（含提交时间；无最新更新则留空）
upstream_commits=""
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  log_days="${UPSTREAM_LOG_DAYS:-7}"
  if [[ -n "$last_release_commit" ]] && git rev-parse --verify "${last_release_commit}^{commit}" >/dev/null 2>&1; then
    if [[ "$last_release_commit" != "$commit_hash" ]]; then
      upstream_commits=$(git log "${last_release_commit}..HEAD" --max-count=15 --date=short --pretty=format:"- \`[%cd]\` %s ([\`%h\`](${repo_clean_url}/commit/%H))" 2>/dev/null || true)
    fi
  else
    upstream_commits=$(git log -10 --since="${log_days} days ago" --date=short --pretty=format:"- \`[%cd]\` %s ([\`%h\`](${repo_clean_url}/commit/%H))" 2>/dev/null || true)
  fi
fi

# 提取本仓库配置与脚本变更日志
local_commits=""
if [[ -n "${GITHUB_WORKSPACE:-}" ]] && git -C "$GITHUB_WORKSPACE" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  action_repo_url="${GITHUB_SERVER_URL:-https://github.com}/${GITHUB_REPOSITORY:-}"
  if [[ -n "${GITHUB_REPOSITORY:-}" ]]; then
    local_commits=$(git -C "$GITHUB_WORKSPACE" log -5 --date=short --pretty=format:"- \`[%cd]\` %s ([\`%h\`](${action_repo_url}/commit/%H))" 2>/dev/null || true)
  else
    local_commits=$(git -C "$GITHUB_WORKSPACE" log -5 --date=short --pretty=format:"- \`[%cd]\` %s (\`%h\`)" 2>/dev/null || true)
  fi
fi

# 读取固件文件校验码
checksums="暂无校验码信息"
if [[ -f upload/sha256sums ]]; then
  checksums=$(cat upload/sha256sums)
fi

# 探测 Linux 内核版本
kernel_version=""
uts_file=$(find build_dir/target-* -type f -path "*/linux-*/include/generated/utsrelease.h" 2>/dev/null | head -n 1 || true)
if [[ -n "$uts_file" ]]; then
  kernel_version=$(sed -nE 's/.*UTS_RELEASE[[:space:]]+"([^"]+)".*/\1/p' "$uts_file" || true)
fi
if [[ -z "$kernel_version" ]]; then
  manifest_file=$(find bin/targets upload -maxdepth 4 -type f -name "*.manifest" 2>/dev/null | head -n 1 || true)
  if [[ -n "$manifest_file" ]]; then
    kernel_version=$(awk '/^kernel - /{print $3; exit}' "$manifest_file" | cut -d'-' -f1 | cut -d'~' -f1 || true)
  fi
fi
if [[ -z "$kernel_version" ]]; then
  kernel_pkg=$(find bin/targets -type f \( -name "kernel_*.ipk" -o -name "kernel_*.apk" \) 2>/dev/null | head -n 1 || true)
  if [[ -n "$kernel_pkg" ]]; then
    kernel_version=$(basename "$kernel_pkg" | sed -nE 's/^kernel_([0-9]+\.[0-9]+\.[0-9]+).*/\1/p' || true)
  fi
fi
if [[ -z "$kernel_version" ]]; then
  target_series=""
  if [[ -f .config ]]; then
    target_series=$(sed -nE 's/^CONFIG_TARGET_BOARD="([^"]+)".*/\1/p' .config | head -n 1 || true)
  fi
  if [[ -n "$target_series" && -f "target/linux/$target_series/Makefile" ]]; then
    k_major=$(sed -nE 's/^KERNEL_PATCHVER:=([0-9]+\.[0-9]+).*/\1/p' "target/linux/$target_series/Makefile" || true)
    if [[ -n "$k_major" && -f "include/kernel-${k_major}" ]]; then
      k_ver=$(sed -nE "s/^LINUX_VERSION-${k_major}[[:space:]]*=[[:space:]]*([^[:space:]]+).*/\1/p" "include/kernel-${k_major}" || true)
      [[ -n "$k_ver" ]] && kernel_version="${k_major}${k_ver}"
    fi
  fi
fi
if [[ -z "$kernel_version" ]]; then
  k_branch=$(echo "$repo_branch" | grep -oE '[0-9]+\.[0-9]+' | tail -n 1 || true)
  kernel_version="${k_branch:-6.6}"
fi

# 导出到 GITHUB_ENV，供后续步骤（如 Release 标题）直接使用
if [[ -n "${GITHUB_ENV:-}" ]]; then
  echo "OWRT_KERNEL_VER=$kernel_version" >> "$GITHUB_ENV"
fi

# 生成实际编入固件的插件版本表，并比对上一版 Release 的插件版本变化
plugin_table=""
plugin_diff=""
if plugin_table=$(PREV_RELEASE_BODY_FILE="$prev_body_file" PLUGIN_DIFF_OUT="$plugin_diff_file" bash "$script_dir/PluginVersions.sh" "" 2>/dev/null); then
  plugin_diff=$(cat "$plugin_diff_file" 2>/dev/null || true)
else
  plugin_table="> 未检测到有效的 \`*.manifest\`，无法生成插件版本列表。"
fi

# 设备描述、架构布局与防砖提示
case "$target_name" in
  RAX3000m|rax3000m)
    device_desc="CMCC RAX3000M (Filogic 820 / MT7981B)"
    arch_layout="\`${target_arch:-aarch64_cortex-a53}\` · \`eMMC-MTK\`"
    device_notice="1. **区分闪存类型**：RAX3000M 存在 **eMMC** 与 **NAND (SPIM-NAND)** 两种硬件版本，本固件仅适用于 **eMMC-MTK** 布局，严禁混刷！"
    ;;
  redmiax6000|REDMI-AX6000)
    device_desc="Redmi AX6000 (Filogic 830 / MT7986A)"
    arch_layout="\`${target_arch:-aarch64_cortex-a53}\` · \`U-Boot Mod\`"
    device_notice="1. **核对分区布局**：本固件面向 \`ubootmod\` 分区布局，请确认设备已刷入对应 U-Boot，切勿与原厂或其他第三方布局混刷！"
    ;;
  *)
    device_desc="${OWRT_TYPE:-$target_name}"
    arch_layout="\`${target_arch:-aarch64_cortex-a53}\`"
    device_notice="1. **核对设备型号**：请仔细确认设备的硬件版本、闪存容量与分区布局后再刷机！"
    ;;
esac

if [[ -n "${OWRT_wifi_ssid:-}" ]]; then
  wifi_info="\`${OWRT_wifi_ssid}\`"
else
  wifi_info="沿用上游默认"
fi

# 按实际 manifest 构造准确的功能注释，避免跨设备失真
plugin_notes=""
if echo "$plugin_table" | grep -q 'luci-app-openclash'; then
  if [[ -x package/OpenClash/luci-app-openclash/root/etc/openclash/core/clash_meta && -x package/OpenClash/luci-app-openclash/root/etc/openclash/core/clash_smart ]]; then
    plugin_notes+="- **OpenClash**：已预置 \`clash_meta\` 与 \`clash_smart\` 双内核及 \`Country.mmdb\` / \`GeoSite.dat\` / \`GeoIP.dat\`。"$'\n'
  else
    plugin_notes+="- **OpenClash**：集成 \`dev\` 分支客户端及 GEO 规则库。"$'\n'
  fi
fi
if echo "$plugin_table" | grep -qE '`(lucky|luci-app-lucky)`'; then
  plugin_notes+="- **Lucky**：默认禁用开机自启，服务进程目录权限已限定 \`umask 077\`。"$'\n'
fi
if echo "$plugin_table" | grep -qE 'miniupnpd|luci-app-upnp'; then
  plugin_notes+="- **UPnP**：已按当前设备特性预设默认转发配置。"$'\n'
fi
if echo "$plugin_table" | grep -qE 'luci-theme-argon|luci-app-argon-config'; then
  plugin_notes+="- **Argon 主题**：预置配置面板并默认启用 Bing 在线壁纸。"$'\n'
fi

# 汇总较上一版的变动（内核 / 插件 / 上游源码）
summary_items=""
if [[ -n "$prev_tag" ]]; then
  if [[ -n "$prev_kernel_ver" && "$prev_kernel_ver" != "$kernel_version" ]]; then
    summary_items+="- **Linux 内核**：\`${prev_kernel_ver}\` → \`${kernel_version}\`"$'\n'
  fi
  if [[ -n "$plugin_diff" ]]; then
    summary_items+="$plugin_diff"
    [[ "$summary_items" != *$'\n' ]] && summary_items+=$'\n'
  fi
  if [[ -n "$upstream_commits" ]]; then
    upstream_count=$(printf '%s\n' "$upstream_commits" | grep -c . || true)
    summary_items+="- **上游源码**：新增 ${upstream_count} 条提交（详见下方更新日志）"$'\n'
  fi
fi

# 生成完整 Release Markdown
{
  if [[ -n "$summary_items" ]]; then
    if [[ -n "${GITHUB_REPOSITORY:-}" ]]; then
      prev_ref="[\`${prev_tag}\`](${GITHUB_SERVER_URL:-https://github.com}/${GITHUB_REPOSITORY}/releases/tag/${prev_tag})"
    else
      prev_ref="\`${prev_tag}\`"
    fi
    echo "> [!TIP]"
    echo "> **较上一版更新摘要**（对比 ${prev_ref}）"
    echo ">"
    while IFS= read -r line; do
      [[ -z "$line" ]] && continue
      echo "> ${line}"
    done <<< "$summary_items"
    echo ""
  fi

  cat <<EOF
## 固件概览

| 项目 | 参数 |
| :--- | :--- |
| **设备型号** | ${device_desc} |
| **架构 / 布局** | ${arch_layout} |
| **内核版本** | Linux \`${kernel_version}\` |
| **源码仓库** | [${repo_name}](${repo_clean_url}) (\`${repo_branch}\`) |
| **源码提交** | [\`${short_commit}\`](${repo_clean_url}/commit/${commit_hash}) |
| **后台地址** | \`${default_ip}\` |
| **主机名 / Wi-Fi** | \`${host_name}\` · ${wifi_info} |
| **默认密码** | 默认无密码（若提示请输入 \`${default_pw}\`） |
| **编译时间** | ${build_date_display} (CST) |

## 预置插件与版本

> 版本号直接提取自本次固件 \`*.manifest\`，仅展示真实编入固件的核心插件；完整软件包清单见附件中的 \`*.manifest\` 文件。

${plugin_table}
EOF

  if [[ -n "$plugin_notes" ]]; then
    echo ""
    printf '%s' "$plugin_notes"
  fi

  if [[ -n "$upstream_commits" ]]; then
    cat <<EOF

## 上游源码更新日志

${upstream_commits}
EOF
  fi

  if [[ -n "$local_commits" ]]; then
    cat <<EOF

## 仓库配置与脚本变动

${local_commits}
EOF
  fi

  cat <<EOF

## 文件校验 (SHA-256)

下载后建议执行 \`sha256sum -c sha256sums\` 校验固件文件完整性：

\`\`\`text
${checksums}
\`\`\`

> [!CAUTION]
> **刷机与使用提醒**
>
> ${device_notice}
> 2. **校验文件完整性**：刷入前请先核对上方 \`sha256sums\` 校验码，确保下载文件无损坏。
> 3. **升级建议**：从其他源码或旧版本首次切换时建议不保留配置；同源同版本常规升级可按需保留配置。
EOF
} > release.md
