#!/bin/bash
set -u

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

ENV_FILE="$PROJECT_DIR/.env"
BACKEND_PID_FILE="$PROJECT_DIR/.todo-backend.pid"
FRONTEND_PID_FILE="$PROJECT_DIR/.todo-frontend.pid"

# Compose подставляет переменные из .env даже для `ps`.
if [ -f "$ENV_FILE" ]; then
    set -a
    . "$ENV_FILE"
    set +a
fi

if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
    if [ -n "$(docker compose ps -q 2>/dev/null)" ]; then
        docker compose down
        echo "🐳 Docker Compose остановлен"
    fi
fi

# Нативный запуск: завершаем только те процессы, чьи PID записал start.sh.
for pid_file in "$BACKEND_PID_FILE" "$FRONTEND_PID_FILE"; do
    if [ -f "$pid_file" ]; then
        pid="$(cat "$pid_file")"
        if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
            kill "$pid"
        fi
        rm -f "$pid_file"
    fi
done

echo "✅ Todo Manager остановлен"
