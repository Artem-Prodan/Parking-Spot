# SQLAlchemy is used to execute database queries
# and verify the database connection.

from fastapi import FastAPI, HTTPException
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError

from app.database import engine
from app.routers import parking


# Initialize the FastAPI application.
app = FastAPI(
    title="Parking Spot API",
    description="REST API for the Smart City Parking System.",
    version="0.1.0",
)

# Register application routers.
app.include_router(parking.router)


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
