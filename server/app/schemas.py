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


class ReservationResponse(BaseModel):
    """Public representation of an owned reservation."""

    id: UUID
    space_id: UUID
    address: str
    status: str
    created_at: datetime
    hold_expires_at: datetime
    starts_at: datetime | None
    ends_at: datetime | None


class ParkingSpaceCreateRequest(BaseModel):
    """Administrator request to create a parking space."""

    address: str = Field(
        min_length=1,
        max_length=255,
    )
    latitude: float = Field(ge=-90, le=90)
    longitude: float = Field(ge=-180, le=180)
    is_active: bool = True


class ParkingSpaceUpdateRequest(BaseModel):
    """Administrator request to update parking availability."""

    is_active: bool


class AdminParkingSpaceResponse(BaseModel):
    """Administrative parking-space representation."""

    id: UUID
    address: str
    latitude: float
    longitude: float
    is_active: bool