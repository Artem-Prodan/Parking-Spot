# API data structure

from datetime import datetime
from uuid import UUID

from pydantic import BaseModel


class ParkingSpaceResponse(BaseModel):
    """Public parking-space representation."""

    id: UUID
    address: str
    latitude: float
    longitude: float
    distance_m: int
    available: bool


class ParkingSearchResponse(BaseModel):
    """Parking search results and freshness information."""

    updated_at: datetime
    spaces: list[ParkingSpaceResponse]