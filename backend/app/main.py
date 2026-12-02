from __future__ import annotations

from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from .config import settings
from .db import Base, SessionLocal, engine
from .routers import auth, checkin, mistakes, notes, plan, stats


def init_db() -> None:
    Base.metadata.create_all(bind=engine)


@asynccontextmanager
async def lifespan(app: FastAPI):
    init_db()
    yield


app = FastAPI(title=settings.app_name, version="1.0.0", lifespan=lifespan)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.exception_handler(RequestValidationError)
async def validation_error(request: Request, exc: RequestValidationError) -> JSONResponse:
    first = exc.errors()[0] if exc.errors() else {}
    field = ".".join(str(x) for x in first.get("loc", [])[1:]) or "输入"
    reason = first.get("msg", "格式不正确")
    return JSONResponse(status_code=422, content={"detail": f"{field} 格式不正确：{reason}"})


@app.exception_handler(Exception)
async def unhandled(request: Request, exc: Exception) -> JSONResponse:
    # 统一错误结构，客户端只认 detail 字段
    return JSONResponse(status_code=500, content={"detail": "服务器开小差了，请稍后再试"})


@app.get("/health")
def health() -> dict:
    return {"ok": True, "service": settings.app_name}


for r in (auth.router, plan.router, checkin.router, stats.router, notes.router, mistakes.router):
    app.include_router(r, prefix=settings.api_prefix)
