"""Подключение к базе данных и модель таблицы."""
import logging
import time
from datetime import datetime

from sqlalchemy import Boolean, DateTime, Integer, String, create_engine, func
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column, sessionmaker

from .config import DATABASE_URL

log = logging.getLogger(__name__)

# pool_pre_ping — проверять соединение перед использованием
# (полезно, если под с базой перезапустился)
engine = create_engine(DATABASE_URL, pool_pre_ping=True)
SessionLocal = sessionmaker(bind=engine, expire_on_commit=False)


class Base(DeclarativeBase):
    pass


class Todo(Base):
    __tablename__ = "todos"

    id: Mapped[int] = mapped_column(Integer, primary_key=True)
    title: Mapped[str] = mapped_column(String(200))
    done: Mapped[bool] = mapped_column(Boolean, default=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )


def init_db(retries: int = 30, delay: float = 2.0) -> None:
    """Создать таблицы. База может стартовать позже бэкенда, поэтому пробуем несколько раз."""
    for attempt in range(1, retries + 1):
        try:
            Base.metadata.create_all(engine)
            log.info("Database is ready")
            return
        except Exception as exc:  # noqa: BLE001
            log.warning("DB not ready (attempt %s/%s): %s", attempt, retries, exc)
            time.sleep(delay)
    raise RuntimeError("Could not connect to the database")
