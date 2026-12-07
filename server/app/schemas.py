# API data structure

from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, EmailStr, Field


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
    

class HoldRequest(BaseModel):
    """Request to temporarily block a parking space."""

    space_id: UUID


class HoldResponse(BaseModel):
    """Server-confirmed temporary parking block."""

    reservation_id: UUID
    status: str
    hold_expires_at: datetime
    amount: str
    currency: str

class RegisterRequest(BaseModel):
    """User registration request."""

    email: EmailStr
    password: str = Field(
        min_length=8,
        max_length=128,
    )


class LoginRequest(BaseModel):
    """User authentication request."""

    email: EmailStr
    password: str = Field(
        min_length=1,
        max_length=128,
    )


class UserResponse(BaseModel):
    """Public user-account information."""

    id: UUID
    email: str
    role: str


class TokenResponse(BaseModel):
    """Successful authentication response."""

    access_token: str
    token_type: str = "bearer"
    expires_in: int
    user: UserResponse