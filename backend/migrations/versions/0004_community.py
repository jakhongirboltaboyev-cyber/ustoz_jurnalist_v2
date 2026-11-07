"""Authenticated text community and moderation; additive migration only."""
from alembic import op
from backend.community_models import ChatMessage, ChatBlock, ChatReport
revision='0004_community'
down_revision='0003_account_admin'
branch_labels=depends_on=None

def upgrade():
    for model in (ChatMessage,ChatBlock,ChatReport):model.__table__.create(op.get_bind(),checkfirst=True)

def downgrade():
    raise RuntimeError('Restore a verified backup; community downgrade is disabled')
