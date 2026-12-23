#!/bin/bash
set -euo pipefail

# 获取源码仓库与清理后的 URL
repo_url="${OWRT_URL:-https://github.com/padavanonly/immortalwrt-mt798x-6.6.git}"
repo_clean_url="${repo_url%.git}"
repo_name="${repo_clean_url##*/}"
branch_name="${REPO_BRANCH:-openwrt-24.10-6.6}"
target_name="${OWRT_TARGET:-RAX3000m}"
device_name="${OWRT_NAME:-CMCC-RAX3000m}"
ip_addr="${OWRT_IP:-192.168.10.1}"
default_pw="${OWRT_PW:-password}"
build_date="${OWRT_DATE:-$(date +'%Y.%m.%d_%H.%M.%S')}"
build_date_formatted="${build_date//_/ }"
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# 确定源码 Commit
commit_hash="${OWRT_COMMIT:-$(git rev-parse HEAD 2>/dev/null || echo 'unknown')}"
commit_short="${commit_hash:0:8}"

# 获取上游源码更新日志 (带时间日期，若无最新更新则不显示)
log_days="${UPSTREAM_LOG_DAYS:-7}"
upstream_commits=""

# 1. 尝试比对上一版本 Release 中的上游 commit (若 gh 命令行工具可用且有权限)
last_release_commit=""
if command -v gh >/dev/null 2>&1 && [[ -n "${GITHUB_REPOSITORY:-}" ]]; then
  last_release_commit=$(gh release view --repo "$GITHUB_REPOSITORY" --json body -q .body 2>/dev/null | grep -oE "${repo_clean_url}/commit/[0-9a-f]{40}" | head -n 1 | awk -F'/' '{print $NF}' || true)
fi

if [[ -n "$last_release_commit" && "$last_release_commit" == "$commit_hash" ]]; then
  # 当前源码 commit 与上一次发布完全一致，说明自上次发布以来无任何新更新
  upstream_commits=""
elif [[ -n "$last_release_commit" ]] && git rev-parse --verify "${last_release_commit}^{commit}" >/dev/null 2>&1; then
  # 自上一版发布以来的增量提交日志 (最多15条，带 YYYY-MM-DD 提交日期)
  upstream_commits=$(git log "${last_release_commit}..HEAD" -15 --date=format:'%Y-%m-%d' --pretty=format:"- [%cd] %s ([%h](${repo_clean_url}/commit/%H))" 2>/dev/null || true)
fi

# 2. 若无法获取上一版本记录或没有增量信息，按最近天数筛选 (默认最近 $log_days 天，若在此期间无更新则为空)
if [[ -z "$upstream_commits" && -z "$last_release_commit" ]]; then
  if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    upstream_commits=$(git log -10 --since="${log_days} days ago" --date=format:'%Y-%m-%d' --pretty=format:"- [%cd] %s ([%h](${repo_clean_url}/commit/%H))" 2>/dev/null || true)
  fi
fi

# 构造上游更新日志 Markdown 模块（无最新更新时为空，不占页面空间）
upstream_section=""
if [[ -n "$upstream_commits" ]]; then
  upstream_section=$(cat <<EOF

---

### 上游源码更新日志 (Recent Commits)
${upstream_commits}
EOF
)
fi

# 获取本仓库工作流与配置最近提交 (最多5条，带 YYYY-MM-DD 提交日期)
server_url="${GITHUB_SERVER_URL:-https://github.com}"
repo_path="${GITHUB_REPOSITORY:-}"
workflow_commits=""
if [[ -n "${GITHUB_WORKSPACE:-}" && -d "${GITHUB_WORKSPACE}/.git" ]]; then
  if [[ -n "$repo_path" ]]; then
    workflow_commits=$(git -C "$GITHUB_WORKSPACE" log -5 --date=format:'%Y-%m-%d' --pretty=format:"- [%cd] %s ([%h](${server_url}/${repo_path}/commit/%H))" 2>/dev/null || true)
  else
    workflow_commits=$(git -C "$GITHUB_WORKSPACE" log -5 --date=format:'%Y-%m-%d' --pretty=format:"- [%cd] %s (%h)" 2>/dev/null || true)
  fi
fi

workflow_section=""
if [[ -n "$workflow_commits" ]]; then
  workflow_section=$(cat <<EOF

---

### 本仓库配置与脚本变动
${workflow_commits}
EOF
)
fi

# 读取固件 manifest 中的主要插件版本
plugin_section=""
if plugin_table=$(bash "$script_dir/PluginVersions.sh"); then
  if [[ -n "$plugin_table" ]]; then
    plugin_section=$(cat <<EOF

---

### 插件版本

> 版本号取自本次固件 manifest，仅列出主要插件；完整软件包清单见附件中的 \`*.manifest\` 文件。

${plugin_table}
EOF
)
  fi
fi
passwall_feature=""
if grep -q '^| PassWall |' <<< "$plugin_table"; then
  passwall_feature="、PassWall"
fi

# 获取文件校验信息
sha256_content=""
if [[ -f "upload/sha256sums" ]]; then
  sha256_content=$(cat "upload/sha256sums")
elif [[ -f "sha256sums" ]]; then
  sha256_content=$(cat "sha256sums")
else
  sha256_content="无校验文件"
fi

# 设备型号描述
case "$target_name" in
  RAX3000m|rax3000m)
    device_desc="CMCC RAX3000M (Filogic 820 / MT7981B)"
    flash_note="1. **区分闪存类型**：RAX3000M 分为 **eMMC** 和 **NAND (SPIM-NAND)** 两种硬件版本，请务必根据自身设备选择对应固件，严禁混刷！"
    ;;
  redmiax6000|REDMI-AX6000)
    device_desc="Redmi AX6000 (Filogic 830 / MT7986A)"
    flash_note="1. **设备与分区匹配**：适用于红米 Redmi AX6000 路由器，请根据原厂或 U-Boot 布局（如 ubootmod）选择对应固件刷入，避免分区不匹配无法启动。"
    ;;
  *)
    device_desc="${OWRT_TYPE:-$target_name}"
    flash_note="1. **设备匹配**：请核对目标设备平台与分区布局，选择对应固件刷入。"
    ;;
esac

# 根据目标设备实际配置生成功能摘要，避免列出未编译的插件
ddns_go_feature=""
if [[ "$target_name" =~ ^(RAX3000m|rax3000m)$ ]]; then
  ddns_go_feature="、DDNS-Go 动态域名解析"
fi

# 探测 Linux 内核版本
kernel_version="${OWRT_KERNEL_VER:-}"

# 1. 尝试从 build_dir 目录下的 utsrelease.h 获取 (编译产物最准确的完整小版本号，例如 6.6.66)
if [[ -z "$kernel_version" ]]; then
  uts_file=$(find build_dir/target-* -type f -path "*/linux-*/include/generated/utsrelease.h" 2>/dev/null | head -n 1 || true)
  if [[ -n "$uts_file" && -f "$uts_file" ]]; then
    kernel_version=$(sed -nE 's/.*UTS_RELEASE[[:space:]]+"([^"]+)".*/\1/p' "$uts_file" || true)
  fi
fi

# 2. 尝试从 manifest 文件获取 (例如 bin/targets/*/*/*.manifest)
if [[ -z "$kernel_version" ]]; then
  manifest_file=$(find bin/targets -type f -name "*.manifest" 2>/dev/null | head -n 1 || true)
  if [[ -n "$manifest_file" && -f "$manifest_file" ]]; then
    kernel_version=$(awk '$1=="kernel" {print $3}' "$manifest_file" 2>/dev/null | cut -d'-' -f1 || true)
  fi
fi

# 3. 尝试从编译生成的 packages 目录下 kernel 包名获取 (例如 kernel_6.6.66-1-xxx.ipk)
if [[ -z "$kernel_version" ]]; then
  kernel_pkg=$(find bin -type f \( -name "kernel_*.ipk" -o -name "kernel_*.apk" \) 2>/dev/null | head -n 1 || true)
  if [[ -n "$kernel_pkg" ]]; then
    kernel_version=$(basename "$kernel_pkg" | sed -nE 's/^kernel_([0-9]+\.[0-9]+(\.[0-9]+)?).*/\1/p' || true)
  fi
fi

# 4. 尝试从 include/kernel-version.mk 提取
if [[ -z "$kernel_version" ]]; then
  target_makefile=$(find target/linux -maxdepth 2 -name Makefile 2>/dev/null | head -n 1 || true)
  patch_ver=$(grep -E '^KERNEL_PATCHVER:=' "${target_makefile:-}" 2>/dev/null | cut -d'=' -f2 | tr -d ' ' || true)
  if [[ -n "$patch_ver" && -f "include/kernel-version.mk" ]]; then
    sub_ver=$(grep -E "^LINUX_VERSION-${patch_ver} = " include/kernel-version.mk 2>/dev/null | cut -d'=' -f2 | tr -d ' ' || true)
    if [[ -n "$sub_ver" ]]; then
      kernel_version="${patch_ver}${sub_ver}"
    else
      kernel_version="${patch_ver}.x"
    fi
  elif [[ -n "$patch_ver" ]]; then
    kernel_version="${patch_ver}.x"
  fi
fi

# 5. 尝试从 .config 中提取
if [[ -z "$kernel_version" && -f ".config" ]]; then
  kernel_cfg=$(grep -E '^CONFIG_LINUX_[0-9]+_[0-9]+=y' .config 2>/dev/null | head -n 1 | sed -nE 's/^CONFIG_LINUX_([0-9]+)_([0-9]+)=y/\1.\2/p' || true)
  if [[ -n "$kernel_cfg" ]]; then
    kernel_version="${kernel_cfg}.x"
  fi
fi

# 6. 兜底回退：从分支名中提取 (例如 openwrt-24.10-6.6 -> 6.6)
if [[ -z "$kernel_version" ]]; then
  if [[ "$branch_name" =~ [0-9]+\.[0-9]+ ]]; then
    branch_kernel=$(echo "$branch_name" | grep -oE '[0-9]+\.[0-9]+' | tail -n 1 || true)
    if [[ -n "$branch_kernel" ]]; then
      kernel_version="${branch_kernel}.x"
    fi
  fi
fi
kernel_version="${kernel_version:-6.6.x}"

# 导出到 GITHUB_ENV，供后续步骤（如 Release 标题）直接使用
if [[ -n "${GITHUB_ENV:-}" && -f "$GITHUB_ENV" ]]; then
  echo "OWRT_KERNEL_VER=${kernel_version}" >> "$GITHUB_ENV"
fi

cat <<EOF > release.md
### 固件信息

| 属性 | 参数 |
| :--- | :--- |
| **设备型号** | ${device_desc} |
| **内核版本** | Linux \`${kernel_version}\` |
| **源码仓库** | [${repo_name}](${repo_clean_url}) (${branch_name}) |
| **源码提交** | [\`${commit_short}\`](${repo_clean_url}/commit/${commit_hash}) |
| **后台地址** | \`${ip_addr}\` |
| **默认主机名** | \`${device_name}\` |
| **默认密码** | 无密码（若提示密码请输入 \`${default_pw}\`） |
| **编译时间** | ${build_date_formatted} |

---

### 内置主要功能
- **科学上网**：OpenClash（集成 Meta / Smart 双内核及 GEO 规则库）${passwall_feature}
- **网络加速**：Turbo ACC 网络加速（MTK 硬件转发 / BPF 加速）
- **存储共享**：OpenList（Alist v3 文件列表）、文件传输管理、DiskMan 磁盘管理
- **穿透远程**：FRP 内网穿透${ddns_go_feature}、TTYD 终端命令行
- **网络工具**：网络唤醒（WoL）、UPnP 端口映射服务
${plugin_section}
${upstream_section}
${workflow_section}

---

### 文件校验 (SHA-256 Checksums)
\`\`\`text
${sha256_content}
\`\`\`

---

### 刷机与使用提醒
${flash_note}
2. **校验文件完整性**：刷机前请比对上方 \`sha256sums\` 校验码，确认文件下载完整无损。
3. **升级建议**：若从旧版或其他固件过渡，首次刷入建议不保留配置；同源同版本小更新可尝试保留配置。
EOF
