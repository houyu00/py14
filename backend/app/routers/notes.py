from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, Response, status
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from ..db import get_db
from ..deps import current_user
from ..models import Note, User
from ..schemas import NoteIn, NoteOut, NoteUpdateIn

router = APIRouter(prefix="/notes", tags=["notes"])


@router.get("", response_model=list[NoteOut])
def list_notes(
    day_index: int | None = None,
    keyword: str | None = None,
    user: User = Depends(current_user),
    db: Session = Depends(get_db),
) -> list[NoteOut]:
    stmt = select(Note).where(Note.user_id == user.id)
    if day_index is not None:
        stmt = stmt.where(Note.day_index == day_index)
    if keyword:
        like = f"%{keyword.strip()}%"
        stmt = stmt.where(or_(Note.content.ilike(like)))
    notes = db.scalars(stmt.order_by(Note.day_index.desc(), Note.created_at.desc())).all()
    return [NoteOut.model_validate(n) for n in notes]


@router.post("", response_model=NoteOut, status_code=status.HTTP_201_CREATED)
def create_note(body: NoteIn, user: User = Depends(current_user), db: Session = Depends(get_db)) -> NoteOut:
    note = Note(user_id=user.id, day_index=body.day_index, content=body.content.strip())
    db.add(note)
    db.commit()
    db.refresh(note)
    return NoteOut.model_validate(note)


@router.put("/{note_id}", response_model=NoteOut)
def update_note(
    note_id: int,
    body: NoteUpdateIn,
    user: User = Depends(current_user),
    db: Session = Depends(get_db),
) -> NoteOut:
    note = db.scalar(select(Note).where(Note.id == note_id, Note.user_id == user.id))
    if note is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "笔记不存在")
    note.content = body.content.strip()
    if body.day_index is not None:
        note.day_index = body.day_index
    db.commit()
    db.refresh(note)
    return NoteOut.model_validate(note)


@router.delete("/{note_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_note(note_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)) -> Response:
    note = db.scalar(select(Note).where(Note.id == note_id, Note.user_id == user.id))
    if note is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "笔记不存在")
    db.delete(note)
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
