# SQLAlchemy is used to retrieve and lock database records,
# create reservations, and manage atomic transactions.

from datetime import timedelta
from hashlib import sha256
from typing import Annotated
from uuid import UUID, uuid4

from fastapi import APIRouter, Depends, Header, HTTPException
from sqlalchemy import and_, func, or_, select
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import (
    User,
    ParkingSpace,
    Reservation,
    OperationRecord,
)
from app.schemas import HoldRequest, HoldResponse


router = APIRouter(
    prefix="/api/v1/reservations",
    tags=["Reservations"],
)


# Temporary development account.
# Replace with authenticated user identity in Lab 07.
TEST_USER_ID = UUID("10000000-0000-4000-8000-000000000001")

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
) -> HoldResponse:
    """Create a temporary parking-space hold."""

    request_hash = sha256(
        f"CREATE_HOLD:{request.space_id}".encode()
    ).hexdigest()

    with db.begin():

        # Retrieve and lock the temporary development user.
        user = db.execute(
            select(User)
            .where(User.id == TEST_USER_ID)
            .with_for_update()
        ).scalar_one_or_none()

        if user is None:
            raise HTTPException(
                status_code=503,
                detail="Development user is unavailable.",
            )

        # Check whether this operation was already completed.
        existing_operation = db.get(
            OperationRecord, operation_id
        )

        if existing_operation is not None:

            if (
                existing_operation.user_id != user.id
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
            user_id=user.id,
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
            user_id=user.id,
            owner_scope=f"user:{user.id}",
            operation_type="CREATE_HOLD",
            request_hash=request_hash,
            status="SUCCEEDED",
            response_status=201,
            response_data=response.model_dump(mode="json"),
        )

        db.add(operation)

    # Return success only after the transaction commits.
    return response