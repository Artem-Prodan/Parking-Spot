# SQLAlchemy is used to retrieve and lock database records,
# create reservations, and manage atomic transactions.

from datetime import datetime, timedelta
from hashlib import sha256
from typing import Annotated
from uuid import UUID, uuid4

from fastapi import APIRouter, Depends, Header, HTTPException
from sqlalchemy import and_, func, or_, select, text
from sqlalchemy.orm import Session

from app.database import get_db
from app.dependencies import get_current_user
from app.models import (
    User,
    ParkingSpace,
    Reservation,
    OperationRecord,
)
from app.schemas import (
    HoldRequest,
    HoldResponse,
    ReservationResponse,
)


router = APIRouter(
    prefix="/api/v1/reservations",
    tags=["Reservations"],
)


HOLD_DURATION_MINUTES = 5
PAYMENT_AMOUNT = "5.00"
PAYMENT_CURRENCY = "PLN"


@router.post(
    "/hold",
    response_model=HoldResponse,
    status_code=201,
)
def create_hold(
    request: HoldRequest,
    operation_id: Annotated[
        UUID, Header(alias="Idempotency-Key")
    ],
    db: Annotated[Session, Depends(get_db)],
    current_user: Annotated[
        User, Depends(get_current_user)
    ],
) -> HoldResponse:
    """Create a temporary parking-space hold."""

    user_id = current_user.id

    request_hash = sha256(
        f"CREATE_HOLD:{request.space_id}".encode()
    ).hexdigest()

    with db.begin():

        # Serialize requests sharing the same operation identifier.
        db.execute(
            text(
                "SELECT pg_advisory_xact_lock("
                "hashtextextended(:operation_id, 0))"
            ),
            {"operation_id": str(operation_id)},
        )

        # Retrieve and lock the authenticated user.
        user = db.execute(
            select(User)
            .where(User.id == user_id)
            .with_for_update()
        ).scalar_one_or_none()

        if user is None or user.password_hash == "LOGIN_DISABLED":
            raise HTTPException(
                status_code=401,
                detail="User account is unavailable.",
                headers={"WWW-Authenticate": "Bearer"},
            )

        # Check whether this operation was already completed.
        existing_operation = db.get(
            OperationRecord, operation_id
        )

        if existing_operation is not None:

            if (
                existing_operation.user_id != user_id
                or existing_operation.operation_type != "CREATE_HOLD"
                or existing_operation.request_hash != request_hash
            ):
                raise HTTPException(
                    status_code=409,
                    detail="Operation identifier conflict.",
                )

            return HoldResponse.model_validate(
                existing_operation.response_data
            )

        # Lock the selected parking-space record.
        space = db.execute(
            select(ParkingSpace)
            .where(ParkingSpace.id == request.space_id)
            .with_for_update()
        ).scalar_one_or_none()

        if space is None:
            raise HTTPException(
                status_code=404,
                detail="Parking space not found.",
            )

        if not space.is_active:
            raise HTTPException(
                status_code=409,
                detail="Parking space is inactive.",
            )

        # Obtain current database time after acquiring locks.
        current_time = db.execute(
            select(func.clock_timestamp())
        ).scalar_one()

        # Check for an active hold or confirmed reservation.
        active_reservation = db.execute(
            select(Reservation.id)
            .where(
                Reservation.space_id == space.id,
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
            .limit(1)
        ).scalar_one_or_none()

        if active_reservation is not None:
            raise HTTPException(
                status_code=409,
                detail="Parking space is unavailable.",
            )

        # Create a new temporary hold.
        reservation = Reservation(
            id=uuid4(),
            user_id=user_id,
            space_id=space.id,
            status="HELD",
            created_at=current_time,
            hold_expires_at=(
                current_time
                + timedelta(minutes=HOLD_DURATION_MINUTES)
            ),
        )

        db.add(reservation)

        # Prepare the authoritative response.
        response = HoldResponse(
            reservation_id=reservation.id,
            status=reservation.status,
            hold_expires_at=reservation.hold_expires_at,
            amount=PAYMENT_AMOUNT,
            currency=PAYMENT_CURRENCY,
        )

        # Store the operation outcome in the same transaction.
        operation = OperationRecord(
            id=operation_id,
            user_id=user_id,
            owner_scope=f"user:{user_id}",
            operation_type="CREATE_HOLD",
            request_hash=request_hash,
            status="SUCCEEDED",
            response_status=201,
            response_data=response.model_dump(mode="json"),
        )

        db.add(operation)

    # Return success only after the transaction commits.
    return response


def build_reservation_response(
    reservation: Reservation,
    space: ParkingSpace,
    current_time: datetime,
) -> ReservationResponse:
    """Convert a reservation into its current public state."""

    status = reservation.status

    # Calculate the effective status using database time.
    if (
        status == "HELD"
        and reservation.hold_expires_at <= current_time
    ):
        status = "EXPIRED"

    elif (
        status == "CONFIRMED"
        and reservation.ends_at is not None
        and reservation.ends_at <= current_time
    ):
        status = "COMPLETED"

    return ReservationResponse(
        id=reservation.id,
        space_id=reservation.space_id,
        address=space.address,
        status=status,
        created_at=reservation.created_at,
        hold_expires_at=reservation.hold_expires_at,
        starts_at=reservation.starts_at,
        ends_at=reservation.ends_at,
    )


@router.get(
    "",
    response_model=list[ReservationResponse],
)
def get_reservations(
    db: Annotated[Session, Depends(get_db)],
    current_user: Annotated[
        User, Depends(get_current_user)
    ],
) -> list[ReservationResponse]:
    """Retrieve the authenticated user's reservations."""

    current_time = db.execute(
        select(func.now())
    ).scalar_one()

    # Retrieve only reservations owned by the authenticated user.
    rows = db.execute(
        select(Reservation, ParkingSpace)
        .join(
            ParkingSpace,
            Reservation.space_id == ParkingSpace.id,
        )
        .where(
            Reservation.user_id == current_user.id
        )
        .order_by(
            Reservation.created_at.desc()
        )
    ).all()

    return [
        build_reservation_response(
            reservation,
            space,
            current_time,
        )
        for reservation, space in rows
    ]


@router.get(
    "/{reservation_id}",
    response_model=ReservationResponse,
)
def get_reservation(
    reservation_id: UUID,
    db: Annotated[Session, Depends(get_db)],
    current_user: Annotated[
        User, Depends(get_current_user)
    ],
) -> ReservationResponse:
    """Retrieve a reservation owned by the authenticated user."""

    current_time = db.execute(
        select(func.now())
    ).scalar_one()

    # Restrict access to reservations owned by the caller.
    row = db.execute(
        select(Reservation, ParkingSpace)
        .join(
            ParkingSpace,
            Reservation.space_id == ParkingSpace.id,
        )
        .where(
            Reservation.id == reservation_id,
            Reservation.user_id == current_user.id,
        )
    ).one_or_none()

    if row is None:
        raise HTTPException(
            status_code=404,
            detail="Reservation not found.",
        )

    reservation, space = row

    return build_reservation_response(
        reservation,
        space,
        current_time,
    )