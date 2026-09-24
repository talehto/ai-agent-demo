from sqlalchemy import Integer, Sequence, SmallInteger, String
from sqlalchemy.orm import Mapped, mapped_column

from app.database import Base

# Customer numbers are 8-digit running numbers. The sequence never cycles, so the
# number of a deleted person is never reused.
customer_number_seq = Sequence(
    "person_customer_number_seq",
    start=10000000,
    minvalue=10000000,
    maxvalue=99999999,
    cycle=False,
)


class Person(Base):
    __tablename__ = "persons"

    customer_number: Mapped[int] = mapped_column(
        Integer,
        customer_number_seq,
        primary_key=True,
        server_default=customer_number_seq.next_value(),
    )
    first_name: Mapped[str] = mapped_column(String(30))
    last_name: Mapped[str] = mapped_column(String(30))
    birth_year: Mapped[int] = mapped_column(SmallInteger)
    city: Mapped[str] = mapped_column(String(50))
