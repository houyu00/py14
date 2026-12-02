from __future__ import annotations

from datetime import date, datetime, timedelta, timezone

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import select
from sqlalchemy.orm import Session

from .config import settings
from .db import get_db
from .models import Plan, Task, User
from .preset import bilibili_url
from .schemas import TaskOut
from .security import decode_token

bearer = HTTPBearer(auto_error=False)


def current_user(
    cred: HTTPAuthorizationCredentials | None = Depends(bearer),
    db: Session = Depends(get_db),
) -> User:
    if cred is None or not cred.credentials:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "请先登录")
    user_id = decode_token(cred.credentials)
    if user_id is None:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "登录已过期，请重新登录")
    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "账号不存在")
    return user


def current_plan(user: User = Depends(current_user), db: Session = Depends(get_db)) -> Plan:
    plan = db.scalar(select(Plan).where(Plan.user_id == user.id))
    if plan is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "学习计划不存在")
    return plan


def today_local() -> date:
    return datetime.now(settings.tz).date()


def to_local(dt: datetime) -> datetime:
    """SQLite 不保存时区，读出来按 UTC 解释；PostgreSQL 则原样带时区。"""
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(settings.tz)


def raw_day_index(plan: Plan, today: date | None = None) -> int:
    """>0 = 计划内第几天；<1 = 还没开始；>total = 已结束。"""
    today = today or today_local()
    return (today - plan.start_date).days + 1


def clamp_day(plan: Plan, index: int) -> int:
    return max(1, min(plan.total_days, index))


def task_out(task: Task) -> TaskOut:
    return TaskOut(
        id=task.id,
        day_index=task.day_index,
        title=task.title,
        chapter=task.chapter,
        episode_range=task.episode_range,
        duration_min=task.duration_min,
        skip_note=task.skip_note,
        video_keyword=task.video_keyword,
        video_url=(task.video_url or "").strip() or bilibili_url(task.video_keyword),
    )


def plan_dates(plan: Plan) -> list[date]:
    return [plan.start_date + timedelta(days=i) for i in range(plan.total_days)]
