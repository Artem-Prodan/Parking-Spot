# SQLAlchemy is used to retrieve user accounts
# and persist new registrations in the database.

from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.config import ACCESS_TOKEN_EXPIRE_MINUTES
from app.database import get_db
from app.models import User
from app.schemas import (
    RegisterRequest,
    LoginRequest,
    UserResponse,
    TokenResponse,
)
from app.security import (
    DUMMY_PASSWORD_HASH,
    hash_password,
    verify_password,
    create_access_token,
)
from app.dependencies import get_current_user


router = APIRouter(
    prefix="/api/v1/auth",
    tags=["Authentication"],
)


@router.post(
    "/register",
    response_model=UserResponse,
    status_code=201,
)
def register(
    request: RegisterRequest,
    db: Annotated[Session, Depends(get_db)],
) -> UserResponse:
    """Create a new user account."""

    email = str(request.email).lower()

    user = User(
        email=email,
        password_hash=hash_password(
            request.password
        ),
        role="USER",
    )

    try:
        db.add(user)
        db.flush()

        response = UserResponse(
            id=user.id,
            email=user.email,
            role=user.role,
        )

        db.commit()

    except IntegrityError:
        db.rollback()

        raise HTTPException(
            status_code=409,
            detail="An account with this email already exists.",
        )

    return response


@router.post(
    "/login",
    response_model=TokenResponse,
)
def login(
    request: LoginRequest,
    db: Annotated[Session, Depends(get_db)],
) -> TokenResponse:
    """Authenticate a user and issue an access token."""

    email = str(request.email).lower()

    user = db.execute(
        select(User).where(User.email == email)
    ).scalar_one_or_none()

    stored_hash = (
        user.password_hash
        if user is not None
        else DUMMY_PASSWORD_HASH
    )

    valid_password = verify_password(
        request.password,
        stored_hash,
    )

    if user is None or not valid_password:
        raise HTTPException(
            status_code=401,
            detail="Invalid email or password.",
            headers={"WWW-Authenticate": "Bearer"},
        )

    return TokenResponse(
        access_token=create_access_token(user.id),
        expires_in=ACCESS_TOKEN_EXPIRE_MINUTES * 60,
        user=UserResponse(
            id=user.id,
            email=user.email,
            role=user.role,
        ),
    )

@router.get(
    "/me",
    response_model=UserResponse,
)
def get_profile(
    user: Annotated[
        User, Depends(get_current_user)
    ],
) -> UserResponse:
    """Retrieve the authenticated user's profile."""

    return UserResponse(
        id=user.id,
        email=user.email,
        role=user.role,
    )