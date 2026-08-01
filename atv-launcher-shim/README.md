# Apple TV 桌面跳转器

解决国行 TCL 桌面不显示 Apple TV 图标的问题。

原理：TCL 桌面只显示声明了 `android.intent.category.LAUNCHER` 的应用，而 Apple TV 只有 `LEANBACK_LAUNCHER`。本跳转器是一个带 `LAUNCHER` 类别的小应用，点击后用系统 Intent 打开 Apple TV 主界面。

## 构建

```bash
./build.sh
```

构建需要：
- Java（JDK 8+）
- Android build-tools（aapt2 / d8 / apksigner / zipalign）

如果没有 Android SDK，脚本会自动下载 Google 官方 build-tools 和 platform（约 120MB）。

## 安装

```bash
adb install -r -t -i com.tcl.appmarket2 --user 0 AppleTV_Launcher.apk
```

装完在电视【我的应用】里就能看到 Apple TV 图标。

## 自定义跳转其他应用

修改 `src/com/brady/atvlauncher/MainActivity.java` 里的包名和 Activity 即可：

```java
intent.setComponent(new ComponentName(
        "目标包名",
        "目标包名/.主Activity"));
```
