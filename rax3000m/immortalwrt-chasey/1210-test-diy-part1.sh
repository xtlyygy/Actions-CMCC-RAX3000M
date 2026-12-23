#!/bin/bash
# Adapted from the 2026-12-10 fix-istore-cifs-timecontrol DIY part 1.
# Feeds required by the current master package configuration.
set -euo pipefail

echo 'src-git istore https://github.com/linkease/istore;main' >> feeds.conf.default
echo 'src-git nas https://github.com/linkease/nas-packages.git;master' >> feeds.conf.default
echo 'src-git nas_luci https://github.com/linkease/nas-packages-luci.git;main' >> feeds.conf.default
echo 'src-git timecontrol https://github.com/gaobin89/luci-app-timecontrol;js' >> feeds.conf.default
echo 'src-git cupsd https://github.com/sirpdboy/luci-app-cupsd.git;main' >> feeds.conf.default
