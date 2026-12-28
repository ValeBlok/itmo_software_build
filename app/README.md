# Todo app

Небольшое трёхзвенное приложение для демонстрации деплоя в Kubernetes.

```
браузер ──► frontend (nginx :8080) ──/api/*──► backend (FastAPI :8000) ──► db (PostgreSQL :5432)
```

| Компонент  | Технологии                    | Порт | Health-эндпоинты                   |
|------------|-------------------------------|------|------------------------------------|
| `frontend` | nginx (unprivileged) + HTML/JS | 8080 | `/healthz`                         |
| `backend`  | Python 3.12, FastAPI, SQLAlchemy | 8000 | `/healthz` (liveness), `/readyz` (readiness, проверяет БД) |
| `db`       | PostgreSQL 16                 | 5432 | `pg_isready`                       |

## Локальный запуск

```bash
docker compose up -d --build
```

Открыть http://localhost:8080

Остановить: `docker compose down` (с удалением данных БД: `docker compose down -v`).

## Конфигурация (переменные окружения)

**backend**

| Переменная    | По умолчанию | Описание                                  |
|---------------|--------------|-------------------------------------------|
| `DB_HOST`     | `localhost`  | хост БД (в k8s — имя Service базы)        |
| `DB_PORT`     | `5432`       |                                           |
| `DB_NAME`     | `todo`       |                                           |
| `DB_USER`     | `todo`       |                                           |
| `DB_PASSWORD` | `todo`       | в k8s стоит брать из Secret               |
| `APP_VERSION` | `dev`        | показывается на странице, удобно для rolling update |

**frontend**

| Переменная    | По умолчанию          | Описание                              |
|---------------|-----------------------|---------------------------------------|
| `BACKEND_URL` | `http://backend:8000` | куда nginx проксирует `/api/*` (в k8s — имя Service бэкенда) |

## API

- `GET /api/todos` — список задач
- `POST /api/todos` — создать `{"title": "..."}`
- `PATCH /api/todos/{id}` — изменить `{"title": "...", "done": true}`
- `DELETE /api/todos/{id}` — удалить
- `GET /api/info` — hostname контейнера/пода и версия (видно, какая реплика ответила)

Swagger UI: http://localhost:8000/docs (если открыть порт бэкенда в `docker-compose.yml`).

## Заметки для Kubernetes

- Фронтенд обращается к бэкенду по относительному пути `/api`, проксирование делает nginx —
  наружу достаточно выставить только frontend (Service / Ingress), backend и db могут быть `ClusterIP`.
- Таблицы создаются бэкендом при старте; бэкенд ждёт БД с повторными попытками.
- Оба образа запускаются не от root.
- Бэкенд stateless — его можно масштабировать на несколько реплик; `/api/info` покажет балансировку.
