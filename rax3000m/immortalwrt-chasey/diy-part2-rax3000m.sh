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

set -euo pipefail

# Explicitly exclude packages the device owner does not want in this firmware.
# Keep this list in sync with the post-defconfig guard in the workflow.
REMOVE_PACKAGES=(
    docker docker-cli dockerd docker-compose dockermanager luci-app-dockermanager
    baidudrive luci-app-baidudrive
    ddnsto luci-app-ddnsto
    floatip luci-app-floatip
    linkease linkease-app-entry linkease-common-bin linkease-runtime-transition
    linkeasefull linkeasefull-web luci-app-linkease luci-app-linkeasefull
    luci-app-linkeasefull-embed luci-lib-linkeaseauth luci-lib-linkeasefile
    istoreenhance luci-app-istoreenhance
    librespeed-cli librespeed-cli-rust librespeed-common luci-app-librespeed
    lxc lxc-attach lxc-auto lxc-autostart lxc-cgroup lxc-checkconfig lxc-common lxc-config lxc-configs lxc-console lxc-copy lxc-create lxc-destroy lxc-device lxc-execute lxc-freeze lxc-hooks lxc-info lxc-init lxc-ls lxc-monitor lxc-monitord lxc-snapshot lxc-start lxc-stop lxc-templates lxc-top lxc-unfreeze lxc-unprivileged lxc-unshare lxc-user-nic lxc-usernsexec lxc-wait liblxc luci-app-lxc luci-i18n-lxc-zh-cn rpcd-mod-lxc
    nikki luci-app-nikki smartdns luci-app-smartdns pbr luci-app-pbr homeproxy luci-app-homeproxy
    vnstat2 luci-app-vnstat2 banip luci-app-banip watchcat luci-app-watchcat openappfilter luci-app-openappfilter
    lucky luci-app-lucky openvpn openvpn-openssl openvpn-mbedtls luci-app-openvpn nlbwmon luci-app-nlbwmon
)
for pkg in "${REMOVE_PACKAGES[@]}"; do
    sed -i "/^CONFIG_PACKAGE_${pkg}=/d; /^# CONFIG_PACKAGE_${pkg} is not set$/d" .config
    echo "# CONFIG_PACKAGE_${pkg} is not set" >> .config
done
echo "===== Explicitly disabled unwanted packages ====="
printf '%s\\n' "${REMOVE_PACKAGES[@]}"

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

# Perl 5.40 core packages already provide App/*, TAP/* and Test/Harness.pm.
# Keep only auto/Test from perl-test-harness to avoid duplicate ownership.
PERL_TEST_HARNESS_MK="feeds/packages/lang/perl/perl-test-harness/Makefile"
if [ -f "$PERL_TEST_HARNESS_MK" ]; then
    grep -q '^  DEPENDS:=perl ' "$PERL_TEST_HARNESS_MK" || { echo "ERROR: Unexpected perl-test-harness dependencies; refusing an unsafe patch"; exit 1; }
    grep -Fq '$(1),App auto/Test TAP Test' "$PERL_TEST_HARNESS_MK" || { echo "ERROR: Unexpected perl-test-harness install list; refusing an unsafe patch"; exit 1; }
    sed -i 's|^  DEPENDS:=perl |  DEPENDS:=perl +perlbase-app +perlbase-test |' "$PERL_TEST_HARNESS_MK"
    sed -i 's|$(1),App auto/Test TAP Test|$(1),auto/Test|' "$PERL_TEST_HARNESS_MK"
    grep -q '^  DEPENDS:=perl +perlbase-app +perlbase-test ' "$PERL_TEST_HARNESS_MK" || { echo "ERROR: perl-test-harness dependency patch failed"; exit 1; }
    grep -Fq '$(1),auto/Test' "$PERL_TEST_HARNESS_MK" || { echo "ERROR: perl-test-harness install patch failed"; exit 1; }
    ! grep -Fq '$(1),App auto/Test TAP Test' "$PERL_TEST_HARNESS_MK" || { echo "ERROR: Duplicate core modules remain in perl-test-harness"; exit 1; }
else
    echo "ERROR: perl-test-harness recipe not found at $PERL_TEST_HARNESS_MK"
    exit 1
fi

# Install the owner-selected AdGuard Home LuCI package as a local replacement
# inside the official LuCI feed. The upstream repository is a single package tree,
# not a feed containing package subdirectories; registering it as its own feed breaks indexing.
rm -f package/feeds/luci/luci-app-adguardhome
rm -rf feeds/luci/applications/luci-app-adguardhome
git clone --depth 1 https://github.com/MinimaxFlora/luci-app-adguardhome.git feeds/luci/applications/luci-app-adguardhome
./scripts/feeds install -f -d y -p luci luci-app-adguardhome
[ -f package/feeds/luci/luci-app-adguardhome/Makefile ] || { echo "ERROR: MinimaxFlora AdGuard Home LuCI package missing"; exit 1; }
for pkg in luci-app-adguardhome luci-i18n-adguardhome-zh-cn; do
    sed -i "/^CONFIG_PACKAGE_${pkg}=/d; /^# CONFIG_PACKAGE_${pkg} is not set$/d" .config
    echo "CONFIG_PACKAGE_${pkg}=y" >> .config
done

# Integrate the official iStore feed. iStore 0.2.x supports the APK package manager
# used by ImmortalWrt 25.12; install dependencies recursively and keep the LuCI compatibility layer.
./scripts/feeds install -d y -p istore luci-app-store
./scripts/feeds install -d y -p luci luci-compat
for pkg in luci-app-store luci-lib-taskd luci-lib-xterm taskd luci-compat; do
    if [ "$pkg" = "luci-compat" ]; then
        pkg_dir="package/feeds/luci/luci-compat"
    else
        pkg_dir="package/feeds/istore/$pkg"
    fi
    [ -f "$pkg_dir/Makefile" ] || {
        echo "ERROR: Required iStore package/dependency is missing: $pkg"; exit 1;
    }
    sed -i "/^CONFIG_PACKAGE_${pkg}=/d; /^# CONFIG_PACKAGE_${pkg} is not set$/d" .config
    echo "CONFIG_PACKAGE_${pkg}=y" >> .config
done

# Add the iStoreOS QuickStart dashboard and its backend from the NAS feeds.
# Dependency selection is recursive; post-defconfig checks stop the build early if any are unavailable.
./scripts/feeds install -d y -p nas quickstart
./scripts/feeds install -d y -p nas_luci luci-app-quickstart
for pkg in quickstart luci-app-quickstart; do
    if [ "$pkg" = "quickstart" ]; then
        pkg_dir="package/feeds/nas/quickstart"
    else
        pkg_dir="package/feeds/nas_luci/luci-app-quickstart"
    fi
    [ -f "$pkg_dir/Makefile" ] || {
        echo "ERROR: Required QuickStart dashboard package is missing: $pkg"; exit 1;
    }
    sed -i "/^CONFIG_PACKAGE_${pkg}=/d; /^# CONFIG_PACKAGE_${pkg} is not set$/d" .config
    echo "CONFIG_PACKAGE_${pkg}=y" >> .config
done

# GNU tar is provided by the packages feed (not by the base BusyBox package).
# Its optional XZ feature requires xz-utils; keep the lean tar build without that
# optional feature so Kconfig does not discard GNU tar when xz-utils is absent.
./scripts/feeds install -d y -p packages tar
[ -f package/feeds/packages/tar/Makefile ] || { echo "ERROR: GNU tar package missing from the packages feed"; exit 1; }
sed -i '/^CONFIG_PACKAGE_TAR_XZ=/d; /^# CONFIG_PACKAGE_TAR_XZ is not set$/d' .config
echo '# CONFIG_PACKAGE_TAR_XZ is not set' >> .config

for pkg in curl tar libuci-lua mount-utils; do
    sed -i "/^CONFIG_PACKAGE_${pkg}=/d; /^# CONFIG_PACKAGE_${pkg} is not set$/d" .config
    echo "CONFIG_PACKAGE_${pkg}=y" >> .config
done

# Install and verify JavaScript Time Control.
./scripts/feeds install -d y -p timecontrol luci-app-timecontrol
[ -f package/feeds/timecontrol/luci-app-timecontrol/Makefile ] || { echo "ERROR: luci-app-timecontrol was not installed from the timecontrol feed"; exit 1; }
sed -i '/^CONFIG_PACKAGE_luci-app-timecontrol=/d' .config
echo 'CONFIG_PACKAGE_luci-app-timecontrol=y' >> .config
grep -q '^CONFIG_PACKAGE_luci-app-timecontrol=y$' .config || { echo "ERROR: luci-app-timecontrol is not enabled in .config"; exit 1; }

# Install and verify CUPSD.
./scripts/feeds install -d y -p cupsd luci-app-cupsd cups
[ -f package/feeds/cupsd/luci-app-cupsd/Makefile ] || { echo "ERROR: luci-app-cupsd was not installed from the cupsd feed"; exit 1; }
sed -i '/^CONFIG_PACKAGE_luci-app-cupsd=/d' .config
echo 'CONFIG_PACKAGE_luci-app-cupsd=y' >> .config

# Include the Simplified Chinese CUPS web templates and select zh_CN.
# Templates are UI assets only; no listener, DNS, firewall or network setting is changed.
CUPS_SRC="/tmp/cups-zh-cn-src"
rm -rf "$CUPS_SRC"
git clone --depth 1 --filter=blob:none --sparse https://github.com/OpenPrinting/cups.git "$CUPS_SRC"
git -C "$CUPS_SRC" sparse-checkout set templates/zh_CN
mkdir -p files/usr/share/cups/templates
cp -a "$CUPS_SRC/templates/zh_CN" files/usr/share/cups/templates/
rm -rf "$CUPS_SRC"
mkdir -p files/etc/uci-defaults
cat > files/etc/uci-defaults/99-cups-zh-cn <<'EOF'
#!/bin/sh
CONF=/etc/cups/cupsd.conf
if [ -f "$CONF" ] && ! grep -q '^[[:space:]]*DefaultLanguage[[:space:]]' "$CONF"; then
    echo 'DefaultLanguage zh_CN' >> "$CONF"
fi
exit 0
EOF
chmod 755 files/etc/uci-defaults/99-cups-zh-cn

# The LuCI controller hides its menu when /etc/config/cupsd is absent.
# Ship a minimal UCI config so the CUPS page is visible after first boot.
mkdir -p files/etc/config
cat > files/etc/config/cupsd <<'EOF'
config cupsd 'cupsd'
    option enabled '1'
    option port '631'
EOF

# Keep UniShare and its backend, as explicitly requested.
./scripts/feeds install -d y -p nas unishare
./scripts/feeds install -d y -p nas_luci luci-app-unishare
[ -f package/feeds/nas/unishare/Makefile ] || { echo "ERROR: UniShare backend package missing"; exit 1; }
[ -f package/feeds/nas_luci/luci-app-unishare/Makefile ] || { echo "ERROR: UniShare LuCI package missing"; exit 1; }
for pkg in unishare luci-app-unishare; do
    sed -i "/^CONFIG_PACKAGE_${pkg}=/d; /^# CONFIG_PACKAGE_${pkg} is not set$/d" .config
    echo "CONFIG_PACKAGE_${pkg}=y" >> .config
done

# Modify NTP servers.
sed -i "s/0.openwrt.pool.ntp.org/ntp.aliyun.com/g" package/base-files/files/bin/config_generate
sed -i "s/1.openwrt.pool.ntp.org/cn.ntp.org.cn/g" package/base-files/files/bin/config_generate
sed -i "s/2.openwrt.pool.ntp.org/cn.pool.ntp.org/g" package/base-files/files/bin/config_generate
