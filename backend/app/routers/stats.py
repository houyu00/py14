from __future__ import annotations

from collections import defaultdict
from datetime import date, timedelta

from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..config import settings
from ..db import get_db
from ..deps import current_plan, plan_dates, to_local, today_local
from ..models import Checkin, Plan, Task
from ..schemas import DailyMinutes, RecentCheckin, StatsOut

router = APIRouter(prefix="/stats", tags=["stats"])


@router.get("", response_model=StatsOut)
def stats(plan: Plan = Depends(current_plan), db: Session = Depends(get_db)) -> StatsOut:
    tasks = {t.id: t for t in db.scalars(select(Task).where(Task.plan_id == plan.id)).all()}
    checkins = db.scalars(
        select(Checkin).where(Checkin.user_id == plan.user_id).order_by(Checkin.done_at)
    ).all()
    checkins = [c for c in checkins if c.task_id in tasks]

    by_day: dict[date, int] = defaultdict(int)
    for c in checkins:
        by_day[to_local(c.done_at).date()] += c.minutes_spent

    total_minutes = sum(c.minutes_spent for c in checkins)
    completed = len(checkins)
    rate = round(completed * 100 / plan.total_days) if plan.total_days else 0

    # 连续天数：从今天往前推；今天没打卡则从昨天算起
    done_days = set(by_day)
    cursor = today_local()
    if cursor not in done_days:
        cursor -= timedelta(days=1)
    streak = 0
    while cursor in done_days:
        streak += 1
        cursor -= timedelta(days=1)

    # 历史最长连续：把所有打卡日排序后逐段数
    best = 0
    run = 0
    prev: date | None = None
    for d in sorted(done_days):
        run = run + 1 if prev is not None and (d - prev).days == 1 else 1
        best = max(best, run)
        prev = d

    # 本周（周一起算）与上周的投入对比
    today = today_local()
    monday = today - timedelta(days=today.weekday())
    this_week = sum(m for d, m in by_day.items() if monday <= d <= today)
    last_week = sum(m for d, m in by_day.items() if monday - timedelta(days=7) <= d < monday)

    daily = [DailyMinutes(date=d, minutes=by_day.get(d, 0)) for d in plan_dates(plan)]
    recent = [
        RecentCheckin(
            task_id=c.task_id,
            day_index=tasks[c.task_id].day_index,
            title=tasks[c.task_id].title,
            done_at=c.done_at,
            minutes_spent=c.minutes_spent,
        )
        for c in sorted(checkins, key=lambda c: c.done_at, reverse=True)[:7]
    ]
    return StatsOut(
        completed=completed,
        total_days=plan.total_days,
        completion_rate=rate,
        streak_days=streak,
        best_streak=best,
        active_days=len(done_days),
        total_minutes=total_minutes,
        total_hours=round(total_minutes / 60, 1),
        this_week_minutes=this_week,
        last_week_minutes=last_week,
        daily=daily,
        recent=recent,
    )
