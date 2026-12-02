"""初始化数据库并写入演示账号（已带 14 条预置任务）。

用法：
    python seed.py            # 建表 + 建演示账号（已存在则跳过）
    python seed.py --reset    # 清空所有表后重建
"""
from __future__ import annotations

import argparse

from sqlalchemy import select

from app.db import Base, SessionLocal, engine
from app.models import Checkin, Note, Plan, Task, User
from app.routers.auth import create_plan_with_tasks
from app.security import hash_password

DEMO_EMAIL = "demo@py14.app"
DEMO_PASSWORD = "demo1234"


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--reset", action="store_true", help="删表重建（会清空所有数据）")
    args = parser.parse_args()

    if args.reset:
        Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)

    db = SessionLocal()
    try:
        user = db.scalar(select(User).where(User.email == DEMO_EMAIL))
        if user is None:
            user = User(email=DEMO_EMAIL, password_hash=hash_password(DEMO_PASSWORD), nickname="演示同学")
            db.add(user)
            db.flush()
            plan = create_plan_with_tasks(db, user)
            db.commit()
            print(f"已创建演示账号 {DEMO_EMAIL} / {DEMO_PASSWORD}，计划 {plan.total_days} 天")
        else:
            tasks = db.scalars(select(Task).join(Plan).where(Plan.user_id == user.id)).all()
            print(f"演示账号已存在，任务 {len(tasks)} 条")
        total = {
            "users": len(db.scalars(select(User)).all()),
            "plans": len(db.scalars(select(Plan)).all()),
            "tasks": len(db.scalars(select(Task)).all()),
            "checkins": len(db.scalars(select(Checkin)).all()),
            "notes": len(db.scalars(select(Note)).all()),
        }
        print("表统计：", total)
    finally:
        db.close()


if __name__ == "__main__":
    main()
