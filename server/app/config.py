import os
from pathlib import Path

from dotenv import load_dotenv


# Load environment variables from the server directory.
ENV_PATH = Path(__file__).resolve().parent.parent / ".env"
load_dotenv(ENV_PATH)


# Database connection settings.
DB_HOST = os.environ["DB_HOST"]
DB_PORT = int(os.environ["DB_PORT"])
DB_NAME = os.environ["DB_NAME"]
DB_USER = os.environ["DB_USER"]
DB_PASSWORD = os.environ["DB_PASSWORD"]

# Authentication settings.
JWT_SECRET = os.environ["JWT_SECRET"]
JWT_ALGORITHM = os.environ["JWT_ALGORITHM"]
ACCESS_TOKEN_EXPIRE_MINUTES = int(
    os.environ["ACCESS_TOKEN_EXPIRE_MINUTES"]
)

if len(JWT_SECRET) < 32 or JWT_SECRET == "your_secret_key_here":
    raise ValueError("A secure JWT secret must be configured.")

if JWT_ALGORITHM != "HS256":
    raise ValueError("Unsupported JWT algorithm.")