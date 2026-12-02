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

# 确定源码 Commit
commit_hash="${OWRT_COMMIT:-$(git rev-parse HEAD 2>/dev/null || echo 'unknown')}"
commit_short="${commit_hash:0:8}"

# 获取上游源码最近提交日志 (最多10条)
upstream_commits=$(git log -10 --pretty=format:"- %s ([%h](${repo_clean_url}/commit/%H))" 2>/dev/null || echo "- 暂无可用提交日志")

# 获取本仓库工作流与配置最近提交 (最多5条)
server_url="${GITHUB_SERVER_URL:-https://github.com}"
repo_path="${GITHUB_REPOSITORY:-}"
if [[ -n "${GITHUB_WORKSPACE:-}" && -d "${GITHUB_WORKSPACE}/.git" ]]; then
  if [[ -n "$repo_path" ]]; then
    workflow_commits=$(git -C "$GITHUB_WORKSPACE" log -5 --pretty=format:"- %s ([%h](${server_url}/${repo_path}/commit/%H))" 2>/dev/null || echo "- 暂无记录")
  else
    workflow_commits=$(git -C "$GITHUB_WORKSPACE" log -5 --pretty=format:"- %s (%h)" 2>/dev/null || echo "- 暂无记录")
  fi
else
  workflow_commits="- 暂无记录"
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

cat <<EOF > release.md
### 固件信息

| 属性 | 参数 |
| :--- | :--- |
| **设备型号** | ${device_desc} |
| **源码仓库** | [${repo_name}](${repo_clean_url}) (${branch_name}) |
| **源码提交** | [\`${commit_short}\`](${repo_clean_url}/commit/${commit_hash}) |
| **后台地址** | \`${ip_addr}\` |
| **默认主机名** | \`${device_name}\` |
| **默认密码** | 无密码（若提示密码请输入 \`${default_pw}\`） |
| **编译时间** | ${build_date_formatted} |

---

### 内置主要功能
- **科学上网**：OpenClash（集成 Meta / Smart 双内核及 GEO 规则库）、PassWall
- **网络加速**：Turbo ACC 网络加速（MTK 硬件转发 / BPF 加速）
- **存储共享**：OpenList（Alist v3 文件列表）、文件传输管理、DiskMan 磁盘管理
- **穿透远程**：FRP 内网穿透、DDNS-Go 动态域名解析、TTYD 终端命令行
- **网络工具**：网络唤醒（WoL）、UPnP 端口映射服务

---

### 上游源码更新日志 (Recent Commits)
${upstream_commits}

---

### 本仓库配置与脚本变动
${workflow_commits}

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
