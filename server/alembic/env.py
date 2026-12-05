# SQLAlchemy provides database connectivity and model metadata
# used by Alembic to generate and execute schema migrations.

from logging.config import fileConfig
from alembic import context
from app.database import Base, DATABASE_URL, engine
from app import models


# Access the Alembic configuration.
config = context.config

if config.config_file_name is not None:
    fileConfig(config.config_file_name)


# Register SQLAlchemy model metadata.
target_metadata = Base.metadata


def run_migrations_offline() -> None:
    """Generate migration SQL without a database connection."""

    context.configure(
        url=DATABASE_URL,
        target_metadata=target_metadata,
        literal_binds=True,
        dialect_opts={"paramstyle": "named"},
    )

    with context.begin_transaction():
        context.run_migrations()


def run_migrations_online() -> None:
    """Execute migrations using the database connection."""

    with engine.connect() as connection:
        context.configure(
            connection=connection,
            target_metadata=target_metadata,
        )

        with context.begin_transaction():
            context.run_migrations()


if context.is_offline_mode():
    run_migrations_offline()
else:
    run_migrations_online()