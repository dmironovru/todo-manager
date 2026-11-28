# 🚀 Todo Manager — React + Go + PostgreSQL

Небольшой менеджер задач для портфолио: создание, редактирование, отметка о выполнении и удаление задач. Без авторизации и искусственного ограничения на количество дел — всё хранится в PostgreSQL и поднимается одной командой.

[![CI](https://github.com/dmironovru/todo-manager/actions/workflows/ci.yml/badge.svg)](https://github.com/dmironovru/todo-manager/actions/workflows/ci.yml) · [Отчёт по code review](docs/REVIEW.md)

## 📸 Скриншоты

### Запуск через терминал
![Запуск](./screenshots/start-terminal.png)

### Интерфейс приложения
![Интерфейс](./screenshots/app-interface.png)

## 🎯 Возможности

- создание задачи с валидацией (не пустая, до 500 символов);
- редактирование текста двойным кликом или кнопкой ✏️;
- отметка о выполнении чекбоксом — частичный `PUT` не сбрасывает текст и наоборот;
- удаление одной задачи или всех сразу с подтверждением;
- статистика: всего / выполнено;
- ошибки API отображаются в интерфейсе;
- пустое состояние и индикатор загрузки;
- Docker Compose поднимает фронтенд, API и БД одной командой.

## 🛠️ Стек

| Компонент | Технология |
|---|---|
| Frontend | React 19, Axios, CSS, Create React App |
| Backend | Go 1.22, `net/http` + pgx v5 |
| База данных | PostgreSQL 16 |
| Прокси | Nginx (в Docker), CRA dev-proxy (локально) |
| Инфраструктура | Docker Compose, GitHub Actions |

## 📁 Структура

```text
todo-manager/
├── backend/
│   ├── main.go            # API на net/http + pgx
│   ├── main_test.go       # тесты API (нужна PostgreSQL)
│   ├── main_helpers_test.go
│   ├── Dockerfile
│   └── .dockerignore
├── frontend/
│   ├── src/App.js         # весь UI и работа с API
│   ├── src/App.test.js    # тесты React Testing Library
│   ├── nginx.conf         # прокси /api на бэкенд
│   ├── Dockerfile
│   └── .dockerignore
├── .env.example
├── docker-compose.yml
├── start.sh / stop.sh
└── docs/REVIEW.md
```

## 🚀 Быстрый старт

```bash
git clone https://github.com/dmironovru/todo-manager.git
cd todo-manager
cp .env.example .env
# Откройте .env и замените POSTGRES_PASSWORD на свой
./start.sh
```

После запуска:

- интерфейс — http://localhost:3000
- API — http://localhost:8080/api/tasks
- healthcheck — http://localhost:8080/health (или http://localhost:3000/api/health через прокси)

Остановка: `./stop.sh` (или `docker compose down`).

`start.sh` создаст `.env` из шаблона, если файла нет, но **пароль из шаблона нужно заменить** перед использованием вне localhost. Compose читает корневой `.env`; `backend/.env` проектом не используется.

### Нативный запуск без Docker

Нужен локальный PostgreSQL на порту 5432 с пользователем/БД из `.env`. Запуск:

```bash
TODO_NATIVE=1 ./start.sh
```

В этом режиме `start.sh` собирает бинарник `backend/todo-server`, пишет PID-файлы и завершает только свои процессы при `./stop.sh`.

## ⚙️ Переменные окружения

| Переменная | По умолчанию | Назначение |
|---|---|---|
| `POSTGRES_USER` | `todo_user` | Пользователь БД |
| `POSTGRES_PASSWORD` | — (обязательно) | Пароль БД, задаётся в корневом `.env` |
| `POSTGRES_DB` | `todo_db` | Имя базы |
| `CORS_ORIGINS` | `http://localhost:3000,http://127.0.0.1:3000` | Разрешённые Origin через запятую; `*` только для демо; пусто = same-origin |

Бэкенд читает `DATABASE_URL` в формате `postgres://user:password@host:5432/db`. Без него сервер не стартует — зашитых паролей в коде нет.

## 🔌 API

| Метод | Путь | Описание |
|---|---|---|
| `GET` | `/api/tasks` | Список задач (всегда массив, даже если пусто) |
| `POST` | `/api/tasks` | Создать задачу, тело `{"title":"..."}` → `201` + задача |
| `PUT` | `/api/tasks/{id}` | Частичное обновление `title` и/или `completed` → `200` + задача |
| `DELETE` | `/api/tasks/{id}` | Удалить задачу → `204`; нет записи → `404` |
| `DELETE` | `/api/tasks` | Очистить все задачи → `204` |
| `GET` | `/health`, `/api/health` | `OK`; второй адрес доступен через Nginx |

Особенности контракта:

- `PUT` с несуществующим `id` → `404`, с пустым `title` → `400`;
- тело запроса ограничено 1 MiB, лишний JSON после первого объекта → `400`;
- названия обрезаются по пробелам и ограничены 500 символами;
- `CORS_ORIGINS` по умолчанию разрешает только локальный фронтенд.

Схема создаётся автоматически при старте API:

```sql
CREATE TABLE IF NOT EXISTS tasks (
    id SERIAL PRIMARY KEY,
    title TEXT NOT NULL,
    completed BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

## ✅ Проверки

GitHub Actions (`main`, push/PR) прогоняет `gofmt`, `go vet`, `go build`, `go test` с сервисом PostgreSQL, `docker compose config`, а также `npm test` и `npm run build`.

Локально:

```bash
cd backend && gofmt -l . && go vet ./... && go test ./...
cd ../frontend && CI=true npm test -- --watchAll=false && npm run build
```

Тесты API без PostgreSQL пропускаются, а не падают. Чтобы прогнать их полностью:

```bash
DATABASE_URL='postgres://todo_user:todo_pass@localhost:5434/todo_db' go test -count=1 -v ./...
```

## История исправлений

Проект прошёл внешний code review: найдено 15 проблем, в том числе потеря галочки при переименовании и пароль БД в публичном коде. Подробности — [docs/REVIEW.md](docs/REVIEW.md).

- PR #1 — исправления API и 7 тестов;
- PR #2 — удаление бинарника и битых сабмодулей;
- PR #3 — чистка compose;
- PR #4 — отчёт по ревью;
- PR #5 — GitHub Actions;
- follow-up — лимит тела запроса, настраиваемый CORS, graceful shutdown, env-driven compose, безопасные `start.sh`/`stop.sh`, обновлённые тесты и документация.

👤 **Автор:** Дмитрий Миронов · [GitHub](https://github.com/dmironovru)
