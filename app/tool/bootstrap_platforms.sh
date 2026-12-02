#!/usr/bin/env bash
# 生成 android / windows 平台脚手架并打上本项目需要的补丁。
# 用法：在有 Flutter SDK 的机器上，进入 app/ 目录执行
#   bash tool/bootstrap_platforms.sh
# 说明：本仓库只提交 Dart 代码与配置，平台目录由 Flutter 自己生成，避免版本漂移。
set -euo pipefail

cd "$(dirname "$0")/.."
APP_NAME="py14"
ORG="com.py14"

if ! command -v flutter >/dev/null 2>&1; then
  echo "找不到 flutter，请先安装 Flutter 3.35.x 并加入 PATH" >&2
  exit 1
fi

echo "== 1/4 在临时目录生成平台脚手架（绝不覆盖 lib/ 与 pubspec.yaml） =="
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
flutter create --platforms=android,windows --org "$ORG" --project-name "$APP_NAME" "$TMP/$APP_NAME" >/dev/null
for d in android windows; do
  rm -rf "./$d"
  cp -R "$TMP/$APP_NAME/$d" "./$d"
done
[ -f "$TMP/$APP_NAME/.metadata" ] && cp "$TMP/$APP_NAME/.metadata" ./.metadata
echo "  android/ windows/ 已生成（lib/、pubspec.yaml 保持原样）"

echo "== 2/4 补丁：AndroidManifest（网络、通知、震动） =="
python3 - <<'PY'
import re, pathlib
p = pathlib.Path("android/app/src/main/AndroidManifest.xml")
s = p.read_text(encoding="utf-8")
perms = [
    '<uses-permission android:name="android.permission.INTERNET"/>',
    '<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>',
    '<uses-permission android:name="android.permission.VIBRATE"/>',
    '<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>',
]
block = "\n".join(perms)
if "POST_NOTIFICATIONS" not in s:
    s = s.replace("<manifest", "<manifest", 1)
    s = re.sub(r"(<manifest[^>]*>\s*)", r"\1\n    " + block.replace("\n", "\n    ") + "\n", s, count=1)
if 'usesCleartextTraffic' not in s:
    s = s.replace("<application", '<application android:usesCleartextTraffic="true"', 1)
if 'android:label="py14"' in s:
    s = s.replace('android:label="py14"', 'android:label="Python 两周打卡"', 1)
p.write_text(s, encoding="utf-8")
print("  AndroidManifest.xml ok")
PY

echo "== 3/4 补丁：Gradle（minSdk 23 + core library desugaring，flutter_local_notifications 必需） =="
python3 - <<'PY'
import pathlib, re

def patch_gradle_kts(p: pathlib.Path):
    s = p.read_text(encoding="utf-8")
    if "isCoreLibraryDesugaringEnabled" not in s:
        s = s.replace("compileOptions {", "compileOptions {\n        isCoreLibraryDesugaringEnabled = true", 1)
    # minSdk
    s = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 23", s)
    s = re.sub(r"minSdkVersion\s+flutter\.minSdkVersion", "minSdkVersion 23", s)
    if "desugar_jdk_libs" not in s:
        if re.search(r"^dependencies\s*\{", s, re.M):
            s = re.sub(r"^dependencies\s*\{", "dependencies {\n    coreLibraryDesugaring(\"com.android.tools:desugar_jdk_libs:2.1.4\")", s, count=1, flags=re.M)
        else:
            s += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
    p.write_text(s, encoding="utf-8")
    print("  patched", p)

# 用仓库里的固定 keystore 签名，保证每次 CI 出的 APK 能覆盖安装
import shutil
sign_dir = pathlib.Path("signing")
ks = sign_dir / "py14.jks"
props = pathlib.Path("android/key.properties")
if ks.exists():
    shutil.copy(ks, pathlib.Path("android/app/py14.jks"))
    props.write_text(
        "storePassword=py14sign2026\n"
        "keyPassword=py14sign2026\n"
        "keyAlias=py14\n"
        "storeFile=py14.jks\n",
        encoding="utf-8",
    )
    print("  signing config: android/app/py14.jks")

def add_release_signing(path: pathlib.Path) -> None:
    s = path.read_text(encoding="utf-8")
    if 'create("release")' in s or "signingConfigs {" in s:
        return
    if path.suffix == ".kts":
        s = s.replace(
            "    buildTypes {",
            '''    signingConfigs {
        create("release") {
            storeFile = file("py14.jks")
            storePassword = "py14sign2026"
            keyAlias = "py14"
            keyPassword = "py14sign2026"
        }
    }
    buildTypes {''',
            1,
        )
        s = s.replace("            signingConfig = signingConfigs.getByName(\"debug\")",
                      "            signingConfig = signingConfigs.getByName(\"release\")")
    path.write_text(s, encoding="utf-8")
    print("  patched signing:", path)

for candidate in ("android/app/build.gradle.kts", "android/app/build.gradle"):
    if pathlib.Path(candidate).exists():
        add_release_signing(pathlib.Path(candidate))
        break

kts = pathlib.Path("android/app/build.gradle.kts")
groovy = pathlib.Path("android/app/build.gradle")
if kts.exists():
    patch_gradle_kts(kts)
elif groovy.exists():
    patch_gradle_kts(groovy)
else:
    raise SystemExit("找不到 android/app/build.gradle(.kts)")
PY

echo "== 4/4 补丁：Windows 窗口尺寸与标题 =="
python3 - <<'PY'
import pathlib, re
p = pathlib.Path("windows/runner/main.cpp")
if p.exists():
    s = p.read_text(encoding="utf-8")
    s = re.sub(r"Win32Window::Size size\([^)]*\)", "Win32Window::Size size(980, 720)", s, count=1)
    s = re.sub(r'window\.Create\(L"[^"]*"', 'window.Create(L"Python 两周学习打卡"', s, count=1)
    p.write_text(s, encoding="utf-8")
    print("  windows/runner/main.cpp ok")
PY

echo
echo "完成。接下来："
echo "  flutter pub get"
echo "  flutter run --dart-define=API_BASE_URL=http://<电脑IP>:8014     # 真机"
echo "  flutter build apk --release --dart-define=API_BASE_URL=http://<服务器IP>:8014"
echo "  flutter build windows --release --dart-define=API_BASE_URL=http://127.0.0.1:8014"
