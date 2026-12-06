# Parking Spot

## Project Overview

Parking Spot is a Smart City Parking System developed as an 
individual project for the Networking Issues in Mobile Systems course.

The project aims to provide an integrated mobile application,
web service, and database for location-based parking search,
parking-space reservations, and simulated payments.

Special attention is given to unreliable mobile connectivity,
offline behaviour, data consistency, and safe recovery after
interrupted requests.


## Project Author

Prodan Artem

Web and Mobile application development

VIZJA University in Warsaw

## Project Status

M1 — Analysis & Design (Completed)
Current stage: Lab 05 — Web Service and Database Foundation (Completed)

The web service and PostgreSQL database foundation have been implemented. The service supports parking-space retrieval, geographical distance calculation, temporary parking holds, input validation, and basic duplicate-operation protection.

## Implemented Functionality

| Method | Endpoint | Description |
|---|---|---|
| GET | `/api/v1/health` | Check service and database availability. |
| GET | `/api/v1/parking/spaces` | Retrieve active parking spaces sorted by geographical distance. |
| POST | `/api/v1/reservations/hold` | Create a five-minute temporary parking hold. |


## Technology Stack

### Mobile Application

- Flutter
- Dart
- SQLite
- Device Location Services
- OpenStreetMap

### Web Service

- Python
- FastAPI
- REST API
- HTTP(S)
- JSON

### Database

- PostgreSQL
- SQLAlchemy
- Psycopg

### Development and Modelling Tools

- Visual Studio Code
- Git
- GitHub
- diagrams.net (draw.io)
- Mermaid

## System Architecture

The system follows a three-tier client-server architecture:

Mobile Application <-> Web Service <-> PostgreSQL

The mobile application communicates with the web service
through a wireless network using HTTP requests and JSON
responses.

The web service validates operations and provides authoritative
operation outcomes.

## Data Sources

- User location: device location services or manual coordinates.
- Geographic information: OpenStreetMap.
- Parking spaces: simulated test data stored in PostgreSQL.
- Parking availability: authoritative service and database state.
- Payments: simulated payment operations.

## Project Structure

- `docs/` — Project documentation.
- `docs/diagrams/` — Editable system diagrams.


## Setup and Running

### Prerequisites

- Python 3.15.2
- PostgreSQL 18.7
- Git

pgAdmin 4 can optionally be used for database administration and verification.

### Database Setup

1. Create a PostgreSQL login role named `parking_user` with a password.
2. Create a database named `parking_spot`.
3. Assign `parking_user` as the database owner.
4. Ensure that PostgreSQL is running on port `5432`.

### Backend Setup

Run the following commands from the project root using Windows Command Prompt:

```cmd
cd server
python -m venv .venv
.venv\Scripts\activate.bat
python -m pip install -r requirements.txt
```

Create a local environment configuration:

```cmd
copy .env.example .env
```

Update the database credentials in `.env`.

Apply database migrations and populate the database with simulated data:

```cmd
python -m alembic upgrade head
python -m scripts.seed
```

Start the web service:

```cmd
python -m uvicorn app.main:app --reload
```

### Service Access

- Base URL: http://127.0.0.1:8000
- Swagger UI: http://127.0.0.1:8000/docs
- Health endpoint: http://127.0.0.1:8000/api/v1/health


## Testing

The backend can be tested using Swagger UI and PostgreSQL queries.

The following scenarios are covered by the current implementation:

- Service and database availability.
- Parking data retrieval and distance sorting.
- Temporary parking hold creation and persistence.
- Invalid request validation.
- Duplicate successful requests.
- Conflicting parking holds.
- Temporary hold expiration.
- Database unavailability and reconnection.

To test concurrent hold requests, start the web service, select an available parking space in the test script, and run the following command from the `server` directory:

```cmd
python -m scripts.test_concurrent_holds
```

The expected result is one successful request (HTTP 201) and one rejected request (HTTP 409).


## Known Limitations

- Parking records are simulated and do not represent verified real-world parking availability.
- Parking distance is geographical distance rather than driving distance.
- The current service uses a temporary development account and is intended for local development only.
- User registration, authentication, and authorisation are not yet implemented.
- Simulated payments, reservation history, and administrative operations are not yet implemented.
- Expired holds are excluded from availability calculations, but stored reservation statuses are not yet automatically updated.
- Full offline handling, retry policies, rejected-operation persistence, and operation recovery will be implemented in later development stages.