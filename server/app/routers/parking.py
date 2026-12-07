# SQLAlchemy is used to retrieve parking records
# and determine their current reservation state.

from math import asin, cos, radians, sin, sqrt
from typing import Annotated

from fastapi import APIRouter, Depends, Query
from sqlalchemy import and_, func, or_, select
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import ParkingSpace, Reservation, User
from app.schemas import ParkingSearchResponse, ParkingSpaceResponse
from app.dependencies import get_current_user


router = APIRouter(
    prefix="/api/v1/parking",
    tags=["Parking"],
)


def calculate_distance(
    latitude1: float,
    longitude1: float,
    latitude2: float,
    longitude2: float,
) -> int:
    """Calculate geographical distance in metres."""

    earth_radius = 6_371_000

    lat1 = radians(latitude1)
    lat2 = radians(latitude2)

    delta_lat = radians(latitude2 - latitude1)
    delta_lon = radians(longitude2 - longitude1)

    a = (
        sin(delta_lat / 2) ** 2
        + cos(lat1)
        * cos(lat2)
        * sin(delta_lon / 2) ** 2
    )

    distance = 2 * earth_radius * asin(sqrt(min(1.0, a)))

    return round(distance)


@router.get(
    "/spaces",
    response_model=ParkingSearchResponse,
)
def get_parking_spaces(
    latitude: Annotated[float, Query(ge=-90, le=90)],
    longitude: Annotated[float, Query(ge=-180, le=180)],
    db: Annotated[Session, Depends(get_db)],
    current_user: Annotated[User, Depends(get_current_user)],
) -> ParkingSearchResponse:
    """Retrieve active parking spaces sorted by distance."""

    # Use database time to evaluate reservation validity.
    current_time = db.execute(
        select(func.now())
    ).scalar_one()

    # Check whether a parking space has an active reservation.
    active_reservation = (
        select(Reservation.id)
        .where(
            Reservation.space_id == ParkingSpace.id,
            or_(
                and_(
                    Reservation.status == "HELD",
                    Reservation.hold_expires_at > current_time,
                ),
                and_(
                    Reservation.status == "CONFIRMED",
                    Reservation.ends_at > current_time,
                ),
            ),
        )
        .exists()
    )

    # Retrieve active parking spaces and their occupancy state.
    statement = select(
        ParkingSpace,
        active_reservation.label("occupied"),
    ).where(
        ParkingSpace.is_active.is_(True)
    )

    records = db.execute(statement).all()

    spaces = []

    for space, occupied in records:
        spaces.append(
            ParkingSpaceResponse(
                id=space.id,
                address=space.address,
                latitude=float(space.latitude),
                longitude=float(space.longitude),
                distance_m=calculate_distance(
                    latitude,
                    longitude,
                    float(space.latitude),
                    float(space.longitude),
                ),
                available=not occupied,
            )
        )

    # Sort parking spaces from nearest to farthest.
    spaces.sort(key=lambda space: space.distance_m)

    return ParkingSearchResponse(
        updated_at=current_time,
        spaces=spaces,
    )