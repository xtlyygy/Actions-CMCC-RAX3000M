# OpenWrt DIY script part 1
# Nikki feed intentionally disabled.

# Add iStore feed
echo 'src-git istore https://github.com/linkease/istore;main' >> feeds.conf.default
echo 'src-git cupsd https://github.com/sirpdboy/luci-app-cupsd.git;main' >> feeds.conf.default
echo 'src-git timecontrol https://github.com/gaobin89/luci-app-timecontrol;js' >> feeds.conf.default
