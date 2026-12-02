# Python 两周学习打卡

「14 天学完 Python 基础」的打卡 App：Flutter 客户端（Android + Windows）+ FastAPI 后端。
每天一个任务、一次打卡；卡点记笔记，踩过的坑进错题本；统计里看连续天数、本周对比和徽章。

```
python14/
├── backend/          FastAPI + SQLAlchemy + SQLite/PostgreSQL
│   ├── app/
│   ├── seed.py       演示账号与数据
│   ├── smoke.py      30 条真实 HTTP 端到端断言
│   └── run.sh        本地起服务（端口 8014）
├── app/              Flutter 客户端（Riverpod + go_router + sqflite）
│   ├── lib/
│   └── tool/bootstrap_platforms.sh   生成并补丁 android/windows 平台目录
└── docs/BUILD.md     打包 APK / Windows 安装包、上服务器的步骤
```

## 1. 跑起来（后端）

```bash
cd backend
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env            # 可改 JWT_SECRET、DATABASE_URL
python3 seed.py                 # 建库 + 演示账号
./run.sh                        # http://127.0.0.1:8014 ，日志 /tmp/py14.log
python3 smoke.py                # 端到端自检，最后一行应是「全部通过」
```

演示账号：`demo@py14.app` / `demo1234`（`seed.py --reset` 可重置全部数据）。

生产环境把 `DATABASE_URL` 换成 PostgreSQL 即可，例如
`postgresql+psycopg://py14:密码@127.0.0.1:5432/py14`，模型层不依赖具体数据库。

### 接口速查

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| POST | `/api/auth/register` | 注册（自动建 14 天计划） |
| POST | `/api/auth/login` | 登录，返回 7 天 JWT |
| GET | `/api/auth/me` | 当前用户 |
| POST | `/api/auth/refresh` | 换新 token |
| POST | `/api/auth/logout` | 无状态退出（204） |
| GET | `/api/plan/today` | 今天的任务 + 打卡状态 |
| GET | `/api/plan/overview` | 14 天总览 |
| GET | `/api/plan/days/{day_index}` | 某一天的任务 |
| PUT | `/api/plan/start-date` | 改开始日期（`{"start_date":"2026-12-02"}`） |
| POST | `/api/checkin` | 打卡（幂等，`{"task_id":1,"minutes_spent":90}`） |
| DELETE | `/api/checkin/{task_id}` | 撤销打卡 |
| GET | `/api/stats` | 完成率、连续/最长连续、活跃天数、本周 vs 上周分钟、每日用时、最近记录 |
| GET/POST | `/api/notes` | 列表（`?day_index=&keyword=`）/ 新建 |
| PUT/DELETE | `/api/notes/{id}` | 改（可改 `day_index`）/ 删 |
| GET/POST | `/api/mistakes` | 错题列表（`?day_index=&keyword=&unmastered=true`）/ 新建 |
| PUT/DELETE | `/api/mistakes/{id}` | 改（`question`/`reason`/`mastered`/`day_index`）/ 删 |

错误统一为 `{"detail": "中文提示"}`，参数校验失败也是中文（`字段 格式不正确：…`）。

## 2. 跑起来（客户端）

客户端只提交 Dart 源码，平台目录用 Flutter 自己生成：

```bash
cd app
bash tool/bootstrap_platforms.sh      # 需要 Flutter 3.35.x
flutter pub get
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8014   # 真机指向电脑 IP
flutter run -d windows --dart-define=API_BASE_URL=http://127.0.0.1:8014
```

不传 `API_BASE_URL` 时：Android 默认 `http://10.0.2.2:8014`（模拟器），桌面默认 `http://127.0.0.1:8014`。

客户端数据层自检（后端起着的时候跑，验证路径/字段/时间格式）：

```bash
dart run tool/check_api.dart http://127.0.0.1:8014
flutter test                       # 纯模型解析单测
```

打包、上服务器、Inno Setup 见 [docs/BUILD.md](docs/BUILD.md)。

## 3. 做了什么

**今日**：大号「第 N/14 天」+ 细进度条，一张主卡只放章节、标题、时长和「完成打卡」；
内置计时器（学的时候点开始，打卡直接带本次分钟）；「去看视频」用 `bilibili://video/BVxx?p=N` 深链直接打开哔哩哔哩 App 里当天那一集（没装 B 站则回退浏览器网页版），
长按/点击撤销打卡，可跳过提示单独一张金色小卡。

**总览**：按「第 1 周 / 第 2 周」分组，每题一行（天数、标题、日期·集数·时长、✓ 或「今天」），
每周带日期区间和完成数；今天描边，已完成划删除线，点任意一行看详情和视频。

**统计**：完成率 / 当前连续 / 累计小时三张卡 → 7 枚徽章（开营、连打三天、一周不断、走完一半、满勤毕业、
投入十小时、攒了五个坑）→ 一张「节奏」卡（本周 vs 上周双色条 + 14 天热度条，颜色深浅＝用时）→ 最近打卡时间线。

**记录**：一个 tab 两套内容——「笔记」按天分组、关键词搜索、底部面板编辑；
「错题本」记「卡在哪 + 后来怎么想通的」，可标记已搞懂、只看未解决、长按删除。

**设置**：每日提醒（本地通知，默认 20:00，非 Android 平台自动置灰）、浅色/深色/跟随系统、
改计划开始日期、清缓存、退出登录。

**离线**：今日/总览/统计/笔记都有本地缓存，断网显示「离线 · 数据来自 X 分钟前」；
打卡进本地 pending 队列，联网后首帧自动补交；token 超过 5 天自动静默续期。

**视觉**：深青 `#19434A` + 暖金 `#D2A24C`，冷灰底 `#F4F6F5`，卡片圆角 16，首页只留一个主操作。

**标题字体**：工程自带宋体 `app/assets/fonts/Py14Serif-SemiBold.ttf`（Noto Serif SC SemiBold 子集，
**7642 字**含 GB2312 全量，**3.4MB**，OFL 许可，许可见 `app/assets/fonts/OFL.txt`），
`pubspec.yaml` 里声明为 `Py14Serif`，`AppTheme.serif()` 直接用它，子集外的生僻字再回退系统宋体。
好处：不用赌用户手机里有没有宋体，Android / Windows 渲染一致。

## 4. 本机没出包，为什么

当前开发机是 Android 手机上的 aarch64 Ubuntu，Flutter 官方 Linux SDK 只有 x64 版本，装不上也无法交叉编译。
所以这次交付的是**可运行的完整后端 + 可编译的完整客户端源码 + 一键平台脚手架与打包文档**，
出包在任意 x64 机器（Windows/macOS/Linux）上按 `docs/BUILD.md` 三步即可。
