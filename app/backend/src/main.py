"""REST API для списка задач (TODO)."""
import logging
import socket
from contextlib import asynccontextmanager

from fastapi import FastAPI, HTTPException, Response
from pydantic import BaseModel, Field
from sqlalchemy import select, text

from .config import APP_VERSION
from .db import SessionLocal, Todo, engine, init_db

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s")


@asynccontextmanager
async def lifespan(app: FastAPI):
    init_db()
    yield


app = FastAPI(title="Todo API", lifespan=lifespan)


# ---------- Схемы запросов/ответов ----------

class TodoCreate(BaseModel):
    title: str = Field(min_length=1, max_length=200)


class TodoUpdate(BaseModel):
    title: str | None = Field(default=None, min_length=1, max_length=200)
    done: bool | None = None


class TodoOut(BaseModel):
    id: int
    title: str
    done: bool

    model_config = {"from_attributes": True}


# ---------- Служебные эндпоинты (для k8s probes) ----------

@app.get("/healthz")
def healthz():
    """Liveness: процесс жив и отвечает."""
    return {"status": "ok"}


@app.get("/readyz")
def readyz(response: Response):
    """Readiness: готов принимать трафик, только если доступна база."""
    try:
        with engine.connect() as conn:
            conn.execute(text("SELECT 1"))
        return {"status": "ready"}
    except Exception as exc:  # noqa: BLE001
        response.status_code = 503
        return {"status": "not ready", "error": str(exc)}


@app.get("/api/info")
def info():
    """Какой под ответил — наглядно видно балансировку между репликами."""
    return {"hostname": socket.gethostname(), "version": APP_VERSION}


# ---------- CRUD задач ----------

@app.get("/api/todos", response_model=list[TodoOut])
def list_todos():
    with SessionLocal() as s:
        return s.scalars(select(Todo).order_by(Todo.id)).all()


@app.post("/api/todos", response_model=TodoOut, status_code=201)
def create_todo(data: TodoCreate):
    with SessionLocal() as s:
        todo = Todo(title=data.title)
        s.add(todo)
        s.commit()
        s.refresh(todo)
        return todo


@app.patch("/api/todos/{todo_id}", response_model=TodoOut)
def update_todo(todo_id: int, data: TodoUpdate):
    with SessionLocal() as s:
        todo = s.get(Todo, todo_id)
        if todo is None:
            raise HTTPException(404, "Todo not found")
        if data.title is not None:
            todo.title = data.title
        if data.done is not None:
            todo.done = data.done
        s.commit()
        s.refresh(todo)
        return todo


@app.delete("/api/todos/{todo_id}", status_code=204)
def delete_todo(todo_id: int):
    with SessionLocal() as s:
        todo = s.get(Todo, todo_id)
        if todo is None:
            raise HTTPException(404, "Todo not found")
        s.delete(todo)
        s.commit()
