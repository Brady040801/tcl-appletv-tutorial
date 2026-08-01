#!/usr/bin/env bash
# 国行 TCL 电视一键安装 Apple TV（Android TV 版 XAPK）
# 用法: ./install_appletv.sh <电视IP> <AppleTV_x.x.x_xapk文件路径>
# 示例: ./install_appletv.sh 192.168.31.131 ./AppleTV_16.2.0_AndroidTV.xapk
set -e

TV_IP="$1"
XAPK="$2"
ADB="${ADB:-adb}"

if [ -z "$TV_IP" ] || [ -z "$XAPK" ]; then
  echo "用法: $0 <电视IP> <XAPK文件>"
  exit 1
fi

echo "== 1/6 连接电视 =="
"$ADB" connect "$TV_IP:5555"

echo "== 2/6 关闭 TCL 安装验证 =="
"$ADB" shell settings put global verifier_verify_adb_installs 0
"$ADB" shell settings put global package_verifier_enable 0

echo "== 3/6 解压 XAPK =="
TMPDIR_X=$(mktemp -d)
unzip -q "$XAPK" -d "$TMPDIR_X"
BASE="$TMPDIR_X/com.apple.atve.androidtv.appletv.apk"
if [ -f "$TMPDIR_X/config.armeabi_v7a.apk" ]; then
  ABI="$TMPDIR_X/config.armeabi_v7a.apk"
elif [ -f "$TMPDIR_X/config.arm64_v8a.apk" ]; then
  ABI="$TMPDIR_X/config.arm64_v8a.apk"
else
  ABI=""
fi

echo "== 4/6 临时禁用系统包安装器 =="
"$ADB" shell pm disable-user --user 0 com.android.packageinstaller

echo "== 5/6 安装 =="
if [ -n "$ABI" ]; then
  "$ADB" push "$BASE" /data/local/tmp/atv_base.apk >/dev/null
  "$ADB" push "$ABI" /data/local/tmp/atv_abi.apk >/dev/null
  SID=$("$ADB" shell pm install-create -r -t -i com.tcl.appmarket2 --user 0 | grep -oE '[0-9]+' | tail -1)
  if [ "$(uname)" = "Darwin" ]; then
    SZ1=$(stat -f%z "$BASE"); SZ2=$(stat -f%z "$ABI")
  else
    SZ1=$(stat -c%s "$BASE"); SZ2=$(stat -c%s "$ABI")
  fi
  "$ADB" shell pm install-write -S "$SZ1" "$SID" base.apk /data/local/tmp/atv_base.apk
  "$ADB" shell pm install-write -S "$SZ2" "$SID" config.apk /data/local/tmp/atv_abi.apk
  "$ADB" shell pm install-commit "$SID"
else
  "$ADB" push "$BASE" /data/local/tmp/atv_base.apk >/dev/null
  "$ADB" shell pm install -r -t -i com.tcl.appmarket2 --user 0 /data/local/tmp/atv_base.apk
fi

echo "== 6/6 恢复并启动 =="
"$ADB" shell pm enable com.android.packageinstaller
rm -rf "$TMPDIR_X"
"$ADB" shell am start -n com.apple.atve.androidtv.appletv/.MainActivity
echo "完成！如果电视桌面不显示图标，请安装 atv-launcher-shim 跳转器。"
