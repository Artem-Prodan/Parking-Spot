# SQLAlchemy provides database connectivity, ORM mapping,
# session management, and transaction handling in Python.

from sqlalchemy import create_engine, URL
from sqlalchemy.orm import DeclarativeBase, Session, sessionmaker
from collections.abc import Generator

from app.config import (
    DB_HOST,
    DB_PORT,
    DB_NAME,
    DB_USER,
    DB_PASSWORD,
)


# Build the PostgreSQL connection URL.
DATABASE_URL = URL.create(
    drivername="postgresql+psycopg",
    username=DB_USER,
    password=DB_PASSWORD,
    host=DB_HOST,
    port=DB_PORT,
    database=DB_NAME,
)


# Create the database engine.
engine = create_engine(
    DATABASE_URL,
    pool_pre_ping=True,
)


# Create a factory for database sessions.
SessionLocal = sessionmaker(
    bind=engine,
    autoflush=False,
)


# Base class for database models.
class Base(DeclarativeBase):
    pass

# Provides session for HTTP request and closes it when done.
def get_db() -> Generator[Session, None, None]:
    """Provide a database session for a request."""

    with SessionLocal() as session:
        yield session