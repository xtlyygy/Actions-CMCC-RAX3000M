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

set -e

# Modify default LAN IP.
sed -i 's/192.168.1.1/192.168.10.1/g' package/base-files/files/bin/config_generate

# Increase connection tracking limit.
sed -i '/customized in this file/a net.netfilter.nf_conntrack_max=65535' package/base-files/files/etc/sysctl.conf

# Install host-side dependency used by the existing workflow.
sudo apt install -y libfuse-dev

# Refresh OpenClash.
rm -rf feeds/luci/applications/luci-app-openclash
git clone https://github.com/vernesong/OpenClash.git --depth=1 feeds/luci/applications/luci-app-openclash

# Work around Perl 5.40 rsync packaging encountering optional missing test directories.
# The rsync commands used by InstallBaseTests are defined in perlmod.mk, not perlbase.mk.
PERLMOD_MK="feeds/packages/lang/perl/perlmod.mk"
if [ -f "$PERLMOD_MK" ]; then
    sed -i 's/rsync --relative/rsync --ignore-missing-args --relative/g' "$PERLMOD_MK"
    RSYNC_PATCH_COUNT=$(grep -c -- 'rsync --ignore-missing-args --relative' "$PERLMOD_MK" || true)
    [ "$RSYNC_PATCH_COUNT" -ge 2 ] || { echo "ERROR: Perl rsync workaround incomplete (expected 2 commands, found $RSYNC_PATCH_COUNT)"; exit 1; }
else
    echo "ERROR: Perl module recipe not found at $PERLMOD_MK"
    exit 1
fi

# Install and verify iStore from its dedicated feed.
./scripts/feeds install -d y -p istore luci-app-store
[ -f package/feeds/istore/luci-app-store/Makefile ] || { echo "ERROR: iStore LuCI package was not installed from the istore feed"; exit 1; }

# Install the paired official QuickStart backend and LuCI frontend.
./scripts/feeds install -d y -p nas quickstart
./scripts/feeds install -d y -p nas_luci luci-app-quickstart
[ -f package/feeds/nas/quickstart/Makefile ] || { echo "ERROR: QuickStart backend package missing"; exit 1; }
[ -f package/feeds/nas_luci/luci-app-quickstart/Makefile ] || { echo "ERROR: QuickStart LuCI package missing"; exit 1; }
# Re-assert the selected QuickStart packages after feed installation. Some feed-install
# paths can rewrite package selections in .config; keep the backend and LuCI frontend paired.
sed -i '/^CONFIG_PACKAGE_quickstart=/d; /^CONFIG_PACKAGE_luci-app-quickstart=/d' .config
printf '%s\\n' 'CONFIG_PACKAGE_quickstart=y' 'CONFIG_PACKAGE_luci-app-quickstart=y' >> .config
grep -q '^CONFIG_PACKAGE_quickstart=y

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
 .config || { echo "ERROR: quickstart is not enabled in .config"; exit 1; }
grep -q '^CONFIG_PACKAGE_luci-app-quickstart=y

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
 .config || { echo "ERROR: luci-app-quickstart is not enabled in .config"; exit 1; }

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
