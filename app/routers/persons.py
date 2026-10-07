import json
import re
from typing import Any

from fastapi import APIRouter, Depends, Request, Response
from fastapi.exceptions import RequestValidationError
from pydantic import ValidationError
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.database import get_db
from app.errors import field_error, invalid_request_body, invalid_search_parameter, not_found
from app.models import Person
from app.schemas import BIRTH_YEAR_MAX, BIRTH_YEAR_MIN, PersonIn, PersonOut

router = APIRouter(prefix="/api/v1/persons", tags=["persons"])

MAX_SEARCH_RESULTS = 1000
CUSTOMER_NUMBER_RE = re.compile(r"[1-9][0-9]{7}")
INTEGER_RE = re.compile(r"-?[0-9]+")

# Marks a request body that is not valid JSON.
_INVALID_JSON = object()


def _param(value: str | None) -> str | None:
    """Trim a search parameter. An empty or blank value counts as not given."""
    if value is None:
        return None
    value = value.strip()
    return value or None


def _get_person(db: Session, customer_number: str) -> Person:
    person = None
    if CUSTOMER_NUMBER_RE.fullmatch(customer_number):
        person = db.get(Person, int(customer_number))
    if person is None:
        raise not_found(customer_number)
    return person


def _reject_constant(name: str) -> Any:
    # NaN, Infinity and -Infinity are not valid JSON (api-conventions.md 5).
    raise ValueError(f"Invalid JSON constant {name}")


async def _raw_json_body(request: Request) -> Any:
    """The parsed JSON body, or _INVALID_JSON. It is validated later by the endpoint."""
    try:
        return json.loads(await request.body(), parse_constant=_reject_constant)
    except ValueError:  # Also covers an empty body and invalid UTF-8.
        return _INVALID_JSON


@router.get("", response_model=list[PersonOut])
def search_persons(
    customer_number: str | None = None,
    first_name: str | None = None,
    last_name: str | None = None,
    birth_year: str | None = None,
    city: str | None = None,
    db: Session = Depends(get_db),
):
    customer_number = _param(customer_number)
    birth_year = _param(birth_year)
    text_params = {
        Person.first_name: _param(first_name),
        Person.last_name: _param(last_name),
        Person.city: _param(city),
    }

    if birth_year is not None and not INTEGER_RE.fullmatch(birth_year):
        raise invalid_search_parameter(
            [field_error("birth_year", birth_year, "Birth year must be an integer.")]
        )

    conditions = [
        func.lower(column) == func.lower(value)
        for column, value in text_params.items()
        if value is not None
    ]
    if birth_year is not None:
        year = int(birth_year)
        if not BIRTH_YEAR_MIN <= year <= BIRTH_YEAR_MAX:
            return []  # No stored person can have this year.
        conditions.append(Person.birth_year == year)
    if customer_number is not None:
        if not CUSTOMER_NUMBER_RE.fullmatch(customer_number):
            return []  # Not a valid customer number, so nothing can match.
        conditions.append(Person.customer_number == int(customer_number))

    if not conditions:
        return []  # An empty search returns no results.

    stmt = (
        select(Person)
        .where(*conditions)
        .order_by(Person.customer_number)
        .limit(MAX_SEARCH_RESULTS)
    )
    return db.scalars(stmt).all()


@router.post("", response_model=PersonOut, status_code=201)
def create_person(payload: PersonIn, db: Session = Depends(get_db)):
    person = Person(**payload.model_dump())
    db.add(person)
    db.commit()
    db.refresh(person)
    return person


@router.put(
    "/{customer_number}",
    response_model=PersonOut,
    openapi_extra={
        "requestBody": {
            "required": True,
            "content": {"application/json": {"schema": {"$ref": "#/components/schemas/PersonIn"}}},
        }
    },
)
def replace_person(
    customer_number: str,
    body: Any = Depends(_raw_json_body),
    db: Session = Depends(get_db),
):
    # The person must exist before the body is validated (api-conventions.md 4.3):
    # a missing person gives 404 even if the body is invalid.
    person = _get_person(db, customer_number)
    if body is _INVALID_JSON or not isinstance(body, dict):
        raise invalid_request_body()
    try:
        payload = PersonIn.model_validate(body)
    except ValidationError as exc:
        # Reported as a 422 in the same way as the POST body errors.
        raise RequestValidationError(
            [{**err, "loc": ("body", *err["loc"])} for err in exc.errors()]
        ) from None
    for field, value in payload.model_dump().items():
        setattr(person, field, value)
    db.commit()
    db.refresh(person)
    return person


@router.delete("/{customer_number}", status_code=204)
def delete_person(customer_number: str, db: Session = Depends(get_db)):
    person = _get_person(db, customer_number)
    db.delete(person)
    db.commit()
    return Response(status_code=204)
