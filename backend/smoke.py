"""端到端冒烟测试：真实 HTTP 调用，覆盖需求书里的全部接口。

用法：服务器已启动后
    python smoke.py http://127.0.0.1:8014
"""
from __future__ import annotations

import json
import sys
import time
import urllib.error
import urllib.request

BASE = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:8014"
EMAIL = f"smoke{int(time.time())}@example.com"
PASSWORD = "smoke1234"


def call(method: str, path: str, body: dict | None = None, token: str | None = None):
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(BASE + path, data=data, method=method)
    req.add_header("Content-Type", "application/json")
    if token:
        req.add_header("Authorization", f"Bearer {token}")
    try:
        with urllib.request.urlopen(req) as r:
            raw = r.read()
            return r.status, (json.loads(raw) if raw else None)
    except urllib.error.HTTPError as e:
        raw = e.read()
        return e.code, (json.loads(raw) if raw else None)


def check(name: str, cond: bool, extra: str = "") -> None:
    print(("PASS " if cond else "FAIL ") + name + (f"  {extra}" if extra else ""))
    if not cond:
        raise SystemExit(1)


status, body = call("POST", "/api/auth/register", {"email": EMAIL, "password": PASSWORD, "nickname": "冒烟"})
check("注册返回 201 + token", status == 201 and body["token"] and body["user"]["email"] == EMAIL)
token = body["token"]

status, body = call("POST", "/api/auth/register", {"email": EMAIL, "password": PASSWORD})
check("重复注册 409", status == 409, body.get("detail", ""))

status, body = call("POST", "/api/auth/login", {"email": EMAIL, "password": "wrong-pass"})
check("密码错误 401", status == 401)

status, body = call("POST", "/api/auth/login", {"email": EMAIL, "password": PASSWORD})
check("登录成功", status == 200 and body["token"])
token = body["token"]

status, body = call("GET", "/api/auth/me", token=token)
check("me 返回用户", status == 200 and body["email"] == EMAIL)

status, body = call("GET", "/api/plan/today", token=token)
check("今日任务是第 1 天", status == 200 and body["day_index"] == 1 and body["total_days"] == 14)
check("任务 1 标题正确", body["task"]["title"].startswith("环境安装"), body["task"]["title"])
check("视频链接指向固定集数", body["task"]["video_url"].startswith("https://www.bilibili.com/video/BV")
      and "?p=" in body["task"]["video_url"], body["task"]["video_url"])
check("集数范围用真实页码", "集" in body["task"]["episode_range"], body["task"]["episode_range"])
check("未打卡状态", body["checked"] is False)
task1 = body["task"]["id"]

status, body = call("POST", "/api/checkin", {"task_id": task1, "minutes_spent": 75}, token=token)
check("打卡成功", status == 200 and body["minutes_spent"] == 75)
first_checkin_id = body["id"]

status, body = call("POST", "/api/checkin", {"task_id": task1, "minutes_spent": 999}, token=token)
check("重复打卡幂等返回原记录", status == 200 and body["id"] == first_checkin_id and body["minutes_spent"] == 75)

status, body = call("POST", "/api/checkin", {"task_id": 999999, "minutes_spent": 10}, token=token)
check("不存在任务打卡 404", status == 404)

status, body = call("GET", "/api/plan/overview", token=token)
check("总览 14 条", status == 200 and len(body["items"]) == 14 and body["completed"] == 1)
check("第 1 天已绿", body["items"][0]["checked"] is True and body["items"][1]["checked"] is False)

status, body = call("GET", "/api/plan/days/3", token=token)
check("单日详情", status == 200 and body["day_index"] == 3 and "第" in body["task"]["chapter"])

status, body = call("GET", "/api/stats", token=token)
check("完成率 7%", status == 200 and body["completion_rate"] == 7, str(body["completion_rate"]))
check("连续 1 天", body["streak_days"] == 1, str(body["streak_days"]))
check("累计用时 1.2 小时", body["total_hours"] == 1.2, str(body["total_hours"]))
check("每日数组 14 条", len(body["daily"]) == 14)

status, body = call("POST", "/api/notes", {"day_index": 3, "content": "while 循环边界小心"}, token=token)
check("新建笔记 201", status == 201 and body["day_index"] == 3)
note_id = body["id"]

status, body = call("POST", "/api/notes", {"day_index": 3, "content": "for 循环 range 用法"}, token=token)
status, body = call("GET", "/api/notes?keyword=range", token=token)
check("笔记关键词搜索", status == 200 and len(body) == 1 and "range" in body[0]["content"])

status, body = call("PUT", f"/api/notes/{note_id}", {"content": "while 边界注意 i += 1"}, token=token)
check("更新笔记", status == 200 and body["content"].endswith("i += 1"))

status, _ = call("DELETE", f"/api/notes/{note_id}", token=token)
check("删除笔记 204", status == 204)
status, body = call("GET", "/api/notes", token=token)
check("删除后只剩 1 条", len(body) == 1)

status, _ = call("DELETE", f"/api/checkin/{task1}", token=token)
check("撤销打卡 204", status == 204)
status, body = call("GET", "/api/plan/today", token=token)
check("撤销后回到未打卡", body["checked"] is False)

# ---- 错题本 ----
status, body = call("POST", "/api/mistakes", {"day_index": 3, "question": "for 循环里改了列表导致报错",
                                             "reason": "边遍历边删元素，要遍历副本"}, token=token)
check("新建错题 201", status == 201 and body["mastered"] is False, str(status))
mistake_id = body["id"]

status, body = call("POST", "/api/mistakes", {"day_index": 1, "question": "pip 装不上", "reason": "源太慢"}, token=token)
check("第二条错题", status == 201)
second_id = body["id"]

status, body = call("GET", "/api/mistakes", token=token)
check("错题列表 2 条", len(body) == 2)

status, body = call("GET", "/api/mistakes?keyword=%E5%BE%AA%E7%8E%AF", token=token)
check("错题关键词搜索", len(body) == 1 and "for" in body[0]["question"])

status, body = call("PUT", f"/api/mistakes/{mistake_id}", {"mastered": True}, token=token)
check("标记已搞懂", status == 200 and body["mastered"] is True)

status, body = call("GET", "/api/mistakes?unmastered=true", token=token)
check("未搞懂过滤只剩 1 条", len(body) == 1 and body[0]["id"] == second_id)

status, body = call("DELETE", f"/api/mistakes/{second_id}", token=token)
check("删错题 204", status == 204)
status, body = call("GET", "/api/mistakes", token=token)
check("删后剩 1 条", len(body) == 1)
status, body = call("DELETE", f"/api/mistakes/{mistake_id}", token=token)

# ---- 统计新维度 ----
status, body = call("GET", "/api/stats", token=token)
check("统计含最长连续", "best_streak" in body, str(body.keys()))
check("统计含活跃天数", "active_days" in body)
check("统计含本周/上周", "this_week_minutes" in body and "last_week_minutes" in body)

status, body = call("GET", "/api/plan/today")
check("无 token 401", status == 401)

status, body = call("GET", "/api/plan/today", token="bad.token.value")
check("坏 token 401", status == 401)

status, body = call("PUT", "/api/plan/start-date", {"start_date": "2026-01-01"}, token=token)
check("改开始日期", status == 200 and body["start_date"] == "2026-01-01" and body["today_index"] == 14)

status, body = call("PUT", "/api/plan/start-date", {"start_date": "2026-12-02"}, token=token)
check("改回今天，today_index=1", status == 200 and body["today_index"] == 1)

print("\n全部通过")
