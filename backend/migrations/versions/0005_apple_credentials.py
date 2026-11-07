"""Encrypted Apple refresh token storage; no existing data rewrite."""
from alembic import op
import sqlalchemy as sa
revision='0005_apple_credentials'
down_revision='0004_community'
branch_labels=None
depends_on=None

def upgrade():
 op.create_table('apple_credentials',sa.Column('identity_id',sa.String(36),sa.ForeignKey('auth_identities.id',ondelete='CASCADE'),primary_key=True),sa.Column('encrypted_refresh',sa.String(8192),nullable=False),sa.Column('client_id',sa.String(255),nullable=False),sa.Column('checked_at',sa.BigInteger(),nullable=False))

def downgrade():
 raise RuntimeError('Destructive downgrade is disabled; restore a verified backup instead')
