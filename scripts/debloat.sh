#!/usr/bin/env bash
# 国行 TCL 去广告/精简（全部可逆：pm enable 包名 即可恢复）
# 用法: ./debloat.sh <电视IP>
set -e

TV_IP="$1"
ADB="${ADB:-adb}"
[ -z "$TV_IP" ] && echo "用法: $0 <电视IP>" && exit 1

"$ADB" connect "$TV_IP:5555"

declare -a PKGS=(
  "com.tcl.bootadservice|开机广告"
  "com.tcl.versionUpdateApp|系统升级(防止封堵,慎用)"
  "com.snm.upgrade|系统升级组件"
  "com.tcl.tshop|T惠购"
  "com.tcl.gamecenter|游戏中心"
  "com.tcl.tliveplay|轮播"
  "com.tcl.appreciate.art|艺生活"
  "com.tcl.ffeducation|雷鸟教育"
  "com.tcl.convergehome|TCL智慧家居"
  "com.audiocn.karaoke.micmanager|点歌麦克风"
  "com.tcl.bi|数据统计"
)

for item in "${PKGS[@]}"; do
  pkg="${item%%|*}"
  desc="${item##*|}"
  if "$ADB" shell pm list packages | grep -q "$pkg"; then
    echo "禁用: $desc ($pkg)"
    "$ADB" shell pm disable-user --user 0 "$pkg"
  fi
done

echo "完成。恢复方法: adb shell pm enable 包名"
