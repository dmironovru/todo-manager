#!/bin/bash
set -e

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="$PROJECT_DIR/logs"
mkdir -p "$LOG_DIR"
cd "$PROJECT_DIR"

GREEN='\033[0;32m'; BLUE='\033[0;34m'; RED='\033[0;31m'; YELLOW='\033[0;33m'; NC='\033[0m'
log() { echo -e "${BLUE}[Todo]${NC} $1"; }
info() { echo -e "${GREEN}[✓]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }
error() { echo -e "${RED}[✗]${NC} $1"; }

ENV_FILE="$PROJECT_DIR/.env"
BACKEND_PID_FILE="$PROJECT_DIR/.todo-backend.pid"
FRONTEND_PID_FILE="$PROJECT_DIR/.todo-frontend.pid"

if [ ! -f "$ENV_FILE" ]; then
    cp "$PROJECT_DIR/.env.example" "$ENV_FILE"
    warn "Создан .env из шаблона. Замените POSTGRES_PASSWORD перед использованием вне localhost."
fi

cleanup() {
    log "Остановка..."
    [ -n "$BACKEND_PID" ] && kill "$BACKEND_PID" 2>/dev/null || true
    [ -n "$FRONTEND_PID" ] && kill "$FRONTEND_PID" 2>/dev/null || true
    rm -f "$BACKEND_PID_FILE" "$FRONTEND_PID_FILE"
    info "Готово! 👋"
    exit 0
}
trap cleanup SIGINT SIGTERM

# === ПРОВЕРКА НАЛИЧИЯ DOCKER (пропускается при TODO_NATIVE=1) ===
if [ "${TODO_NATIVE:-0}" != "1" ]; then
log "Проверка Docker..."
if ! command -v docker >/dev/null 2>&1; then
    error "Docker не установлен!"
    echo ""
    echo -e "${YELLOW}🔧 Установи Docker:${NC}"
    echo -e "   ${GREEN}curl -fsSL https://get.docker.com | sh${NC}"
    echo -e "   ${GREEN}sudo usermod -aG docker \$USER${NC}"
    echo -e "   ${GREEN}newgrp docker${NC}"
    echo ""
    echo -e "${YELLOW}📖 Или скачай Docker Desktop:${NC}"
    echo -e "   https://www.docker.com/products/docker-desktop/"
    exit 1
fi
info "Docker установлен ✅"

# === ПРОВЕРКА ЗАПУЩЕН ЛИ DOCKER ===
if ! docker info >/dev/null 2>&1; then
    error "Docker не запущен!"
    echo ""
    echo -e "${YELLOW}🔧 Запусти Docker:${NC}"
    echo -e "   ${GREEN}sudo systemctl start docker${NC}"
    echo -e "   ${GREEN}sudo systemctl enable docker${NC}"
    echo ""
    echo -e "${YELLOW}💡 Или открой Docker Desktop${NC}"
    exit 1
fi
info "Docker запущен ✅"

# === ПРОВЕРКА ПРАВ DOCKER ===
if ! docker ps >/dev/null 2>&1; then
    warn "Недостаточно прав для Docker!"
    
    if groups $USER | grep -q docker; then
        warn "Вы уже в группе docker, но изменения не применились."
        echo ""
        echo -e "${YELLOW}🔄 Выполните:${NC}"
        echo -e "   ${GREEN}newgrp docker${NC}"
        echo -e "   ${GREEN}./start.sh${NC}"
        exit 1
    else
        warn "Пользователь $USER не состоит в группе docker."
        echo ""
        echo -e "${YELLOW}🔄 Выполните:${NC}"
        echo -e "   ${GREEN}sudo usermod -aG docker \$USER && newgrp docker${NC}"
        echo -e "   ${GREEN}./start.sh${NC}"
        exit 1
    fi
fi
info "Права Docker OK ✅"
fi

# === ЗАПУСК ===
if [ "${TODO_NATIVE:-0}" != "1" ] && [ -f "$PROJECT_DIR/docker-compose.yml" ]; then
    log "Запуск через Docker Compose..."
    docker compose up -d
    echo ""
    echo -e "${GREEN}╔══════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║  🚀 Todo Manager запущен!               ║${NC}"
    echo -e "${GREEN}╠══════════════════════════════════════════╣${NC}"
    echo -e "${GREEN}║  🌐 Открой в браузере:                  ║${NC}"
    echo -e "${GREEN}║     http://localhost:3000               ║${NC}"
    echo -e "${GREEN}║                                         ║${NC}"
    echo -e "${GREEN}║  🛑 Остановка:                          ║${NC}"
    echo -e "${GREEN}║     docker compose down                 ║${NC}"
    echo -e "${GREEN}║     или ./stop.sh                      ║${NC}"
    echo -e "${GREEN}╚══════════════════════════════════════════╝${NC}"
    exit 0
fi

# === НАТИВНЫЙ ЗАПУСК (без Docker) ===
log "Нативный запуск..."
command -v go >/dev/null || { error "Go не найден"; exit 1; }
command -v node >/dev/null || { error "Node не найден"; exit 1; }

set -a
. "$ENV_FILE"
set +a
export DATABASE_URL="postgres://${POSTGRES_USER:-todo_user}:${POSTGRES_PASSWORD:?Set POSTGRES_PASSWORD in .env}@localhost:5432/${POSTGRES_DB:-todo_db}"
export CORS_ORIGINS="${CORS_ORIGINS:-http://localhost:3000,http://127.0.0.1:3000}"

cd "$PROJECT_DIR/backend"
go build -o "$PROJECT_DIR/backend/todo-server" . || { error "Не удалось собрать бэкенд"; exit 1; }
"$PROJECT_DIR/backend/todo-server" > "$LOG_DIR/backend.log" 2>&1 &
BACKEND_PID=$!
echo "$BACKEND_PID" > "$BACKEND_PID_FILE"
sleep 2
info "Бэкенд на порту 8080 ✅"

cd "$PROJECT_DIR/frontend"
[ ! -d "node_modules" ] && npm install --silent
npm run start > "$LOG_DIR/frontend.log" 2>&1 &
FRONTEND_PID=$!
echo "$FRONTEND_PID" > "$FRONTEND_PID_FILE"
sleep 3
info "Фронтенд на порту 3000 ✅"

echo ""
echo -e "${GREEN}╔══════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║  🚀 Todo Manager запущен!               ║${NC}"
echo -e "${GREEN}╠══════════════════════════════════════════╣${NC}"
echo -e "${GREEN}║  🌐 Открой в браузере:                  ║${NC}"
echo -e "${GREEN}║     http://localhost:3000               ║${NC}"
echo -e "${GREEN}║                                         ║${NC}"
echo -e "${GREEN}║  🛑 Остановка:                          ║${NC}"
echo -e "${GREEN}║     Нажми Ctrl+C                        ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════╝${NC}"

while kill -0 $BACKEND_PID $FRONTEND_PID 2>/dev/null; do sleep 5; done
cleanup