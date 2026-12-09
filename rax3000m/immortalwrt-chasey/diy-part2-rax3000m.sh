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
echo '/etc/nikki/run/geoip.metadb' >> package/base-files/files/etc/sysupgrade.conf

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

# 添加核心温度的显示
# sed -i 's|pcdata(boardinfo.system or "?")|luci.sys.exec("uname -m") or "?"|g' feeds/luci/modules/luci-mod-admin-full/luasrc/view/admin_status/index.htm
# sed -i 's/or "1"%>/or "1"%> ( <%=luci.sys.exec("expr `cat \/sys\/class\/thermal\/thermal_zone0\/temp` \/ 1000") or "?"%> \&#8451; ) /g' feeds/luci/modules/luci-mod-admin-full/luasrc/view/admin_status/index.htm

# Modify NTP Server
sed -i "s/0.openwrt.pool.ntp.org/ntp.aliyun.com/g" package/base-files/files/bin/config_generate
sed -i "s/1.openwrt.pool.ntp.org/cn.ntp.org.cn/g" package/base-files/files/bin/config_generate
sed -i "s/2.openwrt.pool.ntp.org/cn.pool.ntp.org/g" package/base-files/files/bin/config_generate

# Fix Rust 1.96.0 host build: enforce the setting after Rust bootstrap config is generated.
# host-build.mk runs Host/Configure before Host/Compile; config.toml does not exist at compile entry.
RUST_MAKEFILE="feeds/packages/lang/rust/Makefile"
if [ ! -f "$RUST_MAKEFILE" ]; then
    echo "ERROR: Rust feed Makefile not found: $RUST_MAKEFILE"
    exit 1
fi

python3 - "$RUST_MAKEFILE" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
text = path.read_text()
marker = "define Host/Compile\n"
sentinel = "# FORCE_DISABLE_CI_LLVM_AFTER_CONFIGURE"
if marker not in text:
    raise SystemExit(f"ERROR: cannot find Host/Compile in {path}")
if sentinel not in text:
    injected = """define Host/Configure
  $(call Host/Configure/Default)
  # FORCE_DISABLE_CI_LLVM_AFTER_CONFIGURE
  @set -eu; \\
  if [ ! -f "$(HOST_BUILD_DIR)/config.toml" ]; then echo "ERROR: Rust bootstrap config was not generated: $(HOST_BUILD_DIR)/config.toml"; exit 1; fi; \\
  if grep -q '^download-ci-llvm[[:space:]]*=' "$(HOST_BUILD_DIR)/config.toml"; then \\
    sed -i 's/^download-ci-llvm[[:space:]]*=.*/download-ci-llvm = false/' "$(HOST_BUILD_DIR)/config.toml"; \\
  elif grep -q '^\\[llvm\\]' "$(HOST_BUILD_DIR)/config.toml"; then \\
    sed -i '/^\\[llvm\\]/a download-ci-llvm = false' "$(HOST_BUILD_DIR)/config.toml"; \\
  else printf '\\n[llvm]\\ndownload-ci-llvm = false\\n' >> "$(HOST_BUILD_DIR)/config.toml"; fi; \\
  grep -A2 '^\\[llvm\\]' "$(HOST_BUILD_DIR)/config.toml"
endef

"""
    text = text.replace(marker, injected + marker, 1)
    path.write_text(text)
PY

echo "Rust Host/Configure will enforce download-ci-llvm=false after config.toml generation."
