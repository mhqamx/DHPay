#!/bin/bash
# GitHub 版从微信官方获取 SDK，并校验版本。离线交付包已包含全部文件。
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl --fail --location --retry 2 https://dldir1.qq.com/WechatWebDev/opensdk/XCFramework/OpenSDK2.0.5.zip -o "$tmp/wechat.zip"
echo "00e7c16d76de05cae3f96fd051b928147a17e2047169a5a6e10631a293f0dd14  $tmp/wechat.zip" | shasum -a 256 -c -
unzip -q "$tmp/wechat.zip" 'WechatOpenSDK.xcframework/*' -d "$tmp"
mkdir -p Frameworks
for item in ../../DHPaySDK.xcframework ../../Vendor/AlipaySDK.xcframework ../../Resources/AlipaySDK.bundle "$tmp/WechatOpenSDK.xcframework"; do
    ditto "$item" "Frameworks/$(basename "$item")"
done
