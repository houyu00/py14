from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, Response, status
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from ..db import get_db
from ..deps import current_user
from ..models import Mistake, User
from ..schemas import MistakeIn, MistakeOut, MistakeUpdateIn

router = APIRouter(prefix="/mistakes", tags=["mistakes"])


@router.get("", response_model=list[MistakeOut])
def list_mistakes(
    day_index: int | None = None,
    keyword: str | None = None,
    unmastered: bool = False,
    user: User = Depends(current_user),
    db: Session = Depends(get_db),
) -> list[MistakeOut]:
    stmt = select(Mistake).where(Mistake.user_id == user.id)
    if day_index is not None:
        stmt = stmt.where(Mistake.day_index == day_index)
    if unmastered:
        stmt = stmt.where(Mistake.mastered.is_(False))
    if keyword:
        like = f"%{keyword.strip()}%"
        stmt = stmt.where(or_(Mistake.question.ilike(like), Mistake.reason.ilike(like)))
    rows = db.scalars(stmt.order_by(Mistake.mastered, Mistake.day_index.desc(), Mistake.created_at.desc())).all()
    return [MistakeOut.model_validate(m) for m in rows]


@router.post("", response_model=MistakeOut, status_code=status.HTTP_201_CREATED)
def create_mistake(body: MistakeIn, user: User = Depends(current_user), db: Session = Depends(get_db)) -> MistakeOut:
    m = Mistake(
        user_id=user.id,
        day_index=body.day_index,
        question=body.question.strip(),
        reason=body.reason.strip(),
    )
    db.add(m)
    db.commit()
    db.refresh(m)
    return MistakeOut.model_validate(m)


@router.put("/{mistake_id}", response_model=MistakeOut)
def update_mistake(
    mistake_id: int,
    body: MistakeUpdateIn,
    user: User = Depends(current_user),
    db: Session = Depends(get_db),
) -> MistakeOut:
    m = db.scalar(select(Mistake).where(Mistake.id == mistake_id, Mistake.user_id == user.id))
    if m is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "错题不存在")
    if body.day_index is not None:
        m.day_index = body.day_index
    if body.question is not None:
        m.question = body.question.strip()
    if body.reason is not None:
        m.reason = body.reason.strip()
    if body.mastered is not None:
        m.mastered = body.mastered
    db.commit()
    db.refresh(m)
    return MistakeOut.model_validate(m)


@router.delete("/{mistake_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_mistake(mistake_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)) -> Response:
    m = db.scalar(select(Mistake).where(Mistake.id == mistake_id, Mistake.user_id == user.id))
    if m is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "错题不存在")
    db.delete(m)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
