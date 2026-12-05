# SQLAlchemy maps Python classes to PostgreSQL tables
# and defines column types, relationships, and constraints.

from datetime import datetime
from decimal import Decimal
from uuid import UUID, uuid4

from sqlalchemy import (
    Boolean,
    CheckConstraint,
    DateTime,
    ForeignKey,
    Numeric,
    SmallInteger,
    String,
    Text,
    Uuid,
    func,
)
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column

from app.database import Base


# User accounts and access roles.
class User(Base):
    __tablename__ = "users"

    __table_args__ = (
        CheckConstraint(
            "role IN ('USER', 'ADMIN')",
            name="ck_users_role",
        ),
    )

    id: Mapped[UUID] = mapped_column(
        Uuid, primary_key=True, default=uuid4
    )
    email: Mapped[str] = mapped_column(
        String(255), unique=True
    )
    password_hash: Mapped[str] = mapped_column(Text)
    role: Mapped[str] = mapped_column(
        String(20), default="USER"
    )


# Simulated parking-space records.
class ParkingSpace(Base):
    __tablename__ = "parking_spaces"

    __table_args__ = (
        CheckConstraint(
            "latitude BETWEEN -90 AND 90",
            name="ck_parking_spaces_latitude",
        ),
        CheckConstraint(
            "longitude BETWEEN -180 AND 180",
            name="ck_parking_spaces_longitude",
        ),
    )

    id: Mapped[UUID] = mapped_column(
        Uuid, primary_key=True, default=uuid4
    )
    address: Mapped[str] = mapped_column(String(255))
    latitude: Mapped[Decimal] = mapped_column(Numeric(9, 6))
    longitude: Mapped[Decimal] = mapped_column(Numeric(9, 6))
    is_active: Mapped[bool] = mapped_column(
        Boolean, default=True
    )


# Temporary holds and confirmed reservations.
class Reservation(Base):
    __tablename__ = "reservations"

    __table_args__ = (
        CheckConstraint(
            "status IN ('HELD', 'CONFIRMED', 'EXPIRED', 'COMPLETED')",
            name="ck_reservations_status",
        ),
    )

    id: Mapped[UUID] = mapped_column(
        Uuid, primary_key=True, default=uuid4
    )
    user_id: Mapped[UUID] = mapped_column(
        ForeignKey("users.id"), index=True
    )
    space_id: Mapped[UUID] = mapped_column(
        ForeignKey("parking_spaces.id"), index=True
    )
    status: Mapped[str] = mapped_column(
        String(20), default="HELD"
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )
    hold_expires_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True)
    )
    starts_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    ends_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )


# Successful simulated payments.
class Payment(Base):
    __tablename__ = "simulated_payments"

    __table_args__ = (
        CheckConstraint(
            "amount > 0",
            name="ck_payments_amount",
        ),
        CheckConstraint(
            "status = 'SUCCEEDED'",
            name="ck_payments_status",
        ),
    )

    id: Mapped[UUID] = mapped_column(
        Uuid, primary_key=True, default=uuid4
    )
    reservation_id: Mapped[UUID] = mapped_column(
        ForeignKey("reservations.id"), unique=True
    )
    amount: Mapped[Decimal] = mapped_column(Numeric(10, 2))
    currency: Mapped[str] = mapped_column(
        String(3), default="PLN"
    )
    status: Mapped[str] = mapped_column(
        String(20), default="SUCCEEDED"
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )


# Stored operation identities and authoritative outcomes.
class OperationRecord(Base):
    __tablename__ = "operation_records"

    __table_args__ = (
        CheckConstraint(
            "status IN ('SUCCEEDED', 'REJECTED')",
            name="ck_operation_records_status",
        ),
    )

    id: Mapped[UUID] = mapped_column(
        Uuid, primary_key=True
    )
    user_id: Mapped[UUID | None] = mapped_column(
        ForeignKey("users.id"), nullable=True, index=True
    )
    owner_scope: Mapped[str] = mapped_column(String(255))
    operation_type: Mapped[str] = mapped_column(String(50))
    request_hash: Mapped[str] = mapped_column(String(64))
    status: Mapped[str] = mapped_column(String(20))
    response_status: Mapped[int] = mapped_column(SmallInteger)
    response_data: Mapped[dict] = mapped_column(JSONB)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )