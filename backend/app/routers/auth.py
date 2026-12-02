from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..db import get_db
from ..deps import current_user
from ..models import Plan, Task, User
from ..preset import PRESET_TASKS
from ..schemas import LoginIn, RegisterIn, TokenOut, UserOut
from ..security import create_access_token, hash_password, verify_password

router = APIRouter(prefix="/auth", tags=["auth"])


def create_plan_with_tasks(db: Session, user: User) -> Plan:
    from ..deps import today_local

    plan = Plan(user_id=user.id, start_date=today_local(), total_days=len(PRESET_TASKS))
    db.add(plan)
    db.flush()
    for item in PRESET_TASKS:
        fields = {k: v for k, v in item.items() if k != "video_start_page"}
        db.add(Task(plan_id=plan.id, **fields))
    return plan


@router.post("/register", response_model=TokenOut, status_code=status.HTTP_201_CREATED)
def register(body: RegisterIn, db: Session = Depends(get_db)) -> TokenOut:
    email = body.email.lower().strip()
    if db.scalar(select(User).where(User.email == email)):
        raise HTTPException(status.HTTP_409_CONFLICT, "这个邮箱已经注册过了")
    user = User(email=email, password_hash=hash_password(body.password), nickname=body.nickname or email.split("@")[0])
    db.add(user)
    db.flush()
    create_plan_with_tasks(db, user)
    db.commit()
    return TokenOut(token=create_access_token(user.id), user=UserOut.model_validate(user))


@router.post("/login", response_model=TokenOut)
def login(body: LoginIn, db: Session = Depends(get_db)) -> TokenOut:
    user = db.scalar(select(User).where(User.email == body.email.lower().strip()))
    if user is None or not verify_password(body.password, user.password_hash):
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "邮箱或密码不正确")
    return TokenOut(token=create_access_token(user.id), user=UserOut.model_validate(user))


@router.get("/me", response_model=UserOut)
def me(user: User = Depends(current_user)) -> UserOut:
    return UserOut.model_validate(user)


@router.post("/refresh", response_model=TokenOut)
def refresh(user: User = Depends(current_user)) -> TokenOut:
    """旧 token 仍有效时换新 token，客户端在剩余不足 2 天时调用。"""
    return TokenOut(token=create_access_token(user.id), user=UserOut.model_validate(user))


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
def logout(user: User = Depends(current_user)) -> None:
    """无状态 JWT：服务端不维护黑名单，客户端删除本地 token 即可。"""
    return None
