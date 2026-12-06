from concurrent.futures import ThreadPoolExecutor
from json import dumps
from urllib.error import HTTPError
from urllib.request import Request, urlopen
from uuid import uuid4


API_URL = "http://127.0.0.1:8000/api/v1/reservations/hold"

# Select an available parking space before running the test.
SPACE_ID = "20000000-0000-4000-8000-000000000009"


def create_hold(request_number: int) -> int:
    """Send a hold request with a unique operation identifier."""

    operation_id = str(uuid4())

    request = Request(
        API_URL,
        data=dumps({"space_id": SPACE_ID}).encode(),
        headers={
            "Content-Type": "application/json",
            "Idempotency-Key": operation_id,
        },
        method="POST",
    )

    try:
        with urlopen(request, timeout=10) as response:
            status = response.status

    except HTTPError as error:
        status = error.code

    print(f"Request {request_number}: HTTP {status}")

    return status


if __name__ == "__main__":
    with ThreadPoolExecutor(max_workers=2) as executor:
        results = list(executor.map(create_hold, [1, 2]))

    if sorted(results) == [201, 409]:
        print("PASS: Only one hold was created.")
    else:
        print(f"FAIL: Unexpected results: {results}")
        raise SystemExit(1)