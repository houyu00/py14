"""14 天预置任务：黑马程序员《Python 零基础全套教程》第一阶段（p1—p110）。"""
from __future__ import annotations

COURSE_BVID = "BV1qW4y1a7fU"
COURSE_TITLE = "黑马程序员 python 零基础全套教程"
BILIBILI_SEARCH = "https://search.bilibili.com/all?keyword="


def episode_url(page: int) -> str:
    """固定到某一集（p 参数），点开就是当天要看的起点。"""
    return f"https://www.bilibili.com/video/{COURSE_BVID}?p={page}"


def bilibili_url(keyword: str) -> str:
    from urllib.parse import quote_plus

    return BILIBILI_SEARCH + quote_plus(keyword)


PRESET_TASKS: list[dict] = [
    {
        "day_index": 1,
        "title": "环境安装与第一个 Python 程序",
        "chapter": "第 1 章 初识 Python",
        "episode_range": "第 1—10 集",
        "duration_min": 70,
        "skip_note": "装 Python 时记得勾 Add to PATH；报错先看是不是没重启终端",
        "video_keyword": "Python导学视频",
        "video_start_page": 1,
        "video_url": episode_url(1),
    },
    {
        "day_index": 2,
        "title": "PyCharm＋变量与数据类型",
        "chapter": "第 1—2 章",
        "episode_range": "第 11—18 集",
        "duration_min": 84,
        "skip_note": "PyCharm 社区版够用，专业版试用到期不影响学习",
        "video_keyword": "PyCharm 与变量",
        "video_start_page": 11,
        "video_url": episode_url(11),
    },
    {
        "day_index": 3,
        "title": "标识符、运算符、字符串与输入",
        "chapter": "第 2 章 基础语法",
        "episode_range": "第 19—28 集",
        "duration_min": 92,
        "skip_note": "f-string 会用就行，% 和 format 了解即可",
        "video_keyword": "运算符与字符串",
        "video_start_page": 19,
        "video_url": episode_url(19),
    },
    {
        "day_index": 4,
        "title": "布尔类型与 if 判断",
        "chapter": "第 3 章 判断语句",
        "episode_range": "第 29—37 集",
        "duration_min": 91,
        "skip_note": "if/elif/else 的缩进是重点，缩进错了会直接报错",
        "video_keyword": "if 判断语句",
        "video_start_page": 29,
        "video_url": episode_url(29),
    },
    {
        "day_index": 5,
        "title": "while 循环与 range",
        "chapter": "第 4 章 循环语句",
        "episode_range": "第 38—45 集",
        "duration_min": 84,
        "skip_note": "九九乘法表写不出来可以先跳过，后面 for 循环还会再练",
        "video_keyword": "while 循环",
        "video_start_page": 38,
        "video_url": episode_url(38),
    },
    {
        "day_index": 6,
        "title": "for 循环嵌套＋函数入门",
        "chapter": "第 4—5 章",
        "episode_range": "第 46—56 集",
        "duration_min": 86,
        "skip_note": "函数传参先搞懂位置参数，关键字参数后面还会讲",
        "video_keyword": "for 循环与函数",
        "video_start_page": 46,
        "video_url": episode_url(46),
    },
    {
        "day_index": 7,
        "title": "函数返回值、作用域与列表初见",
        "chapter": "第 5—6 章",
        "episode_range": "第 57—64 集",
        "duration_min": 76,
        "skip_note": "None 类型容易混，记成「什么都没有」就好",
        "video_keyword": "函数返回值",
        "video_start_page": 57,
        "video_url": episode_url(57),
    },
    {
        "day_index": 8,
        "title": "列表操作、遍历与元组",
        "chapter": "第 6 章 数据容器",
        "episode_range": "第 65—70 集",
        "duration_min": 97,
        "skip_note": "append/insert/pop 的方法名建议边敲边记",
        "video_keyword": "列表与元组",
        "video_start_page": 65,
        "video_url": episode_url(65),
    },
    {
        "day_index": 9,
        "title": "切片、集合与字典",
        "chapter": "第 6 章 数据容器",
        "episode_range": "第 71—76 集",
        "duration_min": 85,
        "skip_note": "切片的步长是负数是难点，先掌握 start:end 就够",
        "video_keyword": "切片与字典",
        "video_start_page": 71,
        "video_url": episode_url(71),
    },
    {
        "day_index": 10,
        "title": "数据容器总结＋函数进阶",
        "chapter": "第 6—7 章",
        "episode_range": "第 77—84 集",
        "duration_min": 83,
        "skip_note": "lambda 能看懂就行，不要求熟练写",
        "video_keyword": "容器总结与 lambda",
        "video_start_page": 77,
        "video_url": episode_url(77),
    },
    {
        "day_index": 11,
        "title": "文件读写与异常入门",
        "chapter": "第 8—9 章",
        "episode_range": "第 85—92 集",
        "duration_min": 93,
        "skip_note": "文件路径写错是最高频报错，用绝对路径先跑通",
        "video_keyword": "文件读写",
        "video_start_page": 85,
        "video_url": episode_url(85),
    },
    {
        "day_index": 12,
        "title": "异常传递、模块与 pip 装包",
        "chapter": "第 9 章",
        "episode_range": "第 93—98 集",
        "duration_min": 86,
        "skip_note": "pip 慢就换国内镜像：-i https://pypi.tuna.tsinghua.edu.cn/simple",
        "video_keyword": "模块与 pip",
        "video_start_page": 93,
        "video_url": episode_url(93),
    },
    {
        "day_index": 13,
        "title": "JSON 处理与 pyecharts 折线图",
        "chapter": "第 10 章 数据可视化",
        "episode_range": "第 99—104 集",
        "duration_min": 79,
        "skip_note": "pyecharts 装不上就先跳过可视化，语法部分更重要",
        "video_keyword": "pyecharts 折线图",
        "video_start_page": 99,
        "video_url": episode_url(99),
    },
    {
        "day_index": 14,
        "title": "地图与柱状图实战（第一阶段收尾）",
        "chapter": "第 11—12 章",
        "episode_range": "第 105—110 集",
        "duration_min": 97,
        "skip_note": "今天做完第一阶段就结束了，可以回看统计页看看自己的节奏",
        "video_keyword": "pyecharts 地图与柱状图",
        "video_start_page": 105,
        "video_url": episode_url(105),
    },
]
