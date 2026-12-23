#!/bin/bash
#
# Adapted from the 2026-12-10 fix-istore-cifs-timecontrol DIY part 2.
# Keeps useful legacy build adjustments while applying the current master
# router defaults and package fixes. No Nikki, OpenVPN, or legacy LAN IP.
set -euo pipefail

# Keep the current router LAN address; never inherit the old 192.168.2.1.
sed -i 's/192.168.1.1/192.168.10.1/g' package/base-files/files/bin/config_generate

# Preserve the legacy conntrack tuning.
sed -i '/customized in this file/a net.netfilter.nf_conntrack_max=65535' package/base-files/files/etc/sysctl.conf

# Host dependency required by iStore-related packaging.
sudo apt-get update
sudo apt-get install -y libfuse-dev

# Refresh OpenClash as in the legacy build.
rm -rf feeds/luci/applications/luci-app-openclash
git clone https://github.com/vernesong/OpenClash.git --depth=1 feeds/luci/applications/luci-app-openclash

# Perl 5.40 rsync workaround from current master.
PERLMOD_MK="feeds/packages/lang/perl/perlmod.mk"
if [ -f "$PERLMOD_MK" ]; then
    sed -i 's/rsync --relative/rsync --ignore-missing-args --relative/g' "$PERLMOD_MK"
    count=$(grep -c -- 'rsync --ignore-missing-args --relative' "$PERLMOD_MK" || true)
    [ "$count" -ge 2 ] || { echo "ERROR: Perl rsync workaround incomplete (found $count)"; exit 1; }
else
    echo "ERROR: Perl module recipe missing: $PERLMOD_MK"
    exit 1
fi

# Perl 5.40 core package ownership workaround from current master.
PERL_TEST_HARNESS_MK="feeds/packages/lang/perl/perl-test-harness/Makefile"
if [ -f "$PERL_TEST_HARNESS_MK" ]; then
    grep -q '^  DEPENDS:=perl ' "$PERL_TEST_HARNESS_MK" || { echo "ERROR: Unexpected perl-test-harness dependencies"; exit 1; }
    grep -Fq '$(1),App auto/Test TAP Test' "$PERL_TEST_HARNESS_MK" || { echo "ERROR: Unexpected perl-test-harness install list"; exit 1; }
    sed -i 's|^  DEPENDS:=perl |  DEPENDS:=perl +perlbase-app +perlbase-test |' "$PERL_TEST_HARNESS_MK"
    sed -i 's|$(1),App auto/Test TAP Test|$(1),auto/Test|' "$PERL_TEST_HARNESS_MK"
    grep -q '^  DEPENDS:=perl +perlbase-app +perlbase-test ' "$PERL_TEST_HARNESS_MK" || { echo "ERROR: perl-test-harness dependency patch failed"; exit 1; }
    grep -Fq '$(1),auto/Test' "$PERL_TEST_HARNESS_MK" || { echo "ERROR: perl-test-harness install patch failed"; exit 1; }
    ! grep -Fq '$(1),App auto/Test TAP Test' "$PERL_TEST_HARNESS_MK" || { echo "ERROR: Duplicate Perl core modules remain"; exit 1; }
else
    echo "ERROR: perl-test-harness recipe missing: $PERL_TEST_HARNESS_MK"
    exit 1
fi

# Install and verify iStore software center.
./scripts/feeds install -d y -p istore luci-app-store
test -f package/feeds/istore/luci-app-store/Makefile || { echo "ERROR: iStore Makefile missing"; exit 1; }

# Install QuickStart backend and LuCI frontend; the frontend depends on iStore.
./scripts/feeds install -d y -p nas quickstart
./scripts/feeds install -d y -p nas_luci luci-app-quickstart
test -f package/feeds/nas/quickstart/Makefile || { echo "ERROR: QuickStart backend missing"; exit 1; }
test -f package/feeds/nas_luci/luci-app-quickstart/Makefile || { echo "ERROR: QuickStart LuCI frontend missing"; exit 1; }

# Explicitly preserve selected packages in the imported current configuration.
for package in quickstart luci-app-quickstart luci-app-store; do
    sed -i "/^CONFIG_PACKAGE_${package}=/d" .config
    echo "CONFIG_PACKAGE_${package}=y" >> .config
done

# Install and verify TimeControl.
./scripts/feeds install -d y -p timecontrol luci-app-timecontrol
test -f package/feeds/timecontrol/luci-app-timecontrol/Makefile || { echo "ERROR: TimeControl Makefile missing"; exit 1; }
grep -q '^CONFIG_PACKAGE_luci-app-timecontrol=y$' .config || { echo "ERROR: TimeControl is not enabled"; exit 1; }

# Install and verify CUPSD and CUPS.
./scripts/feeds install -d y -p cupsd luci-app-cupsd cups
test -f package/feeds/cupsd/luci-app-cupsd/Makefile || { echo "ERROR: CUPSD Makefile missing"; exit 1; }

# Keep the legacy NTP server adjustments.
sed -i "s/0.openwrt.pool.ntp.org/ntp.aliyun.com/g" package/base-files/files/bin/config_generate
sed -i "s/1.openwrt.pool.ntp.org/cn.ntp.org.cn/g" package/base-files/files/bin/config_generate
sed -i "s/2.openwrt.pool.ntp.org/cn.pool.ntp.org/g" package/base-files/files/bin/config_generate
