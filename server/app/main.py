from fastapi import FastAPI


# Initialize the FastAPI application.
app = FastAPI(
    title="Parking Spot API",
    description="REST API for the Smart City Parking System.",
    version="0.1.0"
)


@app.get("/api/v1/health", tags=["System"])
def health_check() -> dict[str, str]:
    """Return the current service status."""
    return {
        "status": "ok",
        "service": "parking-spot"
    }
