# OpenWrt DIY script part 1
# Nikki feed intentionally disabled.

echo 'src-git cupsd https://github.com/sirpdboy/luci-app-cupsd.git;main' >> feeds.conf.default
echo 'src-git timecontrol https://github.com/gaobin89/luci-app-timecontrol;js' >> feeds.conf.default

# Add the official QuickStart backend and LuCI feeds.
echo 'src-git nas https://github.com/linkease/nas-packages.git;master' >> feeds.conf.default
echo 'src-git nas_luci https://github.com/linkease/nas-packages-luci.git;main' >> feeds.conf.default

# iStore software center is a required dependency of the official QuickStart LuCI dashboard.
echo 'src-git istore https://github.com/linkease/istore;main' >> feeds.conf.default
