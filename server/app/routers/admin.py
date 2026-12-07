# SQLAlchemy is used to create and update
# parking space records in PostgreSQL.

from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.database import get_db
from app.dependencies import require_admin
from app.models import ParkingSpace, User
from app.schemas import (
    ParkingSpaceCreateRequest,
    ParkingSpaceUpdateRequest,
    AdminParkingSpaceResponse,
)


router = APIRouter(
    prefix="/api/v1/admin",
    tags=["Administration"],
)


def build_space_response(
    space: ParkingSpace,
) -> AdminParkingSpaceResponse:
    """Convert a parking space into an API response."""

    return AdminParkingSpaceResponse(
        id=space.id,
        address=space.address,
        latitude=float(space.latitude),
        longitude=float(space.longitude),
        is_active=space.is_active,
    )


@router.post(
    "/spaces",
    response_model=AdminParkingSpaceResponse,
    status_code=201,
)
def create_parking_space(
    request: ParkingSpaceCreateRequest,
    db: Annotated[Session, Depends(get_db)],
    admin: Annotated[User, Depends(require_admin)],
) -> AdminParkingSpaceResponse:
    """Create a new parking space as an administrator."""

    space = ParkingSpace(
        address=request.address.strip(),
        latitude=request.latitude,
        longitude=request.longitude,
        is_active=request.is_active,
    )

    if not space.address:
        raise HTTPException(
            status_code=422,
            detail="Address must not be empty.",
        )

    with db.begin():
        db.add(space)
        db.flush()

        response = build_space_response(space)

    return response


@router.patch(
    "/spaces/{space_id}",
    response_model=AdminParkingSpaceResponse,
)
def update_parking_space(
    space_id: UUID,
    request: ParkingSpaceUpdateRequest,
    db: Annotated[Session, Depends(get_db)],
    admin: Annotated[User, Depends(require_admin)],
) -> AdminParkingSpaceResponse:
    """Activate or deactivate a parking space."""

    with db.begin():
        space = db.execute(
            select(ParkingSpace)
            .where(ParkingSpace.id == space_id)
            .with_for_update()
        ).scalar_one_or_none()

        if space is None:
            raise HTTPException(
                status_code=404,
                detail="Parking space not found.",
            )

        space.is_active = request.is_active

        db.flush()

        response = build_space_response(space)

    return response