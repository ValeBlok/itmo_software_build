"""Настройки приложения берутся из переменных окружения.

Так удобно и в docker compose, и в k8s (ConfigMap + Secret).
"""
import os

DB_HOST = os.getenv("DB_HOST", "localhost")
DB_PORT = os.getenv("DB_PORT", "5432")
DB_NAME = os.getenv("DB_NAME", "todo")
DB_USER = os.getenv("DB_USER", "todo")
DB_PASSWORD = os.getenv("DB_PASSWORD", "todo")

DATABASE_URL = (
    f"postgresql+psycopg://{DB_USER}:{DB_PASSWORD}@{DB_HOST}:{DB_PORT}/{DB_NAME}"
)

# Версия приложения — удобно видеть, какой образ сейчас крутится (rolling update и т.п.)
APP_VERSION = os.getenv("APP_VERSION", "dev")
