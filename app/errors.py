"""Uniform error responses (api-conventions.md, chapter 5).

Every error, including FastAPI's default ones, is returned as
{"error": {"code": ..., "message": ..., "fields": [{"field", "value", "message"}]}}.
"""

import logging
import math
import traceback
from http import HTTPStatus
from typing import Any

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from starlette.exceptions import HTTPException as StarletteHTTPException

logger = logging.getLogger(__name__)


class ApiError(Exception):
    def __init__(
        self,
        status_code: int,
        code: str,
        message: str,
        fields: list[dict[str, Any]] | None = None,
    ) -> None:
        super().__init__(message)
        self.status_code = status_code
        self.code = code
        self.message = message
        self.fields = fields or []


def field_error(field: str, value: Any, message: str) -> dict[str, Any]:
    # String values are returned trimmed, other values as is (api-conventions.md 5).
    if isinstance(value, str):
        value = value.strip()
    return {"field": field, "value": value, "message": message}


def not_found(customer_number: str) -> ApiError:
    return ApiError(
        404,
        "NOT_FOUND",
        f"Customer {customer_number} was not found. It may have been deleted by another user.",
    )


def edit_forbidden(customer_number: str) -> ApiError:
    return ApiError(
        403,
        "FORBIDDEN",
        f"Customer {customer_number} cannot be edited because the person is 65 years or older.",
    )


def invalid_search_parameter(fields: list[dict[str, Any]]) -> ApiError:
    return ApiError(400, "BAD_REQUEST", "Invalid search parameter.", fields)


def invalid_request_body() -> ApiError:
    return ApiError(400, "BAD_REQUEST", "Invalid request body.")


def error_response(
    status_code: int, code: str, message: str, fields: list[dict[str, Any]] | None = None
) -> JSONResponse:
    return JSONResponse(
        status_code=status_code,
        content={"error": {"code": code, "message": message, "fields": fields or []}},
    )


def has_non_finite_number(value: Any) -> bool:
    """True if the value contains NaN or Infinity, which are not valid JSON."""
    if isinstance(value, float):
        return not math.isfinite(value)
    if isinstance(value, dict):
        return any(has_non_finite_number(item) for item in value.values())
    if isinstance(value, (list, tuple)):
        return any(has_non_finite_number(item) for item in value)
    return False


async def api_error_handler(request: Request, exc: ApiError) -> JSONResponse:
    return error_response(exc.status_code, exc.code, exc.message, exc.fields)


async def validation_error_handler(request: Request, exc: RequestValidationError) -> JSONResponse:
    errors = exc.errors()

    # Invalid JSON, a missing body or a body that is not a JSON object.
    # NaN and Infinity are accepted by Python's JSON parser but are not valid JSON.
    if any(
        err["loc"][0] == "body"
        and (
            len(err["loc"]) == 1
            or err["type"] == "json_invalid"
            or has_non_finite_number(err.get("input"))
        )
        for err in errors
    ):
        return error_response(400, "BAD_REQUEST", "Invalid request body.")

    if any(err["loc"][0] != "body" for err in errors):
        return error_response(400, "BAD_REQUEST", "Invalid search parameter.")

    fields = [
        field_error(str(err["loc"][1]), err.get("input"), err["msg"]) for err in errors
    ]
    return error_response(422, "VALIDATION_ERROR", "Validation failed.", fields)


async def http_error_handler(request: Request, exc: StarletteHTTPException) -> JSONResponse:
    # Framework-level errors such as an unknown path (404) or method (405).
    status = HTTPStatus(exc.status_code)
    return JSONResponse(
        status_code=exc.status_code,
        content={"error": {"code": status.name, "message": f"{status.phrase}.", "fields": []}},
        headers=getattr(exc, "headers", None),
    )


async def unhandled_error_middleware(request: Request, call_next):
    try:
        return await call_next(request)
    except Exception as exc:
        # Log only the exception type and code locations: exception messages may
        # contain personal data (requirements.md 6).
        logger.error(
            "Unhandled %s\n%s",
            type(exc).__name__,
            "".join(traceback.format_tb(exc.__traceback__)),
        )
        return error_response(500, "INTERNAL_ERROR", "An unexpected error occurred.")


def register_error_handlers(app: FastAPI) -> None:
    app.add_exception_handler(ApiError, api_error_handler)
    app.add_exception_handler(RequestValidationError, validation_error_handler)
    app.add_exception_handler(StarletteHTTPException, http_error_handler)
    app.middleware("http")(unhandled_error_middleware)
