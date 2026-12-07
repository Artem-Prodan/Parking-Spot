from datetime import datetime, timedelta, timezone
from uuid import UUID

import jwt
from pwdlib import PasswordHash

from app.config import (
    JWT_SECRET,
    JWT_ALGORITHM,
    ACCESS_TOKEN_EXPIRE_MINUTES,
)


password_hasher = PasswordHash.recommended()

# Used to reduce timing differences for unknown accounts.
DUMMY_PASSWORD_HASH = password_hasher.hash(
    "unused-placeholder-password"
)


def hash_password(password: str) -> str:
    """Generate a secure password hash."""

    return password_hasher.hash(password)


def verify_password(
    password: str,
    password_hash: str,
) -> bool:
    """Verify a password against its stored hash."""

    if password_hash == "LOGIN_DISABLED":
        password_hasher.verify(
            password, DUMMY_PASSWORD_HASH
        )
        return False

    return password_hasher.verify(
        password,
        password_hash,
    )


def create_access_token(user_id: UUID) -> str:
    """Create a signed access token."""

    current_time = datetime.now(timezone.utc)

    payload = {
        "sub": str(user_id),
        "iat": current_time,
        "exp": current_time + timedelta(
            minutes=ACCESS_TOKEN_EXPIRE_MINUTES
        ),
    }

    return jwt.encode(
        payload,
        JWT_SECRET,
        algorithm=JWT_ALGORITHM,
    )


def decode_access_token(token: str) -> UUID:
    """Validate a token and retrieve the user identifier."""

    payload = jwt.decode(
        token,
        JWT_SECRET,
        algorithms=[JWT_ALGORITHM],
        options={
            "require": ["sub", "iat", "exp"]
        },
    )

    return UUID(payload["sub"])