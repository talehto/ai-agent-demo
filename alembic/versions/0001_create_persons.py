"""create persons table and customer number sequence

Revision ID: 0001_create_persons
Revises:
Create Date: 2026-09-24

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = "0001_create_persons"
down_revision: Union[str, Sequence[str], None] = None
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    """Upgrade schema."""
    # Customer numbers 10000000-99999999. NO CYCLE: numbers are never reused.
    op.execute(
        sa.schema.CreateSequence(
            sa.Sequence(
                "person_customer_number_seq",
                start=10000000,
                minvalue=10000000,
                maxvalue=99999999,
                cycle=False,
            )
        )
    )
    op.create_table(
        "persons",
        sa.Column(
            "customer_number",
            sa.Integer(),
            server_default=sa.text("nextval('person_customer_number_seq')"),
            nullable=False,
        ),
        sa.Column("first_name", sa.String(length=30), nullable=False),
        sa.Column("last_name", sa.String(length=30), nullable=False),
        sa.Column("birth_year", sa.SmallInteger(), nullable=False),
        sa.Column("city", sa.String(length=50), nullable=False),
        sa.PrimaryKeyConstraint("customer_number"),
    )
    op.execute(
        "ALTER SEQUENCE person_customer_number_seq OWNED BY persons.customer_number"
    )


def downgrade() -> None:
    """Downgrade schema."""
    op.drop_table("persons")
    op.execute("DROP SEQUENCE IF EXISTS person_customer_number_seq")
