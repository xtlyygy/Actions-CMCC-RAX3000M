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

# Add backup file and 

# Modify default IP and password
sed -i 's/192.168.1.1/192.168.10.1/g' package/base-files/files/bin/config_generate

# 修改连接数
# sed -i 's/net.netfilter.nf_conntrack_max=.*/net.netfilter.nf_conntrack_max=65535/g' package/kernel/linux/files/sysctl-nf-conntrack.conf
# 修正连接数（by ベ七秒鱼ベ）
sed -i '/customized in this file/a net.netfilter.nf_conntrack_max=65535' package/base-files/files/etc/sysctl.conf

# 删除自带老版本OpenClash
# rm -rf feeds/luci/applications/luci-app-openclash
# themes添加（svn co 命令意思：指定版本如https://github）
# git clone https://github.com/xiaoqingfengATGH/luci-theme-infinityfreedom package/luci-theme-infinityfreedom
# git clone https://github.com/Leo-Jo-My/luci-theme-opentomcat.git package/luci-theme-opentomcat
# git clone https://github.com/openwrt-develop/luci-theme-atmaterial.git package/luci-theme-atmaterial
# git clone https://github.com/jerrykuku/luci-theme-argon.git package/luci-theme-argon

# 添加额外软件包
# git clone https://github.com/sirpdboy/luci-app-netdata.git package/luci-app-netdata
# git clone https://github.com/xiaoxiao29/luci-app-adguardhome.git package/luci-app-adguardhome
sudo apt install -y libfuse-dev
rm -rf feeds/luci/applications/luci-app-openclash
git clone https://github.com/vernesong/OpenClash.git --depth=1 feeds/luci/applications/luci-app-openclash
rm -rf feeds/luci/applications/luci-app-openvpn-server
git clone https://github.com/shawnpxtl/luci-app-openvpn-server.git --depth=1 feeds/luci/applications/luci-app-openvpn-server

# Install and verify iStore from its dedicated feed (added in diy-part1.sh).
./scripts/feeds install -d y -p istore luci-app-store
[ -f package/feeds/istore/luci-app-store/Makefile ] || { echo "ERROR: iStore LuCI package was not installed from the istore feed"; exit 1; }

# Add HomeProxy from the official ImmortalWrt repository.
if [ -e package/luci-app-homeproxy ]; then
    echo "ERROR: package/luci-app-homeproxy already exists; refusing to overwrite it."
    exit 1
fi
git clone --depth 1 https://github.com/immortalwrt/homeproxy.git package/luci-app-homeproxy
[ -f package/luci-app-homeproxy/Makefile ] || { echo "ERROR: HomeProxy Makefile missing"; exit 1; }

# Install and verify CUPSD from sirpdboy's dedicated feed.
./scripts/feeds install -d y -p cupsd luci-app-cupsd cups
[ -f package/feeds/cupsd/luci-app-cupsd/Makefile ] || { echo "ERROR: luci-app-cupsd was not installed from the cupsd feed"; exit 1; }

# 添加核心温度的显示
# sed -i 's|pcdata(boardinfo.system or "?")|luci.sys.exec("uname -m") or "?"|g' feeds/luci/modules/luci-mod-admin-full/luasrc/view/admin_status/index.htm
# sed -i 's/or "1"%>/or "1"%> ( <%=luci.sys.exec("expr `cat \/sys\/class\/thermal\/thermal_zone0\/temp` \/ 1000") or "?"%> \&#8451; ) /g' feeds/luci/modules/luci-mod-admin-full/luasrc/view/admin_status/index.htm

# Modify NTP Server
sed -i "s/0.openwrt.pool.ntp.org/ntp.aliyun.com/g" package/base-files/files/bin/config_generate
sed -i "s/1.openwrt.pool.ntp.org/cn.ntp.org.cn/g" package/base-files/files/bin/config_generate
sed -i "s/2.openwrt.pool.ntp.org/cn.pool.ntp.org/g" package/base-files/files/bin/config_generate
