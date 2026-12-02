from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, Response, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..db import get_db
from ..deps import current_plan, current_user
from ..models import Checkin, Plan, Task, User
from ..schemas import CheckinIn, CheckinOut

router = APIRouter(prefix="/checkin", tags=["checkin"])


@router.post("", response_model=CheckinOut)
def create_checkin(
    body: CheckinIn,
    user: User = Depends(current_user),
    plan: Plan = Depends(current_plan),
    db: Session = Depends(get_db),
) -> CheckinOut:
    task = db.scalar(select(Task).where(Task.id == body.task_id, Task.plan_id == plan.id))
    if task is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "任务不存在")
    existing = db.scalar(select(Checkin).where(Checkin.task_id == task.id))
    if existing is not None:
        # 幂等：重复打卡返回已存在记录，不报错也不覆盖
        return CheckinOut.model_validate(existing)
    checkin = Checkin(user_id=user.id, task_id=task.id, minutes_spent=body.minutes_spent)
    db.add(checkin)
    db.commit()
    db.refresh(checkin)
    return CheckinOut.model_validate(checkin)


@router.delete("/{task_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_checkin(
    task_id: int,
    user: User = Depends(current_user),
    db: Session = Depends(get_db),
) -> Response:
    checkin = db.scalar(select(Checkin).where(Checkin.task_id == task_id, Checkin.user_id == user.id))
    if checkin is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "还没有这条打卡记录")
    db.delete(checkin)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
