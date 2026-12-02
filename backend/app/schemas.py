from __future__ import annotations

from datetime import date, datetime, timezone
from typing import Annotated

from pydantic import BaseModel, ConfigDict, EmailStr, Field, PlainSerializer, field_validator


def _utc_iso(dt: datetime) -> str:
    """库里存的是 naive UTC，序列化时补上 Z，客户端才能正确 toLocal()。"""
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc).isoformat().replace("+00:00", "Z")


UtcDateTime = Annotated[datetime, PlainSerializer(_utc_iso, return_type=str, when_used="json")]


class ORMModel(BaseModel):
    model_config = ConfigDict(from_attributes=True)


class RegisterIn(BaseModel):
    email: EmailStr
    password: str = Field(min_length=6, max_length=72)
    nickname: str = Field(default="", max_length=64)


class LoginIn(BaseModel):
    email: EmailStr
    password: str = Field(min_length=1, max_length=72)


class UserOut(ORMModel):
    id: int
    email: str
    nickname: str
    created_at: UtcDateTime


class TokenOut(BaseModel):
    token: str
    user: UserOut


class TaskOut(ORMModel):
    id: int
    day_index: int
    title: str
    chapter: str
    episode_range: str
    duration_min: int
    skip_note: str
    video_keyword: str
    video_url: str


class TodayOut(BaseModel):
    day_index: int
    total_days: int
    start_date: date
    task: TaskOut
    checked: bool
    checkin: "CheckinOut | None" = None
    started: bool
    finished: bool


class CheckinIn(BaseModel):
    task_id: int
    minutes_spent: int = Field(default=0, ge=0, le=24 * 60)


class CheckinOut(ORMModel):
    id: int
    task_id: int
    done_at: UtcDateTime
    minutes_spent: int


class OverviewItem(BaseModel):
    day_index: int
    task: TaskOut
    checked: bool
    date: date


class OverviewOut(BaseModel):
    total_days: int
    start_date: date
    today_index: int
    completed: int
    items: list[OverviewItem]


class DailyMinutes(BaseModel):
    date: date
    minutes: int


class StatsOut(BaseModel):
    completed: int
    total_days: int
    completion_rate: int
    streak_days: int
    best_streak: int
    active_days: int
    total_minutes: int
    total_hours: float
    this_week_minutes: int
    last_week_minutes: int
    daily: list[DailyMinutes]
    recent: list["RecentCheckin"]


class RecentCheckin(BaseModel):
    task_id: int
    day_index: int
    title: str
    done_at: UtcDateTime
    minutes_spent: int


class NoteIn(BaseModel):
    day_index: int = Field(ge=1, le=14)
    content: str = Field(min_length=1, max_length=5000)


class NoteUpdateIn(BaseModel):
    content: str = Field(min_length=1, max_length=5000)
    day_index: int | None = Field(default=None, ge=1, le=14)


class NoteOut(ORMModel):
    id: int
    day_index: int
    content: str
    created_at: UtcDateTime
    updated_at: UtcDateTime


class MistakeIn(BaseModel):
    day_index: int = Field(ge=1, le=14)
    question: str = Field(min_length=1, max_length=2000)
    reason: str = Field(default="", max_length=2000)


class MistakeUpdateIn(BaseModel):
    day_index: int | None = Field(default=None, ge=1, le=14)
    question: str | None = Field(default=None, min_length=1, max_length=2000)
    reason: str | None = Field(default=None, max_length=2000)
    mastered: bool | None = None


class MistakeOut(ORMModel):
    id: int
    day_index: int
    question: str
    reason: str
    mastered: bool
    created_at: UtcDateTime
    updated_at: UtcDateTime


class PlanUpdateIn(BaseModel):
    start_date: date

    @field_validator("start_date")
    @classmethod
    def not_absurd(cls, v: date) -> date:
        if v.year < 2020 or v.year > 2100:
            raise ValueError("开始日期超出合理范围")
        return v


TodayOut.model_rebuild()
