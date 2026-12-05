# SQLAlchemy is used to retrieve existing records
# and populate the database with simulated parking data.

from decimal import Decimal
from uuid import UUID

from app.database import SessionLocal
from app.models import ParkingSpace, User

# Temporary development account used before authentication is implemented.
TEST_USER_ID = UUID("10000000-0000-4000-8000-000000000001")


# Simulated parking locations in Warsaw.
# These records do not represent verified real-world parking spaces.
PARKING_SPACES = [
    {
        "address": "Test Parking A - Centrum",
        "latitude": "52.229770",
        "longitude": "21.011780",
        "is_active": True,
    },
    {
        "address": "Test Parking B - Centrum",
        "latitude": "52.230400",
        "longitude": "21.009200",
        "is_active": True,
    },
    {
        "address": "Test Parking C - Srodmiescie",
        "latitude": "52.225800",
        "longitude": "21.013500",
        "is_active": True,
    },
    {
        "address": "Test Parking D - Wola",
        "latitude": "52.233900",
        "longitude": "20.985400",
        "is_active": True,
    },
    {
        "address": "Test Parking E - Wola",
        "latitude": "52.230500",
        "longitude": "20.991200",
        "is_active": True,
    },
    {
        "address": "Test Parking F - Mokotow",
        "latitude": "52.205500",
        "longitude": "21.020600",
        "is_active": True,
    },
    {
        "address": "Test Parking G - Ochota",
        "latitude": "52.218400",
        "longitude": "20.983200",
        "is_active": True,
    },
    {
        "address": "Test Parking H - Powisle",
        "latitude": "52.238100",
        "longitude": "21.029500",
        "is_active": True,
    },
    {
        "address": "Test Parking I - Praga",
        "latitude": "52.251200",
        "longitude": "21.035400",
        "is_active": True,
    },
    {
        "address": "Test Parking J - Centrum",
        "latitude": "52.232100",
        "longitude": "21.015800",
        "is_active": False,
    },
]


def seed_parking_spaces() -> None:
    """Insert missing simulated parking records."""

    inserted = 0

    with SessionLocal.begin() as session:
        for index, data in enumerate(PARKING_SPACES, start=1):
            space_id = UUID(
                f"20000000-0000-4000-8000-{index:012d}"
            )

            existing = session.get(ParkingSpace, space_id)

            if existing is not None:
                continue

            parking_space = ParkingSpace(
                id=space_id,
                address=data["address"],
                latitude=Decimal(data["latitude"]),
                longitude=Decimal(data["longitude"]),
                is_active=data["is_active"],
            )

            session.add(parking_space)
            inserted += 1

    print(f"Inserted parking spaces: {inserted}")


def seed_test_user() -> None:
    """Create a temporary development account."""

    with SessionLocal.begin() as session:
        existing = session.get(User, TEST_USER_ID)

        if existing is not None:
            print("Test user already exists.")
            return

        user = User(
            id=TEST_USER_ID,
            email="test@parking.example",
            password_hash="LOGIN_DISABLED",
            role="USER",
        )

        session.add(user)

    print("Test user created.")


if __name__ == "__main__":
    seed_parking_spaces()
    seed_test_user()