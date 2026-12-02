# 打包与部署

本文件假设你在一台 **x64 的 Windows / macOS / Linux** 上，且已装 Flutter 3.35.x（含 Dart 3.9）。
客户端仓库里只有 Dart 代码，平台目录由脚本生成并打补丁，避免不同机器的 Flutter 版本互相覆盖。

## 0. 一次性准备

```bash
cd app
bash tool/bootstrap_platforms.sh   # flutter create --platforms=android,windows + 补丁
flutter pub get
flutter doctor                     # Android toolchain / Visual Studio 都要过
```

脚本做的事：

- `flutter create --org com.py14 --project-name py14`
- `AndroidManifest.xml` 加 `INTERNET` / `POST_NOTIFICATIONS` / `VIBRATE` / `RECEIVE_BOOT_COMPLETED`，应用名改中文
- `build.gradle(.kts)`：`minSdk = 23`、`isCoreLibraryDesugaringEnabled = true`、`desugar_jdk_libs:2.1.4`
  （`flutter_local_notifications` 的定时通知必须要 desugaring，不加会在构建期或运行期报错）
- Windows 窗口默认 980×720、标题中文

## 1. Android APK

```bash
flutter build apk --release \
  --dart-define=API_BASE_URL=http://<服务器IP>:8014
# 产物：build/app/outputs/flutter-apk/app-release.apk
```

上架或分渠道时可 `--split-per-abi`，只发 `arm64-v8a` 那份给新手机。

真机注意两点：

1. `API_BASE_URL` 必须是手机能访问到的地址（局域网就用电脑 IP），不能用 `127.0.0.1`。
2. Android 9+ 默认禁止明文 HTTP。内网调试可以在 `AndroidManifest.xml` 的 `<application>` 上加
   `android:usesCleartextTraffic="true"`；正式环境请给后端配 HTTPS（nginx 反代 + 证书），然后改用 `https://`。

签名：`flutter build apk` 默认用 debug 签名。发布版按官方文档生成 keystore，写 `android/key.properties`
并在 `android/app/build.gradle` 的 `signingConfigs` 里引用。

## 1.5 视频深链（B 站 App）

每天任务在 `backend/app/preset.py` 里配置 `episode_url(page)`，形如 `https://www.bilibili.com/video/BV1qW4y1a7fU?p=105`。
App 端 `app/lib/core/video_launcher.dart` 会把它转成 `bilibili://video/BV1qW4y1a7fU?page=105` 拉起哔哩哔哩。

注意：B 站 App 认的参数名是 **`page`**，网页版才是 `p`；写错会停在上次看的集数。

换课程只改 `COURSE_BVID` 和每条的 `video_start_page`，重启后端即可，App 不用重新打包。

## 2. Windows 客户端

> **CI 出包注意**：GitHub 的 `windows-latest` 已切到只带 Visual Studio 2026 的镜像，
> Flutter 3.35 检测不到会退回 VS2019 生成器而报 `could not find any instance of Visual Studio`。
> 工作流里已固定 `runs-on: windows-2022`。

```bash
flutter build windows --release \
  --dart-define=API_BASE_URL=https://py14.example.com
# 产物：build/windows/x64/runner/Release/ 整个目录
```

发布前把 `Release` 目录里的 `py14.exe` + `data/` + `flutter_windows.dll` 等一起发，缺一个都跑不起来。

做成安装包用 Inno Setup（`iscc`），一份最小脚本：

```ini
[Setup]
AppName=Python 两周学习打卡
AppVersion=1.0.0
AppId={{8C1F0C1E-3E4B-4C2B-9C2F-2F0B7B7A1234}
DefaultDirName={autopf}\Py14
DefaultGroupName=Python 两周打卡
OutputBaseFilename=Py14-1.0.0-setup
Compression=lzma2
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayIcon={app}\py14.exe

[Files]
Source: "build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{autoprograms}\Python 两周打卡"; Filename: "{app}\py14.exe"
Name: "{autodesktop}\Python 两周打卡"; Filename: "{app}\py14.exe"

[Run]
Filename: "{app}\py14.exe"; Description: "启动应用"; Flags: nowait postinstall skipifsilent
```

`iscc setup.iss` 得到 `Py14-1.0.0-setup.exe`。用户机器需要 VC++ 运行库（Flutter Windows 桌面依赖），
可在 `[Files]` 里附带 `vc_redist.x64.exe` 并在 `[Run]` 中静默安装。

## 3. 后端上服务器

```bash
# 1) 代码
git clone <repo> /opt/py14 && cd /opt/py14/backend
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
pip install psycopg[binary]          # 已包含在 requirements 里

# 2) 环境变量
cat > .env <<'ENV'
DATABASE_URL=postgresql+psycopg://py14:强密码@127.0.0.1:5432/py14
JWT_SECRET=换成一串 32 位以上随机字符
CORS_ORIGINS=https://py14.example.com
ENV

# 3) 初始化
python3 seed.py        # 只建表和预设任务；--reset 会清空现有数据

# 4) 常驻
uvicorn app.main:app --host 127.0.0.1 --port 8014 --workers 2
```

systemd 单元示例 `/etc/systemd/system/py14.service`：

```ini
[Unit]
Description=Py14 API
After=network.target postgresql.service

[Service]
WorkingDirectory=/opt/py14/backend
EnvironmentFile=/opt/py14/backend/.env
ExecStart=/opt/py14/backend/.venv/bin/uvicorn app.main:app --host 127.0.0.1 --port 8014 --workers 2
Restart=always
User=www-data

[Install]
WantedBy=multi-user.target
```

nginx 反代（顺带解决 HTTPS 与 CORS 同源）：

```nginx
server {
    listen 443 ssl http2;
    server_name py14.example.com;
    ssl_certificate     /etc/letsencrypt/live/py14.example.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/py14.example.com/privkey.pem;

    location /api/ {
        proxy_pass http://127.0.0.1:8014;
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}
```

然后客户端用 `--dart-define=API_BASE_URL=https://py14.example.com` 构建，`/health` 可做探活。

## 4. 验收自检

```bash
cd backend && python3 smoke.py     # 30 条断言：注册/登录/打卡幂等/撤销/总览/统计/笔记/改开始日期/401
```

客户端手点清单：

1. 注册 → 今日显示第 1 天，14 天进度条
2. 打卡（选 60 分钟）→ 按钮变「已完成」，总览第 1 格变绿，统计完成率 +7%
3. 长按按钮撤销 → 三处同时回退
4. 断网刷新 → 顶部出现离线提示，仍能看到缓存；此时打卡 → 提示已排队，联网后自动补交
5. 设置里改开始日期 → 今日天数与总览全变
6. 开提醒 → 到点收到通知；切深色模式 → 全部页面配色跟随

### 改版后的手点清单（2026-12 更新）

- [ ] 今日：计时器点「开始」后时间在走；打卡后写入的分钟＝计时分钟（不是建议时长）
- [ ] 今日：不点计时直接打卡，仍会弹分钟选择，默认建议时长
- [ ] 总览：横条列表 14 行，今天有描边和「今天」胶囊，已完成的标题有删除线
- [ ] 统计：周对比两行数字与后端 `this_week_minutes`/`last_week_minutes` 一致
- [ ] 统计：热度条有学习的天颜色更深；徽章随完成天数增加而解锁
- [ ] 记录：切到「错题本」新增一条，勾「已搞懂」，再开「只看还没搞懂的」应看不到它
- [ ] 主题切深色后，首页卡片、徽章、错题卡均无白底刺眼
- [ ] 标题是否真的呈现宋体：Android 一般自带 Noto Serif CJK；个别精简 ROM 没有，会退回无衬线（可打包字体，见下）
- [ ] 总览：第 1 周 7 天、第 2 周 7 天，周标题右侧完成数正确

### 宋体已内置（无需再配）

`app/assets/fonts/Py14Serif-SemiBold.ttf` 是 Noto Serif SC SemiBold 的子集（GB2312 全量 7642 字，3.4MB，OFL），
`pubspec.yaml` 声明为 `Py14Serif`，`AppTheme.serif()` 只用这一个 family，任何设备渲染一致。

想换成别的字体：把自己的 ttf 放进 `app/assets/fonts/`，改 `pubspec.yaml` 的 asset 路径和
`AppTheme.serifFamily`；想扩字集（例如支持繁体/生僻姓名），把原文 `--text-file` 换成更大字符集重新子集化：

```bash
python3 -m fontTools.subset NotoSerifSC-SemiBold.ttf --text-file=chars.txt \
  --output-file=Py14Serif-SemiBold.ttf --layout-features='*' --notdef-glyph --recommended-glyphs
```

全量 4 万字大约 12–16MB，APK 会同步变大；只做标题的话 3–5MB 够用。
