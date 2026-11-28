# Backend — Todo Manager

REST API на Go 1.22 (`net/http` + pgx v5) и PostgreSQL 16. Схема `tasks` создаётся автоматически при старте.

[Демо](https://dmitrymironov.ru/lab/) · [Основной README](../README.md)

## Запуск

Бэкенд не стартует без `DATABASE_URL` — зашитых паролей в коде нет:

```bash
export DATABASE_URL='postgres://todo_user:todo_pass@localhost:5432/todo_db'
export CORS_ORIGINS='http://localhost:3000,http://127.0.0.1:3000'
go run .
```

Из корня репозитория проще использовать `./start.sh` — он поднимет всё через Docker Compose.

## API

| Метод | Путь | Описание |
|---|---|---|
| `GET` | `/health`, `/api/health` | Проверка живости (второй адрес — через Nginx) |
| `GET` | `/api/tasks` | Все задачи |
| `POST` | `/api/tasks` | Создать задачу |
| `PUT` | `/api/tasks/{id}` | Частичное обновление `title` / `completed` |
| `DELETE` | `/api/tasks/{id}` | Удалить задачу |
| `DELETE` | `/api/tasks` | Удалить все задачи |

Тело запроса ≤ 1 MiB, название ≤ 500 символов и не может быть пустым. Отсутствующие поля `PUT` сохраняют прежние значения. `CORS_ORIGINS` задаёт список разрешённых Origin; пустое значение означает same-origin.

## Проверки

```bash
gofmt -l .
go vet ./...
go test ./...                       # API-тесты пропустятся без БД
DATABASE_URL='postgres://...' go test -count=1 -v ./...
go build ./...
```

Тесты API требуют живой PostgreSQL и очищают таблицу `tasks` через `TRUNCATE` — не запускайте их против боевой базы.
