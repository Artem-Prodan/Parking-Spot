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

M1 — Analysis & Design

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

## Setup and Configuration

To be documented during the implementation stage.

## Running the Application

To be documented during the implementation stage.

## Testing and Network-Failure Demonstration

Test procedures will be defined during conceptual design
and executed during implementation.

## Known Limitations

- Parking-space data is simulated.
- Payments are simulated.
- Parking search uses geographical distance rather than
  driving distance or travel time.
- New data-changing operations are unavailable while offline.