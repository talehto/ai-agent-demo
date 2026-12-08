"""Persons aged 65 or older cannot be edited (requirements.md 5.5.1, api-conventions.md 4.3).

The rule is based on the stored birth year: a person is aged 65 or older when
current year - birth year >= 65. The current year comes from the server clock
through the get_current_year dependency, which can be overridden
(app.dependency_overrides) to test the rule with another year.
"""

from datetime import date

EDIT_AGE_LIMIT = 65


def get_current_year() -> int:
    """The current year from the server clock."""
    return date.today().year


def is_aged_65_or_older(birth_year: int, current_year: int) -> bool:
    return current_year - birth_year >= EDIT_AGE_LIMIT
