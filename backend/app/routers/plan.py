from __future__ import annotations

from datetime import timedelta

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..db import get_db
from ..deps import clamp_day, current_plan, plan_dates, raw_day_index, task_out
from ..models import Checkin, Plan, Task
from ..schemas import CheckinOut, OverviewItem, OverviewOut, PlanUpdateIn, TodayOut

router = APIRouter(prefix="/plan", tags=["plan"])


@router.get("/today", response_model=TodayOut)
def today(plan: Plan = Depends(current_plan), db: Session = Depends(get_db)) -> TodayOut:
    raw = raw_day_index(plan)
    idx = clamp_day(plan, raw)
    task = db.scalar(select(Task).where(Task.plan_id == plan.id, Task.day_index == idx))
    if task is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "当天任务不存在")
    checkin = db.scalar(select(Checkin).where(Checkin.task_id == task.id))
    return TodayOut(
        day_index=idx,
        total_days=plan.total_days,
        start_date=plan.start_date,
        task=task_out(task),
        checked=checkin is not None,
        checkin=CheckinOut.model_validate(checkin) if checkin else None,
        started=raw >= 1,
        finished=raw > plan.total_days,
    )


@router.get("/overview", response_model=OverviewOut)
def overview(plan: Plan = Depends(current_plan), db: Session = Depends(get_db)) -> OverviewOut:
    tasks = db.scalars(select(Task).where(Task.plan_id == plan.id).order_by(Task.day_index)).all()
    checked_ids = set(
        db.scalars(select(Checkin.task_id).where(Checkin.user_id == plan.user_id)).all()
    )
    dates = plan_dates(plan)
    items = [
        OverviewItem(
            day_index=t.day_index,
            task=task_out(t),
            checked=t.id in checked_ids,
            date=dates[t.day_index - 1],
        )
        for t in tasks
    ]
    return OverviewOut(
        total_days=plan.total_days,
        start_date=plan.start_date,
        today_index=clamp_day(plan, raw_day_index(plan)),
        completed=len(checked_ids & {t.id for t in tasks}),
        items=items,
    )


@router.get("/days/{day_index}", response_model=OverviewItem)
def day_detail(day_index: int, plan: Plan = Depends(current_plan), db: Session = Depends(get_db)) -> OverviewItem:
    task = db.scalar(select(Task).where(Task.plan_id == plan.id, Task.day_index == day_index))
    if task is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "没有这一天的任务")
    checked = db.scalar(select(Checkin).where(Checkin.task_id == task.id)) is not None
    return OverviewItem(
        day_index=day_index,
        task=task_out(task),
        checked=checked,
        date=plan.start_date + timedelta(days=day_index - 1),
    )


@router.put("/start-date", response_model=OverviewOut)
def change_start_date(
    body: PlanUpdateIn,
    plan: Plan = Depends(current_plan),
    db: Session = Depends(get_db),
) -> OverviewOut:
    plan.start_date = body.start_date
    db.commit()
    return overview(plan=plan, db=db)
