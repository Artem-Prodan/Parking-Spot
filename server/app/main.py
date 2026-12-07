# SQLAlchemy is used to execute database queries
# and verify the database connection.

import logging

from fastapi import Request
from fastapi.responses import JSONResponse
from sqlalchemy.exc import OperationalError

from fastapi import FastAPI, HTTPException
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError

from app.database import engine
from app.routers import parking, reservations, auth


# Initialize the FastAPI application.
app = FastAPI(
    title="Parking Spot API",
    description="REST API for the Smart City Parking System.",
    version="0.1.0",
)

# Register application routers.
app.include_router(parking.router)
app.include_router(reservations.router)
app.include_router(auth.router)


@app.get("/api/v1/health", tags=["System"])
def health_check() -> dict[str, str]:
    """Check service and database availability."""
    try:
        with engine.connect() as connection:
            connection.execute(text("SELECT 1"))

    except SQLAlchemyError:
        raise HTTPException(
            status_code=503,
            detail="Database is unavailable.",
        )

    return {
        "status": "ok",
        "service": "parking-spot",
        "database": "connected",
    }

# Configure application logging.
logger = logging.getLogger(__name__)


@app.exception_handler(OperationalError)
async def database_unavailable_handler(
    request: Request,
    exc: OperationalError,
) -> JSONResponse:
    """Handle database connectivity and operational failures."""

    logger.error("Database operation unavailable.")

    return JSONResponse(
        status_code=503,
        content={
            "detail": "Database is temporarily unavailable."
        },
    )


@app.exception_handler(SQLAlchemyError)
async def database_error_handler(
    request: Request,
    exc: SQLAlchemyError,
) -> JSONResponse:
    """Handle unexpected database errors."""

    logger.error("Unexpected database error.")

    return JSONResponse(
        status_code=500,
        content={
            "detail": "An internal database error occurred."
        },
    )