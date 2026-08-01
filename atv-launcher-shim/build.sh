#!/usr/bin/env bash
# 构建 Apple TV 桌面跳转器 APK
# 依赖: Java、Android build-tools（无 SDK 时自动下载 Google 官方工具）
set -e

DIR="$(cd "$(dirname "$0")" && pwd)"
TOOLS="$DIR/.tools"
mkdir -p "$TOOLS"

# 定位 aapt2/d8/apksigner/zipalign
BT=""
for cand in \
  "$ANDROID_HOME/build-tools/34.0.0" \
  "$HOME/Library/Android/sdk/build-tools/34.0.0" \
  "$TOOLS/android-14"; do
  if [ -x "$cand/aapt2" ]; then BT="$cand"; break; fi
done

if [ -z "$BT" ]; then
  echo "未找到 build-tools，自动下载 Google 官方 build-tools r34..."
  curl -L --retry 5 --retry-all-errors -o "$TOOLS/bt.zip" \
    "https://dl.google.com/android/repository/build-tools_r34-macosx.zip"
  unzip -q -o "$TOOLS/bt.zip" -d "$TOOLS"
  BT=$(find "$TOOLS" -maxdepth 2 -name aapt2 -exec dirname {} \; | head -1)
fi

# 定位 android.jar
AJ=""
for cand in \
  "$ANDROID_HOME/platforms/android-34/android.jar" \
  "$HOME/Library/Android/sdk/platforms/android-34/android.jar" \
  "$TOOLS/android-34-ext12/android.jar"; do
  if [ -f "$cand" ]; then AJ="$cand"; break; fi
done

if [ -z "$AJ" ]; then
  echo "未找到 android.jar，自动下载 platform-34..."
  curl -L --retry 5 --retry-all-errors -o "$TOOLS/p34.zip" \
    "https://dl.google.com/android/repository/platform-34-ext12_r01.zip"
  unzip -q -o "$TOOLS/p34.zip" -d "$TOOLS"
  AJ=$(find "$TOOLS" -maxdepth 2 -name android.jar | head -1)
fi

echo "使用 build-tools: $BT"
echo "使用 android.jar: $AJ"

cd "$DIR"
mkdir -p res/mipmap classes dexout

# 图标：默认用仓库自带的 Apple TV 图标，如不存在则生成占位图
if [ ! -f res/mipmap/ic_launcher.png ]; then
  python3 - <<'EOF'
from PIL import Image
img = Image.new('RGB', (192, 192), (0, 0, 0))
img.save('res/mipmap/ic_launcher.png')
EOF
fi

"$BT/aapt2" compile --dir res -o res.zip
"$BT/aapt2" link -o base.apk -I "$AJ" --manifest AndroidManifest.xml -R res.zip
javac --release 8 -classpath "$AJ" -d classes src/com/brady/atvlauncher/MainActivity.java
"$BT/d8" --lib "$AJ" --release --output dexout classes/com/brady/atvlauncher/MainActivity.class
(cd dexout && zip -ujq ../base.apk classes.dex)
"$BT/zipalign" -f 4 base.apk aligned.apk

# 生成调试签名（仅用于本地安装）
if [ ! -f debug.keystore ]; then
  keytool -genkeypair -keystore debug.keystore -alias atv -keyalg RSA \
    -keysize 2048 -validity 10000 -storepass android -dname "CN=atv" -keypass android
fi

"$BT/apksigner" sign --ks debug.keystore --ks-pass pass:android \
  --key-pass pass:android --out AppleTV_Launcher.apk aligned.apk
"$BT/apksigner" verify AppleTV_Launcher.apk

echo "构建完成: $DIR/AppleTV_Launcher.apk"
