# Frontend — Todo Manager

React 19 + Axios на Create React App. Задачи загружаются с `/api/tasks`, в Docker запросы проксируются Nginx, локально — dev-proxy из `package.json`.

[Демо](https://dmitrymironov.ru/lab/) · [Основной README](../README.md)

## Запуск

```bash
npm ci
npm start
```

Фронтенд откроется на http://localhost:3000. Бэкенд должен быть доступен на http://localhost:8080 (через `docker compose up -d` из корня проекта).

## Поведение

- после загрузки список задач приходит с сервера; пустое состояние и ошибки видны в UI;
- Mutation обновляет список из ответа API (`POST`/`PUT` возвращают задачу, `DELETE` — `204`), лишний `GET` не делается — это убирает гонки при быстрых кликах;
- переименование отправляет только `{ title }`, чекбокс — только `{ completed }`;
- пустое название не отправляется на сервер.

## Проверки

```bash
CI=true npm test -- --watchAll=false
npm run build
```

Тесты написаны на React Testing Library с моком axios: реальная PostgreSQL не нужна.
