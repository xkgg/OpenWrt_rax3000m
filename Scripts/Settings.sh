#!/bin/bash

#删除冲突插件
find ./feeds/luci/ -type d \( -name '*design*' -o -name '*openclash*' \) -prune -exec rm -rf -- {} +
#删除冲突argon插件附属inas

rm -rf package/smpackage/{base-files,dnsmasq,firewall*,fullconenat,libnftnl,nftables,ppp,opkg,ucl,upx,vsftpd-alt,miniupnpd-iptables,wireless-regdb}
# 删除 package/smpackage 中与官方源冲突、存在循环依赖或缺失依赖的软件包
rm -rf package/smpackage/{alist,luci-app-alist,luci-app-openlist,frp}
rm -rf package/smpackage/{UA2F,oaf,open-app-filter,openwrt-minieap,openwrt-natmap,luci-app-natmap,luci-app-ipsec-server,luci-app-nat6-helper,luci-app-torbp,luci-app-socat}
rm -rf package/smpackage/{kaiplus,luci-app-kaiplus,luci-app-bandwidthd,luci-app-dogcom,luci-app-gowebdav,luci-app-nginx-pingos,luci-app-sunpanel,sunpanel,natflow}
# 删除引起 Kconfig 递归依赖 (recursive dependency detected) 的重复与冲突包
rm -rf package/smpackage/{MentoHUST-OpenWrt-ipk,mentohust,luci-app-mentohust}
rm -rf package/smpackage/luci-app-openclash
rm -rf feeds/packages/net/mentohust
rm -rf feeds/luci/applications/luci-app-mentohust
rm -rf feeds/packages/net/{dnsdist,snort3,knot-resolver,openappid}
# 删除官方 feed 中的旧 DDNS-Go 与 Argon，改用 kenzok8/openwrt-packages 直接克隆
rm -rf feeds/packages/net/ddns-go
rm -rf feeds/luci/applications/luci-app-ddns-go
rm -rf feeds/luci/themes/luci-theme-argon
rm -rf feeds/luci/applications/luci-app-argon-config
# Keep mihomo as a single provider to avoid a luci-app-fchomo Kconfig cycle.
if [[ -f package/smpackage/clashoo/Makefile ]]; then
  sed -i -E 's/^([[:space:]]*PROVIDES:=)mihomo([[:space:]]|$)/\1\2/' package/smpackage/clashoo/Makefile
fi
rm -rf feeds/packages/net/frp
# FRP 0.72.1 requires Go 1.26; Alist >= 3.66.0 also needs a newer Go toolchain.
# Replace the complete OpenWrt Go package with the kenzok8/golang 1.26 branch.
rm -rf feeds/packages/lang/golang
git clone --depth=1 --single-branch --branch 1.26 \
  https://github.com/kenzok8/golang.git feeds/packages/lang/golang
test -s feeds/packages/lang/golang/golang/Makefile

# libxcrypt 4.4.36's gen-des-tables trips -Werror=format-nonliteral with
# GCC 13.3's musl fortify headers. libxcrypt is build-only, so hardening is unnecessary.
libxcrypt_makefile=feeds/packages/libs/libxcrypt/Makefile
test -s "$libxcrypt_makefile"
sed -i '/^PKG_BUILD_PARALLEL:=1$/a PKG_FORTIFY_SOURCE:=0' "$libxcrypt_makefile"
grep -qx 'PKG_FORTIFY_SOURCE:=0' "$libxcrypt_makefile"
echo "::notice::修复 libxcrypt 4.4.36 在 GCC 13.3 + musl fortify 头文件下的 -Werror 编译错误"
#修改默认主题
#sed -i "s/luci-theme-bootstrap/luci-theme-$OWRT_THEME/g" $(find ./feeds/luci/collections/ -type f -name "Makefile")
#修改默认IP地址
sed -i "s/192\.168\.[0-9]*\.[0-9]*/$OWRT_IP/g" ./package/base-files/files/bin/config_generate
#修改默认主机名
sed -i "s/hostname='.*'/hostname='$OWRT_NAME'/g" ./package/base-files/files/bin/config_generate
#修改默认wifi名称ssid为 旧版本修改
#修改默认wifi名称ssid为 hanwckf源码修改  ssid="ImmortalWrt-2.4G"
# Preserve upstream SSIDs unless a caller explicitly supplies a custom value.
if [[ -n ${OWRT_wifi_ssid:-} ]]; then
  ssid_escaped=$(printf '%s' "$OWRT_wifi_ssid" | sed 's/[\\&~]/\\&/g')
  for wifi_script in ./package/kernel/mac80211/files/lib/wifi/mac80211.sh ./package/mtk/applications/mtwifi-cfg/files/mtwifi.sh; do
    if [[ -f "$wifi_script" ]]; then
      sed -i -E "s~ssid=('[^']*'|\"[^\"]*\")~ssid=\"$ssid_escaped\"~g" "$wifi_script"
    fi
  done
fi
#修改WIFI地区
#sed -i "s/country='.*'/country='CN'/g" $WIFI_UC
#修改默认时区
sed -i "s/timezone='.*'/timezone='CST-8'/g" ./package/base-files/files/bin/config_generate
sed -i "/timezone='.*'/a\\\t\t\set system.@system[-1].zonename='Asia/Shanghai'" ./package/base-files/files/bin/config_generate

#根据源码来修改
if [[ $OWRT_URL == *"lede"* ]] ; then
  #修改默认时间格式
  sed -i 's/os.date()/os.date("%Y-%m-%d %H:%M:%S %A")/g' $(find ./package/*/autocore/files/ -type f -name "index.htm")
fi


