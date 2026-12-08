# OpenWrt DIY script part 1
# Nikki feed intentionally disabled.

# Add iStore feed
echo 'src-git istore https://github.com/linkease/istore;main' >> feeds.conf.default

echo 'src-git timecontrol https://github.com/sirpdboy/luci-app-timecontrol;main' >> feeds.conf.default
