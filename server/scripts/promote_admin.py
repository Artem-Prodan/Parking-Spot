# SQLAlchemy is used to retrieve an existing user
# and update the user's access role.

from sqlalchemy import select

from app.database import SessionLocal
from app.models import User


def main():
    email = input(
        "Enter administrator email: "
    ).strip().lower()

    with SessionLocal() as db:
        with db.begin():
            user = db.execute(
                select(User)
                .where(User.email == email)
                .with_for_update()
            ).scalar_one_or_none()

            if user is None:
                print("User not found.")
                return

            if user.password_hash == "LOGIN_DISABLED":
                print("Disabled account cannot be promoted.")
                return

            if user.role == "ADMIN":
                print("User is already an administrator.")
                return

            user.role = "ADMIN"

    print("Administrator role assigned successfully.")


if __name__ == "__main__":
    main()