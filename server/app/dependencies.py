# SQLAlchemy is used to retrieve authenticated
# user accounts and their current access roles.

from typing import Annotated

from fastapi import Depends, HTTPException
from fastapi.security import (
    HTTPBearer,
    HTTPAuthorizationCredentials,
)
from jwt.exceptions import InvalidTokenError
from sqlalchemy.orm import Session

from app.database import SessionLocal
from app.models import User
from app.security import decode_access_token


bearer_scheme = HTTPBearer(
    auto_error=False
)


def get_auth_db():
    """Provide an independent authentication session."""

    with SessionLocal() as db:
        yield db


def get_current_user(
    credentials: Annotated[
        HTTPAuthorizationCredentials | None,
        Depends(bearer_scheme),
    ],
    db: Annotated[Session, Depends(get_auth_db)],
) -> User:
    """Identify the caller using a signed access token."""

    auth_error = HTTPException(
        status_code=401,
        detail="Authentication required or invalid token.",
        headers={"WWW-Authenticate": "Bearer"},
    )

    if credentials is None:
        raise auth_error

    try:
        user_id = decode_access_token(
            credentials.credentials
        )

    except (InvalidTokenError, ValueError, TypeError):
        raise auth_error

    user = db.get(User, user_id)

    if user is None or user.password_hash == "LOGIN_DISABLED":
        raise auth_error

    return user


def require_admin(
    user: Annotated[
        User, Depends(get_current_user)
    ],
) -> User:
    """Allow access only to administrators."""

    if user.role != "ADMIN":
        raise HTTPException(
            status_code=403,
            detail="Administrator access required.",
        )

    return user