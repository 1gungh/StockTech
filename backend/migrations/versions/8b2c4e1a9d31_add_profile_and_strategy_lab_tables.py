"""add profile and strategy lab tables

Revision ID: 8b2c4e1a9d31
Revises: 4f9b9d1c2a70
Create Date: 2026-11-30 08:30:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


revision: str = "8b2c4e1a9d31"
down_revision: Union[str, Sequence[str], None] = "4f9b9d1c2a70"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        "user_profiles",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("risk_tolerance", sa.String(length=32), server_default="moderate", nullable=False),
        sa.Column("investment_horizon", sa.String(length=32), server_default="H20", nullable=False),
        sa.Column("experience_level", sa.String(length=32), server_default="beginner", nullable=False),
        sa.Column("strategy_mode", sa.String(length=32), server_default="ai_recommended", nullable=False),
        sa.Column("notify_watchlist_signal", sa.Boolean(), server_default=sa.text("true"), nullable=False),
        sa.Column("notify_prediction_done", sa.Boolean(), server_default=sa.text("true"), nullable=False),
        sa.Column("notify_issuer_news", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("user_id"),
    )
    op.create_index("ix_user_profiles_user_id", "user_profiles", ["user_id"], unique=True)

    op.create_table(
        "strategies",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("name", sa.String(length=120), nullable=False),
        sa.Column("symbol", sa.String(length=20), nullable=False),
        sa.Column("indicator_type", sa.String(length=50), nullable=False),
        sa.Column("parameters", sa.JSON(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_strategies_user_id", "strategies", ["user_id"], unique=False)

    op.create_table(
        "backtest_runs",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("strategy_id", sa.Uuid(), nullable=True),
        sa.Column("strategy_name", sa.String(length=120), server_default="Backtest", nullable=False),
        sa.Column("symbol", sa.String(length=20), nullable=False),
        sa.Column("period", sa.String(length=16), nullable=False),
        sa.Column("engine_version", sa.String(length=32), server_default="bt-2.0.0", nullable=False),
        sa.Column("data_source", sa.String(length=50), server_default="yfinance", nullable=False),
        sa.Column("request_payload", sa.JSON(), nullable=False),
        sa.Column("metrics", sa.JSON(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["strategy_id"], ["strategies.id"], ondelete="SET NULL"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_backtest_runs_user_id", "backtest_runs", ["user_id"], unique=False)

    op.create_table(
        "simulation_runs",
        sa.Column("id", sa.Uuid(), nullable=False),
        sa.Column("user_id", sa.Uuid(), nullable=False),
        sa.Column("strategy_name", sa.String(length=120), server_default="Simulasi Monte Carlo", nullable=False),
        sa.Column("symbol", sa.String(length=20), nullable=False),
        sa.Column("period", sa.String(length=16), nullable=False),
        sa.Column("method", sa.String(length=32), server_default="bootstrap", nullable=False),
        sa.Column("model_version", sa.String(length=32), server_default="mc-1.0.0", nullable=False),
        sa.Column("data_source", sa.String(length=50), server_default="yfinance", nullable=False),
        sa.Column("request_payload", sa.JSON(), nullable=False),
        sa.Column("result_payload", sa.JSON(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("now()"), nullable=False),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_simulation_runs_user_id", "simulation_runs", ["user_id"], unique=False)


def downgrade() -> None:
    op.drop_index("ix_simulation_runs_user_id", table_name="simulation_runs")
    op.drop_table("simulation_runs")
    op.drop_index("ix_backtest_runs_user_id", table_name="backtest_runs")
    op.drop_table("backtest_runs")
    op.drop_index("ix_strategies_user_id", table_name="strategies")
    op.drop_table("strategies")
    op.drop_index("ix_user_profiles_user_id", table_name="user_profiles")
    op.drop_table("user_profiles")
