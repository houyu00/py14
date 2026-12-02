"""14 天预置任务（来自《Python 两周跟看视频清单》）。"""
from __future__ import annotations

BILIBILI_SEARCH = "https://search.bilibili.com/all?keyword="

PRESET_TASKS: list[dict] = [
    {
        "day_index": 1,
        "title": "环境安装＋变量、数据类型、运算符",
        "chapter": "基础语法",
        "episode_range": "1—20 集",
        "duration_min": 90,
        "skip_note": "环境装不上就跳过 Anaconda，用官网安装包；编辑器用 VS Code 即可",
        "video_keyword": "黑马程序员 Python 基础语法",
    },
    {
        "day_index": 2,
        "title": "字符串格式化＋if 判断",
        "chapter": "基础语法",
        "episode_range": "21—38 集",
        "duration_min": 95,
        "skip_note": "f-string 会了可跳过 % 和 format 的历史写法",
        "video_keyword": "黑马程序员 Python 判断语句",
    },
    {
        "day_index": 3,
        "title": "while 与 for 循环",
        "chapter": "基础语法",
        "episode_range": "39—51 集",
        "duration_min": 80,
        "skip_note": "嵌套循环的打印图形题做不出可以先跳过，后面还会遇到",
        "video_keyword": "黑马程序员 Python 循环",
    },
    {
        "day_index": 4,
        "title": "函数定义、传参、返回值",
        "chapter": "函数",
        "episode_range": "52 集起约 12 集",
        "duration_min": 75,
        "skip_note": "递归部分第一遍听懂即可，不要求手写",
        "video_keyword": "黑马程序员 Python 函数",
    },
    {
        "day_index": 5,
        "title": "列表、元组、字符串、切片、字典、集合",
        "chapter": "数据容器",
        "episode_range": "约 20 集",
        "duration_min": 110,
        "skip_note": "容器推导式可留到第 6 天，先把增删改查练熟",
        "video_keyword": "黑马程序员 Python 数据容器",
    },
    {
        "day_index": 6,
        "title": "函数进阶、文件读写、异常",
        "chapter": "进阶",
        "episode_range": "约 15 集",
        "duration_min": 85,
        "skip_note": "lambda 与高阶函数知道用法即可，不必背",
        "video_keyword": "黑马程序员 Python 文件 异常",
    },
    {
        "day_index": 7,
        "title": "模块与包、面向对象、综合案例",
        "chapter": "进阶",
        "episode_range": "约 20 集",
        "duration_min": 120,
        "skip_note": "多态与抽象类第一遍可跳过，重点掌握类、对象、继承",
        "video_keyword": "黑马程序员 Python 面向对象",
    },
    {
        "day_index": 8,
        "title": "requests 发请求与状态码",
        "chapter": "爬虫专题",
        "episode_range": "专题课",
        "duration_min": 60,
        "skip_note": "只爬公开、允许抓取的页面；遇到登录验证码的站点直接跳过",
        "video_keyword": "Python 爬虫 入门",
    },
    {
        "day_index": 9,
        "title": "网页解析与存 CSV",
        "chapter": "爬虫专题",
        "episode_range": "专题课",
        "duration_min": 60,
        "skip_note": "正则解析看不懂就用 BeautifulSoup，二选一即可",
        "video_keyword": "Python 爬虫 BeautifulSoup",
    },
    {
        "day_index": 10,
        "title": "numpy 数组与统计",
        "chapter": "数据分析",
        "episode_range": "专题课",
        "duration_min": 55,
        "skip_note": "广播机制先跳过，会用 mean/sum/reshape 就够",
        "video_keyword": "numpy 教程 入门",
    },
    {
        "day_index": 11,
        "title": "pandas 分析表格",
        "chapter": "数据分析",
        "episode_range": "专题课",
        "duration_min": 70,
        "skip_note": "多表 merge 可跳过，先练 read_csv / groupby / 筛选",
        "video_keyword": "pandas 数据分析 教程",
    },
    {
        "day_index": 12,
        "title": "matplotlib 出图",
        "chapter": "数据分析",
        "episode_range": "专题课",
        "duration_min": 50,
        "skip_note": "中文字体报错可直接用英文标签，别在这卡住",
        "video_keyword": "matplotlib 教程",
    },
    {
        "day_index": 13,
        "title": "SQLite 或 FastAPI 二选一",
        "chapter": "工程能力",
        "episode_range": "专题课",
        "duration_min": 60,
        "skip_note": "两个都想学就只做一个跑通，另一个留到以后",
        "video_keyword": "Python sqlite3 教程",
    },
    {
        "day_index": 14,
        "title": "Git 提交与作品整理",
        "chapter": "收尾",
        "episode_range": "30 分钟",
        "duration_min": 30,
        "skip_note": "只要求 add / commit / push 三个命令 + 一个 README",
        "video_keyword": "Git 入门 半小时",
    },
]


def bilibili_url(keyword: str) -> str:
    from urllib.parse import quote_plus

    return BILIBILI_SEARCH + quote_plus(keyword)
