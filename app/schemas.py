from typing import Any

from pydantic import BaseModel, ConfigDict, Field, ValidationInfo, field_validator
from pydantic_core import PydanticCustomError

NAME_MAX_LENGTH = 30
CITY_MAX_LENGTH = 50
BIRTH_YEAR_MIN = 1900
BIRTH_YEAR_MAX = 2100

FIELD_LABELS = {
    "first_name": "First name",
    "last_name": "Last name",
    "birth_year": "Birth year",
    "city": "City",
}

BIRTH_YEAR_MESSAGE = (
    f"Birth year must be an integer between {BIRTH_YEAR_MIN} and {BIRTH_YEAR_MAX}."
)


def _invalid(message: str) -> PydanticCustomError:
    # The message is used as is in the API error response (requirements.md 3.1).
    return PydanticCustomError("person_field", message)


def _required_text(value: Any, label: str) -> str:
    """Trim a text value and check that it is present."""
    if value is None or (isinstance(value, str) and not value.strip()):
        raise _invalid(f"{label} is required.")
    return value.strip() if isinstance(value, str) else value


class PersonIn(BaseModel):
    """Request body for creating and replacing a person (POST and PUT).

    Every field is validated by a plain validator so that the error messages are
    exactly the ones in requirements.md 3.1. Unknown fields, including
    customer_number, are ignored.
    """

    model_config = ConfigDict(extra="ignore")

    first_name: str = Field(default=None, validate_default=True)
    last_name: str = Field(default=None, validate_default=True)
    birth_year: int = Field(default=None, validate_default=True)
    city: str = Field(default=None, validate_default=True)

    @field_validator("first_name", "last_name", mode="plain")
    @classmethod
    def validate_name(cls, value: Any, info: ValidationInfo) -> str:
        label = FIELD_LABELS[info.field_name]
        value = _required_text(value, label)
        if not isinstance(value, str):
            raise _invalid(f"{label} may only contain letters and hyphens.")
        if len(value) > NAME_MAX_LENGTH:
            raise _invalid(f"{label} must be at most {NAME_MAX_LENGTH} characters.")
        if not all(ch.isalpha() or ch == "-" for ch in value) or not any(
            ch.isalpha() for ch in value
        ):
            raise _invalid(f"{label} may only contain letters and hyphens.")
        return value

    @field_validator("birth_year", mode="plain")
    @classmethod
    def validate_birth_year(cls, value: Any) -> int:
        if value is None or (isinstance(value, str) and not value.strip()):
            raise _invalid("Birth year is required.")
        # Only a JSON integer is accepted: decimals, text and booleans are invalid.
        if (
            isinstance(value, bool)
            or not isinstance(value, int)
            or not BIRTH_YEAR_MIN <= value <= BIRTH_YEAR_MAX
        ):
            raise _invalid(BIRTH_YEAR_MESSAGE)
        return value

    @field_validator("city", mode="plain")
    @classmethod
    def validate_city(cls, value: Any) -> str:
        value = _required_text(value, "City")
        if not isinstance(value, str):
            # A non-text value (e.g. a number or an object) is not a city.
            raise _invalid("City is required.")
        if len(value) > CITY_MAX_LENGTH:
            raise _invalid(f"City must be at most {CITY_MAX_LENGTH} characters.")
        return value


class PersonOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    customer_number: str
    first_name: str
    last_name: str
    birth_year: int
    city: str

    @field_validator("customer_number", mode="before")
    @classmethod
    def customer_number_as_string(cls, value: Any) -> str:
        return str(value)
