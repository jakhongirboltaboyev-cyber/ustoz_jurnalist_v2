"""Frozen account schema baseline. Existing databases require validated adoption."""
from alembic import op
import sqlalchemy as sa
revision = '0001_accounts'
down_revision = None
branch_labels = depends_on = None


def upgrade():
    op.create_table('users', sa.Column('id',sa.String(36),primary_key=True))
    op.create_table('auth_identities',
        sa.Column('id',sa.String(36),primary_key=True),
        sa.Column('user_id',sa.String(36),sa.ForeignKey('users.id',ondelete='CASCADE'),nullable=False),
        sa.Column('provider',sa.String(16),nullable=False),
        sa.Column('subject',sa.String(255),nullable=False),
        sa.UniqueConstraint('provider','subject'))
    op.create_table('profiles',
        sa.Column('user_id',sa.String(36),sa.ForeignKey('users.id',ondelete='CASCADE'),primary_key=True),
        sa.Column('nickname',sa.String(24),unique=True,nullable=True),
        sa.Column('avatar',sa.String(2048),nullable=True))
    for name in ('cv_data','learning_progress','test_results'):
        op.create_table(name,
            sa.Column('user_id',sa.String(36),sa.ForeignKey('users.id',ondelete='CASCADE'),primary_key=True),
            sa.Column('data',sa.JSON(),nullable=False))
    op.create_table('sync_records',
        sa.Column('user_id',sa.String(36),sa.ForeignKey('users.id',ondelete='CASCADE'),primary_key=True),
        sa.Column('revision',sa.Integer(),nullable=False),
        sa.Column('snapshot',sa.JSON(),nullable=True),
        sa.Column('mutation_id',sa.String(64),nullable=True),
        sa.Column('digest',sa.String(64),nullable=True))
    op.create_table('user_sessions',
        sa.Column('token_hash',sa.String(64),primary_key=True),
        sa.Column('user_id',sa.String(36),sa.ForeignKey('users.id',ondelete='CASCADE'),nullable=False),
        sa.Column('expires',sa.BigInteger(),nullable=False))


def downgrade():
    raise RuntimeError('Destructive account downgrade is disabled; restore a verified backup separately')
