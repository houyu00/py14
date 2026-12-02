#!/usr/bin/env bash
# 启动后端（开发用）。改了代码会自动重载？没有：改完手动重启即可。
cd "$(dirname "$0")"
PORT="${PORT:-8014}"
if [ -f /tmp/py14.pid ] && kill -0 "$(cat /tmp/py14.pid)" 2>/dev/null; then
  kill "$(cat /tmp/py14.pid)"; sleep 1
fi
setsid nohup python3 -m uvicorn app.main:app --host 0.0.0.0 --port "$PORT" > /tmp/py14.log 2>&1 < /dev/null &
disown 2>/dev/null || true
echo $! > /tmp/py14.pid
sleep 2
echo "后端已启动：http://127.0.0.1:$PORT  (日志 /tmp/py14.log)"
