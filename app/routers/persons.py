import json
import re
from typing import Any

from fastapi import APIRouter, Depends, Request, Response
from fastapi.exceptions import RequestValidationError
from pydantic import ValidationError
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.age_rule import get_current_year, is_aged_65_or_older
from app.database import get_db
from app.errors import (
    edit_forbidden,
    field_error,
    invalid_request_body,
    invalid_search_parameter,
    not_found,
)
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
    # ValueError also covers an empty body and invalid UTF-8. RecursionError comes
    # from a deeply nested body.
    except (ValueError, RecursionError):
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


def _validate_person_body(body: Any) -> PersonIn:
    """Validate a POST or PUT body parsed by _raw_json_body."""
    if body is _INVALID_JSON or not isinstance(body, dict):
        raise invalid_request_body()
    try:
        return PersonIn.model_validate(body)
    except ValidationError as exc:
        # Reported as a 422 by the RequestValidationError handler (app/errors.py).
        raise RequestValidationError(
            [{**err, "loc": ("body", *err["loc"])} for err in exc.errors()]
        ) from None


# The body is parsed by _raw_json_body, so its schema (PersonIn) is declared here
# for OpenAPI. All four fields are required (api-conventions.md 4.1 and 4.3).
_PERSON_IN_BODY = {
    "requestBody": {
        "required": True,
        "content": {
            "application/json": {
                "schema": {
                    "title": "PersonIn",
                    "type": "object",
                    "properties": {
                        "first_name": {"title": "First Name", "type": "string"},
                        "last_name": {"title": "Last Name", "type": "string"},
                        "birth_year": {
                            "title": "Birth Year",
                            "type": "integer",
                            "minimum": BIRTH_YEAR_MIN,
                            "maximum": BIRTH_YEAR_MAX,
                        },
                        "city": {"title": "City", "type": "string"},
                    },
                    "required": ["first_name", "last_name", "birth_year", "city"],
                }
            }
        },
    }
}


@router.post("", response_model=PersonOut, status_code=201, openapi_extra=_PERSON_IN_BODY)
def create_person(body: Any = Depends(_raw_json_body), db: Session = Depends(get_db)):
    payload = _validate_person_body(body)
    person = Person(**payload.model_dump())
    db.add(person)
    db.commit()
    db.refresh(person)
    return person


@router.put("/{customer_number}", response_model=PersonOut, openapi_extra=_PERSON_IN_BODY)
def replace_person(
    customer_number: str,
    body: Any = Depends(_raw_json_body),
    db: Session = Depends(get_db),
    current_year: int = Depends(get_current_year),
):
    # Check order (api-conventions.md 4.3): 404 (existence), 403 (age rule),
    # 400 (body) and 422 (fields). A missing person gives 404 and a person aged
    # 65 or older gives 403 even if the body is invalid.
    person = _get_person(db, customer_number)
    if is_aged_65_or_older(person.birth_year, current_year):
        raise edit_forbidden(customer_number)
    payload = _validate_person_body(body)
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
