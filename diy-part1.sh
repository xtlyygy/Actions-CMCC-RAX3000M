# OpenWrt DIY script part 1
# Nikki feed intentionally disabled.

echo 'src-git cupsd https://github.com/sirpdboy/luci-app-cupsd.git;main' >> feeds.conf.default
echo 'src-git adguardhome https://github.com/MinimaxFlora/luci-app-adguardhome.git;main' >> feeds.conf.default
echo 'src-git timecontrol https://github.com/gaobin89/luci-app-timecontrol;js' >> feeds.conf.default

# Keep the NAS feeds required by UniShare; iStore/QuickStart is intentionally excluded.
echo 'src-git nas https://github.com/linkease/nas-packages.git;master' >> feeds.conf.default
echo 'src-git nas_luci https://github.com/linkease/nas-packages-luci.git;main' >> feeds.conf.default
