"""Persistent per-bot update deduplication; no raw Telegram messages stored."""
from alembic import op
import sqlalchemy as sa
revision = '0002_webhook'
down_revision = '0001_accounts'
branch_labels = depends_on = None


def upgrade():
    op.create_table('telegram_updates',
        sa.Column('bot_id',sa.String(32),primary_key=True),
        sa.Column('update_id',sa.BigInteger(),primary_key=True),
        sa.Column('digest',sa.String(64),nullable=False),
        sa.Column('completed_at',sa.BigInteger(),nullable=True),
        sa.Column('delivery',sa.String(16),nullable=True))


def downgrade():
    raise RuntimeError('Webhook history downgrade is disabled; do not discard deduplication history')
