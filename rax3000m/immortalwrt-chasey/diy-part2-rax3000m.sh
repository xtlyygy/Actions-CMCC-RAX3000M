#!/bin/bash
#
# Copyright (c) 2019-2020 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#
# https://github.com/P3TERX/Actions-OpenWrt
# File name: diy-part2.sh
# Description: OpenWrt DIY script part 2 (After Update feeds)
#

# Modify default LAN IP.
sed -i 's/192.168.1.1/192.168.10.1/g' package/base-files/files/bin/config_generate

# Increase connection tracking limit.
sed -i '/customized in this file/a net.netfilter.nf_conntrack_max=65535' package/base-files/files/etc/sysctl.conf

# Install host-side dependency used by the existing workflow.
sudo apt install -y libfuse-dev

# Refresh OpenClash and the repository's existing OpenVPN server package.
rm -rf feeds/luci/applications/luci-app-openclash
git clone https://github.com/vernesong/OpenClash.git --depth=1 feeds/luci/applications/luci-app-openclash
rm -rf feeds/luci/applications/luci-app-openvpn-server
git clone https://github.com/shawnpxtl/luci-app-openvpn-server.git --depth=1 feeds/luci/applications/luci-app-openvpn-server

# Work around Perl 5.40 rsync packaging encountering optional missing test directories.
# Apply the rsync option to Perl's relative-copy commands, then verify the option exists.
PERLBASE_MK="feeds/packages/lang/perl/perlbase.mk"
if [ -f "$PERLBASE_MK" ]; then
    sed -i 's/rsync --relative/rsync --ignore-missing-args --relative/g' "$PERLBASE_MK"
    grep -q -- '--ignore-missing-args' "$PERLBASE_MK" || { echo "ERROR: Perl rsync workaround was not applied"; exit 1; }
else
    echo "ERROR: Perl package recipe not found at $PERLBASE_MK"
    exit 1
fi

# Install and verify iStore from its dedicated feed.
./scripts/feeds install -d y -p istore luci-app-store
[ -f package/feeds/istore/luci-app-store/Makefile ] || { echo "ERROR: iStore LuCI package was not installed from the istore feed"; exit 1; }

# Add HomeProxy from the official ImmortalWrt repository.
if [ -e package/luci-app-homeproxy ]; then
    echo "ERROR: package/luci-app-homeproxy already exists; refusing to overwrite it."
    exit 1
fi
git clone --depth 1 https://github.com/immortalwrt/homeproxy.git package/luci-app-homeproxy
[ -f package/luci-app-homeproxy/Makefile ] || { echo "ERROR: HomeProxy Makefile missing"; exit 1; }

# Install and verify JavaScript Time Control.
./scripts/feeds install -d y -p timecontrol luci-app-timecontrol
[ -f package/feeds/timecontrol/luci-app-timecontrol/Makefile ] || { echo "ERROR: luci-app-timecontrol was not installed from the timecontrol feed"; exit 1; }
grep -q '^CONFIG_PACKAGE_luci-app-timecontrol=y$' .config || { echo "ERROR: luci-app-timecontrol is not enabled in .config"; exit 1; }

# Install and verify CUPSD.
./scripts/feeds install -d y -p cupsd luci-app-cupsd cups
[ -f package/feeds/cupsd/luci-app-cupsd/Makefile ] || { echo "ERROR: luci-app-cupsd was not installed from the cupsd feed"; exit 1; }

# Modify NTP servers.
sed -i "s/0.openwrt.pool.ntp.org/ntp.aliyun.com/g" package/base-files/files/bin/config_generate
sed -i "s/1.openwrt.pool.ntp.org/cn.ntp.org.cn/g" package/base-files/files/bin/config_generate
sed -i "s/2.openwrt.pool.ntp.org/cn.pool.ntp.org/g" package/base-files/files/bin/config_generate
